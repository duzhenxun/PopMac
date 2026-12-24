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

# Bundle a helper .command script so users can fix quarantine & launch in one step
if [[ "${POPMAC_INCLUDE_FIX_SCRIPT:-1}" == "1" ]]; then
  FIX_CMD="$STAGING_DIR/Fix & Open PopMac.command"
  cat > "$FIX_CMD" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_APP="$SCRIPT_DIR/PopMac.app"
DEST_APP="/Applications/PopMac.app"

echo "=========================================="
echo "  PopMac Installer & Quarantine Fix"
echo "  PopMac 安装与解除拦截助手"
echo "=========================================="

if [[ -d "$SRC_APP" ]]; then
  echo "-> Installing PopMac.app to /Applications..."
  pkill -x PopMac 2>/dev/null || true
  rm -rf "$DEST_APP"
  cp -R "$SRC_APP" "$DEST_APP"
fi

if [[ ! -d "$DEST_APP" ]]; then
  echo "Error: /Applications/PopMac.app not found."
  echo "Please drag PopMac.app into Applications first."
  exit 1
fi

echo "-> Removing macOS quarantine attribute (xattr -cr)..."
xattr -cr "$DEST_APP"

echo "-> Launching PopMac..."
open "$DEST_APP"
echo "Done! You can now close this Terminal window."
EOF
  chmod +x "$FIX_CMD"
fi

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
