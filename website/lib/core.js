/**
 * PopMac Cloud Backend Core Library (Cloudflare Pages Functions + D1)
 * Modeled after tryrealshot.com's proven email OTP, Credits ledger & MoR payment stack.
 */

export const SESSION_COOKIE_NAME = "pm_session";
export const SESSION_TTL_SECONDS = 60 * 60 * 24 * 365; // 365 days

export const DEFAULT_SETTINGS = {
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
  payment_mode: "mock", // 'mock' | 'creem' | 'lemonsqueezy'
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
  ai_upstream_model: "deepseek-chat",
};

const DISPOSABLE_DOMAINS = new Set([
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
  "throwawaymail.com",
]);

const ALPHABET = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ";

export function randomId(prefix, length = 12) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let out = "";
  for (let i = 0; i < length; i++) {
    out += ALPHABET[bytes[i] % ALPHABET.length];
  }
  return prefix ? `${prefix}_${out}` : out;
}

export function generate6DigitCode() {
  const buf = new Uint32Array(1);
  crypto.getRandomValues(buf);
  return String(100000 + (buf[0] % 900000));
}

export async function sha256Hex(text) {
  const data = new TextEncoder().encode(text);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export async function hmacSha256Hex(secret, message) {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(message));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function timingSafeEqual(a, b) {
  if (typeof a !== "string" || typeof b !== "string" || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

export function jsonResponse(data, status = 200, extraHeaders = {}) {
  const headers = new Headers({
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store, private",
    ...extraHeaders,
  });
  return new Response(JSON.stringify(data), { status, headers });
}

export function errorResponse(message, status = 400, extra = {}) {
  return jsonResponse({ error: message, ...extra }, status);
}

export function getClientIp(request) {
  return (
    request.headers.get("cf-connecting-ip") ||
    request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ||
    "127.0.0.1"
  );
}

export function isDisposableEmail(email) {
  const domain = (email.split("@")[1] || "").toLowerCase().trim();
  return DISPOSABLE_DOMAINS.has(domain);
}

export function maskSecret(val) {
  if (!val || !String(val).trim()) return "";
  const trimmed = String(val).trim();
  if (trimmed.length <= 6) return "••••••";
  return `${trimmed.slice(0, 6)}••••••`;
}

export function parseCookies(request) {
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

export function makeSessionCookie(token, isHttps) {
  const parts = [
    `${SESSION_COOKIE_NAME}=${encodeURIComponent(token)}`,
    "Path=/",
    "HttpOnly",
    "SameSite=Lax",
    `Max-Age=${SESSION_TTL_SECONDS}`,
  ];
  if (isHttps) parts.push("Secure");
  return parts.join("; ");
}

export function makeClearSessionCookie(isHttps) {
  const parts = [
    `${SESSION_COOKIE_NAME}=`,
    "Path=/",
    "HttpOnly",
    "SameSite=Lax",
    "Max-Age=0",
    "Expires=Thu, 01 Jan 1970 00:00:00 GMT",
  ];
  if (isHttps) parts.push("Secure");
  return parts.join("; ");
}

// MARK: - Settings & Rate Limiting

export async function getSettingsMap(db) {
  const { results } = await db.prepare("SELECT key, value FROM app_settings").all();
  const map = { ...DEFAULT_SETTINGS };
  for (const row of results || []) {
    if (row && typeof row.key === "string") {
      map[row.key] = String(row.value ?? "");
    }
  }
  return map;
}

export async function setSetting(db, key, value) {
  const now = Date.now();
  await db
    .prepare(
      `INSERT INTO app_settings (key, value, updated_at) VALUES (?, ?, ?)
       ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at`
    )
    .bind(key, String(value), now)
    .run();
}

export async function consumeRateLimit(db, bucketKey, maxCount, windowMs) {
  const now = Date.now();
  const row = await db
    .prepare("SELECT count, window_start FROM rate_limits WHERE bucket_key = ? LIMIT 1")
    .bind(bucketKey)
    .first();

  if (!row || now - Number(row.window_start) >= windowMs) {
    await db
      .prepare(
        `INSERT INTO rate_limits (bucket_key, count, window_start, updated_at)
         VALUES (?, 1, ?, ?)
         ON CONFLICT(bucket_key) DO UPDATE SET count = 1, window_start = excluded.window_start, updated_at = excluded.updated_at`
      )
      .bind(bucketKey, now, now)
      .run();
    return { allowed: true, remaining: Math.max(0, maxCount - 1) };
  }

  const nextCount = Number(row.count) + 1;
  if (nextCount > maxCount) {
    return { allowed: false, remaining: 0 };
  }

  await db
    .prepare("UPDATE rate_limits SET count = ?, updated_at = ? WHERE bucket_key = ?")
    .bind(nextCount, now, bucketKey)
    .run();
  return { allowed: true, remaining: Math.max(0, maxCount - nextCount) };
}

// MARK: - Persistent HMAC Session (Web Cookie + macOS Bearer Token)

let cachedSessionSecret = null;

export async function getPersistentSessionSecret(db, env) {
  if (cachedSessionSecret) return cachedSessionSecret;

  const existing = await db
    .prepare("SELECT value FROM app_settings WHERE key = 'session_signing_secret' LIMIT 1")
    .first();

  if (existing?.value && String(existing.value).trim().length >= 16) {
    cachedSessionSecret = String(existing.value).trim();
    return cachedSessionSecret;
  }

  const generated = randomId("pm_sess", 40);
  await db
    .prepare("INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES ('session_signing_secret', ?, ?)")
    .bind(generated, Date.now())
    .run();

  const row = await db
    .prepare("SELECT value FROM app_settings WHERE key = 'session_signing_secret' LIMIT 1")
    .first();
  cachedSessionSecret = String(row?.value || generated || env?.ADMIN_PASSCODE || "popmac-secret-v1").trim();
  return cachedSessionSecret;
}

export async function signSessionToken(db, env, user) {
  const secret = await getPersistentSessionSecret(db, env);
  const exp = Date.now() + SESSION_TTL_SECONDS * 1000;
  const payload = { userId: user.id, email: user.email, exp };
  const encoded = btoa(JSON.stringify(payload));
  const sig = await hmacSha256Hex(secret, encoded);
  return `${encoded}.${sig}`;
}

export async function verifySessionToken(db, env, token) {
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

export function extractAuthToken(request) {
  const auth = request.headers.get("authorization") || "";
  if (auth.toLowerCase().startsWith("bearer ")) {
    const bearer = auth.slice(7).trim();
    if (bearer) return bearer;
  }
  const cookies = parseCookies(request);
  return cookies[SESSION_COOKIE_NAME] || null;
}

export async function getAuthenticatedUser(request, db, env) {
  const token = extractAuthToken(request);
  if (!token) return null;
  const payload = await verifySessionToken(db, env, token);
  if (!payload) return null;
  const user = await db
    .prepare("SELECT * FROM users WHERE id = ? LIMIT 1")
    .bind(payload.userId)
    .first();
  return user || null;
}

// MARK: - Credits Atomic Ledger

export async function grantCredits(db, { userId, amount, kind, refId = null, note = "" }) {
  const delta = Math.max(0, Math.floor(Number(amount || 0)));
  if (!userId || delta <= 0) return { granted: false, balanceAfter: 0 };

  if (kind === "purchase" && refId) {
    const dup = await db
      .prepare("SELECT id FROM credit_ledger WHERE kind = 'purchase' AND ref_id = ? LIMIT 1")
      .bind(refId)
      .first();
    if (dup) {
      const cur = await db
        .prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1")
        .bind(userId)
        .first();
      return { granted: false, balanceAfter: Number(cur?.credit_balance ?? 0) };
    }
  }

  const now = Date.now();
  await db
    .prepare("UPDATE users SET credit_balance = credit_balance + ?, updated_at = ? WHERE id = ?")
    .bind(delta, now, userId)
    .run();

  const updated = await db
    .prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1")
    .bind(userId)
    .first();
  const balanceAfter = Number(updated?.credit_balance ?? 0);

  await db
    .prepare(
      `INSERT INTO credit_ledger (id, user_id, delta, balance_after, kind, ref_id, note, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
    )
    .bind(randomId("led"), userId, delta, balanceAfter, kind, refId, note, now)
    .run();

  return { granted: true, balanceAfter };
}

export async function deductCredits(db, { userId, amount, kind, refId = null, note = "" }) {
  const cost = Math.max(1, Math.floor(Number(amount || 0)));
  const now = Date.now();

  const result = await db
    .prepare(
      `UPDATE users
       SET credit_balance = credit_balance - ?, updated_at = ?
       WHERE id = ? AND credit_balance >= ?`
    )
    .bind(cost, now, userId, cost)
    .run();

  const cur = await db
    .prepare("SELECT credit_balance FROM users WHERE id = ? LIMIT 1")
    .bind(userId)
    .first();
  const balanceAfter = Number(cur?.credit_balance ?? 0);

  if (!result?.meta?.changes) {
    return { ok: false, balanceAfter };
  }

  await db
    .prepare(
      `INSERT INTO credit_ledger (id, user_id, delta, balance_after, kind, ref_id, note, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
    )
    .bind(randomId("led"), userId, -cost, balanceAfter, kind, refId, note, now)
    .run();

  return { ok: true, balanceAfter };
}

export function buildPlansFromSettings(settings) {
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
      checkoutTarget: (settings.mor_checkout_url_lite || "").trim(),
    },
    starter: {
      id: "starter",
      name: "Starter",
      priceUsd: starterPrice,
      amountCents: Math.round(starterPrice * 100),
      credits: starterCredits,
      productType: `popmac_credits_${starterCredits}_starter`,
      checkoutTarget: (settings.mor_checkout_url_starter || "").trim(),
    },
    pro: {
      id: "pro",
      name: "Pro",
      priceUsd: proPrice,
      amountCents: Math.round(proPrice * 100),
      credits: proCredits,
      productType: `popmac_credits_${proCredits}_pro`,
      checkoutTarget: (settings.mor_checkout_url_pro || "").trim(),
    },
  };
}
