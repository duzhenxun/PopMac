<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**AI-Powered Native Mac Cleaner, Real-Time System Monitor, App Uninstaller & Security Auditor**

[![Website](https://img.shields.io/badge/Website-popmac.app-08b873?style=flat-square)](https://popmac.app/)
[![Download DMG](https://img.shields.io/badge/Download-PopMac%20v1.0.1%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)
[![Arch](https://img.shields.io/badge/Arch-Apple%20Silicon%20(M1%E2%80%93M4)%20%26%20Intel-2985f2?style=flat-square)](https://popmac.app/)
[![Languages](https://img.shields.io/badge/Languages-7%20(EN%2F%E7%AE%80%E4%B8%AD%2F%E7%B9%81%E4%B8%AD%2F%E6%97%A5%E6%9C%AC%E8%AA%9E%2FDE%2FKO%2FFR)-7d5ceb?style=flat-square)](https://popmac.app/)

[Official Website](https://popmac.app/) · [简体中文官网](https://popmac.app/zh/) · [日本語](https://popmac.app/ja/) · [AI Mac Cleaner](https://popmac.app/ai-mac-cleaner/) · [CleanMyMac Comparison](https://popmac.app/cleanmymac-alternative/) · [FAQ](https://popmac.app/faq/)

</div>

---

**PopMac** is a lightweight (~7 MB), 100% native **Swift & SwiftUI** macOS cleaner and system utility built for **Apple Silicon (M1–M4)** and **Intel Macs** running macOS 13 Ventura, 14 Sonoma, and 15 Sequoia.

Unlike bloated subscription cleaners, **all core cleaning, monitoring, uninstalling, port inspection, and local security auditing tools are free forever**, and a built-in **AI System Advisor** helps you understand any mysterious cache, process, port, or LaunchAgent before you touch it.

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac Live Resource Monitor — CPU, Apple Silicon Temperature, GPU & Memory" width="100%" />
</p>

---

## Why PopMac?

- **Built-in AI System Advisor**: Click **“Safe? AI”** on any cache folder, active process, listening port, or startup LaunchAgent for an instant purpose & risk assessment, or run **1-Click Batch AI Classification** across dozens of items at once. Works with built-in PopMac Cloud AI or your own **DeepSeek, OpenAI, Qwen, Zhipu GLM, or 100% private local Ollama**.
- **100% Local Security Engines · Zero File Uploads**: All disk scanning and malware auditing runs strictly locally using **Apple XProtect (600+ YARA)**, **Elastic macOS YARA (93+ Rules)**, and **MalwareBazaar & VirusTotal (584+ SHA-256)** hash intelligence. Your personal files never leave your Mac.
- **Reversible & Audited Cleanup**: Every cleaned cache, duplicate, and uninstalled app moves safely to **macOS Trash** and records a timestamped entry in the **Activity Audit Log**.
- **No Subscriptions**: Core Mac tools are **$0 forever** (plus 2 free AI trials upon sign-in). Unlock Lifetime Pro AI once for **$1.99** *(80% Off launch sale, regular $9.99)*.

---

## Screenshots

| Space Cleaner & Dev Caches | Port Inspector & Process Lineage |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac Space Cleaner — System Junk, Large Files & Duplicates" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac Port Manager — TCP/UDP Listening Ports & AI Analysis" width="100%" /> |

| Security Audit & Local YARA Engines | Complete App Uninstaller |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac Security Audit — XProtect, Elastic YARA & Privacy" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac App Uninstaller — Bundles, Containers & LaunchAgents" width="100%" /> |

---

## Core Modules

1. **Deep System & Developer Cache Cleaner**: Clean system logs, browser caches, IM containers, plus **Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python, and Playwright** build caches.
2. **Large Files & 3-Stage SHA-256 Deduplication**: Surface hidden multi-GB files and verify exact byte-for-byte duplicates (`File Size → Partial Head Hash → Full SHA-256`) while keeping one original safely protected.
3. **Real-Time Telemetry & Menu Bar Monitor**: Monitor per-E/P-core CPU, **Apple Silicon chip temperature**, GPU render load, memory pressure & Swap, SSD I/O, network speed, and active processes—customizable right in your macOS menu bar.
4. **Complete App Uninstaller**: Automatically match `.app` bundles with `Containers`, `Preferences`, `Caches`, `Application Support`, and background `LaunchAgents` for spotless removal.
5. **TCP/UDP Port Inspector & Process Lineage**: Trace every listening port to its real host app, Node/Python script target, and working directory—flag exposed `0.0.0.0` ports and release in one click.
6. **Startup Manager & Native Code Signature Check**: Audit user and system `LaunchAgents` / `LaunchDaemons` via macOS `Security.framework` and safely clean orphaned plists.
7. **Security Audit & YARA Malware Scanner**: Audit SIP, Gatekeeper, Firewall, XProtect, TCC privacy grants, `/etc/hosts`, proxies, SSH & Crontab persistence, backed by Apple XProtect + Elastic macOS YARA + SHA-256 threat intel.
8. **Activity Audit Log & AI Summary Reports**: Full history of freed space and actions, exportable and summarized by AI in one click.
9. **Built-in AI Advisor & Custom Models**: Single-item verdict, batch classification, live-context AI chat, and BYOK / local Ollama support.

---

## Download & Install

1. Download the latest Universal DMG (**Apple Silicon M1–M4 & Intel**):
   👉 **[Download PopMac v1.0.1 (Universal DMG)](https://popmac.app/releases/latest/PopMac.dmg)** or browse [GitHub Releases](https://github.com/duzhenxun/PopMac/releases).
2. Open the DMG and drag **PopMac.app** into your **Applications** folder.
3. **First-launch note (while ad-hoc signed)**: If macOS Gatekeeper warns that the developer cannot be verified, run this one-line command in Terminal (or use `Fix & Open PopMac.command` bundled inside the DMG):

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

*(Alternatively, without Terminal: click **Done** on the alert — do not click Move to Trash — then go to **System Settings → Privacy & Security** and click **Open Anyway**.)*

---

## Build from Source

### Requirements
- macOS 13.0+ (Ventura, Sonoma, or Sequoia)
- Swift 5.9+ / Xcode Command Line Tools

```bash
# Run unit tests
swift test

# Build release app bundle and install to /Applications/PopMac.app
./scripts/build-app.sh

# Build Universal Binary (arm64 + x86_64) + compressed DMG locally
POPMAC_VERSION=1.0.1 POPMAC_ARCH=universal ./scripts/build-app.sh release --no-install
POPMAC_VERSION=1.0.1 POPMAC_ARCH=universal ./scripts/package-dmg.sh build/PopMac.app
```

---

## Automated Releases & Distribution

Pushing a version tag matching `v*` triggers [`.github/workflows/release.yml`](.github/workflows/release.yml), which automatically runs `swift test`, builds a macOS Universal Binary (`arm64` + `x86_64`), packages `PopMac-<version>.dmg` with `SHA256SUMS.txt`, mirrors it to Cloudflare R2 (`https://popmac.app/releases/`), and publishes a GitHub Release:

```bash
git tag -a v1.0.1 -m "Release v1.0.1"
git push origin v1.0.1
```

### Optional: Apple Developer ID Signing & Notarization

Add the following secrets in GitHub (**Settings → Secrets and variables → Actions**) to enable automatic Developer ID signing and Apple Notarization (`xcrun notarytool` + `stapler`):

| Secret | Description |
| --- | --- |
| `APPLE_CERT_BASE64` | Base64-encoded `.p12` Developer ID Application certificate (`base64 -i cert.p12 \| pbcopy`) |
| `APPLE_CERT_PASSWORD` | Password used to export the `.p12` certificate |
| `APPLE_SIGN_IDENTITY` | Signing identity name, e.g. `Developer ID Application: Your Name (TEAMID)` |
| `APPLE_ID` | Apple ID email for `xcrun notarytool` |
| `APPLE_TEAM_ID` | 10-character Apple Developer Team ID |
| `APPLE_APP_PASSWORD` | App-specific password generated at [appleid.apple.com](https://appleid.apple.com) |

### Official Download Endpoints (`popmac.app`)

- Latest Universal DMG: `https://popmac.app/releases/latest/PopMac.dmg`
- Versioned DMG: `https://popmac.app/releases/v1.0.1/PopMac-1.0.1.dmg`
- Auto-Update Manifest: `https://popmac.app/releases/latest.json`
- Checksums: `https://popmac.app/releases/latest/SHA256SUMS.txt`

---

## Website (`website/`)

The `website/` directory contains the official **Cloudflare Pages + Pages Functions + D1 + R2** deployment for `https://popmac.app/`, featuring:
- 7-language edge SSR SEO architecture (`7 languages × 11 pages = 77 indexed URLs`, reciprocal `hreflang`, `SoftwareApplication` / `HowTo` / `FAQPage` / `BreadcrumbList` JSON-LD, `sitemap.xml`, `robots.txt`)
- Same-domain R2 DMG streaming with HTTP Range & ETag/304 support
- Email OTP (Resend), Google OAuth & Google One Tap, desktop deep-link auth (`popmac://`), activation codes, Creem checkout & built-in AI proxy
