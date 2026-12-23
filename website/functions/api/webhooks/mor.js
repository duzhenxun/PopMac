import {
  buildPlansFromSettings,
  deductCredits,
  errorResponse,
  getSettingsMap,
  grantCredits,
  hmacSha256Hex,
  jsonResponse,
  normalizePlanKey,
  randomId,
  sha256Hex,
  timingSafeEqual,
} from "../../../lib/core.js";

function parseMorPayload(raw, fallbackHash, plansMap = null) {
  // 1. Creem Webhook: checkout.completed | order.paid | subscription.paid | refund.*
  if ("eventType" in raw || ("object" in raw && !("meta" in raw))) {
    const eventName = String(raw.eventType || "");
    const obj = raw.object || {};
    const orderObj = obj.order || {};
    const customerObj = obj.customer || {};
    const productObj = obj.product || {};
    const meta = obj.metadata || orderObj.metadata || {};
    const productId = String(productObj.id || obj.product_id || orderObj.product || "").trim();

    let eventType = "ignored";
    if (eventName === "checkout.completed" || eventName === "order.paid" || eventName === "subscription.paid") {
      eventType = "paid";
    } else if (eventName.includes("refund")) {
      eventType = "refunded";
    }

    let resolvedPlan = meta.plan ? normalizePlanKey(meta.plan) : "";
    if (!resolvedPlan && productId && plansMap) {
      for (const [key, pl] of Object.entries(plansMap)) {
        if (pl.checkoutTarget && pl.checkoutTarget === productId) {
          resolvedPlan = key;
          break;
        }
      }
    }
    if (!resolvedPlan) resolvedPlan = "starter";

    const providerOrderId = String(
      orderObj.id ||
        obj.last_transaction_id ||
        obj.transaction_id ||
        (eventName === "subscription.paid" && obj.id ? `${obj.id}_${raw.id || fallbackHash.slice(0, 10)}` : obj.id) ||
        randomId("creem_ord", 8)
    );

    return {
      provider: "creem",
      rawEventName: eventName,
      eventType,
      eventId: String(raw.id || `creem_${fallbackHash.slice(0, 20)}`),
      providerOrderId,
      orderId: meta.order_id || obj.request_id || null,
      userId: meta.user_id || meta.referenceId || customerObj.external_id || null,
      plan: resolvedPlan,
      productType: String(meta.product_type || `popmac_${resolvedPlan}`),
      amountCents: Number(orderObj.amount ?? productObj.price ?? obj.amount ?? 1499),
      currency: String(orderObj.currency || productObj.currency || obj.currency || "USD").toUpperCase(),
      customerEmail: customerObj.email ? String(customerObj.email).trim().toLowerCase() : null,
    };
  }

  // 2. Lemon Squeezy Webhook
  const meta = raw.meta || {};
  const custom = meta.custom_data || {};
  const data = raw.data || {};
  const attrs = data.attributes || {};
  const eventName = String(meta.event_name || "");

  let eventType = "ignored";
  if (eventName === "order_created" || eventName === "subscription_payment_success") {
    eventType = "paid";
  } else if (eventName === "order_refunded") {
    eventType = "refunded";
  }

  const resolvedPlan = normalizePlanKey(custom.plan);
  return {
    provider: "lemonsqueezy",
    rawEventName: eventName,
    eventType,
    eventId: String(raw.event_id || `ls_${data.id || fallbackHash.slice(0, 20)}_${eventName}`),
    providerOrderId: String(data.id || randomId("ls_ord", 8)),
    orderId: custom.order_id || null,
    userId: custom.user_id || null,
    plan: resolvedPlan,
    productType: String(custom.product_type || `popmac_${resolvedPlan}`),
    amountCents: Number(attrs.total ?? 1499),
    currency: String(attrs.currency || "USD").toUpperCase(),
    customerEmail: attrs.user_email ? String(attrs.user_email).trim().toLowerCase() : null,
  };
}

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const settings = await getSettingsMap(env.DB);

    const rawBody = await request.text();
    const signature = (
      request.headers.get("creem-signature") ||
      request.headers.get("x-signature") ||
      ""
    ).trim();

    const secret = (settings.mor_webhook_secret || env.MOR_WEBHOOK_SECRET || "").trim();
    if (!secret) {
      return errorResponse("MOR Webhook Secret not configured in /admin or env", 500);
    }
    if (!signature) {
      return errorResponse("Missing webhook signature header", 401);
    }

    const expected = await hmacSha256Hex(secret, rawBody);
    if (!timingSafeEqual(signature.toLowerCase(), expected.toLowerCase())) {
      return errorResponse("Invalid HMAC-SHA256 webhook signature", 401);
    }

    const plansMap = buildPlansFromSettings(settings);
    const bodyHash = await sha256Hex(rawBody);
    const parsed = parseMorPayload(JSON.parse(rawBody), bodyHash, plansMap);

    const dup = await env.DB.prepare("SELECT event_id FROM webhook_events WHERE event_id = ? LIMIT 1")
      .bind(parsed.eventId)
      .first();
    if (dup) {
      return jsonResponse({ ok: true, deduplicated: true, eventId: parsed.eventId });
    }

    const now = Date.now();
    await env.DB.prepare("INSERT INTO webhook_events (event_id, source, processed_at) VALUES (?, ?, ?)")
      .bind(parsed.eventId, parsed.provider, now)
      .run();

    if (parsed.eventType === "ignored") {
      return jsonResponse({ ok: true, ignored: true, eventId: parsed.eventId });
    }

    if (parsed.eventType === "refunded") {
      const refundedOrder = parsed.orderId
        ? await env.DB.prepare("SELECT id, user_id, credits_granted FROM orders WHERE id = ? LIMIT 1")
            .bind(parsed.orderId)
            .first()
        : await env.DB.prepare("SELECT id, user_id, credits_granted FROM orders WHERE provider_order_id = ? LIMIT 1")
            .bind(parsed.providerOrderId)
            .first();

      if (refundedOrder) {
        await env.DB.prepare("UPDATE orders SET status = 'refunded' WHERE id = ?")
          .bind(refundedOrder.id)
          .run();
        const u = await env.DB.prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1")
          .bind(refundedOrder.user_id)
          .first();
        const revokeAmt = Math.min(Number(u?.credit_balance ?? 0), Number(refundedOrder.credits_granted ?? 0));
        if (revokeAmt > 0) {
          await deductCredits(env.DB, {
            userId: refundedOrder.user_id,
            amount: revokeAmt,
            kind: "refund_revoke",
            refId: refundedOrder.id,
            note: `Order refunded via ${parsed.provider}`,
          });
        }
      }
      return jsonResponse({ ok: true, status: "refunded", eventId: parsed.eventId });
    }

    // Paid event: resolve pending order or handle recurring renewal safely without double-crediting
    let matchedOrder = null;
    if (parsed.orderId) {
      matchedOrder = await env.DB.prepare(
        "SELECT id, user_id, plan, status, paid_at, credits_granted FROM orders WHERE id = ? LIMIT 1"
      )
        .bind(parsed.orderId)
        .first();
    }

    let finalOrderId = parsed.orderId;
    let creditedUserId = parsed.userId;
    let creditsToGrant = plansMap[parsed.plan]?.credits || plansMap.starter.credits;

    if (matchedOrder) {
      if (matchedOrder.status === "paid") {
        // Initial subscription checkout may fire both checkout.completed and subscription.paid within minutes
        const elapsedMs = now - Number(matchedOrder.paid_at || 0);
        if (parsed.rawEventName !== "subscription.paid" || elapsedMs < 15 * 60 * 1000) {
          return jsonResponse({
            ok: true,
            deduplicated: true,
            orderId: matchedOrder.id,
            eventId: parsed.eventId,
          });
        }
        // Subsequent recurring billing renewal: create a brand-new order row & grant renewal credits
        finalOrderId = randomId("ord");
        creditedUserId = matchedOrder.user_id;
        creditsToGrant = plansMap[normalizePlanKey(matchedOrder.plan)]?.credits || creditsToGrant;
        await env.DB.prepare(
          `INSERT OR IGNORE INTO orders
           (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, paid_at, created_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'paid', ?, ?, ?)`
        )
          .bind(
            finalOrderId,
            creditedUserId,
            parsed.provider,
            parsed.providerOrderId,
            matchedOrder.plan,
            parsed.productType,
            parsed.amountCents,
            parsed.currency,
            creditsToGrant,
            now,
            now
          )
          .run();
      } else {
        await env.DB.prepare(
          `UPDATE orders
           SET status = 'paid', provider = ?, provider_order_id = ?, amount_cents = ?, currency = ?, paid_at = ?
           WHERE id = ?`
        )
          .bind(parsed.provider, parsed.providerOrderId, parsed.amountCents, parsed.currency, now, matchedOrder.id)
          .run();
        finalOrderId = matchedOrder.id;
        creditedUserId = matchedOrder.user_id;
        if (Number(matchedOrder.credits_granted) > 0) {
          creditsToGrant = Number(matchedOrder.credits_granted);
        }
      }
    } else {
      if (!creditedUserId && parsed.customerEmail) {
        const byEmail = await env.DB.prepare("SELECT id FROM users WHERE email = ? LIMIT 1")
          .bind(parsed.customerEmail)
          .first();
        if (byEmail) creditedUserId = byEmail.id;
      }

      if (creditedUserId) {
        finalOrderId = randomId("ord");
        await env.DB.prepare(
          `INSERT OR IGNORE INTO orders
           (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, paid_at, created_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'paid', ?, ?, ?)`
        )
          .bind(
            finalOrderId,
            creditedUserId,
            parsed.provider,
            parsed.providerOrderId,
            parsed.plan,
            parsed.productType,
            parsed.amountCents,
            parsed.currency,
            creditsToGrant,
            now,
            now
          )
          .run();
      }
    }

    let grantRes = null;
    if (creditedUserId && finalOrderId && creditsToGrant > 0) {
      grantRes = await grantCredits(env.DB, {
        userId: creditedUserId,
        amount: creditsToGrant,
        kind: "purchase",
        refId: finalOrderId,
        note: `Purchased ${creditsToGrant} AI Credits via ${parsed.provider}`,
      });
    }

    return jsonResponse({
      ok: true,
      provider: parsed.provider,
      orderId: finalOrderId,
      eventId: parsed.eventId,
      status: "paid",
      creditsGranted: grantRes?.granted ? creditsToGrant : 0,
      balanceAfter: grantRes?.balanceAfter ?? null,
    });
  } catch (err) {
    console.error("MoR webhook error:", err);
    return errorResponse(err instanceof Error ? err.message : "Webhook failed", 500);
  }
}
