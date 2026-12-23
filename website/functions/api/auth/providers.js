import { errorResponse, getSettingsMap, jsonResponse } from "../../../lib/core.js";
import { getGoogleConfig, getWeChatConfig } from "../../../lib/oauth.js";

export async function onRequestGet({ env }) {
  try {
    if (!env.DB) return errorResponse("D1 binding DB is not configured.", 503);
    const settings = await getSettingsMap(env.DB);
    const google = getGoogleConfig(settings, env);
    const wechat = getWeChatConfig(settings, env);

    return jsonResponse(
      {
        emailOtp: true,
        google: google.configured,
        googleClientId: google.configured ? google.clientId : "",
        wechat: false,
      },
      200,
      { "Cache-Control": "public, max-age=60" }
    );
  } catch (err) {
    return errorResponse(err instanceof Error ? err.message : "Failed to load auth providers", 500);
  }
}
