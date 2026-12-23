# PopMac

PopMac is a native macOS system cleaner, real-time performance monitor, app uninstaller, port/startup manager, security auditor, and AI-powered Mac assistant built with SwiftUI & Swift 5.9.

## Features

- **System Junk Cleaner**: Scan and clean user caches, logs, saved window states, browser caches, IM caches, and developer caches (Xcode, Homebrew, Node, Go, Cargo, Python, Playwright).
- **Large & Duplicate File Finder**: Fast multi-stage size + partial hash + SHA-256 duplicate detection and large file cleanup.
- **App Uninstaller**: Locate installed apps and their leftover containers, preferences, caches, and LaunchAgents for complete removal.
- **Real-Time Resource Monitor & Menu Bar**: Live CPU (per-core & E/P cluster), Apple Silicon temperature, GPU (IOAccelerator), memory pressure, swap, disk I/O, network throughput, and process manager.
- **Port & Startup Manager**: Inspect listening TCP/UDP ports with parent-app resolution and manage LaunchAgents / LaunchDaemons with native `Security.framework` code-signature verification.
- **Security & Risk Detection**: Audit macOS security baselines (SIP, Gatekeeper, Firewall, XProtect), TCC privacy permissions, `/etc/hosts`, proxies, SSH keys, cron/shell hooks, plus Elastic YARA & MalwareBazaar/VirusTotal SHA-256 threat intelligence.
- **Built-in AI Assistant**: One-click batch classification and per-item deletion/security advice supporting DeepSeek, Qwen, OpenAI, Zhipu GLM, local Ollama, and custom OpenAI-compatible endpoints.

## Requirements

- macOS 13.0+ (Ventura or later)
- Swift 5.9+ / Xcode Command Line Tools

## Build & Run

```bash
# Build release app bundle and install to /Applications/PopMac.app
./scripts/build-app.sh

# Build app bundle only (without installing to /Applications)
./scripts/build-app.sh release --no-install

# Run unit tests
swift test

# Build Universal Binary + compressed DMG locally
POPMAC_VERSION=0.0.1 POPMAC_ARCH=universal ./scripts/build-app.sh release --no-install
POPMAC_VERSION=0.0.1 POPMAC_ARCH=universal ./scripts/package-dmg.sh build/PopMac.app
```

## Automated GitHub Releases

Pushing a version tag matching `v*` triggers `.github/workflows/release.yml`, which runs tests, builds a macOS Universal Binary (`arm64` + `x86_64`), packages a `.dmg` with `SHA256SUMS.txt`, and publishes a GitHub Release automatically:

```bash
git tag v0.0.1
git push origin v0.0.1
```

### Optional: Apple Developer ID Signing & Notarization

Without extra secrets, releases are built with ad-hoc signing so the workflow works immediately. To enable full Apple Developer ID signing and notarization, add the following repository secrets in GitHub (**Settings → Secrets and variables → Actions**):

| Secret | Description |
| --- | --- |
| `APPLE_CERT_BASE64` | Base64-encoded `.p12` Developer ID Application certificate (`base64 -i cert.p12 \| pbcopy`) |
| `APPLE_CERT_PASSWORD` | Password used to export the `.p12` certificate |
| `APPLE_SIGN_IDENTITY` | Signing identity name, e.g. `Developer ID Application: Your Name (TEAMID)` |
| `APPLE_ID` | Apple ID email for `xcrun notarytool` (optional, enables notarization) |
| `APPLE_TEAM_ID` | 10-character Apple Developer Team ID |
| `APPLE_APP_PASSWORD` | App-specific password generated at [appleid.apple.com](https://appleid.apple.com) |

### Optional: Cloudflare R2 Mirror Distribution (`popmac.xs25.cn`)

To automatically mirror every tagged `.dmg`, `SHA256SUMS.txt`, and `latest.json` to Cloudflare R2 (zero egress fee, fast downloads in China and globally), configure these repository secrets in GitHub (**Settings → Secrets and variables → Actions**):

| Secret / Variable | Description |
| --- | --- |
| `R2_ACCOUNT_ID` (Secret) | Cloudflare Account ID |
| `R2_BUCKET_NAME` (Secret) | Target R2 bucket name (e.g. `popmac`) |
| `CLOUDFLARE_API_TOKEN` (Secret, Option A) | Cloudflare API Token with R2 write permission (uses `wrangler r2 object put`) |
| `R2_ACCESS_KEY_ID` & `R2_SECRET_ACCESS_KEY` (Secrets, Option B) | Optional S3-compatible R2 API Token keys (uses `aws s3 cp`) |
| `R2_PUBLIC_BASE_URL` (Variable, optional) | Public base URL (defaults to `https://popmac.xs25.cn`) |

Uploaded paths on `https://popmac.xs25.cn`:
- Versioned DMG: `https://popmac.xs25.cn/releases/v<version>/PopMac-<version>-universal.dmg`
- Stable latest DMG: `https://popmac.xs25.cn/releases/latest/PopMac-universal.dmg`
- Update manifest: `https://popmac.xs25.cn/releases/latest.json`

## Official Website & Same-Domain R2 Hosting (`website/`)

The `website/` directory is a ready-to-deploy **Cloudflare Pages + Pages Functions** project that serves the PopMac landing page on `https://popmac.xs25.cn/` and streams `/releases/*` directly from your R2 bucket (supporting HTTP Range resumable downloads, ETag/304, and `latest.json` auto-discovery):

1. In Cloudflare Dashboard, go to **Workers & Pages → Create → Pages → Connect to Git** and select `duzhenxun/PopMac`.
2. Set **Root directory** to `website`, **Build command** to empty, and **Build output directory** to `public`.
3. Under **Settings → Bindings**, add an **R2 bucket** binding with variable name `RELEASES_BUCKET` pointing to your R2 bucket (e.g. `popmac`).
4. Under **Custom domains**, bind `popmac.xs25.cn`.

You can also preview or deploy via Wrangler CLI:

```bash
cd website
npx wrangler pages dev public
npx wrangler pages deploy public --project-name popmac-website
```
