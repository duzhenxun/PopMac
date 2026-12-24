<div align="center">

<img src="https://popmac.app/favicon.svg" alt="PopMac Logo" width="76" height="76" />

# PopMac

**AI 탑재 네이티브 맥 클리너 · 실시간 성능 모니터 · 앱 완전 삭제 · 로컬 보안 감사**

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · **한국어** · [Français](README.fr.md)

[![공식 웹사이트](https://img.shields.io/badge/%EA%B3%B5%EC%8B%9D%20%EC%9B%B9%EC%82%AC%EC%9D%B4%ED%8A%B8-popmac.app-08b873?style=flat-square)](https://popmac.app/ko/)
[![DMG 다운로드](https://img.shields.io/badge/%EB%AC%B4%EB%A3%8C%20%EB%8B%A4%EC%9A%B4%EB%A1%9C%EB%93%9C-PopMac%20v1.0.3%20DMG-00995d?style=flat-square&logo=apple)](https://popmac.app/releases/latest/PopMac.dmg)
[![macOS](https://img.shields.io/badge/macOS-13%20Ventura%20%E2%80%93%2015%20Sequoia-1c242e?style=flat-square&logo=apple)](https://github.com/duzhenxun/PopMac/releases)

</div>

---

## 다운로드 & 한 줄 실행

1. **Universal DMG 다운로드** (Apple Silicon M1–M4 & Intel 지원, 약 7 MB):
   👉 **[PopMac v1.0.3 무료 다운로드](https://popmac.app/releases/latest/PopMac.dmg)** · [GitHub Releases](https://github.com/duzhenxun/PopMac/releases) · [한국어 공식 사이트](https://popmac.app/ko/)
2. DMG를 열고 **PopMac.app**을 **응용 프로그램(Applications)** 폴더로 드래그하세요.
3. **첫 실행 한 줄 명령** (macOS 확인 경고가 뜰 경우 터미널에서 실행):

```bash
xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app
```

---

<p align="center">
  <img src="https://popmac.app/screenshots/resources.jpg" alt="PopMac 실시간 모니터링" width="100%" />
</p>

## PopMac 소개

**PopMac**은 순수 **Swift & SwiftUI**로 만든 초경량(~7 MB) macOS 클리너 및 시스템 관리 앱입니다. 시스템·개발 캐시 정리(Xcode / Homebrew / npm / Go / Cargo / Python), 3단계 SHA-256 중복 파일 제거, Apple Silicon 온도 모니터링, 앱 완전 삭제, 포트 추적, 로컬 보안 감사를 **평생 무료**로 제공하며, 내장 **AI 어드바이저**가 삭제 안전성을 즉시 진단합니다 (무료 2회 체험, **$1.99 평생 1회 결제** / 정가 $9.99, DeepSeek·OpenAI·로컬 Ollama 지원).

## 스크린샷

| 공간 정리 & 개발 캐시 | 포트 검사 & 프로세스 추적 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/cleaner.jpg" alt="PopMac 공간 정리" width="100%" /> | <img src="https://popmac.app/screenshots/ports.jpg" alt="PopMac 포트 관리" width="100%" /> |

| 보안 감사 & 로컬 YARA 엔진 | 완전한 앱 삭제 도구 |
| :---: | :---: |
| <img src="https://popmac.app/screenshots/security.jpg" alt="PopMac 보안 감사" width="100%" /> | <img src="https://popmac.app/screenshots/uninstaller.jpg" alt="PopMac 앱 삭제" width="100%" /> |

## 로컬 보안 스캔 & 프라이버시 보장

- **Apple XProtect (600+ YARA)**: Apple 기본 로컬 악성코드 탐지 엔진 연동.
- **Elastic macOS YARA (93+ 규칙)**: 오픈소스 macOS 위협 시그니처 기반 정밀 로컬 스캔.
- **MalwareBazaar & VirusTotal (584+ SHA-256)**: 로컬 해시 위협 DB 오프라인 고속 매칭.
- **시스템 기준선 및 TCC 개인정보 감사**: SIP, Gatekeeper, 방화벽, XProtect, TCC 민감 권한, `/etc/hosts`, SSH, Crontab, `Security.framework` 서명 검증 지원.
- **100% 로컬 실행 · 파일 업로드 절대 없음**: 모든 정리는 휴지통으로 안전하게 이동되며 전체 감사 로그에 기록됩니다.
