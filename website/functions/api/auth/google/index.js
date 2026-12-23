import { getSettingsMap } from "../../../../lib/core.js";
import {
  appendQueryParam,
  generatePkcePair,
  getGoogleConfig,
  makeOAuthCookie,
  randomBase64Url,
  redirectResponse,
  sanitizeReturnTo,
  signOAuthState,
} from "../../../../lib/oauth.js";

export async function onRequestGet({ request, env }) {
  const url = new URL(request.url);
  const isHttps = url.protocol === "https:";
  const desktopState = String(url.searchParams.get("desktop_state") || "").trim();
  const returnTo = desktopState
    ? `/auth/desktop/?state=${encodeURIComponent(desktopState)}`
    : sanitizeReturnTo(url.searchParams.get("returnTo"));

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
      desktopState,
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
