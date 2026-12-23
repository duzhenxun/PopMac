import {
  deductCredits,
  errorResponse,
  getAuthenticatedUser,
  getSettingsMap,
  grantCredits,
  jsonResponse,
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

    // Determine action cost (batch analysis = credits_per_batch, chat/quick_ask = credits_per_chat)
    const rawAction = (request.headers.get("x-popmac-action") || "chat").toLowerCase();
    const isBatch = rawAction.includes("batch") || Number(body.max_tokens || 0) >= 3000;
    const action = isBatch ? "batch" : rawAction === "quick_ask" ? "quick_ask" : "chat";
    const cost = Math.max(
      1,
      Math.floor(Number(isBatch ? settings.credits_per_batch || "2" : settings.credits_per_chat || "1") || 1)
    );

    const reqId = randomId("ai");
    const deduction = await deductCredits(env.DB, {
      userId: user.id,
      amount: cost,
      kind: "ai_deduct",
      refId: reqId,
      note: `PopMac Cloud AI (${action})`,
    });

    if (!deduction.ok) {
      const origin = (settings.app_public_url || env.APP_URL || "https://popmac.xs25.cn").replace(/\/+$/, "");
      return errorResponse(
        `AI Credits 余额不足（当前剩余 ${deduction.balanceAfter}，本次需要 ${cost}）。请前往官网充值。`,
        402,
        {
          code: "insufficient_credits",
          creditBalance: deduction.balanceAfter,
          requiredCredits: cost,
          pricingUrl: `${origin}/#pricing`,
        }
      );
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
        // Automatic refund on upstream error
        await grantCredits(env.DB, {
          userId: user.id,
          amount: cost,
          kind: "ai_refund",
          refId: reqId,
          note: `Auto-refund: upstream HTTP ${upRes.status}`,
        });
        await env.DB.prepare(
          `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, error_message, latency_ms, created_at)
           VALUES (?, ?, ?, ?, 0, 0, 0, 'error', ?, ?, ?)`
        )
          .bind(reqId, user.id, action, upstreamModel, `HTTP ${upRes.status}: ${rawText.slice(0, 200)}`, latencyMs, Date.now())
          .run();

        return errorResponse(
          `上游 AI 服务暂时不可用（已自动退还 ${cost} Credits）: HTTP ${upRes.status}`,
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
          "X-PopMac-Credits-Remaining": String(deduction.balanceAfter),
          "X-PopMac-Credits-Charged": String(cost),
          "X-PopMac-Model": upstreamModel,
        },
      });
    } catch (upErr) {
      const latencyMs = Date.now() - startedAt;
      await grantCredits(env.DB, {
        userId: user.id,
        amount: cost,
        kind: "ai_refund",
        refId: reqId,
        note: `Auto-refund: upstream network error`,
      });
      await env.DB.prepare(
        `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, error_message, latency_ms, created_at)
         VALUES (?, ?, ?, ?, 0, 0, 0, 'error', ?, ?, ?)`
      )
        .bind(reqId, user.id, action, upstreamModel, String(upErr).slice(0, 200), latencyMs, Date.now())
        .run();

      return errorResponse(
        `上游 AI 网络超时（已自动退还 ${cost} Credits）`,
        504
      );
    }
  } catch (err) {
    console.error("chat/completions proxy error:", err);
    return errorResponse(err instanceof Error ? err.message : "AI gateway error", 500);
  }
}
