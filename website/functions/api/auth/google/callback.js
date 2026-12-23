import { getSettingsMap, isDisposableEmail, timingSafeEqual } from "../../../../lib/core.js";
import {
  appendQueryParam,
  completeOAuthLogin,
  getGoogleConfig,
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
        code_verifier: saved.verifier || "",
      }).toString(),
    });

    if (!tokenRes.ok) {
      console.error("Google token exchange failed:", tokenRes.status, await tokenRes.text().catch(() => ""));
      return fail("google_token_failed");
    }
    const tokenData = await tokenRes.json();
    if (!tokenData.access_token) return fail("google_token_failed");

    const infoRes = await fetch("https://openidconnect.googleapis.com/v1/userinfo", {
      headers: { Authorization: `Bearer ${tokenData.access_token}` },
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
        email,
      },
      profile: {
        displayName: typeof info.name === "string" ? info.name.trim().slice(0, 120) : null,
        avatarUrl: typeof info.picture === "string" && info.picture.startsWith("https://") ? info.picture.slice(0, 512) : null,
      },
      returnTo: saved.returnTo || "/",
      desktopState: saved.desktopState || "",
    });
  } catch (err) {
    console.error("Google callback error:", err);
    return fail("google_callback_failed");
  }
}
