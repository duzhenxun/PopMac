import {
  consumeRateLimit,
  errorResponse,
  generate6DigitCode,
  getClientIp,
  getSettingsMap,
  isDisposableEmail,
  jsonResponse,
  randomId,
  setSetting,
  sha256Hex,
} from "../../../lib/core.js";

export async function onRequestPost({ request, env, waitUntil }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const body = await request.json().catch(() => ({}));
    const email = String(body.email || "").trim().toLowerCase();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return errorResponse("请输入有效的邮箱地址 / Please enter a valid email address.", 400);
    }

    if (isDisposableEmail(email)) {
      return errorResponse(
        "暂不支持一次性临时邮箱，请使用常用邮箱登录 / Disposable email addresses are not supported.",
        400
      );
    }

    const ip = getClientIp(request);
    const now = Date.now();
    const [ipLimit, recent, settings] = await Promise.all([
      consumeRateLimit(env.DB, `otp:ip:${ip}`, 10, 60 * 60 * 1000),
      env.DB.prepare(
        "SELECT created_at FROM email_otp_codes WHERE email = ? ORDER BY created_at DESC LIMIT 1"
      )
        .bind(email)
        .first(),
      getSettingsMap(env.DB),
    ]);

    if (!ipLimit.allowed) {
      return errorResponse("请求过于频繁，请稍后再试 / Too many requests from your IP.", 429);
    }

    if (recent && now - Number(recent.created_at) < 45 * 1000) {
      return errorResponse("验证码已发送，请等待 45 秒后再试 / Please wait 45 seconds before requesting another code.", 429);
    }

    const code = generate6DigitCode();
    const codeHash = await sha256Hex(`${email}:${code}`);
    const expiresAt = now + 10 * 60 * 1000;

    await env.DB.prepare(
      `INSERT INTO email_otp_codes (id, email, code_hash, expires_at, attempts, created_at)
       VALUES (?, ?, ?, ?, 0, ?)`
    )
      .bind(randomId("otp"), email, codeHash, expiresAt, now)
      .run();

    const resendKey = (settings.resend_api_key || env.RESEND_API_KEY || "").trim();
    const fromEmail = (settings.resend_from_email || "PopMac <noreply@popmac.app>").trim();

    if (resendKey) {
      const sendTask = (async () => {
        try {
          const mailRes = await fetch("https://api.resend.com/emails", {
            method: "POST",
            headers: {
              Authorization: `Bearer ${resendKey}`,
              "Content-Type": "application/json",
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
              `,
            }),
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
        message: "6 位验证码已发送至你的邮箱（通常 3–10 秒送达）",
      });
    }

    // Fallback when Resend is not configured yet: save debug OTP in app_settings for /admin inspection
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
      ...(isLocal ? { devCode: code } : {}),
      message: isLocal
        ? `本地开发未配 Resend，测试验证码为 ${code}`
        : "尚未在 /admin 配置 Resend 密钥（管理员可在 /admin 后台查看调试验证码）",
    });
  } catch (err) {
    console.error("send-code error:", err);
    return errorResponse(err instanceof Error ? err.message : "Failed to send verification code", 500);
  }
}
