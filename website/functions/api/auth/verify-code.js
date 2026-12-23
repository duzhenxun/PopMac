import {
  consumeRateLimit,
  errorResponse,
  getClientIp,
  getSettingsMap,
  grantCredits,
  isUserLifetimeMember,
  jsonResponse,
  makeSessionCookie,
  randomId,
  sha256Hex,
  signSessionToken,
} from "../../../lib/core.js";

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const body = await request.json().catch(() => ({}));
    const email = String(body.email || "").trim().toLowerCase();
    const code = String(body.code || "").trim();

    if (!email || !/^\d{6}$/.test(code)) {
      return errorResponse("请输入邮箱和 6 位数字验证码 / Invalid email or 6-digit code.", 400);
    }

    const now = Date.now();
    const otpRow = await env.DB.prepare(
      `SELECT id, code_hash, expires_at, attempts
       FROM email_otp_codes
       WHERE email = ? AND used_at IS NULL
       ORDER BY created_at DESC LIMIT 1`
    )
      .bind(email)
      .first();

    if (!otpRow) {
      return errorResponse("验证码不存在，请重新获取 / No active verification code found.", 400);
    }
    if (now > Number(otpRow.expires_at)) {
      return errorResponse("验证码已过期，请重新获取 / Verification code expired.", 400);
    }
    if (Number(otpRow.attempts) >= 5) {
      return errorResponse("错误次数过多，请重新获取验证码 / Too many incorrect attempts.", 429);
    }

    const expectedHash = await sha256Hex(`${email}:${code}`);
    if (expectedHash !== otpRow.code_hash) {
      await env.DB.prepare("UPDATE email_otp_codes SET attempts = attempts + 1 WHERE id = ?")
        .bind(otpRow.id)
        .run();
      return errorResponse("验证码错误 / Invalid 6-digit code.", 400);
    }

    await env.DB.prepare("UPDATE email_otp_codes SET used_at = ? WHERE id = ?")
      .bind(now, otpRow.id)
      .run();

    let user = await env.DB.prepare("SELECT * FROM users WHERE email = ? LIMIT 1")
      .bind(email)
      .first();

    let isNewUser = false;
    let bonusGranted = 0;

    if (!user) {
      isNewUser = true;
      const settings = await getSettingsMap(env.DB);
      const defaultBonus = Math.max(0, Math.floor(Number(settings.free_signup_credits ?? "2") || 0));
      const ip = getClientIp(request);
      const ipQuota = await consumeRateLimit(
        env.DB,
        `signup_bonus:ip:${ip}`,
        1,
        24 * 60 * 60 * 1000
      );
      bonusGranted = ipQuota.allowed ? defaultBonus : 0;

      const userId = randomId("usr");
      await env.DB.prepare(
        `INSERT INTO users (id, email, credit_balance, free_credits_granted, created_at, updated_at, last_login_at)
         VALUES (?, ?, 0, ?, ?, ?, ?)`
      )
        .bind(userId, email, bonusGranted, now, now, now)
        .run();

      if (bonusGranted > 0) {
        await grantCredits(env.DB, {
          userId,
          amount: bonusGranted,
          kind: "signup_bonus",
          refId: userId,
          note: `New account welcome bonus (+${bonusGranted} AI Credits)`,
        });
      }

      user = await env.DB.prepare("SELECT * FROM users WHERE id = ? LIMIT 1")
        .bind(userId)
        .first();
    } else {
      await env.DB.prepare("UPDATE users SET last_login_at = ?, updated_at = ? WHERE id = ?")
        .bind(now, now, user.id)
        .run();
    }

    const token = await signSessionToken(env.DB, env, user);
    const isHttps = request.url.startsWith("https://");
    const isLifetimeMember = await isUserLifetimeMember(env.DB, user);
    const trialRemaining = isLifetimeMember ? 0 : Math.max(0, Number(user.credit_balance ?? 0));

    return jsonResponse(
      {
        ok: true,
        isNewUser,
        bonusGranted,
        token, // Used by PopMac macOS client (stored in Keychain)
        user: {
          id: user.id,
          email: user.email,
          isLifetimeMember,
          trialRemaining,
          creditBalance: Number(user.credit_balance ?? 0),
          createdAt: Number(user.created_at),
        },
      },
      200,
      { "Set-Cookie": makeSessionCookie(token, isHttps) }
    );
  } catch (err) {
    console.error("verify-code error:", err);
    return errorResponse(err instanceof Error ? err.message : "Verification failed", 500);
  }
}
