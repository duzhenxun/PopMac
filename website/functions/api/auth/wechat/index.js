import { getSettingsMap } from "../../../../lib/core.js";
import {
  appendQueryParam,
  getWeChatConfig,
  makeOAuthCookie,
  randomBase64Url,
  redirectResponse,
  sanitizeReturnTo,
  signOAuthState,
} from "../../../../lib/oauth.js";

/**
 * WeChat Open Platform Website QR Connect OAuth2 entry
 * Docs: https://developers.weixin.qq.com/doc/oplatform/Website_App/WeChat_Login/Wechat_Login.html
 */
export async function onRequestGet({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  const desktopState = String(url.searchParams.get("desktop_state") || "").trim();
  const returnTo = desktopState
    ? `/auth/desktop/?state=${encodeURIComponent(desktopState)}`
    : sanitizeReturnTo(url.searchParams.get("returnTo"));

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
      desktopState,
    });

    const wxUrl =
      `https://open.weixin.qq.com/connect/qrconnect` +
      `?appid=${encodeURIComponent(wx.appId)}` +
      `&redirect_uri=${encodeURIComponent(redirectUri)}` +
      `&response_type=code` +
      `&scope=snsapi_login` +
      `&state=${encodeURIComponent(state)}` +
      `#wechat_redirect`;

    return redirectResponse(wxUrl, [makeOAuthCookie(cookieVal, isHttps, 600)]);
  } catch (err) {
    console.error("WeChat OAuth start error:", err);
    const target = new URL(appendQueryParam(returnTo, "auth_error", "wechat_start_failed"), url.origin);
    return redirectResponse(target.toString());
  }
}
