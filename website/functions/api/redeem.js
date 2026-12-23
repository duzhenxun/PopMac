import {
  consumeRateLimit,
  errorResponse,
  getAuthenticatedUser,
  getClientIp,
  grantCredits,
  jsonResponse,
  randomId,
} from "../../lib/core.js";

function normalizeCode(raw) {
  return String(raw || "")
    .trim()
    .toUpperCase()
    .replace(/\s+/g, "");
}

export async function onRequestPost({ request, env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);

    const user = await getAuthenticatedUser(request, env.DB, env);
    if (!user) {
      return errorResponse("请先使用邮箱登录再兑换激活码 / Please sign in first.", 401, {
        requiresAuth: true,
      });
    }

    const ip = getClientIp(request);
    const rate = await consumeRateLimit(env.DB, `redeem:ip:${ip}`, 20, 15 * 60 * 1000);
    if (!rate.allowed) {
      return errorResponse("尝试次数过多，请 15 分钟后再试 / Too many redeem attempts.", 429);
    }

    const body = await request.json().catch(() => ({}));
    const code = normalizeCode(body.code);
    if (!code || code.length < 6 || code.length > 64) {
      return errorResponse("请输入有效的激活码 / Please enter a valid activation code.", 400);
    }

    const row = await env.DB.prepare("SELECT * FROM redeem_codes WHERE code = ? LIMIT 1")
      .bind(code)
      .first();

    if (!row) {
      return errorResponse("激活码不存在，请核对后重试 / Activation code not found.", 404);
    }
    if (Number(row.disabled) === 1) {
      return errorResponse("该激活码已停用 / This activation code has been disabled.", 400);
    }

    const now = Date.now();
    if (row.expires_at && now > Number(row.expires_at)) {
      return errorResponse("该激活码已过期 / This activation code has expired.", 400);
    }
    if (Number(row.used_count) >= Number(row.max_uses)) {
      return errorResponse("该激活码已被使用完 / This activation code has already been redeemed.", 409);
    }

    const alreadyUsedByUser = await env.DB.prepare(
      "SELECT id FROM code_redemptions WHERE code = ? AND user_id = ? LIMIT 1"
    )
      .bind(code, user.id)
      .first();
    if (alreadyUsedByUser) {
      return errorResponse("你已兑换过该激活码 / You have already redeemed this code.", 409);
    }

    // Atomic conditional increment prevents concurrent double-redemption
    const claim = await env.DB.prepare(
      `UPDATE redeem_codes
       SET used_count = used_count + 1
       WHERE code = ?
         AND disabled = 0
         AND used_count < max_uses
         AND (expires_at IS NULL OR expires_at > ?)`
    )
      .bind(code, now)
      .run();

    if (!claim?.meta?.changes) {
      return errorResponse("激活码已被抢先使用或失效 / Code could not be redeemed.", 409);
    }

    const credits = Math.max(1, Math.floor(Number(row.credits)));
    const redemptionId = randomId("rdm");

    await env.DB.prepare(
      `INSERT INTO code_redemptions (id, code, user_id, credits_granted, redeemed_at)
       VALUES (?, ?, ?, ?, ?)`
    )
      .bind(redemptionId, code, user.id, credits, now)
      .run();

    const grant = await grantCredits(env.DB, {
      userId: user.id,
      amount: credits,
      kind: "redeem_code",
      refId: code,
      note: `Redeemed code ${code} (${row.plan_label || "pack"})`,
    });

    return jsonResponse({
      ok: true,
      code,
      planLabel: row.plan_label || "pack",
      creditsGranted: credits,
      balanceAfter: grant.balanceAfter,
      message: `兑换成功！已入账 +${credits} AI Credits，当前余额 ${grant.balanceAfter}`,
    });
  } catch (err) {
    console.error("redeem error:", err);
    return errorResponse(err instanceof Error ? err.message : "Redemption failed", 500);
  }
}
