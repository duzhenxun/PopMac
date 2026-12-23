import {
  consumeRateLimit,
  errorResponse,
  getAuthenticatedUser,
  getSettingsMap,
  randomId,
} from "../../../../lib/core.js";

export async function onRequestPost({ request, env }) {
  const startedAt = Date.now();
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse(
        "请先登录 PopMac 云端账号后再使用官方托管 AI / Please sign in to PopMac Cloud AI.",
        401,
        { code: "auth_required" }
      );
    }

    const settings = await getSettingsMap(env.DB);
    const upstreamKey = (settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim();
    if (!upstreamKey) {
      return errorResponse(
        "官方 AI 引擎尚未在 /admin 配置上游 API Key，请管理员稍后启用。",
        503,
        { code: "ai_not_configured" }
      );
    }

    const body = await request.json().catch(() => null);
    if (!body || !Array.isArray(body.messages) || body.messages.length === 0) {
      return errorResponse("Invalid OpenAI chat completions payload (messages required).", 400);
    }

    // Determine action type & verify Lifetime Membership
    const rawAction = (request.headers.get("x-popmac-action") || "chat").toLowerCase();
    const isBatch = rawAction.includes("batch") || Number(body.max_tokens || 0) >= 3000;
    const action = isBatch ? "batch" : rawAction === "quick_ask" ? "quick_ask" : "chat";

    const paidOrder = await env.DB.prepare(
      "SELECT id FROM orders WHERE user_id = ? AND status = 'paid' LIMIT 1"
    )
      .bind(user.id)
      .first();
    const isLifetimeMember = Boolean(paidOrder) || Number(user.credit_balance ?? 0) > 0;
    const origin = (settings.app_public_url || env.APP_URL || "https://popmac.app").replace(/\/+$/, "");

    if (!isLifetimeMember) {
      return errorResponse(
        `AI 智能功能仅限 PopMac 终身会员使用（$${settings.pro_price_usd || "1.99"} 一次性买断永久解锁），请前往官网开通或使用兑换码激活。`,
        402,
        {
          code: "membership_required",
          isLifetimeMember: false,
          creditBalance: 0,
          pricingUrl: `${origin}/#pricing`,
        }
      );
    }

    // Fair-use anti-abuse rate limit for Lifetime Members (200 calls / 24h)
    const rl = await consumeRateLimit(env.DB, `ai_daily:${user.id}`, 200, 24 * 60 * 60 * 1000);
    if (!rl.allowed) {
      return errorResponse("今日 AI 调用次数已达公平使用上限，请稍后再试。", 429, {
        code: "rate_limited",
      });
    }

    const reqId = randomId("ai");
    const cost = 0;

    const upstreamBase = (settings.ai_upstream_base_url || "https://api.deepseek.com/v1")
      .trim()
      .replace(/\/+$/, "");
    const upstreamEndpoint = upstreamBase.endsWith("/chat/completions")
      ? upstreamBase
      : `${upstreamBase}/chat/completions`;
    const upstreamModel = (settings.ai_upstream_model || "deepseek-chat").trim();

    const forwardPayload = {
      model: upstreamModel,
      messages: body.messages,
      temperature: typeof body.temperature === "number" ? body.temperature : 0.3,
      max_tokens: Math.min(4096, Math.max(64, Number(body.max_tokens || 1800))),
      stream: false,
    };

    try {
      const upRes = await fetch(upstreamEndpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${upstreamKey}`,
        },
        body: JSON.stringify(forwardPayload),
      });

      const rawText = await upRes.text();
      const latencyMs = Date.now() - startedAt;

      if (!upRes.ok) {
        await env.DB.prepare(
          `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, error_message, latency_ms, created_at)
           VALUES (?, ?, ?, ?, 0, 0, 0, 'error', ?, ?, ?)`
        )
          .bind(reqId, user.id, action, upstreamModel, `HTTP ${upRes.status}: ${rawText.slice(0, 200)}`, latencyMs, Date.now())
          .run();

        return errorResponse(
          `上游 AI 服务暂时不可用: HTTP ${upRes.status}`,
          502
        );
      }

      let parsed = {};
      try {
        parsed = JSON.parse(rawText);
      } catch {
        parsed = {};
      }
      const usage = parsed.usage || {};
      const promptTokens = Number(usage.prompt_tokens || 0);
      const completionTokens = Number(usage.completion_tokens || 0);

      await env.DB.prepare(
        `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, latency_ms, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, 'ok', ?, ?)`
      )
        .bind(reqId, user.id, action, upstreamModel, promptTokens, completionTokens, cost, latencyMs, Date.now())
        .run();

      return new Response(rawText, {
        status: 200,
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Cache-Control": "no-store, private",
          "X-PopMac-Credits-Remaining": String(Math.max(1, Number(user.credit_balance ?? 999999))),
          "X-PopMac-Credits-Charged": "0",
          "X-PopMac-Lifetime-Member": "1",
          "X-PopMac-Model": upstreamModel,
        },
      });
    } catch (upErr) {
      const latencyMs = Date.now() - startedAt;
      await env.DB.prepare(
        `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, error_message, latency_ms, created_at)
         VALUES (?, ?, ?, ?, 0, 0, 0, 'error', ?, ?, ?)`
      )
        .bind(reqId, user.id, action, upstreamModel, String(upErr).slice(0, 200), latencyMs, Date.now())
        .run();

      return errorResponse(
        `上游 AI 网络超时，请稍后重试`,
        504
      );
    }
  } catch (err) {
    console.error("chat/completions proxy error:", err);
    return errorResponse(err instanceof Error ? err.message : "AI gateway error", 500);
  }
}
