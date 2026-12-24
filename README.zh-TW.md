<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**AI 驅動的原生蘋果電腦清理工具 · 即時效能監控 · 應用徹底解除安裝 · 本機安全稽核**

[English](README.md) · [简体中文](README.zh-CN.md) · **繁體中文** · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md) · [Français](README.fr.md)

[![官方網站](https://img.shields.io/badge/%E5%AE%98%E6%96%B9%E7%B6%B2%E7%AB%99-popmac.app-08b873?style=flat-square)](https://popmac.app/zh-hant/)
[![下載 DMG](https://img.shields.io/badge/%E5%85%8D%E8%B2%BB%E4%B8%8B%E8%BC%89-PopMac%20v1.0.4%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)

</div>

---

## 下載與一行啟動

1. **下載通用 DMG**（原生支援 Apple Silicon M1–M4 與 Intel Mac，僅約 7 MB）：
   👉 **[免費下載 PopMac v1.0.4](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [繁體中文官網](https://popmac.app/zh-hant/)
2. 開啟 DMG 並將 **PopMac.app** 拖入 **Applications（應用程式）** 資料夾。
3. **首次開啟一行指令**（若 macOS 提示無法驗證開發者，請於終端機執行）：

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac 即時效能監控" width="100%" />
</p>

## PopMac 是什麼？

**PopMac** 是以純 **Swift & SwiftUI** 原生打造的輕量級 Mac 清理與系統管家：深度快取清理、SHA-256 重複檔案去重、即時 CPU/晶片溫度/GPU 監控、完整應用程式解除安裝、連接埠與啟動項管理及本機安全稽核皆**永久免費**；並內建 **AI 智慧顧問**（登入免費試用 2 次，**$1.99 一次性買斷終身會員**，原價 $9.99），不再盲刪未知檔案。

## 介面預覽

| 空間清理 & 開發快取 | 連接埠佔用 & 程序溯源 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac 空間清理" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac 連接埠管理" width="100%" /> |

| 安全體檢 & 本機 YARA 引擎 | 完整應用解除安裝 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac 安全稽核" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac 應用解除安裝" width="100%" /> |

## 本機安全掃描與隱私保護

- **Apple XProtect（600+ YARA）**：連動 Apple 原生本機惡意軟體引擎。
- **Elastic macOS YARA（93+ 規則）**：開源 macOS 威脅特徵庫，本機深度掃描下載、腳本與背景項目。
- **MalwareBazaar & VirusTotal（584+ SHA-256）**：本機雜湊威脅情報庫，快速離線比對。
- **完整系統基線與 TCC 隱私稽核**：一次核查 SIP、Gatekeeper、防火牆、XProtect、TCC 敏感權限、`/etc/hosts`、代理、SSH、Crontab 與原生 `Security.framework` 程式碼簽章。
- **100% 本機運作・零檔案上傳**：所有清理預設安全移至垃圾桶並保留操作稽核日誌，個人檔案內容永不離開你的 Mac。
