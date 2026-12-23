import { jsonResponse, makeClearSessionCookie } from "../../../lib/core.js";

export async function onRequestPost({ request }) {
  const isHttps = request.url.startsWith("https://");
  return jsonResponse(
    { ok: true },
    200,
    { "Set-Cookie": makeClearSessionCookie(isHttps) }
  );
}
