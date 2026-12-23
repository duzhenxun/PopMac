import {
  consumeRateLimit,
  errorResponse,
  getClientIp,
  getSettingsMap,
  grantCredits,
  isDisposableEmail,
  isUserLifetimeMember,
  jsonResponse,
  makeSessionCookie,
  randomId,
  signSessionToken,
} from "../../../../lib/core.js";
import { getGoogleConfig } from "../../../../lib/oauth.js";

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const settings = await getSettingsMap(env.DB);
    const google = getGoogleConfig(settings, env);
    if (!google.configured) {
      return errorResponse("Google OAuth is not configured.", 503);
    }

    const body = await request.json().catch(() => ({}));
    const credential = String(body.credential || "").trim();
    const desktopState = String(body.desktopState || "").trim();
    if (!credential) {
      return errorResponse("Missing Google ID token credential.", 400);
    }

    const verifyRes = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(credential)}`
    );
    if (!verifyRes.ok) {
      return errorResponse("Invalid or expired Google credential.", 401);
    }
    const info = await verifyRes.json();

    if (String(info.aud || "") !== google.clientId) {
      return errorResponse("Google credential audience mismatch.", 401);
    }
    const iss = String(info.iss || "");
    if (iss !== "https://accounts.google.com" && iss !== "accounts.google.com") {
      return errorResponse("Invalid Google credential issuer.", 401);
    }
    if (Number(info.exp || 0) * 1000 <= Date.now()) {
      return errorResponse("Google credential expired.", 401);
    }

    const email = String(info.email || "").trim().toLowerCase();
    const emailVerified = info.email_verified === true || info.email_verified === "true";
    const googleSub = String(info.sub || "").trim();
    if (!googleSub || !email || !emailVerified) {
      return errorResponse("Google account email is not verified.", 400);
    }
    if (isDisposableEmail(email)) {
      return errorResponse("Disposable email addresses are not allowed.", 400);
    }

    const displayName = typeof info.name === "string" ? info.name.trim().slice(0, 120) : null;
    const avatarUrl =
      typeof info.picture === "string" && info.picture.startsWith("https://")
        ? info.picture.slice(0, 512)
        : null;

    const db = env.DB;
    const now = Date.now();
    let user = await db.prepare("SELECT * FROM users WHERE google_sub = ? LIMIT 1").bind(googleSub).first();
    if (!user) {
      user = await db.prepare("SELECT * FROM users WHERE email = ? LIMIT 1").bind(email).first();
    }

    let isNewUser = false;
    let bonusGranted = 0;

    if (!user) {
      isNewUser = true;
      const defaultBonus = Math.max(0, Math.floor(Number(settings.free_signup_credits ?? "2") || 0));
      const ip = getClientIp(request);
      const ipQuota = await consumeRateLimit(db, `signup_bonus:ip:${ip}`, 1, 24 * 60 * 60 * 1000);
      bonusGranted = ipQuota.allowed ? defaultBonus : 0;

      const userId = randomId("usr");
      await db
        .prepare(
          `INSERT INTO users
           (id, email, credit_balance, free_credits_granted, google_sub, display_name, avatar_url, created_at, updated_at, last_login_at)
           VALUES (?, ?, 0, ?, ?, ?, ?, ?, ?, ?)`
        )
        .bind(userId, email, bonusGranted, googleSub, displayName, avatarUrl, now, now, now)
        .run();

      if (bonusGranted > 0) {
        await grantCredits(db, {
          userId,
          amount: bonusGranted,
          kind: "signup_bonus",
          refId: userId,
          note: `Welcome trial via Google One Tap (+${bonusGranted})`,
        });
      }
      user = await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(userId).first();
    } else {
      await db
        .prepare(
          `UPDATE users
           SET google_sub = COALESCE(google_sub, ?),
               display_name = COALESCE(?, display_name),
               avatar_url = COALESCE(?, avatar_url),
               last_login_at = ?,
               updated_at = ?
           WHERE id = ?`
        )
        .bind(googleSub, displayName, avatarUrl, now, now, user.id)
        .run();
      user = (await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(user.id).first()) || user;
    }

    const sessionToken = await signSessionToken(db, env, user);
    const isHttps = request.url.startsWith("https://");
    const isLifetimeMember = await isUserLifetimeMember(db, user);
    const trialRemaining = isLifetimeMember ? 0 : Math.max(0, Number(user.credit_balance ?? 0));

    let desktopRedirect = null;
    if (desktopState) {
      const deskRow = await db
        .prepare("SELECT state, status, expires_at FROM desktop_auth_sessions WHERE state = ? LIMIT 1")
        .bind(desktopState)
        .first();
      if (deskRow && now <= Number(deskRow.expires_at) && deskRow.status !== "consumed") {
        await db
          .prepare(
            `UPDATE desktop_auth_sessions
             SET status = 'approved', user_id = ?, email = ?, session_token = ?, approved_at = ?
             WHERE state = ? AND status IN ('pending', 'approved')`
          )
          .bind(user.id, user.email, sessionToken, now, desktopState)
          .run();
        desktopRedirect = `/auth/desktop/?state=${encodeURIComponent(desktopState)}&auto=1`;
      }
    }

    return jsonResponse(
      {
        ok: true,
        isNewUser,
        bonusGranted,
        desktopRedirect,
        user: {
          id: user.id,
          email: user.email,
          displayName: user.display_name || user.email,
          avatarUrl: user.avatar_url || null,
          isLifetimeMember,
          trialRemaining,
          creditBalance: Number(user.credit_balance ?? 0),
        },
      },
      200,
      { "Set-Cookie": makeSessionCookie(sessionToken, isHttps) }
    );
  } catch (err) {
    console.error("Google One Tap error:", err);
    return errorResponse(err instanceof Error ? err.message : "Google One Tap failed", 500);
  }
}
