import {
  errorResponse,
  getAuthenticatedUser,
  getSettingsMap,
  isUserLifetimeMember,
  jsonResponse,
} from "../../../lib/core.js";

export async function onRequestGet({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const user = await getAuthenticatedUser(request, env.DB, env);
    const settings = await getSettingsMap(env.DB);

    if (!user) {
      return jsonResponse({
        authenticated: false,
        user: null,
        creditsPerChat: Number(settings.credits_per_chat || "1"),
        creditsPerBatch: Number(settings.credits_per_batch || "2"),
      });
    }

    const [ordersRes, ledgerRes] = await Promise.all([
      env.DB.prepare(
        `SELECT id, provider, plan, amount_cents, currency, status, credits_granted, paid_at, created_at
         FROM orders WHERE user_id = ? ORDER BY created_at DESC LIMIT 10`
      )
        .bind(user.id)
        .all(),
      env.DB.prepare(
        `SELECT id, delta, balance_after, kind, note, created_at
         FROM credit_ledger WHERE user_id = ? ORDER BY created_at DESC LIMIT 15`
      )
        .bind(user.id)
        .all(),
    ]);

    const displayLabel = user.display_name || (String(user.email || "").endsWith("@wechat.popmac.local") ? "微信用户" : user.email);
    const isLifetimeMember = await isUserLifetimeMember(env.DB, user);
    const trialRemaining = isLifetimeMember ? 0 : Math.max(0, Number(user.credit_balance ?? 0));

    return jsonResponse({
      authenticated: true,
      user: {
        id: user.id,
        email: user.email,
        displayName: displayLabel,
        avatarUrl: user.avatar_url || null,
        hasGoogle: Boolean(user.google_sub),
        hasWeChat: Boolean(user.wechat_openid),
        isLifetimeMember,
        trialRemaining,
        creditBalance: Number(user.credit_balance ?? 0),
        createdAt: Number(user.created_at),
      },
      creditsPerChat: Number(settings.credits_per_chat || "1"),
      creditsPerBatch: Number(settings.credits_per_batch || "2"),
      aiModel: settings.ai_upstream_model || "deepseek-chat",
      recentOrders: ordersRes.results || [],
      recentLedger: ledgerRes.results || [],
    });
  } catch (err) {
    console.error("auth/me error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to load account", 500);
  }
}
