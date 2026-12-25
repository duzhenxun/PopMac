<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**Nettoyeur Mac natif avec IA · Moniteur temps réel · Désinstalleur complet · Audit sécurité local**

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md) · **Français**

[![Site officiel](https://img.shields.io/badge/Site%20officiel-popmac.app-08b873?style=flat-square)](https://popmac.app/fr/)
[![Télécharger DMG](https://img.shields.io/badge/T%C3%A9l%C3%A9charger-PopMac%20v1.0.7%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)

</div>

---

## Téléchargement & Lancement rapide

1. **Téléchargez le DMG Universal** (Apple Silicon M1–M4 & Intel, ~7 Mo) :
   👉 **[Télécharger PopMac v1.0.7 gratuitement](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [Site officiel français](https://popmac.app/fr/)
2. Ouvrez le DMG et glissez **PopMac.app** dans le dossier **Applications**.
3. **Commande en une ligne au premier lancement** (si macOS Gatekeeper affiche un avertissement) :

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac Moniteur temps réel" width="100%" />
</p>

## Qu'est-ce que PopMac ?

**PopMac** est une application 100 % native **Swift & SwiftUI** (~7 Mo) réunissant nettoyage système et caches développeur (Xcode / Homebrew / npm / Go / Cargo / Python), déduplication SHA-256 en 3 étapes, suivi de température Apple Silicon, désinstalleur complet, inspecteur de ports et audit de sécurité local — **gratuits à vie**. Son **conseiller IA intégré** explique chaque cache, port ou LaunchAgent en un clic (2 essais gratuits, puis **$1.99 en paiement unique** au lieu de $9.99, avec DeepSeek, OpenAI et Ollama local).

## Captures d'écran

| Nettoyage & Caches développeur | Inspecteur de ports & Processus |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac Nettoyage" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac Ports" width="100%" /> |

| Audit sécurité & Moteurs YARA | Désinstalleur d'apps complet |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac Sécurité" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac Désinstalleur" width="100%" /> |

## Analyse de sécurité locale & Confidentialité

- **Apple XProtect (600+ YARA)** : Moteur antimalware natif d'Apple exécuté localement.
- **Elastic macOS YARA (93+ règles)** : Signatures open-source analysant téléchargements, scripts et éléments persistants en local.
- **MalwareBazaar & VirusTotal (584+ SHA-256)** : Base locale d'empreintes SHA-256 pour détection hors ligne rapide.
- **Audit système & TCC** : Contrôle SIP, Gatekeeper, Pare-feu, XProtect, permissions TCC, `/etc/hosts`, SSH, Crontab et signatures `Security.framework`.
- **100 % local · Zéro envoi de fichiers** : Tous les éléments nettoyés vont en sécurité dans la Corbeille avec un journal d'audit complet.
