import {
  consumeRateLimit,
  errorResponse,
  getClientIp,
  getSettingsMap,
  jsonResponse,
  randomId,
} from "../../../../lib/core.js";

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const ip = getClientIp(request);
    const rate = await consumeRateLimit(env.DB, `desktop_auth:ip:${ip}`, 30, 15 * 60 * 1000);
    if (!rate.allowed) {
      return errorResponse("登录请求过于频繁，请稍后再试 / Too many login attempts.", 429);
    }

    const now = Date.now();
    const state = randomId("pm_auth", 28);
    const expiresAt = now + 10 * 60 * 1000; // 10 min TTL

    await env.DB.prepare(
      `INSERT INTO desktop_auth_sessions (state, status, expires_at, created_at)
       VALUES (?, 'pending', ?, ?)`
    )
      .bind(state, expiresAt, now)
      .run();

    // Opportunistic cleanup of expired sessions
    await env.DB.prepare("DELETE FROM desktop_auth_sessions WHERE expires_at < ?")
      .bind(now - 60 * 60 * 1000)
      .run()
      .catch(() => {});

    const settings = await getSettingsMap(env.DB);
    const origin = (settings.app_public_url || env.APP_URL || new URL(request.url).origin)
      .trim()
      .replace(/\/+$/, "");

    return jsonResponse({
      ok: true,
      state,
      expiresAt,
      authUrl: `${origin}/auth/desktop?state=${encodeURIComponent(state)}`,
    });
  } catch (err) {
    console.error("desktop/start error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to start desktop login", 500);
  }
}
