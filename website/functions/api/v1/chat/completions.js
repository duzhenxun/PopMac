import {
  consumeRateLimit,
  deductCredits,
  errorResponse,
  getAuthenticatedUser,
  getSettingsMap,
  grantCredits,
  isUserLifetimeMember,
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

    // Determine action type & check Lifetime Membership vs 2-time Free Trial
    const rawAction = (request.headers.get("x-popmac-action") || "chat").toLowerCase();
    const isBatch = rawAction.includes("batch") || Number(body.max_tokens || 0) >= 3000;
    const action = isBatch ? "batch" : rawAction === "quick_ask" ? "quick_ask" : "chat";

    const isLifetimeMember = await isUserLifetimeMember(env.DB, user);
    const origin = (settings.app_public_url || env.APP_URL || "https://popmac.app").replace(/\/+$/, "");
    const reqId = randomId("ai");
    let trialBalanceAfter = Number(user.credit_balance ?? 0);
    let cost = 0;

    if (isLifetimeMember) {
      // Lifetime member daily cap configurable in /admin (default 100/day, hidden in App UI)
      const dailyLimit = Math.max(1, Math.floor(Number(settings.member_daily_ai_limit || "100") || 100));
      const dayKey = new Date(Date.now() + 8 * 3600 * 1000).toISOString().slice(0, 10);
      const rl = await consumeRateLimit(env.DB, `ai_day:${user.id}:${dayKey}`, dailyLimit, 26 * 60 * 60 * 1000);
      if (!rl.allowed) {
        return errorResponse("今日 AI 使用已达公平使用上限，请明天再试。", 429, {
          code: "rate_limited",
        });
      }
    } else {
      // Free registered user: consume 1 free trial per AI call (default 2 trials total)
      cost = 1;
      const deduction = await deductCredits(env.DB, {
        userId: user.id,
        amount: 1,
        kind: "ai_trial",
        refId: reqId,
        note: `PopMac AI 免费试用 (${action})`,
      });
      trialBalanceAfter = deduction.balanceAfter;

      if (!deduction.ok) {
        return errorResponse(
          `免费 AI 试用次数已用完，请升级 PopMac 终身会员（$${settings.pro_price_usd || "1.99"} 一次性买断）解锁全部 AI 功能。`,
          402,
          {
            code: "membership_required",
            isLifetimeMember: false,
            trialRemaining: 0,
            creditBalance: 0,
            pricingUrl: `${origin}/#pricing`,
          }
        );
      }
    }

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
        if (!isLifetimeMember && cost > 0) {
          await grantCredits(env.DB, {
            userId: user.id,
            amount: cost,
            kind: "ai_refund",
            refId: reqId,
            note: `Auto-refund trial: upstream HTTP ${upRes.status}`,
          });
        }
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

      const respHeaders = {
        "Content-Type": "application/json; charset=utf-8",
        "Cache-Control": "no-store, private",
        "X-PopMac-Lifetime-Member": isLifetimeMember ? "1" : "0",
        "X-PopMac-Model": upstreamModel,
      };
      if (!isLifetimeMember) {
        respHeaders["X-PopMac-Credits-Remaining"] = String(trialBalanceAfter);
        respHeaders["X-PopMac-Credits-Charged"] = String(cost);
      }

      return new Response(rawText, {
        status: 200,
        headers: respHeaders,
      });
    } catch (upErr) {
      const latencyMs = Date.now() - startedAt;
      if (!isLifetimeMember && cost > 0) {
        await grantCredits(env.DB, {
          userId: user.id,
          amount: cost,
          kind: "ai_refund",
          refId: reqId,
          note: "Auto-refund trial: upstream network error",
        });
      }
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
