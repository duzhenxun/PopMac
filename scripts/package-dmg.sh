#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="PopMac"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="${1:-$BUILD_DIR/$APP_NAME.app}"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "Error: App bundle not found at $APP_BUNDLE"
  exit 1
fi

INFO_PLIST="$APP_BUNDLE/Contents/Info.plist"
PLIST_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO_PLIST" 2>/dev/null || echo "0.0.1")"
APP_VERSION="${POPMAC_VERSION:-$PLIST_VERSION}"
APP_VERSION="${APP_VERSION#v}"
ARCH_SUFFIX="${POPMAC_ARCH:-$(uname -m)}"

if [[ "$ARCH_SUFFIX" == "universal" ]]; then
  DMG_NAME="${APP_NAME}-${APP_VERSION}.dmg"
else
  DMG_NAME="${APP_NAME}-${APP_VERSION}-${ARCH_SUFFIX}.dmg"
fi
DMG_PATH="$BUILD_DIR/$DMG_NAME"
CHECKSUM_PATH="$BUILD_DIR/SHA256SUMS.txt"
STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/popmac-dmg.XXXXXX")"

cleanup() {
  rm -rf "$STAGING_DIR"
}
trap cleanup EXIT

echo "==> Staging $DMG_NAME..."
cp -R "$APP_BUNDLE" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"

# Bundle a plain-text first-launch instruction file inside the DMG
cat > "$STAGING_DIR/First-Launch-Help.txt" <<'EOF'
PopMac - First Launch Guide / 首次安装打开说明
==================================================

1. Drag PopMac.app into the Applications folder.
   将 PopMac.app 拖入 Applications（应用程序）文件夹。

2. If macOS says Apple cannot verify "PopMac", open Terminal and run:
   若首次打开提示“无法验证 PopMac”，请打开「终端」运行下方一行命令即可打开：

   xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app

Official Website / 官网：https://popmac.app
EOF

rm -f "$DMG_PATH"
echo "==> Creating compressed DMG at $DMG_PATH..."
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$DMG_PATH"

SIGN_ID="${POPMAC_SIGN_ID:-}"
if [[ -n "$SIGN_ID" && "$SIGN_ID" != "-" ]]; then
  echo "==> Signing DMG with identity: $SIGN_ID"
  codesign --force --timestamp --sign "$SIGN_ID" "$DMG_PATH"
fi

echo "==> Verifying DMG integrity..."
hdiutil verify "$DMG_PATH"

echo "==> Generating SHA-256 checksum..."
(
  cd "$BUILD_DIR"
  shasum -a 256 "$DMG_NAME" > "$(basename "$CHECKSUM_PATH")"
)

echo "==> DMG ready: $DMG_PATH"
cat "$CHECKSUM_PATH"
