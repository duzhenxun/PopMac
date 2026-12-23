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

: "${R2_ACCOUNT_ID:?R2_ACCOUNT_ID is required}"
: "${R2_ACCESS_KEY_ID:?R2_ACCESS_KEY_ID is required}"
: "${R2_SECRET_ACCESS_KEY:?R2_SECRET_ACCESS_KEY is required}"
: "${R2_BUCKET_NAME:?R2_BUCKET_NAME is required}"

PUBLIC_BASE_URL="${R2_PUBLIC_BASE_URL:-https://popmac.xs25.cn}"
PUBLIC_BASE_URL="${PUBLIC_BASE_URL%/}"

if [[ -z "$VERSION" && -n "$TAG" ]]; then
  VERSION="${TAG#v}"
fi
if [[ -z "$TAG" && -n "$VERSION" ]]; then
  TAG="v${VERSION#v}"
fi
: "${VERSION:?POPMAC_VERSION or POPMAC_TAG is required}"

DMG_NAME="${POPMAC_DMG_NAME:-PopMac-${VERSION}-${ARCH}.dmg}"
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

if ! command -v aws >/dev/null 2>&1; then
  echo "==> Installing awscli via Homebrew..."
  brew install awscli
fi

ENDPOINT_URL="https://${R2_ACCOUNT_ID}.r2.cloudflarestorage.com"
export AWS_ACCESS_KEY_ID="$R2_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="$R2_SECRET_ACCESS_KEY"
export AWS_DEFAULT_REGION="auto"
# Required for AWS CLI v2.23+ compatibility with Cloudflare R2 S3 API
export AWS_REQUEST_CHECKSUM_CALCULATION="when_required"
export AWS_RESPONSE_CHECKSUM_VALIDATION="when_required"

SHA256_VALUE="$(awk '{print $1}' "$CHECKSUM_PATH" | head -n 1)"
SIZE_BYTES="$(stat -f%z "$DMG_PATH")"
PUBLISHED_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

VERSIONED_DMG_KEY="releases/${TAG}/${DMG_NAME}"
VERSIONED_SHA_KEY="releases/${TAG}/SHA256SUMS.txt"
LATEST_DMG_KEY="releases/latest/PopMac-${ARCH}.dmg"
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

echo "==> Uploading versioned release assets to R2 bucket '${R2_BUCKET_NAME}'..."
aws s3 cp "$DMG_PATH" "s3://${R2_BUCKET_NAME}/${VERSIONED_DMG_KEY}" \
  --endpoint-url "$ENDPOINT_URL" \
  --content-type "application/x-apple-diskimage" \
  --content-disposition "attachment; filename=\"${DMG_NAME}\"" \
  --cache-control "public, max-age=31536000, immutable"

aws s3 cp "$CHECKSUM_PATH" "s3://${R2_BUCKET_NAME}/${VERSIONED_SHA_KEY}" \
  --endpoint-url "$ENDPOINT_URL" \
  --content-type "text/plain; charset=utf-8" \
  --cache-control "public, max-age=31536000, immutable"

if [[ "$IS_PRERELEASE" != "true" ]]; then
  echo "==> Updating rolling 'latest' pointers on R2..."
  aws s3 cp "$DMG_PATH" "s3://${R2_BUCKET_NAME}/${LATEST_DMG_KEY}" \
    --endpoint-url "$ENDPOINT_URL" \
    --content-type "application/x-apple-diskimage" \
    --content-disposition "attachment; filename=\"${DMG_NAME}\"" \
    --cache-control "public, max-age=300"

  aws s3 cp "$CHECKSUM_PATH" "s3://${R2_BUCKET_NAME}/${LATEST_SHA_KEY}" \
    --endpoint-url "$ENDPOINT_URL" \
    --content-type "text/plain; charset=utf-8" \
    --cache-control "public, max-age=300"

  aws s3 cp "$LATEST_JSON_PATH" "s3://${R2_BUCKET_NAME}/${LATEST_JSON_KEY}" \
    --endpoint-url "$ENDPOINT_URL" \
    --content-type "application/json; charset=utf-8" \
    --cache-control "public, max-age=300"
else
  echo "==> Skipping 'latest' pointer update because ${TAG} is a pre-release."
fi

echo "==> Cloudflare R2 upload complete!"
echo "    Versioned DMG: ${PUBLIC_BASE_URL}/${VERSIONED_DMG_KEY}"
if [[ "$IS_PRERELEASE" != "true" ]]; then
  echo "    Latest DMG:    ${PUBLIC_BASE_URL}/${LATEST_DMG_KEY}"
  echo "    Latest JSON:   ${PUBLIC_BASE_URL}/${LATEST_JSON_KEY}"
fi
