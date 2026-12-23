#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="${1:-release}"
APP_NAME="PopMac"
BUNDLE_ID="com.popmac.app"
APP_VERSION="${POPMAC_VERSION:-0.0.1}"
APP_VERSION="${APP_VERSION#v}"
BUILD_NUMBER="${POPMAC_BUILD_NUMBER:-1}"
TARGET_ARCH="${POPMAC_ARCH:-native}"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RES_DIR="$CONTENTS/Resources"

ARCH_ARGS=()
case "$TARGET_ARCH" in
  native|"")
    ;;
  universal)
    ARCH_ARGS=(--arch arm64 --arch x86_64)
    ;;
  arm64|x86_64)
    ARCH_ARGS=(--arch "$TARGET_ARCH")
    ;;
  *)
    echo "Error: unsupported POPMAC_ARCH '$TARGET_ARCH' (expected: native, universal, arm64, x86_64)"
    exit 1
    ;;
esac

echo "==> Building $APP_NAME ($CONFIG, version=$APP_VERSION, build=$BUILD_NUMBER, arch=$TARGET_ARCH)..."
cd "$ROOT_DIR"
if [[ ${#ARCH_ARGS[@]} -gt 0 ]]; then
  swift build -c "$CONFIG" "${ARCH_ARGS[@]}"
  BIN_PATH="$(swift build -c "$CONFIG" "${ARCH_ARGS[@]}" --show-bin-path)/$APP_NAME"
else
  swift build -c "$CONFIG"
  BIN_PATH="$(swift build -c "$CONFIG" --show-bin-path)/$APP_NAME"
fi

if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: compiled binary not found at $BIN_PATH"
  exit 1
fi

echo "==> Assembling $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

# Generate unified PopMac emerald macOS AppIcon (.icns) — "P" + Pop Sparkle monogram
ICON_ICNS="$RES_DIR/AppIcon.icns"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

swift - "$ICONSET_DIR" <<'SWIFT'
import AppKit
import CoreGraphics
import Foundation

let outDir = CommandLine.arguments[1]
let sizes: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

func makeSparklePath(center: CGPoint, radius r: CGFloat, innerRatio: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let c = r * innerRatio
    p.move(to: CGPoint(x: center.x, y: center.y - r))
    p.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + c, y: center.y - c))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x + c, y: center.y + c))
    p.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - c, y: center.y + c))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x - c, y: center.y - c))
    p.closeSubpath()
    return p
}

for (name, px) in sizes {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(px),
        pixelsHigh: Int(px),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = nsCtx
    let ctx = nsCtx.cgContext
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let rect = CGRect(x: 0, y: 0, width: px, height: px)
    let inset = px * 0.088
    let bgRect = rect.insetBy(dx: inset, dy: inset)
    let cornerR = bgRect.width * 0.228
    let squircle = NSBezierPath(roundedRect: bgRect, xRadius: cornerR, yRadius: cornerR)

    // 1. Signature PopMac emerald gradient squircle (with subtle depth shadow)
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -px * 0.018),
        blur: px * 0.035,
        color: NSColor(calibratedRed: 0.0, green: 0.25, blue: 0.15, alpha: 0.28).cgColor
    )
    NSColor(calibratedRed: 0.01, green: 0.68, blue: 0.43, alpha: 1.0).setFill()
    squircle.fill()
    ctx.restoreGState()

    ctx.saveGState()
    squircle.addClip()
    let bgGradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.06, green: 0.85, blue: 0.55, alpha: 1.0),
        NSColor(calibratedRed: 0.01, green: 0.72, blue: 0.45, alpha: 1.0),
        NSColor(calibratedRed: 0.00, green: 0.55, blue: 0.34, alpha: 1.0)
    ])!
    bgGradient.draw(in: squircle, angle: -52)

    // Soft top-left radial glow for macOS glass luminosity
    if let radial = NSGradient(colors: [
        NSColor(calibratedRed: 0.48, green: 1.0, blue: 0.78, alpha: 0.28),
        NSColor(calibratedRed: 0.48, green: 1.0, blue: 0.78, alpha: 0.0)
    ]) {
        radial.draw(
            fromCenter: NSPoint(x: bgRect.minX + bgRect.width * 0.28, y: bgRect.maxY - bgRect.height * 0.22),
            radius: 0,
            toCenter: NSPoint(x: bgRect.minX + bgRect.width * 0.28, y: bgRect.maxY - bgRect.height * 0.22),
            radius: bgRect.width * 0.62,
            options: []
        )
    }

    // Crisp subtle inner specular rim
    let innerRim = NSBezierPath(roundedRect: bgRect.insetBy(dx: max(0.5, px * 0.004), dy: max(0.5, px * 0.004)),
                                xRadius: cornerR - px * 0.003,
                                yRadius: cornerR - px * 0.003)
    innerRim.lineWidth = max(0.8, px * 0.0065)
    NSColor.white.withAlphaComponent(0.16).setStroke()
    innerRim.stroke()
    ctx.restoreGState()

    // 2. Draw unified PopMac "P" + Pop Sparkle mark (flipped to top-left UI coordinate space)
    ctx.saveGState()
    ctx.translateBy(x: 0, y: px)
    ctx.scaleBy(x: 1, y: -1)

    let markInset = bgRect.width * 0.145
    let markRect = bgRect.insetBy(dx: markInset, dy: markInset)
    let scale = markRect.width / 100.0
    ctx.translateBy(x: markRect.minX, y: markRect.minY)
    ctx.scaleBy(x: scale, y: scale)

    // Soft lift shadow beneath white emblem
    ctx.setShadow(
        offset: CGSize(width: 0, height: 3.2 * scale),
        blur: 6.5 * scale,
        color: NSColor(calibratedRed: 0.0, green: 0.30, blue: 0.18, alpha: 0.30).cgColor
    )

    // Geometric rounded "P" with even-odd circular counter (optically centered with sparkle)
    let pPath = CGMutablePath()
    let stemLeft: CGFloat = 11.5
    let stemRight: CGFloat = 27.5
    let stemCenterX: CGFloat = 19.5
    let stemRadius: CGFloat = 8.0
    let topY: CGFloat = 18.0
    let bowlCenterX: CGFloat = 40.0
    let bowlCenterY: CGFloat = 41.5
    let bowlOuterR: CGFloat = 23.5
    let bowlInnerR: CGFloat = 10.4
    let stemBottomCenterY: CGFloat = 78.0
    let topLeftCornerR: CGFloat = 7.5

    pPath.move(to: CGPoint(x: stemLeft, y: topY + topLeftCornerR))
    pPath.addArc(
        center: CGPoint(x: stemLeft + topLeftCornerR, y: topY + topLeftCornerR),
        radius: topLeftCornerR,
        startAngle: .pi,
        endAngle: -.pi * 0.5,
        clockwise: false
    )
    pPath.addLine(to: CGPoint(x: bowlCenterX, y: topY))
    pPath.addArc(
        center: CGPoint(x: bowlCenterX, y: bowlCenterY),
        radius: bowlOuterR,
        startAngle: -.pi * 0.5,
        endAngle: .pi * 0.5,
        clockwise: false
    )
    pPath.addLine(to: CGPoint(x: stemRight, y: bowlCenterY + bowlOuterR))
    pPath.addLine(to: CGPoint(x: stemRight, y: stemBottomCenterY))
    pPath.addArc(
        center: CGPoint(x: stemCenterX, y: stemBottomCenterY),
        radius: stemRadius,
        startAngle: 0,
        endAngle: .pi,
        clockwise: false
    )
    pPath.closeSubpath()
    pPath.addEllipse(in: CGRect(
        x: bowlCenterX - bowlInnerR,
        y: bowlCenterY - bowlInnerR,
        width: bowlInnerR * 2,
        height: bowlInnerR * 2
    ))

    ctx.setFillColor(NSColor.white.withAlphaComponent(0.98).cgColor)
    ctx.addPath(pPath)
    ctx.fillPath(using: .evenOdd)

    // Crisp 4-point "Pop" Sparkle (pure luminous white with subtle mint sheen)
    let sparkle = makeSparklePath(center: CGPoint(x: 75.5, y: 23.5), radius: 13.5, innerRatio: 0.28)
    ctx.setFillColor(NSColor(calibratedRed: 0.94, green: 1.0, blue: 0.97, alpha: 1.0).cgColor)
    ctx.addPath(sparkle)
    ctx.fillPath()

    // Companion pop bubble dot
    let dotR: CGFloat = 4.0
    ctx.setFillColor(NSColor.white.withAlphaComponent(0.90).cgColor)
    ctx.fillEllipse(in: CGRect(x: 75.5 - dotR, y: 45.5 - dotR, width: dotR * 2, height: dotR * 2))

    ctx.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    if let data = rep.representation(using: .png, properties: [:]) {
        try data.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
    }
}
SWIFT

if command -v iconutil >/dev/null 2>&1; then
  iconutil -c icns "$ICONSET_DIR" -o "$ICON_ICNS"
fi
rm -rf "$ICONSET_DIR"

cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>PopMac</string>
    <key>CFBundleDisplayName</key>
    <string>PopMac</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$APP_VERSION</string>
    <key>CFBundleVersion</key>
    <string>$BUILD_NUMBER</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>CFBundleURLTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>CFBundleURLName</key>
            <string>com.popmac.app.auth</string>
            <key>CFBundleURLSchemes</key>
            <array>
                <string>popmac</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
PLIST

# Prefer a stable Apple Development / Developer ID signing identity so macOS TCC
# (Full Disk Access) persists permanently across rebuilds instead of breaking on ad-hoc cdhash changes.
SIGN_ID="${POPMAC_SIGN_ID:-}"
if [[ -z "$SIGN_ID" && "${POPMAC_ADHOC:-0}" != "1" ]]; then
  SIGN_ID="$(security find-identity -v -p codesigning 2>/dev/null \
    | grep -E 'Developer ID Application|Apple Development' \
    | head -n 1 \
    | sed -E 's/.*"([^"]+)".*/\1/' || true)"
fi

if [[ -n "$SIGN_ID" && "$SIGN_ID" != "-" ]]; then
  echo "==> Code signing with stable identity: $SIGN_ID"
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_ID" "$APP_BUNDLE" 2>/dev/null \
    || codesign --force --deep --options runtime --sign "$SIGN_ID" "$APP_BUNDLE" 2>/dev/null \
    || codesign --force --deep --sign "$SIGN_ID" "$APP_BUNDLE"
else
  echo "==> Ad-hoc code signing..."
  codesign --force --deep --sign - "$APP_BUNDLE"
fi

INSTALL_TO_APPS=1
for arg in "$@"; do
  if [[ "$arg" == "--no-install" ]]; then
    INSTALL_TO_APPS=0
  fi
done

if [[ "$INSTALL_TO_APPS" -eq 1 ]]; then
  INSTALL_DEST="/Applications/$APP_NAME.app"
  echo "==> Installing to $INSTALL_DEST..."
  if pgrep -x "$APP_NAME" >/dev/null 2>&1; then
    pkill -x "$APP_NAME" 2>/dev/null || true
    sleep 0.6
  fi
  rm -rf "$INSTALL_DEST"
  cp -R "$APP_BUNDLE" "$INSTALL_DEST"
  touch "$INSTALL_DEST"
  echo "==> Done! Installed ready at: $INSTALL_DEST (build copy: $APP_BUNDLE)"
else
  echo "==> Done! App bundle ready at: $APP_BUNDLE"
fi
