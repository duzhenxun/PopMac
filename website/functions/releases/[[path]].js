/**
 * Cloudflare Pages Function: /releases/*
 *
 * Streams PopMac release artifacts directly from the bound Cloudflare R2 bucket
 * (`RELEASES_BUCKET`) under https://popmac.xs25.cn/releases/* with full HTTP
 * Range (resumable DMG download), HEAD, ETag/304, and Cache-Control support.
 */

function sanitizeKey(pathParam) {
  const segments = Array.isArray(pathParam) ? pathParam : [pathParam];
  const cleaned = [];
  for (const seg of segments) {
    if (!seg || seg === "." || seg === ".." || seg.includes("\\")) {
      return null;
    }
    cleaned.push(decodeURIComponent(seg));
  }
  if (cleaned.length === 0) return null;
  return `releases/${cleaned.join("/")}`;
}

function guessContentType(key) {
  const lower = key.toLowerCase();
  if (lower.endsWith(".dmg")) return "application/x-apple-diskimage";
  if (lower.endsWith(".zip")) return "application/zip";
  if (lower.endsWith(".pkg")) return "application/octet-stream";
  if (lower.endsWith(".json")) return "application/json; charset=utf-8";
  if (lower.endsWith(".txt")) return "text/plain; charset=utf-8";
  return "application/octet-stream";
}

function defaultCacheControl(key) {
  if (key.startsWith("releases/latest/") || key === "releases/latest.json") {
    return "public, max-age=300";
  }
  return "public, max-age=31536000, immutable";
}

function applyCommonHeaders(headers, key, object) {
  if (typeof object.writeHttpMetadata === "function") {
    object.writeHttpMetadata(headers);
  }
  if (!headers.has("Content-Type")) {
    headers.set("Content-Type", guessContentType(key));
  }
  if (!headers.has("Cache-Control")) {
    headers.set("Cache-Control", defaultCacheControl(key));
  }
  if (key.toLowerCase().endsWith(".dmg") && !headers.has("Content-Disposition")) {
    const fileName = key.split("/").pop() || "PopMac.dmg";
    headers.set("Content-Disposition", `attachment; filename="${fileName}"`);
  }
  if (key.toLowerCase().endsWith(".json") || key.toLowerCase().endsWith(".txt")) {
    headers.set("Access-Control-Allow-Origin", "*");
    headers.set("Access-Control-Allow-Methods", "GET, HEAD, OPTIONS");
  }
  headers.set("ETag", object.httpEtag);
  headers.set("Accept-Ranges", "bytes");
  headers.set("X-Content-Type-Options", "nosniff");
}

export async function onRequestOptions() {
  return new Response(null, {
    status: 204,
    headers: {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
      "Access-Control-Max-Age": "86400",
    },
  });
}

export async function onRequestHead({ env, params }) {
  if (!env.RELEASES_BUCKET) {
    return new Response("R2 binding RELEASES_BUCKET is not configured.", { status: 503 });
  }
  const key = sanitizeKey(params.path);
  if (!key) {
    return new Response("Invalid release path.", { status: 400 });
  }

  const object = await env.RELEASES_BUCKET.head(key);
  if (!object) {
    return new Response("Release file not found.", { status: 404 });
  }

  const headers = new Headers();
  applyCommonHeaders(headers, key, object);
  headers.set("Content-Length", String(object.size));
  return new Response(null, { status: 200, headers });
}

export async function onRequestGet({ request, env, params }) {
  if (!env.RELEASES_BUCKET) {
    return new Response(
      JSON.stringify({
        error: "R2 bucket binding `RELEASES_BUCKET` is not configured in Cloudflare Pages.",
      }),
      {
        status: 503,
        headers: { "Content-Type": "application/json; charset=utf-8" },
      }
    );
  }

  const key = sanitizeKey(params.path);
  if (!key) {
    return new Response("Invalid release path.", { status: 400 });
  }

  const hasRangeHeader = request.headers.has("range");
  const object = await env.RELEASES_BUCKET.get(key, {
    range: request.headers,
    onlyIf: request.headers,
  });

  if (object === null) {
    return new Response("Release file not found.", { status: 404 });
  }

  const headers = new Headers();
  applyCommonHeaders(headers, key, object);

  // Conditional request matched (If-None-Match / If-Modified-Since)
  if (!("body" in object) || object.body === null) {
    return new Response(null, { status: 304, headers });
  }

  if (hasRangeHeader && object.range) {
    const offset =
      "offset" in object.range && typeof object.range.offset === "number"
        ? object.range.offset
        : Math.max(0, object.size - (object.range.suffix ?? 0));
    const length =
      "length" in object.range && typeof object.range.length === "number"
        ? object.range.length
        : object.size - offset;
    const end = Math.min(object.size - 1, offset + length - 1);

    if (length <= 0 || offset >= object.size) {
      headers.set("Content-Range", `bytes */${object.size}`);
      return new Response("Range Not Satisfiable", { status: 416, headers });
    }

    headers.set("Content-Range", `bytes ${offset}-${end}/${object.size}`);
    headers.set("Content-Length", String(end - offset + 1));
    return new Response(object.body, { status: 206, headers });
  }

  headers.set("Content-Length", String(object.size));
  return new Response(object.body, { status: 200, headers });
}
