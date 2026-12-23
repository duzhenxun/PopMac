import {
  errorResponse,
  getAuthenticatedUser,
  jsonResponse,
  signSessionToken,
} from "../../../../lib/core.js";

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse("请先在网页登录你的邮箱账号 / Please sign in first.", 401, {
        requiresAuth: true,
      });
    }

    const body = await request.json().catch(() => ({}));
    const state = String(body.state || "").trim();
    if (!state) return errorResponse("Missing authorization state.", 400);

    const row = await env.DB.prepare(
      "SELECT state, status, expires_at FROM desktop_auth_sessions WHERE state = ? LIMIT 1"
    )
      .bind(state)
      .first();

    if (!row) {
      return errorResponse("授权会话不存在或已过期，请在 PopMac 客户端重新点击登录。", 404);
    }

    const now = Date.now();
    if (now > Number(row.expires_at)) {
      return errorResponse("授权会话已过期，请在 PopMac 客户端重新点击登录。", 410);
    }
    if (row.status === "consumed") {
      return jsonResponse({
        ok: true,
        alreadyConsumed: true,
        deepLink: `popmac://auth/callback?state=${encodeURIComponent(state)}`,
      });
    }

    const token = await signSessionToken(env.DB, env, user);

    await env.DB.prepare(
      `UPDATE desktop_auth_sessions
       SET status = 'approved', user_id = ?, email = ?, session_token = ?, approved_at = ?
       WHERE state = ? AND status IN ('pending', 'approved')`
    )
      .bind(user.id, user.email, token, now, state)
      .run();

    return jsonResponse({
      ok: true,
      email: user.email,
      creditBalance: Number(user.credit_balance ?? 0),
      deepLink: `popmac://auth/callback?state=${encodeURIComponent(state)}`,
    });
  } catch (err) {
    console.error("desktop/approve error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to approve desktop login", 500);
  }
}
