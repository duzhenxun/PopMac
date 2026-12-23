import {
  deductCredits,
  errorResponse,
  getSettingsMap,
  grantCredits,
  hmacSha256Hex,
  jsonResponse,
  maskSecret,
  randomId,
  setSetting,
  timingSafeEqual,
} from "../../../lib/core.js";

function checkAdmin(request, env) {
  const expected = String(env.ADMIN_PASSCODE || "admin123").trim();
  const provided = String(request.headers.get("x-admin-passcode") || "").trim();
  return timingSafeEqual(provided, expected);
}

export async function onRequestGet({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    if (!checkAdmin(request, env)) {
      return errorResponse("管理口令错误 / Unauthorized admin passcode", 401);
    }

    const [
      statsRow,
      usersRes,
      ordersRes,
      ledgerRes,
      aiLogsRes,
      redeemCodesRes,
      settings,
    ] = await Promise.all([
      env.DB.prepare(
        `SELECT
           (SELECT COUNT(*) FROM users) AS total_users,
           (SELECT COALESCE(SUM(credit_balance), 0) FROM users) AS total_credits_held,
           (SELECT COUNT(*) FROM orders WHERE status = 'paid') AS paid_orders_count,
           (SELECT COALESCE(SUM(amount_cents), 0) FROM orders WHERE status = 'paid') AS total_revenue_cents,
           (SELECT COUNT(*) FROM ai_usage_logs WHERE status = 'ok') AS ai_ok_calls,
           (SELECT COALESCE(SUM(prompt_tokens + completion_tokens), 0) FROM ai_usage_logs WHERE status = 'ok') AS total_tokens,
           (SELECT COUNT(*) FROM redeem_codes) AS total_codes,
           (SELECT COALESCE(SUM(used_count), 0) FROM redeem_codes) AS redeemed_codes`
      ).first(),
      env.DB.prepare(
        `SELECT
           u.id, u.email, u.display_name, u.google_sub, u.wechat_openid, u.credit_balance, u.free_credits_granted, u.created_at, u.last_login_at,
           (SELECT COUNT(*) FROM orders o WHERE o.user_id = u.id AND o.status = 'paid') AS paid_orders_count,
           (SELECT COALESCE(SUM(o.amount_cents), 0) FROM orders o WHERE o.user_id = u.id AND o.status = 'paid') AS total_spent_cents,
           (SELECT COUNT(*) FROM ai_usage_logs a WHERE a.user_id = u.id AND a.status = 'ok') AS ai_calls_count
         FROM users u
         ORDER BY u.last_login_at DESC
         LIMIT 200`
      ).all(),
      env.DB.prepare(
        `SELECT o.*, u.email AS user_email
         FROM orders o
         LEFT JOIN users u ON u.id = o.user_id
         ORDER BY o.created_at DESC
         LIMIT 50`
      ).all(),
      env.DB.prepare(
        `SELECT l.*, u.email AS user_email
         FROM credit_ledger l
         LEFT JOIN users u ON u.id = l.user_id
         ORDER BY l.created_at DESC
         LIMIT 50`
      ).all(),
      env.DB.prepare(
        `SELECT a.*, u.email AS user_email
         FROM ai_usage_logs a
         LEFT JOIN users u ON u.id = a.user_id
         ORDER BY a.created_at DESC
         LIMIT 50`
      ).all(),
      env.DB.prepare(
        `SELECT r.*,
           (SELECT u.email FROM code_redemptions cr JOIN users u ON u.id = cr.user_id WHERE cr.code = r.code ORDER BY cr.redeemed_at DESC LIMIT 1) AS last_redeemed_by
         FROM redeem_codes r
         ORDER BY r.created_at DESC
         LIMIT 100`
      ).all(),
      getSettingsMap(env.DB),
    ]);

    return jsonResponse({
      stats: {
        totalUsers: Number(statsRow?.total_users || 0),
        totalCreditsHeld: Number(statsRow?.total_credits_held || 0),
        paidOrdersCount: Number(statsRow?.paid_orders_count || 0),
        totalRevenueCents: Number(statsRow?.total_revenue_cents || 0),
        aiOkCalls: Number(statsRow?.ai_ok_calls || 0),
        totalTokens: Number(statsRow?.total_tokens || 0),
        totalCodes: Number(statsRow?.total_codes || 0),
        redeemedCodes: Number(statsRow?.redeemed_codes || 0),
      },
      registeredUsers: usersRes.results || [],
      orders: ordersRes.results || [],
      ledger: ledgerRes.results || [],
      aiLogs: aiLogsRes.results || [],
      redeemCodes: redeemCodesRes.results || [],
      settings: {
        ...settings,
        ai_upstream_api_key: maskSecret(settings.ai_upstream_api_key),
        resend_api_key: maskSecret(settings.resend_api_key),
        google_client_id: settings.google_client_id || env.GOOGLE_CLIENT_ID || "",
        google_client_secret: maskSecret(settings.google_client_secret),
        wechat_app_id: settings.wechat_app_id || env.WECHAT_APP_ID || "",
        wechat_app_secret: maskSecret(settings.wechat_app_secret),
        mor_api_key: maskSecret(settings.mor_api_key),
        mor_webhook_secret: maskSecret(settings.mor_webhook_secret),
        ai_key_configured: Boolean((settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim()),
        resend_configured: Boolean((settings.resend_api_key || env.RESEND_API_KEY || "").trim()),
        google_oauth_configured: Boolean(
          (settings.google_client_id || env.GOOGLE_CLIENT_ID || "").trim() &&
          (settings.google_client_secret || env.GOOGLE_CLIENT_SECRET || "").trim()
        ),
        wechat_oauth_configured: Boolean(
          (settings.wechat_app_id || env.WECHAT_APP_ID || "").trim() &&
          (settings.wechat_app_secret || env.WECHAT_APP_SECRET || "").trim()
        ),
        mor_webhook_configured: Boolean((settings.mor_webhook_secret || env.MOR_WEBHOOK_SECRET || "").trim()),
        using_default_passcode: !env.ADMIN_PASSCODE,
      },
    });
  } catch (err) {
    console.error("admin overview GET error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to load admin overview", 500);
  }
}

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    if (!checkAdmin(request, env)) {
      return errorResponse("管理口令错误 / Unauthorized admin passcode", 401);
    }

    const body = await request.json().catch(() => ({}));
    const action = String(body.action || "");
    const p = body.payload || {};

    if (action === "update_settings") {
      const allowedKeys = [
        "app_public_url",
        "free_signup_credits",
        "member_daily_ai_limit",
        "credits_per_chat",
        "credits_per_batch",
        "lite_price_usd",
        "lite_credits",
        "starter_price_usd",
        "starter_credits",
        "pro_price_usd",
        "pro_credits",
        "payment_mode",
        "mor_test_mode",
        "allow_public_mock_checkout",
        "mor_api_key",
        "mor_webhook_secret",
        "mor_checkout_url_lite",
        "mor_checkout_url_starter",
        "mor_checkout_url_pro",
        "resend_api_key",
        "resend_from_email",
        "google_client_id",
        "google_client_secret",
        "wechat_app_id",
        "wechat_app_secret",
        "ai_upstream_base_url",
        "ai_upstream_api_key",
        "ai_upstream_model",
      ];

      for (const key of allowedKeys) {
        if (key in p && p[key] !== undefined) {
          const val = String(p[key]).trim();
          if (val.includes("••••••")) continue;
          await setSetting(env.DB, key, val);
        }
      }
      return jsonResponse({ ok: true });
    }

    if (action === "adjust_user_credits") {
      const userId = String(p.userId || "").trim();
      const delta = Math.trunc(Number(p.delta || 0));
      const noteRaw = String(p.note || "").trim().slice(0, 160);

      if (!userId) return errorResponse("Missing userId", 400);
      if (!Number.isFinite(delta) || delta === 0 || Math.abs(delta) > 100000) {
        return errorResponse("积分变动值必须为非零整数（上限 100,000）", 400);
      }

      const target = await env.DB.prepare("SELECT id, email, credit_balance FROM users WHERE id = ? LIMIT 1")
        .bind(userId)
        .first();
      if (!target) return errorResponse("User not found", 404);

      const refId = randomId("adm", 10);
      const note = noteRaw || (delta > 0 ? `Admin grant (+${delta})` : `Admin deduct (${delta})`);

      if (delta > 0) {
        const res = await grantCredits(env.DB, {
          userId,
          amount: delta,
          kind: "admin_grant",
          refId,
          note,
        });
        return jsonResponse({ ok: true, email: target.email, delta, balanceAfter: res.balanceAfter });
      } else {
        const res = await deductCredits(env.DB, {
          userId,
          amount: Math.abs(delta),
          kind: "admin_deduct",
          refId,
          note,
        });
        if (!res.ok) {
          return errorResponse(`用户余额不足（当前 ${res.balanceAfter}），无法扣除 ${Math.abs(delta)}`, 400);
        }
        return jsonResponse({ ok: true, email: target.email, delta, balanceAfter: res.balanceAfter });
      }
    }

    if (action === "test_ai_upstream") {
      const settings = await getSettingsMap(env.DB);
      const apiKey = (settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim();
      if (!apiKey) {
        return errorResponse("请先在「AI 模型配置」填入上游 API Key 并保存", 400);
      }
      const base = (settings.ai_upstream_base_url || "https://api.deepseek.com/v1").trim().replace(/\/+$/, "");
      const endpoint = base.endsWith("/chat/completions") ? base : `${base}/chat/completions`;
      const model = (settings.ai_upstream_model || "deepseek-chat").trim();
      const t0 = Date.now();

      const res = await fetch(endpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${apiKey}`,
        },
        body: JSON.stringify({
          model,
          messages: [{ role: "user", content: "Reply with: OK" }],
          temperature: 0,
          max_tokens: 16,
        }),
      });
      const text = await res.text();
      const ms = Date.now() - t0;
      if (!res.ok) {
        return errorResponse(`上游测试失败 (HTTP ${res.status}): ${text.slice(0, 220)}`, 502);
      }
      let reply = "";
      try {
        const j = JSON.parse(text);
        reply = j.choices?.[0]?.message?.content || "OK";
      } catch {
        reply = "OK";
      }
      return jsonResponse({ ok: true, model, latencyMs: ms, reply: String(reply).trim().slice(0, 60) });
    }

    if (action === "simulate_mor_webhook") {
      const settings = await getSettingsMap(env.DB);
      const secret = (settings.mor_webhook_secret || env.MOR_WEBHOOK_SECRET || "").trim();
      if (!secret) {
        return errorResponse("请先配置 Webhook Secret 并保存再测试", 400);
      }
      const targetOrderId = String(p.orderId || "").trim();
      const provider = p.provider === "lemonsqueezy" ? "lemonsqueezy" : "creem";

      const samplePayload =
        provider === "creem"
          ? {
              id: randomId("evt_creem", 8),
              eventType: "checkout.completed",
              object: {
                id: randomId("ch", 8),
                request_id: targetOrderId || undefined,
                order: { id: randomId("creem_ord", 8), amount: 999, currency: "USD" },
                customer: { email: String(p.email || "buyer@example.com") },
                metadata: { order_id: targetOrderId || undefined, plan: "starter" },
              },
            }
          : {
              event_id: randomId("evt_ls", 8),
              meta: {
                event_name: "order_created",
                custom_data: { order_id: targetOrderId || undefined, plan: "starter" },
              },
              data: {
                id: randomId("ls_ord", 8),
                attributes: { total: 999, currency: "USD", user_email: String(p.email || "buyer@example.com") },
              },
            };

      const raw = JSON.stringify(samplePayload);
      const sig = await hmacSha256Hex(secret, raw);
      const origin = new URL(request.url).origin;
      const headerName = provider === "creem" ? "creem-signature" : "x-signature";

      const res = await fetch(`${origin}/api/webhooks/mor`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          [headerName]: sig,
        },
        body: raw,
      });
      const data = await res.json().catch(() => ({}));
      if (!res.ok) {
        return errorResponse(`Webhook 验签失败 (${res.status}): ${JSON.stringify(data)}`, 400);
      }
      return jsonResponse({ ok: true, webhookResult: data, signaturePreview: sig.slice(0, 16) });
    }

    if (action === "generate_redeem_codes") {
      const count = Math.min(50, Math.max(1, Math.floor(Number(p.count || 1))));
      const credits = Math.min(100000, Math.max(1, Math.floor(Number(p.credits || 300))));
      const maxUses = Math.min(10000, Math.max(1, Math.floor(Number(p.maxUses || 1))));
      const planLabel = String(p.planLabel || "starter").trim().slice(0, 32) || "starter";
      const prefix = String(p.prefix || "POPMAC")
        .trim()
        .toUpperCase()
        .replace(/[^A-Z0-9]/g, "")
        .slice(0, 10) || "POPMAC";
      const note = String(p.note || "").trim().slice(0, 120);
      const expireDays = Math.floor(Number(p.expireDays || 0));
      const now = Date.now();
      const expiresAt = expireDays > 0 ? now + expireDays * 86400 * 1000 : null;

      const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // Exclude ambiguous 0/O/1/I
      const genSeg = (len = 4) => {
        const b = new Uint8Array(len);
        crypto.getRandomValues(b);
        return Array.from(b, (v) => chars[v % chars.length]).join("");
      };

      const createdCodes = [];
      for (let i = 0; i < count; i++) {
        const code = `${prefix}-${genSeg(4)}-${genSeg(4)}-${genSeg(4)}`;
        await env.DB.prepare(
          `INSERT INTO redeem_codes (code, credits, plan_label, max_uses, used_count, note, expires_at, disabled, created_at)
           VALUES (?, ?, ?, ?, 0, ?, ?, 0, ?)`
        )
          .bind(code, credits, planLabel, maxUses, note, expiresAt, now)
          .run();
        createdCodes.push(code);
      }

      return jsonResponse({ ok: true, count: createdCodes.length, credits, codes: createdCodes });
    }

    if (action === "toggle_redeem_code") {
      const code = String(p.code || "").trim().toUpperCase();
      const disabled = p.disabled ? 1 : 0;
      if (!code) return errorResponse("Missing code", 400);
      await env.DB.prepare("UPDATE redeem_codes SET disabled = ? WHERE code = ?")
        .bind(disabled, code)
        .run();
      return jsonResponse({ ok: true, code, disabled });
    }

    return errorResponse("Unknown admin action", 400);
  } catch (err) {
    console.error("admin overview POST error:", err);
    return errorResponse(err instanceof Error ? err.message : "Admin action failed", 500);
  }
}
