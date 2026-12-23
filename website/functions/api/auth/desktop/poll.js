import {
  errorResponse,
  getSettingsMap,
  isUserLifetimeMember,
  jsonResponse,
} from "../../../../lib/core.js";

export async function onRequestGet({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const url = new URL(request.url);
    const state = String(url.searchParams.get("state") || "").trim();
    if (!state) return errorResponse("Missing state parameter.", 400);

    const row = await env.DB.prepare(
      "SELECT state, status, user_id, email, session_token, expires_at FROM desktop_auth_sessions WHERE state = ? LIMIT 1"
    )
      .bind(state)
      .first();

    if (!row) {
      return jsonResponse({ status: "expired" }, 404);
    }

    const now = Date.now();
    if (now > Number(row.expires_at)) {
      return jsonResponse({ status: "expired" }, 410);
    }

    if (row.status === "pending") {
      return jsonResponse({ status: "pending" });
    }

    if (row.status === "consumed" || !row.session_token || !row.user_id) {
      return jsonResponse({ status: "consumed" });
    }

    // One-time atomic consume: clear stored token from D1 immediately upon delivery to desktop app
    const consume = await env.DB.prepare(
      `UPDATE desktop_auth_sessions
       SET status = 'consumed', session_token = NULL, consumed_at = ?
       WHERE state = ? AND status = 'approved'`
    )
      .bind(now, state)
      .run();

    if (!consume?.meta?.changes) {
      return jsonResponse({ status: "consumed" });
    }

    const [user, settings] = await Promise.all([
      env.DB.prepare("SELECT id, email, display_name, credit_balance FROM users WHERE id = ? LIMIT 1")
        .bind(row.user_id)
        .first(),
      getSettingsMap(env.DB),
    ]);

    const rawEmail = user?.email || row.email;
    const friendlyLabel = user?.display_name
      ? (String(rawEmail).endsWith("@wechat.popmac.local") ? `${user.display_name} (微信)` : rawEmail)
      : rawEmail;
    const isLifetimeMember = user ? await isUserLifetimeMember(env.DB, user) : false;
    const trialRemaining = isLifetimeMember ? 0 : Math.max(0, Number(user?.credit_balance ?? 0));

    return jsonResponse({
      status: "approved",
      token: row.session_token,
      user: {
        id: user?.id || row.user_id,
        email: friendlyLabel,
        displayName: user?.display_name || friendlyLabel,
        isLifetimeMember,
        trialRemaining,
        creditBalance: Number(user?.credit_balance ?? 0),
      },
      creditsPerChat: Number(settings.credits_per_chat || "1"),
      creditsPerBatch: Number(settings.credits_per_batch || "1"),
      aiModel: settings.ai_upstream_model || "deepseek-chat",
    });
  } catch (err) {
    console.error("desktop/poll error:", err);
    return errorResponse(err instanceof Error ? err.message : "Poll failed", 500);
  }
}
