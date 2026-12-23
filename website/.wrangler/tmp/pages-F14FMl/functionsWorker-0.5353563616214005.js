var __defProp = Object.defineProperty;
var __name = (target, value) => __defProp(target, "name", { value, configurable: true });

// ../lib/core.js
var SESSION_COOKIE_NAME = "pm_session";
var SESSION_TTL_SECONDS = 60 * 60 * 24 * 365;
var DEFAULT_SETTINGS = {
  app_public_url: "https://popmac.xs25.cn",
  free_signup_credits: "15",
  credits_per_chat: "1",
  credits_per_batch: "2",
  lite_price_usd: "4.99",
  lite_credits: "100",
  starter_price_usd: "9.99",
  starter_credits: "300",
  pro_price_usd: "19.99",
  pro_credits: "800",
  payment_mode: "mock",
  // 'mock' | 'creem' | 'lemonsqueezy'
  mor_test_mode: "1",
  allow_public_mock_checkout: "0",
  mor_api_key: "",
  mor_webhook_secret: "",
  mor_checkout_url_lite: "",
  mor_checkout_url_starter: "",
  mor_checkout_url_pro: "",
  resend_api_key: "",
  resend_from_email: "PopMac <noreply@xs25.cn>",
  google_client_id: "",
  google_client_secret: "",
  wechat_app_id: "",
  wechat_app_secret: "",
  ai_upstream_base_url: "https://api.deepseek.com/v1",
  ai_upstream_api_key: "",
  ai_upstream_model: "deepseek-chat"
};
var DISPOSABLE_DOMAINS = /* @__PURE__ */ new Set([
  "mailinator.com",
  "guerrillamail.com",
  "10minutemail.com",
  "temp-mail.org",
  "tempmail.com",
  "yopmail.com",
  "trashmail.com",
  "sharklasers.com",
  "dispostable.com",
  "getnada.com",
  "mohmal.com",
  "maildrop.cc",
  "fakeinbox.com",
  "mintemail.com",
  "throwawaymail.com"
]);
var ALPHABET = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ";
function randomId(prefix, length = 12) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let out = "";
  for (let i = 0; i < length; i++) {
    out += ALPHABET[bytes[i] % ALPHABET.length];
  }
  return prefix ? `${prefix}_${out}` : out;
}
__name(randomId, "randomId");
function generate6DigitCode() {
  const buf = new Uint32Array(1);
  crypto.getRandomValues(buf);
  return String(1e5 + buf[0] % 9e5);
}
__name(generate6DigitCode, "generate6DigitCode");
async function sha256Hex(text) {
  const data = new TextEncoder().encode(text);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}
__name(sha256Hex, "sha256Hex");
async function hmacSha256Hex(secret, message) {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(message));
  return Array.from(new Uint8Array(sig)).map((b) => b.toString(16).padStart(2, "0")).join("");
}
__name(hmacSha256Hex, "hmacSha256Hex");
function timingSafeEqual(a, b) {
  if (typeof a !== "string" || typeof b !== "string" || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}
__name(timingSafeEqual, "timingSafeEqual");
function jsonResponse(data, status = 200, extraHeaders = {}) {
  const headers = new Headers({
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store, private",
    ...extraHeaders
  });
  return new Response(JSON.stringify(data), { status, headers });
}
__name(jsonResponse, "jsonResponse");
function errorResponse(message, status = 400, extra = {}) {
  return jsonResponse({ error: message, ...extra }, status);
}
__name(errorResponse, "errorResponse");
function getClientIp(request) {
  return request.headers.get("cf-connecting-ip") || request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() || "127.0.0.1";
}
__name(getClientIp, "getClientIp");
function isDisposableEmail(email) {
  const domain = (email.split("@")[1] || "").toLowerCase().trim();
  return DISPOSABLE_DOMAINS.has(domain);
}
__name(isDisposableEmail, "isDisposableEmail");
function maskSecret(val) {
  if (!val || !String(val).trim()) return "";
  const trimmed = String(val).trim();
  if (trimmed.length <= 6) return "\u2022\u2022\u2022\u2022\u2022\u2022";
  return `${trimmed.slice(0, 6)}\u2022\u2022\u2022\u2022\u2022\u2022`;
}
__name(maskSecret, "maskSecret");
function parseCookies(request) {
  const header = request.headers.get("cookie") || "";
  const out = {};
  for (const part of header.split(";")) {
    const idx = part.indexOf("=");
    if (idx === -1) continue;
    const k = part.slice(0, idx).trim();
    const v = part.slice(idx + 1).trim();
    if (k) out[k] = decodeURIComponent(v);
  }
  return out;
}
__name(parseCookies, "parseCookies");
function makeSessionCookie(token, isHttps) {
  const parts = [
    `${SESSION_COOKIE_NAME}=${encodeURIComponent(token)}`,
    "Path=/",
    "HttpOnly",
    "SameSite=Lax",
    `Max-Age=${SESSION_TTL_SECONDS}`
  ];
  if (isHttps) parts.push("Secure");
  return parts.join("; ");
}
__name(makeSessionCookie, "makeSessionCookie");
function makeClearSessionCookie(isHttps) {
  const parts = [
    `${SESSION_COOKIE_NAME}=`,
    "Path=/",
    "HttpOnly",
    "SameSite=Lax",
    "Max-Age=0",
    "Expires=Thu, 01 Jan 1970 00:00:00 GMT"
  ];
  if (isHttps) parts.push("Secure");
  return parts.join("; ");
}
__name(makeClearSessionCookie, "makeClearSessionCookie");
async function getSettingsMap(db) {
  const { results } = await db.prepare("SELECT key, value FROM app_settings").all();
  const map = { ...DEFAULT_SETTINGS };
  for (const row of results || []) {
    if (row && typeof row.key === "string") {
      map[row.key] = String(row.value ?? "");
    }
  }
  return map;
}
__name(getSettingsMap, "getSettingsMap");
async function setSetting(db, key, value) {
  const now = Date.now();
  await db.prepare(
    `INSERT INTO app_settings (key, value, updated_at) VALUES (?, ?, ?)
       ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at`
  ).bind(key, String(value), now).run();
}
__name(setSetting, "setSetting");
async function consumeRateLimit(db, bucketKey, maxCount, windowMs) {
  const now = Date.now();
  const row = await db.prepare("SELECT count, window_start FROM rate_limits WHERE bucket_key = ? LIMIT 1").bind(bucketKey).first();
  if (!row || now - Number(row.window_start) >= windowMs) {
    await db.prepare(
      `INSERT INTO rate_limits (bucket_key, count, window_start, updated_at)
         VALUES (?, 1, ?, ?)
         ON CONFLICT(bucket_key) DO UPDATE SET count = 1, window_start = excluded.window_start, updated_at = excluded.updated_at`
    ).bind(bucketKey, now, now).run();
    return { allowed: true, remaining: Math.max(0, maxCount - 1) };
  }
  const nextCount = Number(row.count) + 1;
  if (nextCount > maxCount) {
    return { allowed: false, remaining: 0 };
  }
  await db.prepare("UPDATE rate_limits SET count = ?, updated_at = ? WHERE bucket_key = ?").bind(nextCount, now, bucketKey).run();
  return { allowed: true, remaining: Math.max(0, maxCount - nextCount) };
}
__name(consumeRateLimit, "consumeRateLimit");
var cachedSessionSecret = null;
async function getPersistentSessionSecret(db, env) {
  if (cachedSessionSecret) return cachedSessionSecret;
  const existing = await db.prepare("SELECT value FROM app_settings WHERE key = 'session_signing_secret' LIMIT 1").first();
  if (existing?.value && String(existing.value).trim().length >= 16) {
    cachedSessionSecret = String(existing.value).trim();
    return cachedSessionSecret;
  }
  const generated = randomId("pm_sess", 40);
  await db.prepare("INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES ('session_signing_secret', ?, ?)").bind(generated, Date.now()).run();
  const row = await db.prepare("SELECT value FROM app_settings WHERE key = 'session_signing_secret' LIMIT 1").first();
  cachedSessionSecret = String(row?.value || generated || env?.ADMIN_PASSCODE || "popmac-secret-v1").trim();
  return cachedSessionSecret;
}
__name(getPersistentSessionSecret, "getPersistentSessionSecret");
async function signSessionToken(db, env, user) {
  const secret = await getPersistentSessionSecret(db, env);
  const exp = Date.now() + SESSION_TTL_SECONDS * 1e3;
  const payload = { userId: user.id, email: user.email, exp };
  const encoded = btoa(JSON.stringify(payload));
  const sig = await hmacSha256Hex(secret, encoded);
  return `${encoded}.${sig}`;
}
__name(signSessionToken, "signSessionToken");
async function verifySessionToken(db, env, token) {
  if (!token || typeof token !== "string") return null;
  const parts = token.split(".");
  if (parts.length !== 2) return null;
  const [encoded, sig] = parts;
  const secret = await getPersistentSessionSecret(db, env);
  const expected = await hmacSha256Hex(secret, encoded);
  if (!timingSafeEqual(sig.toLowerCase(), expected.toLowerCase())) return null;
  try {
    const parsed = JSON.parse(atob(encoded));
    if (!parsed?.userId || !parsed?.email || !parsed?.exp) return null;
    if (Date.now() > Number(parsed.exp)) return null;
    return parsed;
  } catch {
    return null;
  }
}
__name(verifySessionToken, "verifySessionToken");
function extractAuthToken(request) {
  const auth = request.headers.get("authorization") || "";
  if (auth.toLowerCase().startsWith("bearer ")) {
    const bearer = auth.slice(7).trim();
    if (bearer) return bearer;
  }
  const cookies = parseCookies(request);
  return cookies[SESSION_COOKIE_NAME] || null;
}
__name(extractAuthToken, "extractAuthToken");
async function getAuthenticatedUser(request, db, env) {
  const token = extractAuthToken(request);
  if (!token) return null;
  const payload = await verifySessionToken(db, env, token);
  if (!payload) return null;
  const user = await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(payload.userId).first();
  return user || null;
}
__name(getAuthenticatedUser, "getAuthenticatedUser");
async function grantCredits(db, { userId, amount, kind, refId = null, note = "" }) {
  const delta = Math.max(0, Math.floor(Number(amount || 0)));
  if (!userId || delta <= 0) return { granted: false, balanceAfter: 0 };
  if (kind === "purchase" && refId) {
    const dup = await db.prepare("SELECT id FROM credit_ledger WHERE kind = 'purchase' AND ref_id = ? LIMIT 1").bind(refId).first();
    if (dup) {
      const cur = await db.prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1").bind(userId).first();
      return { granted: false, balanceAfter: Number(cur?.credit_balance ?? 0) };
    }
  }
  const now = Date.now();
  await db.prepare("UPDATE users SET credit_balance = credit_balance + ?, updated_at = ? WHERE id = ?").bind(delta, now, userId).run();
  const updated = await db.prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1").bind(userId).first();
  const balanceAfter = Number(updated?.credit_balance ?? 0);
  await db.prepare(
    `INSERT INTO credit_ledger (id, user_id, delta, balance_after, kind, ref_id, note, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
  ).bind(randomId("led"), userId, delta, balanceAfter, kind, refId, note, now).run();
  return { granted: true, balanceAfter };
}
__name(grantCredits, "grantCredits");
async function deductCredits(db, { userId, amount, kind, refId = null, note = "" }) {
  const cost = Math.max(1, Math.floor(Number(amount || 0)));
  const now = Date.now();
  const result = await db.prepare(
    `UPDATE users
       SET credit_balance = credit_balance - ?, updated_at = ?
       WHERE id = ? AND credit_balance >= ?`
  ).bind(cost, now, userId, cost).run();
  const cur = await db.prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1").bind(userId).first();
  const balanceAfter = Number(cur?.credit_balance ?? 0);
  if (!result?.meta?.changes) {
    return { ok: false, balanceAfter };
  }
  await db.prepare(
    `INSERT INTO credit_ledger (id, user_id, delta, balance_after, kind, ref_id, note, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
  ).bind(randomId("led"), userId, -cost, balanceAfter, kind, refId, note, now).run();
  return { ok: true, balanceAfter };
}
__name(deductCredits, "deductCredits");
function buildPlansFromSettings(settings) {
  const litePrice = Math.max(0.5, Number(settings.lite_price_usd || "4.99") || 4.99);
  const starterPrice = Math.max(1, Number(settings.starter_price_usd || "9.99") || 9.99);
  const proPrice = Math.max(1, Number(settings.pro_price_usd || "19.99") || 19.99);
  const liteCredits = Math.max(1, Math.floor(Number(settings.lite_credits || "100") || 100));
  const starterCredits = Math.max(1, Math.floor(Number(settings.starter_credits || "300") || 300));
  const proCredits = Math.max(1, Math.floor(Number(settings.pro_credits || "800") || 800));
  return {
    lite: {
      id: "lite",
      name: "Lite",
      priceUsd: litePrice,
      amountCents: Math.round(litePrice * 100),
      credits: liteCredits,
      productType: `popmac_credits_${liteCredits}_lite`,
      checkoutTarget: (settings.mor_checkout_url_lite || "").trim()
    },
    starter: {
      id: "starter",
      name: "Starter",
      priceUsd: starterPrice,
      amountCents: Math.round(starterPrice * 100),
      credits: starterCredits,
      productType: `popmac_credits_${starterCredits}_starter`,
      checkoutTarget: (settings.mor_checkout_url_starter || "").trim()
    },
    pro: {
      id: "pro",
      name: "Pro",
      priceUsd: proPrice,
      amountCents: Math.round(proPrice * 100),
      credits: proCredits,
      productType: `popmac_credits_${proCredits}_pro`,
      checkoutTarget: (settings.mor_checkout_url_pro || "").trim()
    }
  };
}
__name(buildPlansFromSettings, "buildPlansFromSettings");

// api/auth/desktop/approve.js
async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse("\u8BF7\u5148\u5728\u7F51\u9875\u767B\u5F55\u4F60\u7684\u90AE\u7BB1\u8D26\u53F7 / Please sign in first.", 401, {
        requiresAuth: true
      });
    }
    const body = await request.json().catch(() => ({}));
    const state = String(body.state || "").trim();
    if (!state) return errorResponse("Missing authorization state.", 400);
    const row = await env.DB.prepare(
      "SELECT state, status, expires_at FROM desktop_auth_sessions WHERE state = ? LIMIT 1"
    ).bind(state).first();
    if (!row) {
      return errorResponse("\u6388\u6743\u4F1A\u8BDD\u4E0D\u5B58\u5728\u6216\u5DF2\u8FC7\u671F\uFF0C\u8BF7\u5728 PopMac \u5BA2\u6237\u7AEF\u91CD\u65B0\u70B9\u51FB\u767B\u5F55\u3002", 404);
    }
    const now = Date.now();
    if (now > Number(row.expires_at)) {
      return errorResponse("\u6388\u6743\u4F1A\u8BDD\u5DF2\u8FC7\u671F\uFF0C\u8BF7\u5728 PopMac \u5BA2\u6237\u7AEF\u91CD\u65B0\u70B9\u51FB\u767B\u5F55\u3002", 410);
    }
    if (row.status === "consumed") {
      return jsonResponse({
        ok: true,
        alreadyConsumed: true,
        deepLink: `popmac://auth/callback?state=${encodeURIComponent(state)}`
      });
    }
    const token = await signSessionToken(env.DB, env, user);
    await env.DB.prepare(
      `UPDATE desktop_auth_sessions
       SET status = 'approved', user_id = ?, email = ?, session_token = ?, approved_at = ?
       WHERE state = ? AND status IN ('pending', 'approved')`
    ).bind(user.id, user.email, token, now, state).run();
    return jsonResponse({
      ok: true,
      email: user.email,
      creditBalance: Number(user.credit_balance ?? 0),
      deepLink: `popmac://auth/callback?state=${encodeURIComponent(state)}`
    });
  } catch (err) {
    console.error("desktop/approve error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to approve desktop login", 500);
  }
}
__name(onRequestPost, "onRequestPost");

// api/auth/desktop/poll.js
async function onRequestGet({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const url = new URL(request.url);
    const state = String(url.searchParams.get("state") || "").trim();
    if (!state) return errorResponse("Missing state parameter.", 400);
    const row = await env.DB.prepare(
      "SELECT state, status, user_id, email, session_token, expires_at FROM desktop_auth_sessions WHERE state = ? LIMIT 1"
    ).bind(state).first();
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
    const consume = await env.DB.prepare(
      `UPDATE desktop_auth_sessions
       SET status = 'consumed', session_token = NULL, consumed_at = ?
       WHERE state = ? AND status = 'approved'`
    ).bind(now, state).run();
    if (!consume?.meta?.changes) {
      return jsonResponse({ status: "consumed" });
    }
    const [user, settings] = await Promise.all([
      env.DB.prepare("SELECT id, email, display_name, credit_balance FROM users WHERE id = ? LIMIT 1").bind(row.user_id).first(),
      getSettingsMap(env.DB)
    ]);
    const rawEmail = user?.email || row.email;
    const friendlyLabel = user?.display_name ? String(rawEmail).endsWith("@wechat.popmac.local") ? `${user.display_name} (\u5FAE\u4FE1)` : rawEmail : rawEmail;
    return jsonResponse({
      status: "approved",
      token: row.session_token,
      user: {
        id: user?.id || row.user_id,
        email: friendlyLabel,
        displayName: user?.display_name || friendlyLabel,
        creditBalance: Number(user?.credit_balance ?? 0)
      },
      creditsPerChat: Number(settings.credits_per_chat || "1"),
      creditsPerBatch: Number(settings.credits_per_batch || "2"),
      aiModel: settings.ai_upstream_model || "deepseek-chat"
    });
  } catch (err) {
    console.error("desktop/poll error:", err);
    return errorResponse(err instanceof Error ? err.message : "Poll failed", 500);
  }
}
__name(onRequestGet, "onRequestGet");

// api/auth/desktop/start.js
async function onRequestPost2({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const ip = getClientIp(request);
    const rate = await consumeRateLimit(env.DB, `desktop_auth:ip:${ip}`, 30, 15 * 60 * 1e3);
    if (!rate.allowed) {
      return errorResponse("\u767B\u5F55\u8BF7\u6C42\u8FC7\u4E8E\u9891\u7E41\uFF0C\u8BF7\u7A0D\u540E\u518D\u8BD5 / Too many login attempts.", 429);
    }
    const now = Date.now();
    const state = randomId("pm_auth", 28);
    const expiresAt = now + 10 * 60 * 1e3;
    await env.DB.prepare(
      `INSERT INTO desktop_auth_sessions (state, status, expires_at, created_at)
       VALUES (?, 'pending', ?, ?)`
    ).bind(state, expiresAt, now).run();
    await env.DB.prepare("DELETE FROM desktop_auth_sessions WHERE expires_at < ?").bind(now - 60 * 60 * 1e3).run().catch(() => {
    });
    const settings = await getSettingsMap(env.DB);
    const origin = (settings.app_public_url || env.APP_URL || new URL(request.url).origin).trim().replace(/\/+$/, "");
    return jsonResponse({
      ok: true,
      state,
      expiresAt,
      authUrl: `${origin}/auth/desktop?state=${encodeURIComponent(state)}`
    });
  } catch (err) {
    console.error("desktop/start error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to start desktop login", 500);
  }
}
__name(onRequestPost2, "onRequestPost");

// ../lib/oauth.js
var OAUTH_STATE_COOKIE = "pm_oauth_state";
var OAUTH_TTL_MS = 10 * 60 * 1e3;
function bytesToBase64Url(bytes) {
  let binary = "";
  for (let i = 0; i < bytes.length; i++) binary += String.fromCharCode(bytes[i]);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}
__name(bytesToBase64Url, "bytesToBase64Url");
function stringToBase64Url(str) {
  return bytesToBase64Url(new TextEncoder().encode(str));
}
__name(stringToBase64Url, "stringToBase64Url");
function base64UrlToString(b64url) {
  const padded = b64url.replace(/-/g, "+").replace(/_/g, "/");
  const padLen = (4 - padded.length % 4) % 4;
  const binary = atob(padded + "=".repeat(padLen));
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return new TextDecoder().decode(bytes);
}
__name(base64UrlToString, "base64UrlToString");
function randomBase64Url(byteLength = 24) {
  const bytes = new Uint8Array(byteLength);
  crypto.getRandomValues(bytes);
  return bytesToBase64Url(bytes);
}
__name(randomBase64Url, "randomBase64Url");
async function generatePkcePair() {
  const verifier = randomBase64Url(32);
  const hash = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(verifier));
  const challenge = bytesToBase64Url(new Uint8Array(hash));
  return { verifier, challenge };
}
__name(generatePkcePair, "generatePkcePair");
function sanitizeReturnTo(raw) {
  if (!raw) return "/";
  const trimmed = String(raw).trim();
  if (!trimmed.startsWith("/") || trimmed.startsWith("//") || trimmed.startsWith("/\\")) {
    return "/";
  }
  return trimmed.slice(0, 512);
}
__name(sanitizeReturnTo, "sanitizeReturnTo");
function appendQueryParam(path, key, value) {
  const url = new URL(path, "https://popmac.local");
  url.searchParams.set(key, value);
  return `${url.pathname}${url.search}${url.hash}`;
}
__name(appendQueryParam, "appendQueryParam");
function makeOAuthCookie(value, isHttps, maxAge = 600) {
  const parts = [
    `${OAUTH_STATE_COOKIE}=${encodeURIComponent(value)}`,
    "Path=/api/auth",
    "HttpOnly",
    "SameSite=Lax",
    `Max-Age=${maxAge}`
  ];
  if (maxAge === 0) parts.push("Expires=Thu, 01 Jan 1970 00:00:00 GMT");
  if (isHttps) parts.push("Secure");
  return parts.join("; ");
}
__name(makeOAuthCookie, "makeOAuthCookie");
async function signOAuthState(db, env, payload) {
  const secret = await getPersistentSessionSecret(db, env);
  const full = { ...payload, exp: Date.now() + OAUTH_TTL_MS };
  const encoded = stringToBase64Url(JSON.stringify(full));
  const sig = await hmacSha256Hex(secret, `pm_oauth:${encoded}`);
  return `${encoded}.${sig}`;
}
__name(signOAuthState, "signOAuthState");
async function readVerifiedOAuthState(request, db, env) {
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
__name(readVerifiedOAuthState, "readVerifiedOAuthState");
function redirectResponse(location, extraCookies = []) {
  const headers = new Headers({
    Location: location,
    "Cache-Control": "no-store, private"
  });
  for (const c of extraCookies) {
    headers.append("Set-Cookie", c);
  }
  return new Response(null, { status: 302, headers });
}
__name(redirectResponse, "redirectResponse");
function getGoogleConfig(settings, env) {
  const clientId = (settings.google_client_id || env.GOOGLE_CLIENT_ID || "").trim();
  const clientSecret = (settings.google_client_secret || env.GOOGLE_CLIENT_SECRET || "").trim();
  return { clientId, clientSecret, configured: Boolean(clientId && clientSecret) };
}
__name(getGoogleConfig, "getGoogleConfig");
function getWeChatConfig(settings, env) {
  const appId = (settings.wechat_app_id || env.WECHAT_APP_ID || "").trim();
  const appSecret = (settings.wechat_app_secret || env.WECHAT_APP_SECRET || "").trim();
  return { appId, appSecret, configured: Boolean(appId && appSecret) };
}
__name(getWeChatConfig, "getWeChatConfig");
async function completeOAuthLogin({
  request,
  env,
  settings,
  provider,
  // 'google' | 'wechat'
  lookup: { googleSub = null, wechatOpenId = null, wechatUnionId = null, email },
  profile: { displayName = null, avatarUrl = null },
  returnTo = "/",
  desktopState = ""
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
    const ipQuota = await consumeRateLimit(db, `signup_bonus:ip:${ip}`, 1, 24 * 60 * 60 * 1e3);
    const bonus = ipQuota.allowed ? defaultBonus : 0;
    const userId = randomId("usr");
    await db.prepare(
      `INSERT INTO users
         (id, email, credit_balance, free_credits_granted, google_sub, wechat_openid, wechat_unionid, display_name, avatar_url, created_at, updated_at, last_login_at)
         VALUES (?, ?, 0, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
    ).bind(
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
    ).run();
    if (bonus > 0) {
      await grantCredits(db, {
        userId,
        amount: bonus,
        kind: "signup_bonus",
        refId: userId,
        note: `Welcome bonus via ${provider} (+${bonus} AI Credits)`
      });
    }
    user = await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(userId).first();
  } else {
    await db.prepare(
      `UPDATE users
         SET google_sub = COALESCE(google_sub, ?),
             wechat_openid = COALESCE(wechat_openid, ?),
             wechat_unionid = COALESCE(wechat_unionid, ?),
             display_name = COALESCE(?, display_name),
             avatar_url = COALESCE(?, avatar_url),
             last_login_at = ?,
             updated_at = ?
         WHERE id = ?`
    ).bind(googleSub, wechatOpenId, wechatUnionId, displayName, avatarUrl, now, now, user.id).run();
    user = await db.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(user.id).first() || user;
  }
  const sessionToken = await signSessionToken(db, env, user);
  let finalPath = appendQueryParam(sanitizeReturnTo(returnTo), "auth", `${provider}_ok`);
  if (desktopState) {
    const deskRow = await db.prepare("SELECT state, status, expires_at FROM desktop_auth_sessions WHERE state = ? LIMIT 1").bind(desktopState).first();
    if (deskRow && now <= Number(deskRow.expires_at) && deskRow.status !== "consumed") {
      await db.prepare(
        `UPDATE desktop_auth_sessions
           SET status = 'approved', user_id = ?, email = ?, session_token = ?, approved_at = ?
           WHERE state = ? AND status IN ('pending', 'approved')`
      ).bind(user.id, user.email, sessionToken, now, desktopState).run();
      finalPath = `/auth/desktop/?state=${encodeURIComponent(desktopState)}&auto=1`;
    } else {
      finalPath = `/auth/desktop/?state=${encodeURIComponent(desktopState)}`;
    }
  }
  return redirectResponse(new URL(finalPath, url.origin).toString(), [
    makeSessionCookie(sessionToken, isHttps),
    makeOAuthCookie("", isHttps, 0)
  ]);
}
__name(completeOAuthLogin, "completeOAuthLogin");

// api/auth/google/callback.js
async function onRequestGet2({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  let fallbackReturn = "/";
  const fail = /* @__PURE__ */ __name((errCode) => redirectResponse(
    new URL(appendQueryParam(fallbackReturn, "auth_error", errCode), url.origin).toString(),
    [makeOAuthCookie("", isHttps, 0)]
  ), "fail");
  try {
    const saved = await readVerifiedOAuthState(request, env.DB, env);
    if (saved?.returnTo) fallbackReturn = sanitizeReturnTo(saved.returnTo);
    const oauthErr = url.searchParams.get("error");
    if (oauthErr) return fail(oauthErr === "access_denied" ? "google_cancelled" : "google_denied");
    const code = url.searchParams.get("code");
    const stateParam = url.searchParams.get("state");
    if (!code || !stateParam || !saved || saved.provider !== "google") {
      return fail("google_invalid_state");
    }
    if (!timingSafeEqual(stateParam, saved.state)) {
      return fail("google_invalid_state");
    }
    const settings = await getSettingsMap(env.DB);
    const google = getGoogleConfig(settings, env);
    if (!google.configured) return fail("google_not_configured");
    const redirectUri = `${url.origin}/api/auth/google/callback`;
    const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        code,
        client_id: google.clientId,
        client_secret: google.clientSecret,
        redirect_uri: redirectUri,
        grant_type: "authorization_code",
        code_verifier: saved.verifier || ""
      }).toString()
    });
    if (!tokenRes.ok) {
      console.error("Google token exchange failed:", tokenRes.status, await tokenRes.text().catch(() => ""));
      return fail("google_token_failed");
    }
    const tokenData = await tokenRes.json();
    if (!tokenData.access_token) return fail("google_token_failed");
    const infoRes = await fetch("https://openidconnect.googleapis.com/v1/userinfo", {
      headers: { Authorization: `Bearer ${tokenData.access_token}` }
    });
    if (!infoRes.ok) return fail("google_profile_failed");
    const info = await infoRes.json();
    const email = String(info.email || "").trim().toLowerCase();
    if (!info.sub || !email || !info.email_verified) return fail("google_unverified_email");
    if (isDisposableEmail(email)) return fail("google_disposable_email");
    return completeOAuthLogin({
      request,
      env,
      settings,
      provider: "google",
      lookup: {
        googleSub: String(info.sub),
        email
      },
      profile: {
        displayName: typeof info.name === "string" ? info.name.trim().slice(0, 120) : null,
        avatarUrl: typeof info.picture === "string" && info.picture.startsWith("https://") ? info.picture.slice(0, 512) : null
      },
      returnTo: saved.returnTo || "/",
      desktopState: saved.desktopState || ""
    });
  } catch (err) {
    console.error("Google callback error:", err);
    return fail("google_callback_failed");
  }
}
__name(onRequestGet2, "onRequestGet");

// api/auth/wechat/callback.js
async function onRequestGet3({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  let fallbackReturn = "/";
  const fail = /* @__PURE__ */ __name((errCode) => redirectResponse(
    new URL(appendQueryParam(fallbackReturn, "auth_error", errCode), url.origin).toString(),
    [makeOAuthCookie("", isHttps, 0)]
  ), "fail");
  try {
    const saved = await readVerifiedOAuthState(request, env.DB, env);
    if (saved?.returnTo) fallbackReturn = sanitizeReturnTo(saved.returnTo);
    const code = url.searchParams.get("code");
    const stateParam = url.searchParams.get("state");
    if (!code) return fail("wechat_cancelled");
    if (!stateParam || !saved || saved.provider !== "wechat") return fail("wechat_invalid_state");
    if (!timingSafeEqual(stateParam, saved.state)) return fail("wechat_invalid_state");
    const settings = await getSettingsMap(env.DB);
    const wx = getWeChatConfig(settings, env);
    if (!wx.configured) return fail("wechat_not_configured");
    const tokenUrl = `https://api.weixin.qq.com/sns/oauth2/access_token?appid=${encodeURIComponent(wx.appId)}&secret=${encodeURIComponent(wx.appSecret)}&code=${encodeURIComponent(code)}&grant_type=authorization_code`;
    const tokenRes = await fetch(tokenUrl);
    if (!tokenRes.ok) return fail("wechat_token_failed");
    const tokenData = await tokenRes.json();
    if (tokenData.errcode || !tokenData.openid || !tokenData.access_token) {
      console.error("WeChat access_token error:", tokenData);
      return fail("wechat_token_failed");
    }
    const openId = String(tokenData.openid);
    const unionId = tokenData.unionid ? String(tokenData.unionid) : null;
    let nickname = `\u5FAE\u4FE1\u7528\u6237_${openId.slice(-6)}`;
    let avatarUrl = null;
    try {
      const infoRes = await fetch(
        `https://api.weixin.qq.com/sns/userinfo?access_token=${encodeURIComponent(tokenData.access_token)}&openid=${encodeURIComponent(openId)}&lang=zh_CN`
      );
      if (infoRes.ok) {
        const info = await infoRes.json();
        if (info.nickname && !info.errcode) {
          nickname = String(info.nickname).trim().slice(0, 80);
        }
        if (typeof info.headimgurl === "string" && info.headimgurl.startsWith("http")) {
          avatarUrl = info.headimgurl.replace(/^http:\/\//, "https://").slice(0, 512);
        }
      }
    } catch (e) {
      console.warn("WeChat userinfo warning:", e);
    }
    const syntheticEmail = `wx_${(unionId || openId).replace(/[^a-zA-Z0-9_-]/g, "").slice(0, 40)}@wechat.popmac.local`;
    return completeOAuthLogin({
      request,
      env,
      settings,
      provider: "wechat",
      lookup: {
        wechatOpenId: openId,
        wechatUnionId: unionId,
        email: syntheticEmail
      },
      profile: {
        displayName: nickname,
        avatarUrl
      },
      returnTo: saved.returnTo || "/",
      desktopState: saved.desktopState || ""
    });
  } catch (err) {
    console.error("WeChat callback error:", err);
    return fail("wechat_callback_failed");
  }
}
__name(onRequestGet3, "onRequestGet");

// api/v1/chat/completions.js
async function onRequestPost3({ request, env }) {
  const startedAt = Date.now();
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse(
        "\u8BF7\u5148\u767B\u5F55 PopMac \u4E91\u7AEF\u8D26\u53F7\u540E\u518D\u4F7F\u7528\u5B98\u65B9\u6258\u7BA1 AI / Please sign in to PopMac Cloud AI.",
        401,
        { code: "auth_required" }
      );
    }
    const settings = await getSettingsMap(env.DB);
    const upstreamKey = (settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim();
    if (!upstreamKey) {
      return errorResponse(
        "\u5B98\u65B9 AI \u5F15\u64CE\u5C1A\u672A\u5728 /admin \u914D\u7F6E\u4E0A\u6E38 API Key\uFF0C\u8BF7\u7BA1\u7406\u5458\u7A0D\u540E\u542F\u7528\u3002",
        503,
        { code: "ai_not_configured" }
      );
    }
    const body = await request.json().catch(() => null);
    if (!body || !Array.isArray(body.messages) || body.messages.length === 0) {
      return errorResponse("Invalid OpenAI chat completions payload (messages required).", 400);
    }
    const rawAction = (request.headers.get("x-popmac-action") || "chat").toLowerCase();
    const isBatch = rawAction.includes("batch") || Number(body.max_tokens || 0) >= 3e3;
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
      note: `PopMac Cloud AI (${action})`
    });
    if (!deduction.ok) {
      const origin = (settings.app_public_url || env.APP_URL || "https://popmac.xs25.cn").replace(/\/+$/, "");
      return errorResponse(
        `AI Credits \u4F59\u989D\u4E0D\u8DB3\uFF08\u5F53\u524D\u5269\u4F59 ${deduction.balanceAfter}\uFF0C\u672C\u6B21\u9700\u8981 ${cost}\uFF09\u3002\u8BF7\u524D\u5F80\u5B98\u7F51\u5145\u503C\u3002`,
        402,
        {
          code: "insufficient_credits",
          creditBalance: deduction.balanceAfter,
          requiredCredits: cost,
          pricingUrl: `${origin}/#pricing`
        }
      );
    }
    const upstreamBase = (settings.ai_upstream_base_url || "https://api.deepseek.com/v1").trim().replace(/\/+$/, "");
    const upstreamEndpoint = upstreamBase.endsWith("/chat/completions") ? upstreamBase : `${upstreamBase}/chat/completions`;
    const upstreamModel = (settings.ai_upstream_model || "deepseek-chat").trim();
    const forwardPayload = {
      model: upstreamModel,
      messages: body.messages,
      temperature: typeof body.temperature === "number" ? body.temperature : 0.3,
      max_tokens: Math.min(4096, Math.max(64, Number(body.max_tokens || 1800))),
      stream: false
    };
    try {
      const upRes = await fetch(upstreamEndpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${upstreamKey}`
        },
        body: JSON.stringify(forwardPayload)
      });
      const rawText = await upRes.text();
      const latencyMs = Date.now() - startedAt;
      if (!upRes.ok) {
        await grantCredits(env.DB, {
          userId: user.id,
          amount: cost,
          kind: "ai_refund",
          refId: reqId,
          note: `Auto-refund: upstream HTTP ${upRes.status}`
        });
        await env.DB.prepare(
          `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, error_message, latency_ms, created_at)
           VALUES (?, ?, ?, ?, 0, 0, 0, 'error', ?, ?, ?)`
        ).bind(reqId, user.id, action, upstreamModel, `HTTP ${upRes.status}: ${rawText.slice(0, 200)}`, latencyMs, Date.now()).run();
        return errorResponse(
          `\u4E0A\u6E38 AI \u670D\u52A1\u6682\u65F6\u4E0D\u53EF\u7528\uFF08\u5DF2\u81EA\u52A8\u9000\u8FD8 ${cost} Credits\uFF09: HTTP ${upRes.status}`,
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
      ).bind(reqId, user.id, action, upstreamModel, promptTokens, completionTokens, cost, latencyMs, Date.now()).run();
      return new Response(rawText, {
        status: 200,
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Cache-Control": "no-store, private",
          "X-PopMac-Credits-Remaining": String(deduction.balanceAfter),
          "X-PopMac-Credits-Charged": String(cost),
          "X-PopMac-Model": upstreamModel
        }
      });
    } catch (upErr) {
      const latencyMs = Date.now() - startedAt;
      await grantCredits(env.DB, {
        userId: user.id,
        amount: cost,
        kind: "ai_refund",
        refId: reqId,
        note: `Auto-refund: upstream network error`
      });
      await env.DB.prepare(
        `INSERT INTO ai_usage_logs (id, user_id, action, model, prompt_tokens, completion_tokens, credits_charged, status, error_message, latency_ms, created_at)
         VALUES (?, ?, ?, ?, 0, 0, 0, 'error', ?, ?, ?)`
      ).bind(reqId, user.id, action, upstreamModel, String(upErr).slice(0, 200), latencyMs, Date.now()).run();
      return errorResponse(
        `\u4E0A\u6E38 AI \u7F51\u7EDC\u8D85\u65F6\uFF08\u5DF2\u81EA\u52A8\u9000\u8FD8 ${cost} Credits\uFF09`,
        504
      );
    }
  } catch (err) {
    console.error("chat/completions proxy error:", err);
    return errorResponse(err instanceof Error ? err.message : "AI gateway error", 500);
  }
}
__name(onRequestPost3, "onRequestPost");

// api/admin/overview.js
function checkAdmin(request, env) {
  const expected = String(env.ADMIN_PASSCODE || "admin123").trim();
  const provided = String(request.headers.get("x-admin-passcode") || "").trim();
  return timingSafeEqual(provided, expected);
}
__name(checkAdmin, "checkAdmin");
async function onRequestGet4({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    if (!checkAdmin(request, env)) {
      return errorResponse("\u7BA1\u7406\u53E3\u4EE4\u9519\u8BEF / Unauthorized admin passcode", 401);
    }
    const [
      statsRow,
      usersRes,
      ordersRes,
      ledgerRes,
      aiLogsRes,
      redeemCodesRes,
      settings
    ] = await Promise.all([
      env.DB.prepare(
        `SELECT
           (SELECT COUNT(*) FROM users) AS total_users,
           (SELECT COALESCE(SUM(credit_balance), 0) FROM users) AS total_credits_held,
           (SELECT COUNT(*) FROM orders WHERE status = 'paid') AS paid_orders_count,
           (SELECT COALESCE(SUM(amount_cents), 0) FROM orders WHERE status = 'paid') AS total_revenue_cents,
           (SELECT COUNT(*) FROM ai_usage_logs WHERE status = 'ok') AS ai_ok_calls,
           (SELECT COALESCE(SUM(prompt_tokens + completion_tokens), 0) FROM ai_usage_logs WHERE status = 'ok') AS total_tokens,
           (SELECT COUNT(*) FROM redeem_codes) AS total_codes,
           (SELECT COALESCE(SUM(used_count), 0) FROM redeem_codes) AS redeemed_codes`
      ).first(),
      env.DB.prepare(
        `SELECT
           u.id, u.email, u.display_name, u.google_sub, u.wechat_openid, u.credit_balance, u.free_credits_granted, u.created_at, u.last_login_at,
           (SELECT COUNT(*) FROM orders o WHERE o.user_id = u.id AND o.status = 'paid') AS paid_orders_count,
           (SELECT COALESCE(SUM(o.amount_cents), 0) FROM orders o WHERE o.user_id = u.id AND o.status = 'paid') AS total_spent_cents,
           (SELECT COUNT(*) FROM ai_usage_logs a WHERE a.user_id = u.id AND a.status = 'ok') AS ai_calls_count
         FROM users u
         ORDER BY u.last_login_at DESC
         LIMIT 200`
      ).all(),
      env.DB.prepare(
        `SELECT o.*, u.email AS user_email
         FROM orders o
         LEFT JOIN users u ON u.id = o.user_id
         ORDER BY o.created_at DESC
         LIMIT 50`
      ).all(),
      env.DB.prepare(
        `SELECT l.*, u.email AS user_email
         FROM credit_ledger l
         LEFT JOIN users u ON u.id = l.user_id
         ORDER BY l.created_at DESC
         LIMIT 50`
      ).all(),
      env.DB.prepare(
        `SELECT a.*, u.email AS user_email
         FROM ai_usage_logs a
         LEFT JOIN users u ON u.id = a.user_id
         ORDER BY a.created_at DESC
         LIMIT 50`
      ).all(),
      env.DB.prepare(
        `SELECT r.*,
           (SELECT u.email FROM code_redemptions cr JOIN users u ON u.id = cr.user_id WHERE cr.code = r.code ORDER BY cr.redeemed_at DESC LIMIT 1) AS last_redeemed_by
         FROM redeem_codes r
         ORDER BY r.created_at DESC
         LIMIT 100`
      ).all(),
      getSettingsMap(env.DB)
    ]);
    return jsonResponse({
      stats: {
        totalUsers: Number(statsRow?.total_users || 0),
        totalCreditsHeld: Number(statsRow?.total_credits_held || 0),
        paidOrdersCount: Number(statsRow?.paid_orders_count || 0),
        totalRevenueCents: Number(statsRow?.total_revenue_cents || 0),
        aiOkCalls: Number(statsRow?.ai_ok_calls || 0),
        totalTokens: Number(statsRow?.total_tokens || 0),
        totalCodes: Number(statsRow?.total_codes || 0),
        redeemedCodes: Number(statsRow?.redeemed_codes || 0)
      },
      registeredUsers: usersRes.results || [],
      orders: ordersRes.results || [],
      ledger: ledgerRes.results || [],
      aiLogs: aiLogsRes.results || [],
      redeemCodes: redeemCodesRes.results || [],
      settings: {
        ...settings,
        ai_upstream_api_key: maskSecret(settings.ai_upstream_api_key),
        resend_api_key: maskSecret(settings.resend_api_key),
        google_client_id: settings.google_client_id || env.GOOGLE_CLIENT_ID || "",
        google_client_secret: maskSecret(settings.google_client_secret),
        wechat_app_id: settings.wechat_app_id || env.WECHAT_APP_ID || "",
        wechat_app_secret: maskSecret(settings.wechat_app_secret),
        mor_api_key: maskSecret(settings.mor_api_key),
        mor_webhook_secret: maskSecret(settings.mor_webhook_secret),
        ai_key_configured: Boolean((settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim()),
        resend_configured: Boolean((settings.resend_api_key || env.RESEND_API_KEY || "").trim()),
        google_oauth_configured: Boolean(
          (settings.google_client_id || env.GOOGLE_CLIENT_ID || "").trim() && (settings.google_client_secret || env.GOOGLE_CLIENT_SECRET || "").trim()
        ),
        wechat_oauth_configured: Boolean(
          (settings.wechat_app_id || env.WECHAT_APP_ID || "").trim() && (settings.wechat_app_secret || env.WECHAT_APP_SECRET || "").trim()
        ),
        mor_webhook_configured: Boolean((settings.mor_webhook_secret || env.MOR_WEBHOOK_SECRET || "").trim()),
        using_default_passcode: !env.ADMIN_PASSCODE
      }
    });
  } catch (err) {
    console.error("admin overview GET error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to load admin overview", 500);
  }
}
__name(onRequestGet4, "onRequestGet");
async function onRequestPost4({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    if (!checkAdmin(request, env)) {
      return errorResponse("\u7BA1\u7406\u53E3\u4EE4\u9519\u8BEF / Unauthorized admin passcode", 401);
    }
    const body = await request.json().catch(() => ({}));
    const action = String(body.action || "");
    const p = body.payload || {};
    if (action === "update_settings") {
      const allowedKeys = [
        "app_public_url",
        "free_signup_credits",
        "credits_per_chat",
        "credits_per_batch",
        "lite_price_usd",
        "lite_credits",
        "starter_price_usd",
        "starter_credits",
        "pro_price_usd",
        "pro_credits",
        "payment_mode",
        "mor_test_mode",
        "allow_public_mock_checkout",
        "mor_api_key",
        "mor_webhook_secret",
        "mor_checkout_url_lite",
        "mor_checkout_url_starter",
        "mor_checkout_url_pro",
        "resend_api_key",
        "resend_from_email",
        "google_client_id",
        "google_client_secret",
        "wechat_app_id",
        "wechat_app_secret",
        "ai_upstream_base_url",
        "ai_upstream_api_key",
        "ai_upstream_model"
      ];
      for (const key of allowedKeys) {
        if (key in p && p[key] !== void 0) {
          const val = String(p[key]).trim();
          if (val.includes("\u2022\u2022\u2022\u2022\u2022\u2022")) continue;
          await setSetting(env.DB, key, val);
        }
      }
      return jsonResponse({ ok: true });
    }
    if (action === "adjust_user_credits") {
      const userId = String(p.userId || "").trim();
      const delta = Math.trunc(Number(p.delta || 0));
      const noteRaw = String(p.note || "").trim().slice(0, 160);
      if (!userId) return errorResponse("Missing userId", 400);
      if (!Number.isFinite(delta) || delta === 0 || Math.abs(delta) > 1e5) {
        return errorResponse("\u79EF\u5206\u53D8\u52A8\u503C\u5FC5\u987B\u4E3A\u975E\u96F6\u6574\u6570\uFF08\u4E0A\u9650 100,000\uFF09", 400);
      }
      const target = await env.DB.prepare("SELECT id, email, credit_balance FROM users WHERE id = ? LIMIT 1").bind(userId).first();
      if (!target) return errorResponse("User not found", 404);
      const refId = randomId("adm", 10);
      const note = noteRaw || (delta > 0 ? `Admin grant (+${delta})` : `Admin deduct (${delta})`);
      if (delta > 0) {
        const res = await grantCredits(env.DB, {
          userId,
          amount: delta,
          kind: "admin_grant",
          refId,
          note
        });
        return jsonResponse({ ok: true, email: target.email, delta, balanceAfter: res.balanceAfter });
      } else {
        const res = await deductCredits(env.DB, {
          userId,
          amount: Math.abs(delta),
          kind: "admin_deduct",
          refId,
          note
        });
        if (!res.ok) {
          return errorResponse(`\u7528\u6237\u4F59\u989D\u4E0D\u8DB3\uFF08\u5F53\u524D ${res.balanceAfter}\uFF09\uFF0C\u65E0\u6CD5\u6263\u9664 ${Math.abs(delta)}`, 400);
        }
        return jsonResponse({ ok: true, email: target.email, delta, balanceAfter: res.balanceAfter });
      }
    }
    if (action === "test_ai_upstream") {
      const settings = await getSettingsMap(env.DB);
      const apiKey = (settings.ai_upstream_api_key || env.AI_UPSTREAM_API_KEY || "").trim();
      if (!apiKey) {
        return errorResponse("\u8BF7\u5148\u5728\u300CAI \u6A21\u578B\u914D\u7F6E\u300D\u586B\u5165\u4E0A\u6E38 API Key \u5E76\u4FDD\u5B58", 400);
      }
      const base = (settings.ai_upstream_base_url || "https://api.deepseek.com/v1").trim().replace(/\/+$/, "");
      const endpoint = base.endsWith("/chat/completions") ? base : `${base}/chat/completions`;
      const model = (settings.ai_upstream_model || "deepseek-chat").trim();
      const t0 = Date.now();
      const res = await fetch(endpoint, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${apiKey}`
        },
        body: JSON.stringify({
          model,
          messages: [{ role: "user", content: "Reply with: OK" }],
          temperature: 0,
          max_tokens: 16
        })
      });
      const text = await res.text();
      const ms = Date.now() - t0;
      if (!res.ok) {
        return errorResponse(`\u4E0A\u6E38\u6D4B\u8BD5\u5931\u8D25 (HTTP ${res.status}): ${text.slice(0, 220)}`, 502);
      }
      let reply = "";
      try {
        const j = JSON.parse(text);
        reply = j.choices?.[0]?.message?.content || "OK";
      } catch {
        reply = "OK";
      }
      return jsonResponse({ ok: true, model, latencyMs: ms, reply: String(reply).trim().slice(0, 60) });
    }
    if (action === "simulate_mor_webhook") {
      const settings = await getSettingsMap(env.DB);
      const secret = (settings.mor_webhook_secret || env.MOR_WEBHOOK_SECRET || "").trim();
      if (!secret) {
        return errorResponse("\u8BF7\u5148\u914D\u7F6E Webhook Secret \u5E76\u4FDD\u5B58\u518D\u6D4B\u8BD5", 400);
      }
      const targetOrderId = String(p.orderId || "").trim();
      const provider = p.provider === "lemonsqueezy" ? "lemonsqueezy" : "creem";
      const samplePayload = provider === "creem" ? {
        id: randomId("evt_creem", 8),
        eventType: "checkout.completed",
        object: {
          id: randomId("ch", 8),
          request_id: targetOrderId || void 0,
          order: { id: randomId("creem_ord", 8), amount: 999, currency: "USD" },
          customer: { email: String(p.email || "buyer@example.com") },
          metadata: { order_id: targetOrderId || void 0, plan: "starter" }
        }
      } : {
        event_id: randomId("evt_ls", 8),
        meta: {
          event_name: "order_created",
          custom_data: { order_id: targetOrderId || void 0, plan: "starter" }
        },
        data: {
          id: randomId("ls_ord", 8),
          attributes: { total: 999, currency: "USD", user_email: String(p.email || "buyer@example.com") }
        }
      };
      const raw = JSON.stringify(samplePayload);
      const sig = await hmacSha256Hex(secret, raw);
      const origin = new URL(request.url).origin;
      const headerName = provider === "creem" ? "creem-signature" : "x-signature";
      const res = await fetch(`${origin}/api/webhooks/mor`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          [headerName]: sig
        },
        body: raw
      });
      const data = await res.json().catch(() => ({}));
      if (!res.ok) {
        return errorResponse(`Webhook \u9A8C\u7B7E\u5931\u8D25 (${res.status}): ${JSON.stringify(data)}`, 400);
      }
      return jsonResponse({ ok: true, webhookResult: data, signaturePreview: sig.slice(0, 16) });
    }
    if (action === "generate_redeem_codes") {
      const count = Math.min(50, Math.max(1, Math.floor(Number(p.count || 1))));
      const credits = Math.min(1e5, Math.max(1, Math.floor(Number(p.credits || 300))));
      const maxUses = Math.min(1e4, Math.max(1, Math.floor(Number(p.maxUses || 1))));
      const planLabel = String(p.planLabel || "starter").trim().slice(0, 32) || "starter";
      const prefix = String(p.prefix || "POPMAC").trim().toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 10) || "POPMAC";
      const note = String(p.note || "").trim().slice(0, 120);
      const expireDays = Math.floor(Number(p.expireDays || 0));
      const now = Date.now();
      const expiresAt = expireDays > 0 ? now + expireDays * 86400 * 1e3 : null;
      const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
      const genSeg = /* @__PURE__ */ __name((len = 4) => {
        const b = new Uint8Array(len);
        crypto.getRandomValues(b);
        return Array.from(b, (v) => chars[v % chars.length]).join("");
      }, "genSeg");
      const createdCodes = [];
      for (let i = 0; i < count; i++) {
        const code = `${prefix}-${genSeg(4)}-${genSeg(4)}-${genSeg(4)}`;
        await env.DB.prepare(
          `INSERT INTO redeem_codes (code, credits, plan_label, max_uses, used_count, note, expires_at, disabled, created_at)
           VALUES (?, ?, ?, ?, 0, ?, ?, 0, ?)`
        ).bind(code, credits, planLabel, maxUses, note, expiresAt, now).run();
        createdCodes.push(code);
      }
      return jsonResponse({ ok: true, count: createdCodes.length, credits, codes: createdCodes });
    }
    if (action === "toggle_redeem_code") {
      const code = String(p.code || "").trim().toUpperCase();
      const disabled = p.disabled ? 1 : 0;
      if (!code) return errorResponse("Missing code", 400);
      await env.DB.prepare("UPDATE redeem_codes SET disabled = ? WHERE code = ?").bind(disabled, code).run();
      return jsonResponse({ ok: true, code, disabled });
    }
    return errorResponse("Unknown admin action", 400);
  } catch (err) {
    console.error("admin overview POST error:", err);
    return errorResponse(err instanceof Error ? err.message : "Admin action failed", 500);
  }
}
__name(onRequestPost4, "onRequestPost");

// api/auth/google/index.js
async function onRequestGet5({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  const desktopState = String(url.searchParams.get("desktop_state") || "").trim();
  const returnTo = desktopState ? `/auth/desktop/?state=${encodeURIComponent(desktopState)}` : sanitizeReturnTo(url.searchParams.get("returnTo"));
  try {
    const settings = await getSettingsMap(env.DB);
    const google = getGoogleConfig(settings, env);
    if (!google.configured) {
      const target = new URL(appendQueryParam(returnTo, "auth_error", "google_not_configured"), url.origin);
      return redirectResponse(target.toString());
    }
    const state = randomBase64Url(24);
    const { verifier, challenge } = await generatePkcePair();
    const redirectUri = `${url.origin}/api/auth/google/callback`;
    const cookieVal = await signOAuthState(env.DB, env, {
      provider: "google",
      state,
      verifier,
      returnTo,
      desktopState
    });
    const authUrl = new URL("https://accounts.google.com/o/oauth2/v2/auth");
    authUrl.searchParams.set("client_id", google.clientId);
    authUrl.searchParams.set("redirect_uri", redirectUri);
    authUrl.searchParams.set("response_type", "code");
    authUrl.searchParams.set("scope", "openid email profile");
    authUrl.searchParams.set("state", state);
    authUrl.searchParams.set("code_challenge", challenge);
    authUrl.searchParams.set("code_challenge_method", "S256");
    authUrl.searchParams.set("prompt", "select_account");
    return redirectResponse(authUrl.toString(), [makeOAuthCookie(cookieVal, isHttps, 600)]);
  } catch (err) {
    console.error("Google OAuth start error:", err);
    const target = new URL(appendQueryParam(returnTo, "auth_error", "google_start_failed"), url.origin);
    return redirectResponse(target.toString());
  }
}
__name(onRequestGet5, "onRequestGet");

// api/auth/logout.js
async function onRequestPost5({ request }) {
  const isHttps = request.url.startsWith("https://");
  return jsonResponse(
    { ok: true },
    200,
    { "Set-Cookie": makeClearSessionCookie(isHttps) }
  );
}
__name(onRequestPost5, "onRequestPost");

// api/auth/me.js
async function onRequestGet6({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const user = await getAuthenticatedUser(request, env.DB, env);
    const settings = await getSettingsMap(env.DB);
    if (!user) {
      return jsonResponse({
        authenticated: false,
        user: null,
        creditsPerChat: Number(settings.credits_per_chat || "1"),
        creditsPerBatch: Number(settings.credits_per_batch || "2")
      });
    }
    const [ordersRes, ledgerRes] = await Promise.all([
      env.DB.prepare(
        `SELECT id, provider, plan, amount_cents, currency, status, credits_granted, paid_at, created_at
         FROM orders WHERE user_id = ? ORDER BY created_at DESC LIMIT 10`
      ).bind(user.id).all(),
      env.DB.prepare(
        `SELECT id, delta, balance_after, kind, note, created_at
         FROM credit_ledger WHERE user_id = ? ORDER BY created_at DESC LIMIT 15`
      ).bind(user.id).all()
    ]);
    const displayLabel = user.display_name || (String(user.email || "").endsWith("@wechat.popmac.local") ? "\u5FAE\u4FE1\u7528\u6237" : user.email);
    return jsonResponse({
      authenticated: true,
      user: {
        id: user.id,
        email: user.email,
        displayName: displayLabel,
        avatarUrl: user.avatar_url || null,
        hasGoogle: Boolean(user.google_sub),
        hasWeChat: Boolean(user.wechat_openid),
        creditBalance: Number(user.credit_balance ?? 0),
        createdAt: Number(user.created_at)
      },
      creditsPerChat: Number(settings.credits_per_chat || "1"),
      creditsPerBatch: Number(settings.credits_per_batch || "2"),
      aiModel: settings.ai_upstream_model || "deepseek-chat",
      recentOrders: ordersRes.results || [],
      recentLedger: ledgerRes.results || []
    });
  } catch (err) {
    console.error("auth/me error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to load account", 500);
  }
}
__name(onRequestGet6, "onRequestGet");

// api/auth/providers.js
async function onRequestGet7({ env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const settings = await getSettingsMap(env.DB);
    const google = getGoogleConfig(settings, env);
    const wechat = getWeChatConfig(settings, env);
    return jsonResponse(
      {
        emailOtp: true,
        google: google.configured,
        wechat: wechat.configured
      },
      200,
      { "Cache-Control": "public, max-age=60" }
    );
  } catch (err) {
    return errorResponse(err instanceof Error ? err.message : "Failed to load auth providers", 500);
  }
}
__name(onRequestGet7, "onRequestGet");

// api/auth/send-code.js
async function onRequestPost6({ request, env, waitUntil }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const body = await request.json().catch(() => ({}));
    const email = String(body.email || "").trim().toLowerCase();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return errorResponse("\u8BF7\u8F93\u5165\u6709\u6548\u7684\u90AE\u7BB1\u5730\u5740 / Please enter a valid email address.", 400);
    }
    if (isDisposableEmail(email)) {
      return errorResponse(
        "\u6682\u4E0D\u652F\u6301\u4E00\u6B21\u6027\u4E34\u65F6\u90AE\u7BB1\uFF0C\u8BF7\u4F7F\u7528\u5E38\u7528\u90AE\u7BB1\u767B\u5F55 / Disposable email addresses are not supported.",
        400
      );
    }
    const ip = getClientIp(request);
    const now = Date.now();
    const [ipLimit, recent, settings] = await Promise.all([
      consumeRateLimit(env.DB, `otp:ip:${ip}`, 10, 60 * 60 * 1e3),
      env.DB.prepare(
        "SELECT created_at FROM email_otp_codes WHERE email = ? ORDER BY created_at DESC LIMIT 1"
      ).bind(email).first(),
      getSettingsMap(env.DB)
    ]);
    if (!ipLimit.allowed) {
      return errorResponse("\u8BF7\u6C42\u8FC7\u4E8E\u9891\u7E41\uFF0C\u8BF7\u7A0D\u540E\u518D\u8BD5 / Too many requests from your IP.", 429);
    }
    if (recent && now - Number(recent.created_at) < 45 * 1e3) {
      return errorResponse("\u9A8C\u8BC1\u7801\u5DF2\u53D1\u9001\uFF0C\u8BF7\u7B49\u5F85 45 \u79D2\u540E\u518D\u8BD5 / Please wait 45 seconds before requesting another code.", 429);
    }
    const code = generate6DigitCode();
    const codeHash = await sha256Hex(`${email}:${code}`);
    const expiresAt = now + 10 * 60 * 1e3;
    await env.DB.prepare(
      `INSERT INTO email_otp_codes (id, email, code_hash, expires_at, attempts, created_at)
       VALUES (?, ?, ?, ?, 0, ?)`
    ).bind(randomId("otp"), email, codeHash, expiresAt, now).run();
    const resendKey = (settings.resend_api_key || env.RESEND_API_KEY || "").trim();
    const fromEmail = (settings.resend_from_email || "PopMac <noreply@xs25.cn>").trim();
    if (resendKey) {
      const sendTask = (async () => {
        try {
          const mailRes = await fetch("https://api.resend.com/emails", {
            method: "POST",
            headers: {
              Authorization: `Bearer ${resendKey}`,
              "Content-Type": "application/json"
            },
            body: JSON.stringify({
              from: fromEmail,
              to: [email],
              subject: `${code} is your PopMac login code`,
              html: `
                <div style="font-family:-apple-system,BlinkMacSystemFont,sans-serif;max-width:480px;margin:0 auto;padding:24px;color:#1c242e;border:1px solid #e5eaf0;border-radius:16px;">
                  <div style="font-size:12px;font-weight:700;color:#00945c;letter-spacing:0.06em;text-transform:uppercase;">PopMac Cloud AI</div>
                  <h2 style="margin:8px 0 12px;font-size:20px;">Sign in to PopMac</h2>
                  <p style="font-size:14px;color:#5b6778;line-height:1.6;">Enter this 6-digit verification code to sign in to PopMac website or macOS app. It expires in 10 minutes.</p>
                  <div style="font-size:32px;font-weight:800;letter-spacing:8px;background:#ebfcf5;color:#007a4b;padding:16px;text-align:center;border-radius:12px;margin:20px 0;border:1px solid #b8eed7;">
                    ${code}
                  </div>
                  <p style="font-size:12px;color:#8c98a9;">If you didn't request this code, you can safely ignore this email.</p>
                </div>
              `
            })
          });
          if (!mailRes.ok) {
            const errTxt = await mailRes.text().catch(() => "");
            console.error(`Resend OTP error (${mailRes.status}):`, errTxt.slice(0, 200));
          }
        } catch (err) {
          console.error("Resend OTP network error:", err);
        }
      })();
      if (typeof waitUntil === "function") {
        waitUntil(sendTask);
      } else {
        void sendTask;
      }
      return jsonResponse({
        ok: true,
        sentVia: "resend_async",
        message: "6 \u4F4D\u9A8C\u8BC1\u7801\u5DF2\u53D1\u9001\u81F3\u4F60\u7684\u90AE\u7BB1\uFF08\u901A\u5E38 3\u201310 \u79D2\u9001\u8FBE\uFF09"
      });
    }
    await setSetting(
      env.DB,
      "last_debug_otp",
      `${email} -> ${code} (expires ${new Date(expiresAt).toISOString()})`
    );
    const host = new URL(request.url).hostname;
    const isLocal = host === "localhost" || host === "127.0.0.1";
    return jsonResponse({
      ok: true,
      sentVia: "debug_admin_only",
      ...isLocal ? { devCode: code } : {},
      message: isLocal ? `\u672C\u5730\u5F00\u53D1\u672A\u914D Resend\uFF0C\u6D4B\u8BD5\u9A8C\u8BC1\u7801\u4E3A ${code}` : "\u5C1A\u672A\u5728 /admin \u914D\u7F6E Resend \u5BC6\u94A5\uFF08\u7BA1\u7406\u5458\u53EF\u5728 /admin \u540E\u53F0\u67E5\u770B\u8C03\u8BD5\u9A8C\u8BC1\u7801\uFF09"
    });
  } catch (err) {
    console.error("send-code error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to send verification code", 500);
  }
}
__name(onRequestPost6, "onRequestPost");

// api/auth/verify-code.js
async function onRequestPost7({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const body = await request.json().catch(() => ({}));
    const email = String(body.email || "").trim().toLowerCase();
    const code = String(body.code || "").trim();
    if (!email || !/^\d{6}$/.test(code)) {
      return errorResponse("\u8BF7\u8F93\u5165\u90AE\u7BB1\u548C 6 \u4F4D\u6570\u5B57\u9A8C\u8BC1\u7801 / Invalid email or 6-digit code.", 400);
    }
    const now = Date.now();
    const otpRow = await env.DB.prepare(
      `SELECT id, code_hash, expires_at, attempts
       FROM email_otp_codes
       WHERE email = ? AND used_at IS NULL
       ORDER BY created_at DESC LIMIT 1`
    ).bind(email).first();
    if (!otpRow) {
      return errorResponse("\u9A8C\u8BC1\u7801\u4E0D\u5B58\u5728\uFF0C\u8BF7\u91CD\u65B0\u83B7\u53D6 / No active verification code found.", 400);
    }
    if (now > Number(otpRow.expires_at)) {
      return errorResponse("\u9A8C\u8BC1\u7801\u5DF2\u8FC7\u671F\uFF0C\u8BF7\u91CD\u65B0\u83B7\u53D6 / Verification code expired.", 400);
    }
    if (Number(otpRow.attempts) >= 5) {
      return errorResponse("\u9519\u8BEF\u6B21\u6570\u8FC7\u591A\uFF0C\u8BF7\u91CD\u65B0\u83B7\u53D6\u9A8C\u8BC1\u7801 / Too many incorrect attempts.", 429);
    }
    const expectedHash = await sha256Hex(`${email}:${code}`);
    if (expectedHash !== otpRow.code_hash) {
      await env.DB.prepare("UPDATE email_otp_codes SET attempts = attempts + 1 WHERE id = ?").bind(otpRow.id).run();
      return errorResponse("\u9A8C\u8BC1\u7801\u9519\u8BEF / Invalid 6-digit code.", 400);
    }
    await env.DB.prepare("UPDATE email_otp_codes SET used_at = ? WHERE id = ?").bind(now, otpRow.id).run();
    let user = await env.DB.prepare("SELECT * FROM users WHERE email = ? LIMIT 1").bind(email).first();
    let isNewUser = false;
    let bonusGranted = 0;
    if (!user) {
      isNewUser = true;
      const settings = await getSettingsMap(env.DB);
      const defaultBonus = Math.max(0, Math.floor(Number(settings.free_signup_credits || "15") || 0));
      const ip = getClientIp(request);
      const ipQuota = await consumeRateLimit(
        env.DB,
        `signup_bonus:ip:${ip}`,
        1,
        24 * 60 * 60 * 1e3
      );
      bonusGranted = ipQuota.allowed ? defaultBonus : 0;
      const userId = randomId("usr");
      await env.DB.prepare(
        `INSERT INTO users (id, email, credit_balance, free_credits_granted, created_at, updated_at, last_login_at)
         VALUES (?, ?, 0, ?, ?, ?, ?)`
      ).bind(userId, email, bonusGranted, now, now, now).run();
      if (bonusGranted > 0) {
        await grantCredits(env.DB, {
          userId,
          amount: bonusGranted,
          kind: "signup_bonus",
          refId: userId,
          note: `New account welcome bonus (+${bonusGranted} AI Credits)`
        });
      }
      user = await env.DB.prepare("SELECT * FROM users WHERE id = ? LIMIT 1").bind(userId).first();
    } else {
      await env.DB.prepare("UPDATE users SET last_login_at = ?, updated_at = ? WHERE id = ?").bind(now, now, user.id).run();
    }
    const token = await signSessionToken(env.DB, env, user);
    const isHttps = request.url.startsWith("https://");
    return jsonResponse(
      {
        ok: true,
        isNewUser,
        bonusGranted,
        token,
        // Used by PopMac macOS client (stored in Keychain)
        user: {
          id: user.id,
          email: user.email,
          creditBalance: Number(user.credit_balance ?? 0),
          createdAt: Number(user.created_at)
        }
      },
      200,
      { "Set-Cookie": makeSessionCookie(token, isHttps) }
    );
  } catch (err) {
    console.error("verify-code error:", err);
    return errorResponse(err instanceof Error ? err.message : "Verification failed", 500);
  }
}
__name(onRequestPost7, "onRequestPost");

// api/auth/wechat/index.js
async function onRequestGet8({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  const desktopState = String(url.searchParams.get("desktop_state") || "").trim();
  const returnTo = desktopState ? `/auth/desktop/?state=${encodeURIComponent(desktopState)}` : sanitizeReturnTo(url.searchParams.get("returnTo"));
  try {
    const settings = await getSettingsMap(env.DB);
    const wx = getWeChatConfig(settings, env);
    if (!wx.configured) {
      const target = new URL(appendQueryParam(returnTo, "auth_error", "wechat_not_configured"), url.origin);
      return redirectResponse(target.toString());
    }
    const state = randomBase64Url(24);
    const redirectUri = `${url.origin}/api/auth/wechat/callback`;
    const cookieVal = await signOAuthState(env.DB, env, {
      provider: "wechat",
      state,
      returnTo,
      desktopState
    });
    const wxUrl = `https://open.weixin.qq.com/connect/qrconnect?appid=${encodeURIComponent(wx.appId)}&redirect_uri=${encodeURIComponent(redirectUri)}&response_type=code&scope=snsapi_login&state=${encodeURIComponent(state)}#wechat_redirect`;
    return redirectResponse(wxUrl, [makeOAuthCookie(cookieVal, isHttps, 600)]);
  } catch (err) {
    console.error("WeChat OAuth start error:", err);
    const target = new URL(appendQueryParam(returnTo, "auth_error", "wechat_start_failed"), url.origin);
    return redirectResponse(target.toString());
  }
}
__name(onRequestGet8, "onRequestGet");

// api/webhooks/mor.js
function parseMorPayload(raw, fallbackHash) {
  if ("eventType" in raw || "object" in raw && !("meta" in raw)) {
    const eventName2 = String(raw.eventType || "");
    const obj = raw.object || {};
    const orderObj = obj.order || {};
    const customerObj = obj.customer || {};
    const meta2 = obj.metadata || orderObj.metadata || {};
    let eventType2 = "ignored";
    if (eventName2 === "checkout.completed" || eventName2 === "order.paid") {
      eventType2 = "paid";
    } else if (eventName2.includes("refund")) {
      eventType2 = "refunded";
    }
    return {
      provider: "creem",
      eventType: eventType2,
      eventId: String(raw.id || `creem_${fallbackHash.slice(0, 20)}`),
      providerOrderId: String(orderObj.id || obj.id || randomId("creem_ord", 8)),
      orderId: meta2.order_id || obj.request_id || null,
      userId: meta2.user_id || meta2.referenceId || customerObj.external_id || null,
      plan: meta2.plan || "starter",
      productType: String(meta2.product_type || "popmac_credits_starter"),
      amountCents: Number(orderObj.amount ?? obj.amount ?? 999),
      currency: String(orderObj.currency || obj.currency || "USD").toUpperCase(),
      customerEmail: customerObj.email ? String(customerObj.email).trim().toLowerCase() : null
    };
  }
  const meta = raw.meta || {};
  const custom = meta.custom_data || {};
  const data = raw.data || {};
  const attrs = data.attributes || {};
  const eventName = String(meta.event_name || "");
  let eventType = "ignored";
  if (eventName === "order_created" || eventName === "subscription_payment_success") {
    eventType = "paid";
  } else if (eventName === "order_refunded") {
    eventType = "refunded";
  }
  return {
    provider: "lemonsqueezy",
    eventType,
    eventId: String(raw.event_id || `ls_${data.id || fallbackHash.slice(0, 20)}_${eventName}`),
    providerOrderId: String(data.id || randomId("ls_ord", 8)),
    orderId: custom.order_id || null,
    userId: custom.user_id || null,
    plan: custom.plan || "starter",
    productType: String(custom.product_type || "popmac_credits_starter"),
    amountCents: Number(attrs.total ?? 999),
    currency: String(attrs.currency || "USD").toUpperCase(),
    customerEmail: attrs.user_email ? String(attrs.user_email).trim().toLowerCase() : null
  };
}
__name(parseMorPayload, "parseMorPayload");
async function onRequestPost8({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const settings = await getSettingsMap(env.DB);
    const rawBody = await request.text();
    const signature = (request.headers.get("creem-signature") || request.headers.get("x-signature") || "").trim();
    const secret = (settings.mor_webhook_secret || env.MOR_WEBHOOK_SECRET || "").trim();
    if (!secret) {
      return errorResponse("MOR Webhook Secret not configured in /admin or env", 500);
    }
    if (!signature) {
      return errorResponse("Missing webhook signature header", 401);
    }
    const expected = await hmacSha256Hex(secret, rawBody);
    if (!timingSafeEqual(signature.toLowerCase(), expected.toLowerCase())) {
      return errorResponse("Invalid HMAC-SHA256 webhook signature", 401);
    }
    const bodyHash = await sha256Hex(rawBody);
    const parsed = parseMorPayload(JSON.parse(rawBody), bodyHash);
    const dup = await env.DB.prepare("SELECT event_id FROM webhook_events WHERE event_id = ? LIMIT 1").bind(parsed.eventId).first();
    if (dup) {
      return jsonResponse({ ok: true, deduplicated: true, eventId: parsed.eventId });
    }
    const now = Date.now();
    await env.DB.prepare("INSERT INTO webhook_events (event_id, source, processed_at) VALUES (?, ?, ?)").bind(parsed.eventId, parsed.provider, now).run();
    if (parsed.eventType === "ignored") {
      return jsonResponse({ ok: true, ignored: true, eventId: parsed.eventId });
    }
    if (parsed.eventType === "refunded") {
      const refundedOrder = parsed.orderId ? await env.DB.prepare("SELECT id, user_id, credits_granted FROM orders WHERE id = ? LIMIT 1").bind(parsed.orderId).first() : await env.DB.prepare("SELECT id, user_id, credits_granted FROM orders WHERE provider_order_id = ? LIMIT 1").bind(parsed.providerOrderId).first();
      if (refundedOrder) {
        await env.DB.prepare("UPDATE orders SET status = 'refunded' WHERE id = ?").bind(refundedOrder.id).run();
        const u = await env.DB.prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1").bind(refundedOrder.user_id).first();
        const revokeAmt = Math.min(Number(u?.credit_balance ?? 0), Number(refundedOrder.credits_granted ?? 0));
        if (revokeAmt > 0) {
          await deductCredits(env.DB, {
            userId: refundedOrder.user_id,
            amount: revokeAmt,
            kind: "refund_revoke",
            refId: refundedOrder.id,
            note: `Order refunded via ${parsed.provider}`
          });
        }
      }
      return jsonResponse({ ok: true, status: "refunded", eventId: parsed.eventId });
    }
    const plansMap = buildPlansFromSettings(settings);
    let matchedOrder = null;
    if (parsed.orderId) {
      matchedOrder = await env.DB.prepare(
        "SELECT id, user_id, plan, credits_granted FROM orders WHERE id = ? LIMIT 1"
      ).bind(parsed.orderId).first();
    }
    let finalOrderId = parsed.orderId;
    let creditedUserId = parsed.userId;
    let creditsToGrant = plansMap[parsed.plan]?.credits || plansMap.starter.credits;
    if (matchedOrder) {
      await env.DB.prepare(
        `UPDATE orders
         SET status = 'paid', provider = ?, provider_order_id = ?, amount_cents = ?, currency = ?, paid_at = ?
         WHERE id = ?`
      ).bind(parsed.provider, parsed.providerOrderId, parsed.amountCents, parsed.currency, now, matchedOrder.id).run();
      finalOrderId = matchedOrder.id;
      creditedUserId = matchedOrder.user_id;
      if (Number(matchedOrder.credits_granted) > 0) {
        creditsToGrant = Number(matchedOrder.credits_granted);
      }
    } else {
      if (!creditedUserId && parsed.customerEmail) {
        const byEmail = await env.DB.prepare("SELECT id FROM users WHERE email = ? LIMIT 1").bind(parsed.customerEmail).first();
        if (byEmail) creditedUserId = byEmail.id;
      }
      if (creditedUserId) {
        finalOrderId = randomId("ord");
        await env.DB.prepare(
          `INSERT OR IGNORE INTO orders
           (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, paid_at, created_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'paid', ?, ?, ?)`
        ).bind(
          finalOrderId,
          creditedUserId,
          parsed.provider,
          parsed.providerOrderId,
          parsed.plan,
          parsed.productType,
          parsed.amountCents,
          parsed.currency,
          creditsToGrant,
          now,
          now
        ).run();
      }
    }
    let grantRes = null;
    if (creditedUserId && finalOrderId && creditsToGrant > 0) {
      grantRes = await grantCredits(env.DB, {
        userId: creditedUserId,
        amount: creditsToGrant,
        kind: "purchase",
        refId: finalOrderId,
        note: `Purchased ${creditsToGrant} AI Credits via ${parsed.provider}`
      });
    }
    return jsonResponse({
      ok: true,
      provider: parsed.provider,
      orderId: finalOrderId,
      eventId: parsed.eventId,
      status: "paid",
      creditsGranted: grantRes?.granted ? creditsToGrant : 0,
      balanceAfter: grantRes?.balanceAfter ?? null
    });
  } catch (err) {
    console.error("MoR webhook error:", err);
    return errorResponse(err instanceof Error ? err.message : "Webhook failed", 500);
  }
}
__name(onRequestPost8, "onRequestPost");

// api/checkout.js
function resolveCreemBaseUrl(apiKey) {
  return String(apiKey || "").trim().startsWith("creem_test_") ? "https://test-api.creem.io" : "https://api.creem.io";
}
__name(resolveCreemBaseUrl, "resolveCreemBaseUrl");
function buildLemonSqueezyCheckoutUrl({ baseUrl, orderId, userId, plan, productType, email, redirectUrl }) {
  const url = new URL(baseUrl);
  if (email) url.searchParams.set("checkout[email]", email);
  url.searchParams.set("checkout[custom][order_id]", orderId);
  url.searchParams.set("checkout[custom][user_id]", userId);
  url.searchParams.set("checkout[custom][plan]", plan);
  url.searchParams.set("checkout[custom][product_type]", productType);
  url.searchParams.set("checkout[redirect_url]", redirectUrl);
  return url.toString();
}
__name(buildLemonSqueezyCheckoutUrl, "buildLemonSqueezyCheckoutUrl");
async function resolveCreemCheckoutUrl({
  checkoutTarget,
  apiKey,
  orderId,
  userId,
  plan,
  productType,
  email,
  successUrl
}) {
  const target = checkoutTarget.trim();
  if (!target.startsWith("http://") && !target.startsWith("https://")) {
    if (!apiKey) {
      throw new Error("Creem Product ID \u6A21\u5F0F\u9700\u8981\u5728 /admin \u540E\u53F0\u914D\u7F6E Creem API Key\uFF08\u6216\u76F4\u63A5\u586B\u5199 https:// Checkout Link\uFF09");
    }
    const apiBase = resolveCreemBaseUrl(apiKey);
    const res = await fetch(`${apiBase}/v1/checkouts`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-api-key": apiKey
      },
      body: JSON.stringify({
        product_id: target,
        request_id: orderId,
        success_url: successUrl,
        ...email ? { customer: { email } } : {},
        metadata: {
          order_id: orderId,
          referenceId: userId,
          user_id: userId,
          plan,
          product_type: productType
        }
      })
    });
    if (!res.ok) {
      const txt = await res.text().catch(() => "");
      throw new Error(`Creem API error (${res.status}): ${txt.slice(0, 240)}`);
    }
    const data = await res.json();
    const url2 = data.checkout_url || data.url;
    if (!url2) throw new Error("Creem API did not return checkout_url");
    return url2;
  }
  const url = new URL(target);
  url.searchParams.set("reference_id", orderId);
  url.searchParams.set("metadata[order_id]", orderId);
  url.searchParams.set("metadata[user_id]", userId);
  url.searchParams.set("metadata[plan]", plan);
  if (email) url.searchParams.set("email", email);
  url.searchParams.set("success_url", successUrl);
  return url.toString();
}
__name(resolveCreemCheckoutUrl, "resolveCreemCheckoutUrl");
async function onRequestPost9({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse("\u8BF7\u5148\u4F7F\u7528\u90AE\u7BB1\u767B\u5F55\u518D\u8D2D\u4E70 AI Credits / Please sign in first.", 401, {
        requiresAuth: true
      });
    }
    const settings = await getSettingsMap(env.DB);
    const plansMap = buildPlansFromSettings(settings);
    const body = await request.json().catch(() => ({}));
    const planKey = body.plan === "pro" ? "pro" : body.plan === "lite" ? "lite" : "starter";
    const plan = plansMap[planKey];
    const paymentMode = settings.payment_mode || "mock";
    const configuredOrigin = (settings.app_public_url || env.APP_URL || "https://popmac.xs25.cn").trim().replace(/\/+$/, "");
    const now = Date.now();
    const orderId = randomId("ord");
    if (paymentMode === "mock") {
      const reqHost = new URL(request.url).hostname.toLowerCase();
      const isLocal = reqHost === "localhost" || reqHost === "127.0.0.1";
      if (!isLocal && settings.allow_public_mock_checkout !== "1") {
        return errorResponse(
          "\u652F\u4ED8\u901A\u9053\u5C1A\u672A\u5F00\u542F\uFF0C\u8BF7\u8054\u7CFB\u7BA1\u7406\u5458\u5728 /admin \u914D\u7F6E Creem / Lemon Squeezy \u652F\u4ED8\uFF08\u6216\u4E34\u65F6\u5F00\u542F\u6D4B\u8BD5\u6A21\u5F0F\uFF09\u3002",
          503
        );
      }
      await env.DB.prepare(
        `INSERT INTO orders (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, paid_at, created_at)
         VALUES (?, ?, 'mock', ?, ?, ?, ?, 'USD', 'paid', ?, ?, ?)`
      ).bind(orderId, user.id, `mock_${orderId}`, plan.id, plan.productType, plan.amountCents, plan.credits, now, now).run();
      const grant = await grantCredits(env.DB, {
        userId: user.id,
        amount: plan.credits,
        kind: "purchase",
        refId: orderId,
        note: `Mock purchase: ${plan.name} (+${plan.credits} AI Credits)`
      });
      return jsonResponse({
        mode: "mock",
        completed: true,
        orderId,
        plan: plan.id,
        credits: plan.credits,
        balanceAfter: grant.balanceAfter,
        checkoutUrl: null
      });
    }
    const checkoutTarget = plan.checkoutTarget || plansMap.starter.checkoutTarget;
    if (!checkoutTarget) {
      return errorResponse(
        `\u5C1A\u672A\u5728 /admin\u300C\u652F\u4ED8\u914D\u7F6E\u300D\u4E2D\u586B\u5199 ${paymentMode} \u7684 ${plan.name} \u5957\u9910 Checkout URL \u6216 Product ID`,
        400
      );
    }
    await env.DB.prepare(
      `INSERT INTO orders (id, user_id, provider, provider_order_id, plan, product_type, amount_cents, currency, status, credits_granted, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'USD', 'pending', ?, ?)`
    ).bind(orderId, user.id, paymentMode, `pending_${orderId}`, plan.id, plan.productType, plan.amountCents, plan.credits, now).run();
    const returnUrl = `${configuredOrigin}/?payment=success&orderId=${encodeURIComponent(orderId)}&plan=${plan.id}#pricing`;
    let checkoutUrl = "";
    if (paymentMode === "lemonsqueezy") {
      checkoutUrl = buildLemonSqueezyCheckoutUrl({
        baseUrl: checkoutTarget,
        orderId,
        userId: user.id,
        plan: plan.id,
        productType: plan.productType,
        email: user.email,
        redirectUrl: returnUrl
      });
    } else {
      const apiKey = (settings.mor_api_key || env.MOR_API_KEY || "").trim();
      checkoutUrl = await resolveCreemCheckoutUrl({
        checkoutTarget,
        apiKey,
        orderId,
        userId: user.id,
        plan: plan.id,
        productType: plan.productType,
        email: user.email,
        successUrl: returnUrl
      });
    }
    return jsonResponse({
      mode: paymentMode,
      completed: false,
      orderId,
      plan: plan.id,
      amountCents: plan.amountCents,
      credits: plan.credits,
      checkoutUrl
    });
  } catch (err) {
    console.error("checkout error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to create checkout", 500);
  }
}
__name(onRequestPost9, "onRequestPost");

// api/plans.js
async function onRequestGet9({ env }) {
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
            ready: paymentMode === "mock" || Boolean(plansMap.lite.checkoutTarget)
          },
          {
            id: plansMap.starter.id,
            name: plansMap.starter.name,
            priceUsd: plansMap.starter.priceUsd,
            credits: plansMap.starter.credits,
            popular: true,
            ready: paymentMode === "mock" || Boolean(plansMap.starter.checkoutTarget)
          },
          {
            id: plansMap.pro.id,
            name: plansMap.pro.name,
            priceUsd: plansMap.pro.priceUsd,
            credits: plansMap.pro.credits,
            ready: paymentMode === "mock" || Boolean(plansMap.pro.checkoutTarget)
          }
        ]
      },
      200,
      { "Cache-Control": "public, max-age=60" }
    );
  } catch (err) {
    return errorResponse(err instanceof Error ? err.message : "Failed to load plans", 500);
  }
}
__name(onRequestGet9, "onRequestGet");

// api/redeem.js
function normalizeCode(raw) {
  return String(raw || "").trim().toUpperCase().replace(/\s+/g, "");
}
__name(normalizeCode, "normalizeCode");
async function onRequestPost10({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse("\u8BF7\u5148\u4F7F\u7528\u90AE\u7BB1\u767B\u5F55\u518D\u5151\u6362\u6FC0\u6D3B\u7801 / Please sign in first.", 401, {
        requiresAuth: true
      });
    }
    const ip = getClientIp(request);
    const rate = await consumeRateLimit(env.DB, `redeem:ip:${ip}`, 20, 15 * 60 * 1e3);
    if (!rate.allowed) {
      return errorResponse("\u5C1D\u8BD5\u6B21\u6570\u8FC7\u591A\uFF0C\u8BF7 15 \u5206\u949F\u540E\u518D\u8BD5 / Too many redeem attempts.", 429);
    }
    const body = await request.json().catch(() => ({}));
    const code = normalizeCode(body.code);
    if (!code || code.length < 6 || code.length > 64) {
      return errorResponse("\u8BF7\u8F93\u5165\u6709\u6548\u7684\u6FC0\u6D3B\u7801 / Please enter a valid activation code.", 400);
    }
    const row = await env.DB.prepare("SELECT * FROM redeem_codes WHERE code = ? LIMIT 1").bind(code).first();
    if (!row) {
      return errorResponse("\u6FC0\u6D3B\u7801\u4E0D\u5B58\u5728\uFF0C\u8BF7\u6838\u5BF9\u540E\u91CD\u8BD5 / Activation code not found.", 404);
    }
    if (Number(row.disabled) === 1) {
      return errorResponse("\u8BE5\u6FC0\u6D3B\u7801\u5DF2\u505C\u7528 / This activation code has been disabled.", 400);
    }
    const now = Date.now();
    if (row.expires_at && now > Number(row.expires_at)) {
      return errorResponse("\u8BE5\u6FC0\u6D3B\u7801\u5DF2\u8FC7\u671F / This activation code has expired.", 400);
    }
    if (Number(row.used_count) >= Number(row.max_uses)) {
      return errorResponse("\u8BE5\u6FC0\u6D3B\u7801\u5DF2\u88AB\u4F7F\u7528\u5B8C / This activation code has already been redeemed.", 409);
    }
    const alreadyUsedByUser = await env.DB.prepare(
      "SELECT id FROM code_redemptions WHERE code = ? AND user_id = ? LIMIT 1"
    ).bind(code, user.id).first();
    if (alreadyUsedByUser) {
      return errorResponse("\u4F60\u5DF2\u5151\u6362\u8FC7\u8BE5\u6FC0\u6D3B\u7801 / You have already redeemed this code.", 409);
    }
    const claim = await env.DB.prepare(
      `UPDATE redeem_codes
       SET used_count = used_count + 1
       WHERE code = ?
         AND disabled = 0
         AND used_count < max_uses
         AND (expires_at IS NULL OR expires_at > ?)`
    ).bind(code, now).run();
    if (!claim?.meta?.changes) {
      return errorResponse("\u6FC0\u6D3B\u7801\u5DF2\u88AB\u62A2\u5148\u4F7F\u7528\u6216\u5931\u6548 / Code could not be redeemed.", 409);
    }
    const credits = Math.max(1, Math.floor(Number(row.credits)));
    const redemptionId = randomId("rdm");
    await env.DB.prepare(
      `INSERT INTO code_redemptions (id, code, user_id, credits_granted, redeemed_at)
       VALUES (?, ?, ?, ?, ?)`
    ).bind(redemptionId, code, user.id, credits, now).run();
    const grant = await grantCredits(env.DB, {
      userId: user.id,
      amount: credits,
      kind: "redeem_code",
      refId: code,
      note: `Redeemed code ${code} (${row.plan_label || "pack"})`
    });
    return jsonResponse({
      ok: true,
      code,
      planLabel: row.plan_label || "pack",
      creditsGranted: credits,
      balanceAfter: grant.balanceAfter,
      message: `\u5151\u6362\u6210\u529F\uFF01\u5DF2\u5165\u8D26 +${credits} AI Credits\uFF0C\u5F53\u524D\u4F59\u989D ${grant.balanceAfter}`
    });
  } catch (err) {
    console.error("redeem error:", err);
    return errorResponse(err instanceof Error ? err.message : "Redemption failed", 500);
  }
}
__name(onRequestPost10, "onRequestPost");

// releases/[[path]].js
function sanitizeKey(pathParam) {
  const segments = Array.isArray(pathParam) ? pathParam : [pathParam];
  const cleaned = [];
  for (const seg of segments) {
    if (!seg || seg === "." || seg === ".." || seg.includes("\\")) {
      return null;
    }
    cleaned.push(decodeURIComponent(seg));
  }
  if (cleaned.length === 0) return null;
  return `releases/${cleaned.join("/")}`;
}
__name(sanitizeKey, "sanitizeKey");
function guessContentType(key) {
  const lower = key.toLowerCase();
  if (lower.endsWith(".dmg")) return "application/x-apple-diskimage";
  if (lower.endsWith(".zip")) return "application/zip";
  if (lower.endsWith(".pkg")) return "application/octet-stream";
  if (lower.endsWith(".json")) return "application/json; charset=utf-8";
  if (lower.endsWith(".txt")) return "text/plain; charset=utf-8";
  return "application/octet-stream";
}
__name(guessContentType, "guessContentType");
function defaultCacheControl(key) {
  if (key.startsWith("releases/latest/") || key === "releases/latest.json") {
    return "public, max-age=300";
  }
  return "public, max-age=31536000, immutable";
}
__name(defaultCacheControl, "defaultCacheControl");
function applyCommonHeaders(headers, key, object) {
  if (typeof object.writeHttpMetadata === "function") {
    object.writeHttpMetadata(headers);
  }
  if (!headers.has("Content-Type")) {
    headers.set("Content-Type", guessContentType(key));
  }
  if (!headers.has("Cache-Control")) {
    headers.set("Cache-Control", defaultCacheControl(key));
  }
  if (key.toLowerCase().endsWith(".dmg") && !headers.has("Content-Disposition")) {
    const fileName = key.split("/").pop() || "PopMac.dmg";
    headers.set("Content-Disposition", `attachment; filename="${fileName}"`);
  }
  if (key.toLowerCase().endsWith(".json") || key.toLowerCase().endsWith(".txt")) {
    headers.set("Access-Control-Allow-Origin", "*");
    headers.set("Access-Control-Allow-Methods", "GET, HEAD, OPTIONS");
  }
  headers.set("ETag", object.httpEtag);
  headers.set("Accept-Ranges", "bytes");
  headers.set("X-Content-Type-Options", "nosniff");
}
__name(applyCommonHeaders, "applyCommonHeaders");
async function onRequestOptions() {
  return new Response(null, {
    status: 204,
    headers: {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
      "Access-Control-Max-Age": "86400"
    }
  });
}
__name(onRequestOptions, "onRequestOptions");
async function onRequestHead({ env, params }) {
  if (!env.RELEASES_BUCKET) {
    return new Response("R2 binding RELEASES_BUCKET is not configured.", { status: 503 });
  }
  const key = sanitizeKey(params.path);
  if (!key) {
    return new Response("Invalid release path.", { status: 400 });
  }
  const object = await env.RELEASES_BUCKET.head(key);
  if (!object) {
    return new Response("Release file not found.", { status: 404 });
  }
  const headers = new Headers();
  applyCommonHeaders(headers, key, object);
  headers.set("Content-Length", String(object.size));
  return new Response(null, { status: 200, headers });
}
__name(onRequestHead, "onRequestHead");
async function onRequestGet10({ request, env, params }) {
  if (!env.RELEASES_BUCKET) {
    return new Response(
      JSON.stringify({
        error: "R2 bucket binding `RELEASES_BUCKET` is not configured in Cloudflare Pages."
      }),
      {
        status: 503,
        headers: { "Content-Type": "application/json; charset=utf-8" }
      }
    );
  }
  const key = sanitizeKey(params.path);
  if (!key) {
    return new Response("Invalid release path.", { status: 400 });
  }
  const hasRangeHeader = request.headers.has("range");
  const object = await env.RELEASES_BUCKET.get(key, {
    range: request.headers,
    onlyIf: request.headers
  });
  if (object === null) {
    return new Response("Release file not found.", { status: 404 });
  }
  const headers = new Headers();
  applyCommonHeaders(headers, key, object);
  if (!("body" in object) || object.body === null) {
    return new Response(null, { status: 304, headers });
  }
  if (hasRangeHeader && object.range) {
    const offset = "offset" in object.range && typeof object.range.offset === "number" ? object.range.offset : Math.max(0, object.size - (object.range.suffix ?? 0));
    const length = "length" in object.range && typeof object.range.length === "number" ? object.range.length : object.size - offset;
    const end = Math.min(object.size - 1, offset + length - 1);
    if (length <= 0 || offset >= object.size) {
      headers.set("Content-Range", `bytes */${object.size}`);
      return new Response("Range Not Satisfiable", { status: 416, headers });
    }
    headers.set("Content-Range", `bytes ${offset}-${end}/${object.size}`);
    headers.set("Content-Length", String(end - offset + 1));
    return new Response(object.body, { status: 206, headers });
  }
  headers.set("Content-Length", String(object.size));
  return new Response(object.body, { status: 200, headers });
}
__name(onRequestGet10, "onRequestGet");

// ../.wrangler/tmp/pages-F14FMl/functionsRoutes-0.4034348242428871.mjs
var routes = [
  {
    routePath: "/api/auth/desktop/approve",
    mountPath: "/api/auth/desktop",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost]
  },
  {
    routePath: "/api/auth/desktop/poll",
    mountPath: "/api/auth/desktop",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet]
  },
  {
    routePath: "/api/auth/desktop/start",
    mountPath: "/api/auth/desktop",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost2]
  },
  {
    routePath: "/api/auth/google/callback",
    mountPath: "/api/auth/google",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet2]
  },
  {
    routePath: "/api/auth/wechat/callback",
    mountPath: "/api/auth/wechat",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet3]
  },
  {
    routePath: "/api/v1/chat/completions",
    mountPath: "/api/v1/chat",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost3]
  },
  {
    routePath: "/api/admin/overview",
    mountPath: "/api/admin",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet4]
  },
  {
    routePath: "/api/admin/overview",
    mountPath: "/api/admin",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost4]
  },
  {
    routePath: "/api/auth/google",
    mountPath: "/api/auth/google",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet5]
  },
  {
    routePath: "/api/auth/logout",
    mountPath: "/api/auth",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost5]
  },
  {
    routePath: "/api/auth/me",
    mountPath: "/api/auth",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet6]
  },
  {
    routePath: "/api/auth/providers",
    mountPath: "/api/auth",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet7]
  },
  {
    routePath: "/api/auth/send-code",
    mountPath: "/api/auth",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost6]
  },
  {
    routePath: "/api/auth/verify-code",
    mountPath: "/api/auth",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost7]
  },
  {
    routePath: "/api/auth/wechat",
    mountPath: "/api/auth/wechat",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet8]
  },
  {
    routePath: "/api/webhooks/mor",
    mountPath: "/api/webhooks",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost8]
  },
  {
    routePath: "/api/checkout",
    mountPath: "/api",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost9]
  },
  {
    routePath: "/api/plans",
    mountPath: "/api",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet9]
  },
  {
    routePath: "/api/redeem",
    mountPath: "/api",
    method: "POST",
    middlewares: [],
    modules: [onRequestPost10]
  },
  {
    routePath: "/releases/:path*",
    mountPath: "/releases",
    method: "GET",
    middlewares: [],
    modules: [onRequestGet10]
  },
  {
    routePath: "/releases/:path*",
    mountPath: "/releases",
    method: "HEAD",
    middlewares: [],
    modules: [onRequestHead]
  },
  {
    routePath: "/releases/:path*",
    mountPath: "/releases",
    method: "OPTIONS",
    middlewares: [],
    modules: [onRequestOptions]
  }
];

// ../../../../../../.nvm/versions/node/v22.22.0/lib/node_modules/wrangler/node_modules/path-to-regexp/dist.es2015/index.js
function lexer(str) {
  var tokens = [];
  var i = 0;
  while (i < str.length) {
    var char = str[i];
    if (char === "*" || char === "+" || char === "?") {
      tokens.push({ type: "MODIFIER", index: i, value: str[i++] });
      continue;
    }
    if (char === "\\") {
      tokens.push({ type: "ESCAPED_CHAR", index: i++, value: str[i++] });
      continue;
    }
    if (char === "{") {
      tokens.push({ type: "OPEN", index: i, value: str[i++] });
      continue;
    }
    if (char === "}") {
      tokens.push({ type: "CLOSE", index: i, value: str[i++] });
      continue;
    }
    if (char === ":") {
      var name = "";
      var j = i + 1;
      while (j < str.length) {
        var code = str.charCodeAt(j);
        if (
          // `0-9`
          code >= 48 && code <= 57 || // `A-Z`
          code >= 65 && code <= 90 || // `a-z`
          code >= 97 && code <= 122 || // `_`
          code === 95
        ) {
          name += str[j++];
          continue;
        }
        break;
      }
      if (!name)
        throw new TypeError("Missing parameter name at ".concat(i));
      tokens.push({ type: "NAME", index: i, value: name });
      i = j;
      continue;
    }
    if (char === "(") {
      var count = 1;
      var pattern = "";
      var j = i + 1;
      if (str[j] === "?") {
        throw new TypeError('Pattern cannot start with "?" at '.concat(j));
      }
      while (j < str.length) {
        if (str[j] === "\\") {
          pattern += str[j++] + str[j++];
          continue;
        }
        if (str[j] === ")") {
          count--;
          if (count === 0) {
            j++;
            break;
          }
        } else if (str[j] === "(") {
          count++;
          if (str[j + 1] !== "?") {
            throw new TypeError("Capturing groups are not allowed at ".concat(j));
          }
        }
        pattern += str[j++];
      }
      if (count)
        throw new TypeError("Unbalanced pattern at ".concat(i));
      if (!pattern)
        throw new TypeError("Missing pattern at ".concat(i));
      tokens.push({ type: "PATTERN", index: i, value: pattern });
      i = j;
      continue;
    }
    tokens.push({ type: "CHAR", index: i, value: str[i++] });
  }
  tokens.push({ type: "END", index: i, value: "" });
  return tokens;
}
__name(lexer, "lexer");
function parse(str, options) {
  if (options === void 0) {
    options = {};
  }
  var tokens = lexer(str);
  var _a = options.prefixes, prefixes = _a === void 0 ? "./" : _a, _b = options.delimiter, delimiter = _b === void 0 ? "/#?" : _b;
  var result = [];
  var key = 0;
  var i = 0;
  var path = "";
  var tryConsume = /* @__PURE__ */ __name(function(type) {
    if (i < tokens.length && tokens[i].type === type)
      return tokens[i++].value;
  }, "tryConsume");
  var mustConsume = /* @__PURE__ */ __name(function(type) {
    var value2 = tryConsume(type);
    if (value2 !== void 0)
      return value2;
    var _a2 = tokens[i], nextType = _a2.type, index = _a2.index;
    throw new TypeError("Unexpected ".concat(nextType, " at ").concat(index, ", expected ").concat(type));
  }, "mustConsume");
  var consumeText = /* @__PURE__ */ __name(function() {
    var result2 = "";
    var value2;
    while (value2 = tryConsume("CHAR") || tryConsume("ESCAPED_CHAR")) {
      result2 += value2;
    }
    return result2;
  }, "consumeText");
  var isSafe = /* @__PURE__ */ __name(function(value2) {
    for (var _i = 0, delimiter_1 = delimiter; _i < delimiter_1.length; _i++) {
      var char2 = delimiter_1[_i];
      if (value2.indexOf(char2) > -1)
        return true;
    }
    return false;
  }, "isSafe");
  var safePattern = /* @__PURE__ */ __name(function(prefix2) {
    var prev = result[result.length - 1];
    var prevText = prefix2 || (prev && typeof prev === "string" ? prev : "");
    if (prev && !prevText) {
      throw new TypeError('Must have text between two parameters, missing text after "'.concat(prev.name, '"'));
    }
    if (!prevText || isSafe(prevText))
      return "[^".concat(escapeString(delimiter), "]+?");
    return "(?:(?!".concat(escapeString(prevText), ")[^").concat(escapeString(delimiter), "])+?");
  }, "safePattern");
  while (i < tokens.length) {
    var char = tryConsume("CHAR");
    var name = tryConsume("NAME");
    var pattern = tryConsume("PATTERN");
    if (name || pattern) {
      var prefix = char || "";
      if (prefixes.indexOf(prefix) === -1) {
        path += prefix;
        prefix = "";
      }
      if (path) {
        result.push(path);
        path = "";
      }
      result.push({
        name: name || key++,
        prefix,
        suffix: "",
        pattern: pattern || safePattern(prefix),
        modifier: tryConsume("MODIFIER") || ""
      });
      continue;
    }
    var value = char || tryConsume("ESCAPED_CHAR");
    if (value) {
      path += value;
      continue;
    }
    if (path) {
      result.push(path);
      path = "";
    }
    var open = tryConsume("OPEN");
    if (open) {
      var prefix = consumeText();
      var name_1 = tryConsume("NAME") || "";
      var pattern_1 = tryConsume("PATTERN") || "";
      var suffix = consumeText();
      mustConsume("CLOSE");
      result.push({
        name: name_1 || (pattern_1 ? key++ : ""),
        pattern: name_1 && !pattern_1 ? safePattern(prefix) : pattern_1,
        prefix,
        suffix,
        modifier: tryConsume("MODIFIER") || ""
      });
      continue;
    }
    mustConsume("END");
  }
  return result;
}
__name(parse, "parse");
function match(str, options) {
  var keys = [];
  var re = pathToRegexp(str, keys, options);
  return regexpToFunction(re, keys, options);
}
__name(match, "match");
function regexpToFunction(re, keys, options) {
  if (options === void 0) {
    options = {};
  }
  var _a = options.decode, decode = _a === void 0 ? function(x) {
    return x;
  } : _a;
  return function(pathname) {
    var m = re.exec(pathname);
    if (!m)
      return false;
    var path = m[0], index = m.index;
    var params = /* @__PURE__ */ Object.create(null);
    var _loop_1 = /* @__PURE__ */ __name(function(i2) {
      if (m[i2] === void 0)
        return "continue";
      var key = keys[i2 - 1];
      if (key.modifier === "*" || key.modifier === "+") {
        params[key.name] = m[i2].split(key.prefix + key.suffix).map(function(value) {
          return decode(value, key);
        });
      } else {
        params[key.name] = decode(m[i2], key);
      }
    }, "_loop_1");
    for (var i = 1; i < m.length; i++) {
      _loop_1(i);
    }
    return { path, index, params };
  };
}
__name(regexpToFunction, "regexpToFunction");
function escapeString(str) {
  return str.replace(/([.+*?=^!:${}()[\]|/\\])/g, "\\$1");
}
__name(escapeString, "escapeString");
function flags(options) {
  return options && options.sensitive ? "" : "i";
}
__name(flags, "flags");
function regexpToRegexp(path, keys) {
  if (!keys)
    return path;
  var groupsRegex = /\((?:\?<(.*?)>)?(?!\?)/g;
  var index = 0;
  var execResult = groupsRegex.exec(path.source);
  while (execResult) {
    keys.push({
      // Use parenthesized substring match if available, index otherwise
      name: execResult[1] || index++,
      prefix: "",
      suffix: "",
      modifier: "",
      pattern: ""
    });
    execResult = groupsRegex.exec(path.source);
  }
  return path;
}
__name(regexpToRegexp, "regexpToRegexp");
function arrayToRegexp(paths, keys, options) {
  var parts = paths.map(function(path) {
    return pathToRegexp(path, keys, options).source;
  });
  return new RegExp("(?:".concat(parts.join("|"), ")"), flags(options));
}
__name(arrayToRegexp, "arrayToRegexp");
function stringToRegexp(path, keys, options) {
  return tokensToRegexp(parse(path, options), keys, options);
}
__name(stringToRegexp, "stringToRegexp");
function tokensToRegexp(tokens, keys, options) {
  if (options === void 0) {
    options = {};
  }
  var _a = options.strict, strict = _a === void 0 ? false : _a, _b = options.start, start = _b === void 0 ? true : _b, _c = options.end, end = _c === void 0 ? true : _c, _d = options.encode, encode = _d === void 0 ? function(x) {
    return x;
  } : _d, _e = options.delimiter, delimiter = _e === void 0 ? "/#?" : _e, _f = options.endsWith, endsWith = _f === void 0 ? "" : _f;
  var endsWithRe = "[".concat(escapeString(endsWith), "]|$");
  var delimiterRe = "[".concat(escapeString(delimiter), "]");
  var route = start ? "^" : "";
  for (var _i = 0, tokens_1 = tokens; _i < tokens_1.length; _i++) {
    var token = tokens_1[_i];
    if (typeof token === "string") {
      route += escapeString(encode(token));
    } else {
      var prefix = escapeString(encode(token.prefix));
      var suffix = escapeString(encode(token.suffix));
      if (token.pattern) {
        if (keys)
          keys.push(token);
        if (prefix || suffix) {
          if (token.modifier === "+" || token.modifier === "*") {
            var mod = token.modifier === "*" ? "?" : "";
            route += "(?:".concat(prefix, "((?:").concat(token.pattern, ")(?:").concat(suffix).concat(prefix, "(?:").concat(token.pattern, "))*)").concat(suffix, ")").concat(mod);
          } else {
            route += "(?:".concat(prefix, "(").concat(token.pattern, ")").concat(suffix, ")").concat(token.modifier);
          }
        } else {
          if (token.modifier === "+" || token.modifier === "*") {
            throw new TypeError('Can not repeat "'.concat(token.name, '" without a prefix and suffix'));
          }
          route += "(".concat(token.pattern, ")").concat(token.modifier);
        }
      } else {
        route += "(?:".concat(prefix).concat(suffix, ")").concat(token.modifier);
      }
    }
  }
  if (end) {
    if (!strict)
      route += "".concat(delimiterRe, "?");
    route += !options.endsWith ? "$" : "(?=".concat(endsWithRe, ")");
  } else {
    var endToken = tokens[tokens.length - 1];
    var isEndDelimited = typeof endToken === "string" ? delimiterRe.indexOf(endToken[endToken.length - 1]) > -1 : endToken === void 0;
    if (!strict) {
      route += "(?:".concat(delimiterRe, "(?=").concat(endsWithRe, "))?");
    }
    if (!isEndDelimited) {
      route += "(?=".concat(delimiterRe, "|").concat(endsWithRe, ")");
    }
  }
  return new RegExp(route, flags(options));
}
__name(tokensToRegexp, "tokensToRegexp");
function pathToRegexp(path, keys, options) {
  if (path instanceof RegExp)
    return regexpToRegexp(path, keys);
  if (Array.isArray(path))
    return arrayToRegexp(path, keys, options);
  return stringToRegexp(path, keys, options);
}
__name(pathToRegexp, "pathToRegexp");

// ../../../../../../.nvm/versions/node/v22.22.0/lib/node_modules/wrangler/templates/pages-template-worker.ts
var escapeRegex = /[.+?^${}()|[\]\\]/g;
function* executeRequest(request) {
  const requestPath = new URL(request.url).pathname;
  for (const route of [...routes].reverse()) {
    if (route.method && route.method !== request.method) {
      continue;
    }
    const routeMatcher = match(route.routePath.replace(escapeRegex, "\\$&"), {
      end: false
    });
    const mountMatcher = match(route.mountPath.replace(escapeRegex, "\\$&"), {
      end: false
    });
    const matchResult = routeMatcher(requestPath);
    const mountMatchResult = mountMatcher(requestPath);
    if (matchResult && mountMatchResult) {
      for (const handler of route.middlewares.flat()) {
        yield {
          handler,
          params: matchResult.params,
          path: mountMatchResult.path
        };
      }
    }
  }
  for (const route of routes) {
    if (route.method && route.method !== request.method) {
      continue;
    }
    const routeMatcher = match(route.routePath.replace(escapeRegex, "\\$&"), {
      end: true
    });
    const mountMatcher = match(route.mountPath.replace(escapeRegex, "\\$&"), {
      end: false
    });
    const matchResult = routeMatcher(requestPath);
    const mountMatchResult = mountMatcher(requestPath);
    if (matchResult && mountMatchResult && route.modules.length) {
      for (const handler of route.modules.flat()) {
        yield {
          handler,
          params: matchResult.params,
          path: matchResult.path
        };
      }
      break;
    }
  }
}
__name(executeRequest, "executeRequest");
var pages_template_worker_default = {
  async fetch(originalRequest, env, workerContext) {
    let request = originalRequest;
    const handlerIterator = executeRequest(request);
    let data = {};
    let isFailOpen = false;
    const next = /* @__PURE__ */ __name(async (input, init) => {
      if (input !== void 0) {
        let url = input;
        if (typeof input === "string") {
          url = new URL(input, request.url).toString();
        }
        request = new Request(url, init);
      }
      const result = handlerIterator.next();
      if (result.done === false) {
        const { handler, params, path } = result.value;
        const context = {
          request: new Request(request.clone()),
          functionPath: path,
          next,
          params,
          get data() {
            return data;
          },
          set data(value) {
            if (typeof value !== "object" || value === null) {
              throw new Error("context.data must be an object");
            }
            data = value;
          },
          env,
          waitUntil: workerContext.waitUntil.bind(workerContext),
          passThroughOnException: /* @__PURE__ */ __name(() => {
            isFailOpen = true;
          }, "passThroughOnException")
        };
        const response = await handler(context);
        if (!(response instanceof Response)) {
          throw new Error("Your Pages function should return a Response");
        }
        return cloneResponse(response);
      } else if ("ASSETS") {
        const response = await env["ASSETS"].fetch(request);
        return cloneResponse(response);
      } else {
        const response = await fetch(request);
        return cloneResponse(response);
      }
    }, "next");
    try {
      return await next();
    } catch (error) {
      if (isFailOpen) {
        const response = await env["ASSETS"].fetch(request);
        return cloneResponse(response);
      }
      throw error;
    }
  }
};
var cloneResponse = /* @__PURE__ */ __name((response) => (
  // https://fetch.spec.whatwg.org/#null-body-status
  new Response(
    [101, 204, 205, 304].includes(response.status) ? null : response.body,
    response
  )
), "cloneResponse");
export {
  pages_template_worker_default as default
};
