import { getSettingsMap, timingSafeEqual } from "../../../../lib/core.js";
import {
  appendQueryParam,
  completeOAuthLogin,
  getWeChatConfig,
  makeOAuthCookie,
  readVerifiedOAuthState,
  redirectResponse,
  sanitizeReturnTo,
} from "../../../../lib/oauth.js";

export async function onRequestGet({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  let fallbackReturn = "/";

  const fail = (errCode) =>
    redirectResponse(
      new URL(appendQueryParam(fallbackReturn, "auth_error", errCode), url.origin).toString(),
      [makeOAuthCookie("", isHttps, 0)]
    );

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

    // 1. Exchange code for access_token & openid / unionid
    const tokenUrl =
      `https://api.weixin.qq.com/sns/oauth2/access_token` +
      `?appid=${encodeURIComponent(wx.appId)}` +
      `&secret=${encodeURIComponent(wx.appSecret)}` +
      `&code=${encodeURIComponent(code)}` +
      `&grant_type=authorization_code`;

    const tokenRes = await fetch(tokenUrl);
    if (!tokenRes.ok) return fail("wechat_token_failed");
    const tokenData = await tokenRes.json();
    if (tokenData.errcode || !tokenData.openid || !tokenData.access_token) {
      console.error("WeChat access_token error:", tokenData);
      return fail("wechat_token_failed");
    }

    const openId = String(tokenData.openid);
    const unionId = tokenData.unionid ? String(tokenData.unionid) : null;

    // 2. Fetch WeChat user nickname & avatar
    let nickname = `微信用户_${openId.slice(-6)}`;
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
        email: syntheticEmail,
      },
      profile: {
        displayName: nickname,
        avatarUrl,
      },
      returnTo: saved.returnTo || "/",
      desktopState: saved.desktopState || "",
    });
  } catch (err) {
    console.error("WeChat callback error:", err);
    return fail("wechat_callback_failed");
  }
}
