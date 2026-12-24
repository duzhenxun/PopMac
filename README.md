<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**AI-Powered Native Mac Cleaner, Real-Time Monitor, App Uninstaller & Local Security Auditor**

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md) · [Français](README.fr.md)

[![Official Website](https://img.shields.io/badge/Website-popmac.app-08b873?style=flat-square)](https://popmac.app/)
[![Download DMG](https://img.shields.io/badge/Download-PopMac%20v1.0.1%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)
[![Apple Silicon & Intel](https://img.shields.io/badge/Arch-M1%E2%80%93M4%20%26%20Intel-2985f2?style=flat-square)](https://popmac.app/)

</div>

---

## Download & Quick Launch

1. **Download Universal DMG** (Apple Silicon M1–M4 & Intel, ~7 MB):
   👉 **[Download PopMac v1.0.1](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [Official Website](https://popmac.app/)
2. Open the DMG and drag **PopMac.app** into **Applications**.
3. **One-line launch command** (if macOS Gatekeeper warns on first launch, run this in Terminal):

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

*(You can also double-click `Fix & Open PopMac.command` inside the DMG, or click **Done** → **System Settings → Privacy & Security → Open Anyway**.)*

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac Live Resource Monitor — CPU, Apple Silicon Temperature, GPU & Memory" width="100%" />
</p>

## What Is PopMac?

**PopMac** is a lightweight (~7 MB), 100% native **Swift & SwiftUI** macOS cleaner, performance monitor, app uninstaller, port/startup manager, and security auditor—supercharged with a built-in **AI System Advisor**.

- **Core Mac tools are free forever** (disk cleanup, duplicate finder, live telemetry, app uninstaller, port manager, startup manager, and local security auditing).
- **Built-in AI Advisor**: click **“Safe? AI”** on any cache, process, port, or LaunchAgent to see its exact purpose and deletion impact, or batch-classify dozens of items in one click. Sign in for 2 free AI trials, or unlock Lifetime Pro once for **$1.99** *(launch offer, regular $9.99 — no subscription)* with official AI or your own **DeepSeek / OpenAI / Qwen / Zhipu GLM / local Ollama**.

---

## Screenshots

| Space Cleaner & Dev Caches | Port Inspector & Process Lineage |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac Space Cleaner" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac Port Manager" width="100%" /> |

| Security Audit & Local YARA Engines | Complete App Uninstaller |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac Security Audit" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac App Uninstaller" width="100%" /> |

---

## Key Features

- **Deep System & Developer Cache Cleaner**: Clean system logs, browser caches, IM containers, plus **Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python, and Playwright** build caches.
- **Large Files & 3-Stage SHA-256 Duplicate Finder**: Surface hidden multi-GB files and verify exact duplicates (`Size → Partial Head Hash → Full SHA-256`) while keeping one original safely protected.
- **Real-Time Telemetry & Menu Bar**: Live E/P-core CPU, **Apple Silicon (M1–M4) temperature**, GPU render load, memory pressure & Swap, SSD I/O, network throughput, and customizable menu bar metrics.
- **Complete App Uninstaller**: Automatically matches `.app` bundles with `Containers`, `Preferences`, `Caches`, `Application Support`, and background `LaunchAgents` for clean removal.
- **TCP/UDP Port Inspector**: Trace every listening port to its host app, Node/Python script path, and project directory—flag exposed `0.0.0.0` ports and release in one click.
- **Startup Manager & Signature Check**: Audit user and system `LaunchAgents` / `LaunchDaemons` with native macOS `Security.framework` code-signature verification and safe orphan cleanup.
- **Built-in AI Advisor & Activity Audit Log**: Ask AI before deleting anything, run one-click batch classification, and generate readable maintenance reports.

---

## Local Security Scanning & Privacy Guarantee

PopMac is designed to be **100% local-first**—your personal files never leave your Mac, and every cleanup moves items safely to **macOS Trash** with a full audit log.

| Local Security Engine / Check | Coverage & How It Works |
| --- | --- |
| **Apple XProtect** | Integrates Apple's native local malware detection engine (**600+ YARA** signatures, zero cloud uploads). |
| **Elastic macOS YARA** | **93+ open-source macOS YARA rules** scanning downloads, scripts, binaries, and persistence paths locally for trojans, stealers, and adware. |
| **MalwareBazaar & VirusTotal SHA-256** | Local threat intelligence database (**584+ SHA-256** malware hashes) for fast offline IOC matching, with optional on-demand hash lookup. |
| **macOS Security Baselines** | Audits **SIP (System Integrity Protection)**, **Gatekeeper**, **Application Firewall**, and **XProtect** status in one view. |
| **TCC Privacy Permission Audit** | Lists apps granted **Full Disk Access**, **Screen Recording**, **Accessibility**, and **Input Monitoring**—spot and revoke stale or uninstalled app grants. |
| **Persistence & Network Tampering** | Inspects `/etc/hosts`, system HTTP/SOCKS proxies, SSH authorized keys, Crontab jobs, shell rc hooks, and unsigned `LaunchAgents` / `LaunchDaemons`. |
| **Zero File Uploads** | Cleaning, deduplication, monitoring, and security scans run strictly locally. When you explicitly click **Ask AI**, only metadata (path/process/port names) is sent—never file contents. |
