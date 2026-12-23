import {
  buildPlansFromSettings,
  errorResponse,
  getAuthenticatedUser,
  getSettingsMap,
  grantCredits,
  jsonResponse,
  randomId,
} from "../../lib/core.js";

function resolveCreemBaseUrl(apiKey) {
  return String(apiKey || "").trim().startsWith("creem_test_")
    ? "https://test-api.creem.io"
    : "https://api.creem.io";
}

function buildLemonSqueezyCheckoutUrl({ baseUrl, orderId, userId, plan, productType, email, redirectUrl }) {
  const url = new URL(baseUrl);
  if (email) url.searchParams.set("checkout[email]", email);
  url.searchParams.set("checkout[custom][order_id]", orderId);
  url.searchParams.set("checkout[custom][user_id]", userId);
  url.searchParams.set("checkout[custom][plan]", plan);
  url.searchParams.set("checkout[custom][product_type]", productType);
  url.searchParams.set("checkout[redirect_url]", redirectUrl);
  return url.toString();
}

async function resolveCreemCheckoutUrl({
  checkoutTarget,
  apiKey,
  orderId,
  userId,
  plan,
  productType,
  email,
  successUrl,
}) {
  const target = checkoutTarget.trim();
  if (!target.startsWith("http://") && !target.startsWith("https://")) {
    if (!apiKey) {
      throw new Error("Creem Product ID 模式需要在 /admin 后台配置 Creem API Key（或直接填写 https:// Checkout Link）");
    }
    const apiBase = resolveCreemBaseUrl(apiKey);
    const res = await fetch(`${apiBase}/v1/checkouts`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-api-key": apiKey,
      },
      body: JSON.stringify({
        product_id: target,
        request_id: orderId,
        success_url: successUrl,
        ...(email ? { customer: { email } } : {}),
        metadata: {
          order_id: orderId,
          referenceId: userId,
          user_id: userId,
          plan,
          product_type: productType,
        },
      }),
    });
    if (!res.ok) {
      const txt = await res.text().catch(() => "");
      throw new Error(`Creem API error (${res.status}): ${txt.slice(0, 240)}`);
    }
    const data = await res.json();
    const url = data.checkout_url || data.url;
    if (!url) throw new Error("Creem API did not return checkout_url");
    return url;
  }

  const url = new URL(target);
  url.searchParams.set("reference_id", orderId);
  url.searchParams.set("metadata[order_id]", orderId);
  url.searchParams.set("metadata[user_id]", userId);
  url.searchParams.set("metadata[plan]", plan);
  if (email) url.searchParams.set("email", email);
  url.searchParams.set("success_url", successUrl);
  return url.toString();
}

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse("请先使用邮箱登录再购买 AI Credits / Please sign in first.", 401, {
        requiresAuth: true,
      });
    }

    const settings = await getSettingsMap(env.DB);
    const plansMap = buildPlansFromSettings(settings);
    const body = await request.json().catch(() => ({}));
    const planKey = body.plan === "pro" ? "pro" : body.plan === "lite" ? "lite" : "starter";
    const plan = plansMap[planKey];

    const paymentMode = settings.payment_mode || "mock";
    const configuredOrigin = (settings.app_public_url || env.APP_URL || "https://popmac.xs25.cn")
      .trim()
      .replace(/\/+$/, "");

    const now = Date.now();
    const orderId = randomId("ord");

    if (paymentMode === "mock") {
      const reqHost = new URL(request.url).hostname.toLowerCase();
      const isLocal = reqHost === "localhost" || reqHost === "127.0.0.1";
      if (!isLocal && settings.allow_public_mock_checkout !== "1") {
        return errorResponse(
          "支付通道尚未开启，请联系管理员在 /admin 配置 Creem / Lemon Squeezy 支付（或临时开启测试模式）。",
          503
        );
      }

      await env.DB.prepare(
        `INSERT INTO orders (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, paid_at, created_at)
         VALUES (?, ?, 'mock', ?, ?, ?, ?, 'USD', 'paid', ?, ?, ?)`
      )
        .bind(orderId, user.id, `mock_${orderId}`, plan.id, plan.productType, plan.amountCents, plan.credits, now, now)
        .run();

      const grant = await grantCredits(env.DB, {
        userId: user.id,
        amount: plan.credits,
        kind: "purchase",
        refId: orderId,
        note: `Mock purchase: ${plan.name} (+${plan.credits} AI Credits)`,
      });

      return jsonResponse({
        mode: "mock",
        completed: true,
        orderId,
        plan: plan.id,
        credits: plan.credits,
        balanceAfter: grant.balanceAfter,
        checkoutUrl: null,
      });
    }

    const checkoutTarget = plan.checkoutTarget || plansMap.starter.checkoutTarget;
    if (!checkoutTarget) {
      return errorResponse(
        `尚未在 /admin「支付配置」中填写 ${paymentMode} 的 ${plan.name} 套餐 Checkout URL 或 Product ID`,
        400
      );
    }

    await env.DB.prepare(
      `INSERT INTO orders (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'USD', 'pending', ?, ?)`
    )
      .bind(orderId, user.id, paymentMode, `pending_${orderId}`, plan.id, plan.productType, plan.amountCents, plan.credits, now)
      .run();

    const returnUrl = `${configuredOrigin}/?payment=success&orderId=${encodeURIComponent(orderId)}&plan=${plan.id}#pricing`;

    let checkoutUrl = "";
    if (paymentMode === "lemonsqueezy") {
      checkoutUrl = buildLemonSqueezyCheckoutUrl({
        baseUrl: checkoutTarget,
        orderId,
        userId: user.id,
        plan: plan.id,
        productType: plan.productType,
        email: user.email,
        redirectUrl: returnUrl,
      });
    } else {
      const apiKey = (settings.mor_api_key || env.MOR_API_KEY || "").trim();
      checkoutUrl = await resolveCreemCheckoutUrl({
        checkoutTarget,
        apiKey,
        orderId,
        userId: user.id,
        plan: plan.id,
        productType: plan.productType,
        email: user.email,
        successUrl: returnUrl,
      });
    }

    return jsonResponse({
      mode: paymentMode,
      completed: false,
      orderId,
      plan: plan.id,
      amountCents: plan.amountCents,
      credits: plan.credits,
      checkoutUrl,
    });
  } catch (err) {
    console.error("checkout error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to create checkout", 500);
  }
}
