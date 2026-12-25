<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**KI-gestützter nativer Mac Cleaner · Echtzeit-Monitor · App-Deinstaller · Lokales Sicherheits-Audit**

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · **Deutsch** · [한국어](README.ko.md) · [Français](README.fr.md)

[![Offizielle Website](https://img.shields.io/badge/Website-popmac.app-08b873?style=flat-square)](https://popmac.app/de/)
[![DMG laden](https://img.shields.io/badge/Download-PopMac%20v1.0.6%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)

</div>

---

## Download & Schnellstart

1. **Universal DMG herunterladen** (Apple Silicon M1–M4 & Intel, ~7 MB):
   👉 **[PopMac v1.0.6 kostenlos laden](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [Deutsche Website](https://popmac.app/de/)
2. DMG öffnen und **PopMac.app** in den Ordner **Programme (Applications)** ziehen.
3. **Einzeiler für den ersten Start** (falls macOS Gatekeeper warnt, im Terminal ausführen):

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac Echtzeit-Monitor" width="100%" />
</p>

## Was ist PopMac?

**PopMac** ist eine leichtgewichtige (~7 MB), rein native **Swift & SwiftUI** App für macOS: Tiefenreinigung für Systemdaten & Entwickler-Caches (Xcode / Homebrew / npm / Go / Cargo / Python), 3-Stufen-SHA-256-Duplikatsuche, Apple-Silicon-Temperaturmonitor, vollständiger App-Deinstaller, Port-Inspektor & lokales Sicherheits-Audit sind **dauerhaft kostenlos**. Der integrierte **KI-Berater** erklärt jeden Cache, Port oder Prozess per Klick (2 gratis Tests, **$1.99 einmalig** statt $9.99, plus DeepSeek / OpenAI / lokales Ollama).

## Screenshots

| Speicher-Cleaner & Dev-Caches | Port-Inspektor & Prozessherkunft |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac Cleaner" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac Port-Manager" width="100%" /> |

| Sicherheits-Audit & YARA-Engines | Vollständiger App-Deinstaller |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac Sicherheits-Audit" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac Deinstaller" width="100%" /> |

## Lokale Sicherheits-Engines & Datenschutz

- **Apple XProtect (600+ YARA)**: Nutzt Apples native lokale Malware-Engine.
- **Elastic macOS YARA (93+ Regeln)**: Open-Source-Signaturen für lokale Tiefenscans.
- **MalwareBazaar & VirusTotal (584+ SHA-256)**: Lokale Hash-Bedrohungsdatenbank.
- **System- & TCC-Audit**: Prüft SIP, Gatekeeper, Firewall, XProtect, TCC-Datenschutzrechte, `/etc/hosts`, SSH, Crontab & `Security.framework`-Codesignaturen.
- **100 % lokal · Keine Datei-Uploads**: Jede Bereinigung wandert sicher in den Papierkorb samt Aktivitätsprotokoll.
