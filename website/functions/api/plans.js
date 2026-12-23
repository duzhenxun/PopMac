import {
  buildPlansFromSettings,
  errorResponse,
  getSettingsMap,
  jsonResponse,
} from "../../lib/core.js";

export async function onRequestGet({ env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const settings = await getSettingsMap(env.DB);
    const plansMap = buildPlansFromSettings(settings);
    const paymentMode = settings.payment_mode || "mock";

    return jsonResponse(
      {
        paymentMode,
        freeSignupCredits: Math.max(0, Math.floor(Number(settings.free_signup_credits || "15") || 0)),
        creditsPerChat: Math.max(1, Math.floor(Number(settings.credits_per_chat || "1") || 1)),
        creditsPerBatch: Math.max(1, Math.floor(Number(settings.credits_per_batch || "2") || 2)),
        aiConfigured: Boolean((settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim()),
        plans: [
          {
            id: plansMap.lite.id,
            name: plansMap.lite.name,
            priceUsd: plansMap.lite.priceUsd,
            credits: plansMap.lite.credits,
            ready: paymentMode === "mock" || Boolean(plansMap.lite.checkoutTarget),
          },
          {
            id: plansMap.starter.id,
            name: plansMap.starter.name,
            priceUsd: plansMap.starter.priceUsd,
            credits: plansMap.starter.credits,
            popular: true,
            ready: paymentMode === "mock" || Boolean(plansMap.starter.checkoutTarget),
          },
          {
            id: plansMap.pro.id,
            name: plansMap.pro.name,
            priceUsd: plansMap.pro.priceUsd,
            credits: plansMap.pro.credits,
            ready: paymentMode === "mock" || Boolean(plansMap.pro.checkoutTarget),
          },
        ],
      },
      200,
      { "Cache-Control": "public, max-age=60" }
    );
  } catch (err) {
    return errorResponse(err instanceof Error ? err.message : "Failed to load plans", 500);
  }
}
