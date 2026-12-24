<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**AI 搭載ネイティブ Mac クリーナー · リアルタイム監視 · 完全アンインストーラー · ローカルセキュリティ監査**

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · **日本語** · [Deutsch](README.de.md) · [한국어](README.ko.md) · [Français](README.fr.md)

[![公式サイト](https://img.shields.io/badge/%E5%85%AC%E5%BC%8F%E3%82%B5%E3%82%A4%E3%83%88-popmac.app-08b873?style=flat-square)](https://popmac.app/ja/)
[![DMG ダウンロード](https://img.shields.io/badge/%E7%84%A1%E6%96%99%E3%83%80%E3%82%A6%E3%83%B3%E3%83%AD%E3%83%BC%E3%83%89-PopMac%20v1.0.2%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)

</div>

---

## ダウンロード & 1 行起動コマンド

1. **Universal DMG をダウンロード**（Apple Silicon M1–M4 & Intel 対応、約 7 MB）：
   👉 **[PopMac v1.0.2 を無料ダウンロード](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [日本語公式サイト](https://popmac.app/ja/)
2. DMG を開き、**PopMac.app** を **Applications** フォルダへドラッグします。
3. **初回起動コマンド**（macOS の確認警告が出た場合、ターミナルで実行）：

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac リソース監視" width="100%" />
</p>

## PopMac とは？

**PopMac** は純粋な **Swift & SwiftUI** で構築された軽量（約 7 MB）な macOS クリーナー＆システム管理ツールです。不要ファイル＆開発キャッシュ清掃（Xcode / Homebrew / npm / Go / Cargo / Python）、SHA-256 重複検出、Apple Silicon 温度監視、アプリ完全削除、ポート管理、ローカルセキュリティ監査が**永久無料**。さらに内蔵 **AI アドバイザー** が「消して安全か」をワンクリックで診断します（無料体験 2 回、**$1.99 買い切り**／通常 $9.99、DeepSeek・OpenAI・ローカル Ollama 対応）。

## スクリーンショット

| 容量クリーン & 開発キャッシュ | ポート監視 & プロセス追跡 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac 容量クリーン" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac ポート管理" width="100%" /> |

| セキュリティ監査 & YARA エンジン | アプリ完全アンインストーラー |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac セキュリティ監査" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac アプリ削除" width="100%" /> |

## ローカルセキュリティスキャン & プライバシー保護

- **Apple XProtect（600+ YARA）**：Apple 純正のローカルマルウェア検出エンジンと連携。
- **Elastic macOS YARA（93+ ルール）**：オープンソースの macOS 脅威シグネチャでローカル詳細スキャン。
- **MalwareBazaar & VirusTotal（584+ SHA-256）**：ローカルハッシュ脅威データベースによる高速オフライン照合。
- **システム安全診断 & TCC 権限監査**：SIP・Gatekeeper・ファイアウォール・XProtect・TCC プライバシー権限・`/etc/hosts`・SSH・Crontab・`Security.framework` コード署名検証を一括確認。
- **100% ローカル動作・ファイル送信ゼロ**：すべての削除は安全にゴミ箱へ移動し操作ログに記録。個人ファイルの中身は一切外部へ送信しません。
