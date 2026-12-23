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
```
