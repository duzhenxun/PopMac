/**
 * Shared OAuth helpers for Google (PKCE S256) and WeChat Open Platform QR Connect.
 * Modeled after tryrealshot.com's Google OAuth implementation, extended for WeChat + desktop_state auto-approve.
 */

import {
  consumeRateLimit,
  getClientIp,
  getPersistentSessionSecret,
  grantCredits,
  hmacSha256Hex,
  makeSessionCookie,
  parseCookies,
  randomId,
  signSessionToken,
  timingSafeEqual,
} from "./core.js";

export const OAUTH_STATE_COOKIE = "pm_oauth_state";
const OAUTH_TTL_MS = 10 * 60 * 1000;

function bytesToBase64Url(bytes) {
  let binary = "";
  for (let i = 0; i < bytes.length; i++) binary += String.fromCharCode(bytes[i]);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}

function stringToBase64Url(str) {
  return bytesToBase64Url(new TextEncoder().encode(str));
}

function base64UrlToString(b64url) {
  const padded = b64url.replace(/-/g, "+").replace(/_/g, "/");
  const padLen = (4 - (padded.length % 4)) % 4;
  const binary = atob(padded + "=".repeat(padLen));
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return new TextDecoder().decode(bytes);
}

export function randomBase64Url(byteLength = 24) {
  const bytes = new Uint8Array(byteLength);
  crypto.getRandomValues(bytes);
  return bytesToBase64Url(bytes);
}

export async function generatePkcePair() {
  const verifier = randomBase64Url(32);
  const hash = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(verifier));
  const challenge = bytesToBase64Url(new Uint8Array(hash));
  return { verifier, challenge };
}

export function sanitizeReturnTo(raw) {
  if (!raw) return "/";
  const trimmed = String(raw).trim();
  if (!trimmed.startsWith("/") || trimmed.startsWith("//") || trimmed.startsWith("/\\")) {
    return "/";
  }
  return trimmed.slice(0, 512);
}

export function appendQueryParam(path, key, value) {
  const url = new URL(path, "https://popmac.local");
  url.searchParams.set(key, value);
  return `${url.pathname}${url.search}${url.hash}`;
}

export function makeOAuthCookie(value, isHttps, maxAge = 600) {
  const parts = [
    `${OAUTH_STATE_COOKIE}=${encodeURIComponent(value)}`,
    "Path=/api/auth",
    "HttpOnly",
    "SameSite=Lax",
    `Max-Age=${maxAge}`,
  ];
  if (maxAge === 0) parts.push("Expires=Thu, 01 Jan 1970 00:00:00 GMT");
  if (isHttps) parts.push("Secure");
  return parts.join("; ");
}

export async function signOAuthState(db, env, payload) {
  const secret = await getPersistentSessionSecret(db, env);
  const full = { ...payload, exp: Date.now() + OAUTH_TTL_MS };
  const encoded = stringToBase64Url(JSON.stringify(full));
  const sig = await hmacSha256Hex(secret, `pm_oauth:${encoded}`);
  return `${encoded}.${sig}`;
}

export async function readVerifiedOAuthState(request, db, env) {
  const cookies = parseCookies(request);
  const token = cookies[OAUTH_STATE_COOKIE];
  if (!token) return null;
  const parts = token.split(".");
  if (parts.length !== 2) return null;
  const [encoded, sig] = parts;
  const secret = await getPersistentSessionSecret(db, env);
  const expected = await hmacSha256Hex(secret, `pm_oauth:${encoded}`);
  if (!timingSafeEqual(sig.toLowerCase(), expected.toLowerCase())) return null;

  try {
    const parsed = JSON.parse(base64UrlToString(encoded));
    if (!parsed?.state || !parsed?.provider || !parsed?.exp) return null;
    if (Date.now() > Number(parsed.exp)) return null;
    return parsed;
  } catch {
    return null;
  }
}

export function redirectResponse(location, extraCookies = []) {
  const headers = new Headers({
    Location: location,
    "Cache-Control": "no-store, private",
  });
  for (const c of extraCookies) {
    headers.append("Set-Cookie", c);
  }
  return new Response(null, { status: 302, headers });
}

export function getGoogleConfig(settings, env) {
  const clientId = (settings.google_client_id || env.GOOGLE_CLIENT_ID || "").trim();
  const clientSecret = (settings.google_client_secret || env.GOOGLE_CLIENT_SECRET || "").trim();
  return { clientId, clientSecret, configured: Boolean(clientId && clientSecret) };
}

export function getWeChatConfig(settings, env) {
  const appId = (settings.wechat_app_id || env.WECHAT_APP_ID || "").trim();
  const appSecret = (settings.wechat_app_secret || env.WECHAT_APP_SECRET || "").trim();
  return { appId, appSecret, configured: Boolean(appId && appSecret) };
}

/**
 * Finds or creates a PopMac user for Google / WeChat OAuth, grants welcome bonus credits
 * on brand-new accounts (with 24h per-IP anti-abuse), approves desktop auth if desktopState
 * is present, and returns the final 302 redirect response with session cookie attached.
 */
export async function completeOAuthLogin({
  request,
  env,
  settings,
  provider, // 'google' | 'wechat'
  lookup: { googleSub = null, wechatOpenId = null, wechatUnionId = null, email },
  profile: { displayName = null, avatarUrl = null },
  returnTo = "/",
  desktopState = "",
}) {
  const db = env.DB;
  const now = Date.now();
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";

  let user = null;
  if (googleSub) {
    user = await db.prepare("SELECT * FROM users WHERE google_sub = ? LIMIT 1").bind(googleSub).first();
  }
  if (!user && wechatUnionId) {
    user = await db.prepare("SELECT * FROM users WHERE wechat_unionid = ? LIMIT 1").bind(wechatUnionId).first();
  }
  if (!user && wechatOpenId) {
    user = await db.prepare("SELECT * FROM users WHERE wechat_openid = ? LIMIT 1").bind(wechatOpenId).first();
  }
  if (!user && email) {
    user = await db.prepare("SELECT * FROM users WHERE email = ? LIMIT 1").bind(email).first();
  }

  if (!user) {
    const defaultBonus = Math.max(0, Math.floor(Number(settings.free_signup_credits || "15") || 0));
    const ip = getClientIp(request);
    const ipQuota = await consumeRateLimit(db, `signup_bonus:ip:${ip}`, 1, 24 * 60 * 60 * 1000);
    const bonus = ipQuota.allowed ? defaultBonus : 0;

    const userId = randomId("usr");
    await db
      .prepare(
        `INSERT INTO users
         (id, email, credit_balance, free_credits_granted, google_sub, wechat_openid, wechat_unionid, display_name, avatar_url, created_at, updated_at, last_login_at)
         VALUES (?, ?, 0, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
      .bind(
        userId,
        email,
        bonus,
        googleSub,
        wechatOpenId,
        wechatUnionId,
        displayName,
        avatarUrl,
        now,
        now,
        now
      )
      .run();

    if (bonus > 0) {
      await grantCredits(db, {
        userId,
        amount: bonus,
        kind: "signup_bonus",
        refId: userId,
        note: `Welcome bonus via ${provider} (+${bonus} AI Credits)`,
      });
    }

    user = await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(userId).first();
  } else {
    await db
      .prepare(
        `UPDATE users
         SET google_sub = COALESCE(google_sub, ?),
             wechat_openid = COALESCE(wechat_openid, ?),
             wechat_unionid = COALESCE(wechat_unionid, ?),
             display_name = COALESCE(?, display_name),
             avatar_url = COALESCE(?, avatar_url),
             last_login_at = ?,
             updated_at = ?
         WHERE id = ?`
      )
      .bind(googleSub, wechatOpenId, wechatUnionId, displayName, avatarUrl, now, now, user.id)
      .run();
    user = (await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(user.id).first()) || user;
  }

  const sessionToken = await signSessionToken(db, env, user);

  // If initiated from PopMac macOS desktop app, immediately approve the desktop session
  let finalPath = appendQueryParam(sanitizeReturnTo(returnTo), "auth", `${provider}_ok`);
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
      finalPath = `/auth/desktop/?state=${encodeURIComponent(desktopState)}&auto=1`;
    } else {
      finalPath = `/auth/desktop/?state=${encodeURIComponent(desktopState)}`;
    }
  }

  return redirectResponse(new URL(finalPath, url.origin).toString(), [
    makeSessionCookie(sessionToken, isHttps),
    makeOAuthCookie("", isHttps, 0),
  ]);
}
