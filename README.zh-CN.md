<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**AI 驱动的原生苹果电脑清理工具 · 实时性能监控 · 应用彻底卸载 · 本地安全审计**

[English](README.md) · **简体中文** · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md) · [Français](README.fr.md)

[![官方网站](https://img.shields.io/badge/%E5%AE%98%E6%96%B9%E7%BD%91%E7%AB%99-popmac.app-08b873?style=flat-square)](https://popmac.app/zh/)
[![下载 DMG](https://img.shields.io/badge/%E5%85%8D%E8%B4%B9%E4%B8%8B%E8%BD%BD-PopMac%20v1.0.1%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)
[![双架构通用](https://img.shields.io/badge/%E8%8A%AF%E7%89%87-Apple%20Silicon%20(M1%E2%80%93M4)%20%26%20Intel-2985f2?style=flat-square)](https://popmac.app/zh/)

</div>

---

## 下载与一键启动

1. **下载双架构通用 DMG**（原生支持 Apple Silicon M1–M4 与 Intel Mac，仅约 7 MB）：
   👉 **[免费下载 PopMac v1.0.1](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [中文官网](https://popmac.app/zh/)
2. 双击打开 DMG，将 **PopMac.app** 拖入 **Applications（应用程序）** 文件夹。
3. **首次打开一行命令**（如 macOS 提示“无法验证开发者”，打开终端运行此命令即可立即启动）：

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

*（也可直接双击 DMG 内的 `Fix & Open PopMac.command`，或在弹窗点「完成」→ 系统设置 → 隐私与安全性 → 底部点「仍要打开」。）*

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac 实时性能监控 — CPU、Apple Silicon 温度、GPU 与内存压力" width="100%" />
</p>

## PopMac 是什么？

**PopMac** 是一款纯 **Swift & SwiftUI** 原生打造的轻量级（约 7 MB）苹果电脑清理工具与系统管家，原生适配 **Apple Silicon (M1–M4)** 和 **Intel Mac**（macOS 13–15 Sequoia）。

- **所有核心清理、监控、卸载、端口与安全审计功能永久免费**，告别动辄每年几百元的订阅制清理软件。
- **深度接入 AI 智能顾问**：遇到看不懂的缓存目录、后台进程、占用端口或开机启动项，点击 **「能不能删 AI」** 立刻获得用途与删除风险评估，还支持数十项 **一键批量 AI 分类**。注册免费试用 2 次 AI，仅需 **$1.99 一次性买断终身会员**（原价 $9.99，首发 2 折无订阅），支持内置云端 AI 及 **DeepSeek / OpenAI / 通义千问 / 智谱 GLM / 本地 Ollama**。

---

## 界面预览

| 空间清理 & 开发者缓存 | 端口占用 & 进程路径溯源 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac 空间清理" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac 端口管理" width="100%" /> |

| 安全体检 & 本地 YARA 扫描引擎 | 完整应用卸载与残留清扫 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac 安全审计" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac 应用卸载" width="100%" /> |

---

## 核心功能

- **深度系统数据与开发缓存清理**：覆盖系统日志、浏览器缓存、微信/钉钉容器，以及 **Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、Python、Playwright** 等开发构建缓存。
- **大文件定位与三阶段 SHA-256 去重**：按体积扫描隐藏 GB 级大文件，并通过「文件大小 → 头部哈希 → 完整 SHA-256」三阶段校验精准去重，自动保留原件零误删。
- **实时性能监控 & 状态栏常驻**：秒级监控能效/性能核 CPU、**Apple Silicon (M1–M4) 芯片温度**、GPU 负载、内存压力与 Swap、SSD 读写与实时网速，可自定义常驻顶部菜单栏。
- **完整应用卸载**：按 Bundle ID 精准匹配应用本体与 `Containers`、`Preferences`、`Caches`、`Application Support` 及后台 `LaunchAgents`，一键彻底清扫残留。
- **端口监听与进程溯源**：实时透视 TCP/UDP 监听端口的宿主应用、Node/Python 脚本入口与项目目录，标记全网段暴露端口并一键释放。
- **开机启动项与原生签名校验**：调用 macOS 原生 `Security.framework` 核验 `LaunchAgents / LaunchDaemons` 代码签名真伪，一键停用或清理孤儿残留项。
- **内置 AI 诊断与操作审计日志**：所有清理默认安全移入废纸篓并留存完整日志，支持一键生成 AI 系统维护报告。

---

## 本地安全扫描与隐私承诺

PopMac 坚持 **100% 本地优先**——所有磁盘扫描与安全检测完全在你的 Mac 本地完成，**绝不上传任何个人文件**。

| 本地安全引擎 / 检测项 | 覆盖范围与工作原理 |
| --- | --- |
| **Apple XProtect** | 联动苹果系统自带原生本地恶意软件引擎（**600+ YARA** 规则特征，全程本地执行）。 |
| **Elastic macOS YARA** | 内置 **93+ 条开源 macOS YARA 威胁规则**，本地深度扫描下载目录、脚本、可执行文件及持久化路径中的木马、窃密与广告软件。 |
| **MalwareBazaar & VirusTotal SHA-256** | 内置 **584+ 条 SHA-256 恶意样本哈希情报库**，支持毫秒级离线哈希比对，并支持按需单条哈希查验。 |
| **macOS 安全基线体检** | 一键核查 **SIP（系统完整性保护）**、**Gatekeeper**、**系统防火墙** 与 **XProtect** 状态。 |
| **TCC 敏感隐私权限审计** | 统一盘点拥有**完全磁盘访问**、**屏幕录制**、**辅助功能**与**输入监控**权限的应用，快速识别并清理已卸载软件遗留权限。 |
| **持久化与网络劫持排查** | 深度核查 `/etc/hosts`、系统代理配置、SSH 授权密钥、Crontab 定时任务、Shell 启动钩子以及未签名的后台启动项。 |
| **零文件上传保证** | 清理、去重、监控与安全扫描全程本地运行；仅在你主动点击 AI 诊断时发送路径/进程名/端口号等元信息，绝不读取或上传任何文件内容。 |
