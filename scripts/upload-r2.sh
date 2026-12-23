#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"

TAG="${POPMAC_TAG:-}"
VERSION="${POPMAC_VERSION:-}"
BUILD_NUMBER="${POPMAC_BUILD_NUMBER:-1}"
ARCH="${POPMAC_ARCH:-universal}"
IS_PRERELEASE="${POPMAC_IS_PRERELEASE:-false}"
IS_NOTARIZED="${POPMAC_IS_NOTARIZED:-false}"
GITHUB_REPO="${GITHUB_REPOSITORY:-duzhenxun/PopMac}"

ACCOUNT_ID="${R2_ACCOUNT_ID:-${CLOUDFLARE_ACCOUNT_ID:-}}"
BUCKET_NAME="${R2_BUCKET_NAME:-}"

: "${ACCOUNT_ID:?R2_ACCOUNT_ID (or CLOUDFLARE_ACCOUNT_ID) is required}"
: "${BUCKET_NAME:?R2_BUCKET_NAME is required}"

UPLOAD_MODE=""
if [[ -n "${R2_ACCESS_KEY_ID:-}" && -n "${R2_SECRET_ACCESS_KEY:-}" ]]; then
  UPLOAD_MODE="s3"
elif [[ -n "${CLOUDFLARE_API_TOKEN:-}" ]]; then
  UPLOAD_MODE="wrangler"
else
  echo "Error: Provide either CLOUDFLARE_API_TOKEN or (R2_ACCESS_KEY_ID + R2_SECRET_ACCESS_KEY)."
  exit 1
fi

PUBLIC_BASE_URL="${R2_PUBLIC_BASE_URL:-https://popmac.app}"
PUBLIC_BASE_URL="${PUBLIC_BASE_URL%/}"

if [[ -z "$VERSION" && -n "$TAG" ]]; then
  VERSION="${TAG#v}"
fi
if [[ -z "$TAG" && -n "$VERSION" ]]; then
  TAG="v${VERSION#v}"
fi
: "${VERSION:?POPMAC_VERSION or POPMAC_TAG is required}"

if [[ "$ARCH" == "universal" ]]; then
  DEFAULT_DMG_NAME="PopMac-${VERSION}.dmg"
  LATEST_DMG_KEY="releases/latest/PopMac.dmg"
else
  DEFAULT_DMG_NAME="PopMac-${VERSION}-${ARCH}.dmg"
  LATEST_DMG_KEY="releases/latest/PopMac-${ARCH}.dmg"
fi
DMG_NAME="${POPMAC_DMG_NAME:-$DEFAULT_DMG_NAME}"
DMG_PATH="${1:-$BUILD_DIR/$DMG_NAME}"
CHECKSUM_PATH="$BUILD_DIR/SHA256SUMS.txt"

if [[ ! -f "$DMG_PATH" ]]; then
  echo "Error: DMG not found at $DMG_PATH"
  exit 1
fi

if [[ ! -f "$CHECKSUM_PATH" ]]; then
  (
    cd "$(dirname "$DMG_PATH")"
    shasum -a 256 "$(basename "$DMG_PATH")" > "$CHECKSUM_PATH"
  )
fi

if [[ "$UPLOAD_MODE" == "s3" ]]; then
  if ! command -v aws >/dev/null 2>&1; then
    echo "==> Installing awscli via Homebrew..."
    brew install awscli
  fi
  ENDPOINT_URL="https://${ACCOUNT_ID}.r2.cloudflarestorage.com"
  export AWS_ACCESS_KEY_ID="$R2_ACCESS_KEY_ID"
  export AWS_SECRET_ACCESS_KEY="$R2_SECRET_ACCESS_KEY"
  export AWS_DEFAULT_REGION="auto"
  # Required for AWS CLI v2.23+ compatibility with Cloudflare R2 S3 API
  export AWS_REQUEST_CHECKSUM_CALCULATION="when_required"
  export AWS_RESPONSE_CHECKSUM_VALIDATION="when_required"
else
  export CLOUDFLARE_ACCOUNT_ID="$ACCOUNT_ID"
  export CLOUDFLARE_API_TOKEN
  if command -v wrangler >/dev/null 2>&1; then
    WRANGLER_CMD=(wrangler)
  else
    WRANGLER_CMD=(npx --yes wrangler@4)
  fi
fi

upload_object() {
  local local_file="$1"
  local remote_key="$2"
  local content_type="$3"
  local cache_control="$4"
  local content_disposition="${5:-}"

  if [[ "$UPLOAD_MODE" == "s3" ]]; then
    if [[ -n "$content_disposition" ]]; then
      aws s3 cp "$local_file" "s3://${BUCKET_NAME}/${remote_key}" \
        --endpoint-url "$ENDPOINT_URL" \
        --content-type "$content_type" \
        --content-disposition "$content_disposition" \
        --cache-control "$cache_control"
    else
      aws s3 cp "$local_file" "s3://${BUCKET_NAME}/${remote_key}" \
        --endpoint-url "$ENDPOINT_URL" \
        --content-type "$content_type" \
        --cache-control "$cache_control"
    fi
  else
    if [[ -n "$content_disposition" ]]; then
      "${WRANGLER_CMD[@]}" r2 object put "${BUCKET_NAME}/${remote_key}" \
        --file "$local_file" \
        --remote \
        --content-type "$content_type" \
        --content-disposition "$content_disposition" \
        --cache-control "$cache_control"
    else
      "${WRANGLER_CMD[@]}" r2 object put "${BUCKET_NAME}/${remote_key}" \
        --file "$local_file" \
        --remote \
        --content-type "$content_type" \
        --cache-control "$cache_control"
    fi
  fi
}

SHA256_VALUE="$(awk '{print $1}' "$CHECKSUM_PATH" | head -n 1)"
SIZE_BYTES="$(stat -f%z "$DMG_PATH")"
PUBLISHED_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

VERSIONED_DMG_KEY="releases/${TAG}/${DMG_NAME}"
VERSIONED_SHA_KEY="releases/${TAG}/SHA256SUMS.txt"
LATEST_SHA_KEY="releases/latest/SHA256SUMS.txt"
LATEST_JSON_KEY="releases/latest.json"

LATEST_JSON_PATH="$BUILD_DIR/latest.json"
python3 - "$LATEST_JSON_PATH" <<PY
import json, sys

payload = {
    "version": "${VERSION}",
    "tag": "${TAG}",
    "build": "${BUILD_NUMBER}",
    "arch": "${ARCH}",
    "prerelease": "${IS_PRERELEASE}" == "true",
    "notarized": "${IS_NOTARIZED}" == "true",
    "publishedAt": "${PUBLISHED_AT}",
    "fileName": "${DMG_NAME}",
    "sizeBytes": int("${SIZE_BYTES}"),
    "sha256": "${SHA256_VALUE}",
    "downloadUrl": "${PUBLIC_BASE_URL}/${VERSIONED_DMG_KEY}",
    "latestDownloadUrl": "${PUBLIC_BASE_URL}/${LATEST_DMG_KEY}",
    "checksumUrl": "${PUBLIC_BASE_URL}/${VERSIONED_SHA_KEY}",
    "githubReleaseUrl": "https://github.com/${GITHUB_REPO}/releases/tag/${TAG}",
}

with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(payload, f, indent=2)
    f.write("\n")
PY

echo "==> Uploading versioned release assets to R2 bucket '${BUCKET_NAME}' (mode=${UPLOAD_MODE})..."
upload_object "$DMG_PATH" "$VERSIONED_DMG_KEY" \
  "application/x-apple-diskimage" \
  "public, max-age=31536000, immutable" \
  "attachment; filename=\"${DMG_NAME}\""

upload_object "$CHECKSUM_PATH" "$VERSIONED_SHA_KEY" \
  "text/plain; charset=utf-8" \
  "public, max-age=31536000, immutable"

if [[ "$IS_PRERELEASE" != "true" ]]; then
  echo "==> Updating rolling 'latest' pointers on R2..."
  upload_object "$DMG_PATH" "$LATEST_DMG_KEY" \
    "application/x-apple-diskimage" \
    "public, max-age=300" \
    "attachment; filename=\"${DMG_NAME}\""

  if [[ "$ARCH" == "universal" ]]; then
    upload_object "$DMG_PATH" "releases/latest/PopMac-universal.dmg" \
      "application/x-apple-diskimage" \
      "public, max-age=300" \
      "attachment; filename=\"${DMG_NAME}\""
  fi

  upload_object "$CHECKSUM_PATH" "$LATEST_SHA_KEY" \
    "text/plain; charset=utf-8" \
    "public, max-age=300"

  upload_object "$LATEST_JSON_PATH" "$LATEST_JSON_KEY" \
    "application/json; charset=utf-8" \
    "public, max-age=300"
else
  echo "==> Skipping 'latest' pointer update because ${TAG} is a pre-release."
fi

echo "==> Cloudflare R2 upload complete!"
echo "    Versioned DMG: ${PUBLIC_BASE_URL}/${VERSIONED_DMG_KEY}"
if [[ "$IS_PRERELEASE" != "true" ]]; then
  echo "    Latest DMG:    ${PUBLIC_BASE_URL}/${LATEST_DMG_KEY}"
  echo "    Latest JSON:   ${PUBLIC_BASE_URL}/${LATEST_JSON_KEY}"
fi
