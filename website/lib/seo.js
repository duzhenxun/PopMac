/**
 * PopMac Multilingual SEO Catalog & Multi-Page Content Registry
 * Shared by Cloudflare Pages Edge SSR Middleware (_middleware.js)
 * Covers 7 languages x 6 pages = 42 indexable localized URLs.
 */

export const SITE_ORIGIN = "https://popmac.app";

export const SEO_LANGS = [
  { code: "en", slug: "", htmlLang: "en", hreflang: "en", ogLocale: "en_US", badge: "EN", label: "English" },
  { code: "zh", slug: "zh", htmlLang: "zh-Hans", hreflang: "zh-Hans", ogLocale: "zh_CN", badge: "简中", label: "简体中文" },
  { code: "zh-Hant", slug: "zh-hant", htmlLang: "zh-Hant", hreflang: "zh-Hant", ogLocale: "zh_TW", badge: "繁中", label: "繁體中文" },
  { code: "ja", slug: "ja", htmlLang: "ja", hreflang: "ja", ogLocale: "ja_JP", badge: "日本語", label: "日本語" },
  { code: "de", slug: "de", htmlLang: "de", hreflang: "de", ogLocale: "de_DE", badge: "DE", label: "Deutsch" },
  { code: "ko", slug: "ko", htmlLang: "ko", hreflang: "ko", ogLocale: "ko_KR", badge: "한국어", label: "한국어" },
  { code: "fr", slug: "fr", htmlLang: "fr", hreflang: "fr", ogLocale: "fr_FR", badge: "FR", label: "Français" },
];

export const LANG_BY_CODE = Object.fromEntries(SEO_LANGS.map((l) => [l.code, l]));
export const LANG_BY_SLUG = Object.fromEntries(SEO_LANGS.filter((l) => l.slug).map((l) => [l.slug, l]));

export const TOPIC_SLUGS = [
  "ai-mac-cleaner",
  "clear-system-data-mac",
  "clear-mac-cache",
  "clean-mac-storage",
  "mac-duplicate-finder",
  "mac-app-uninstaller",
  "cleanmymac-alternative",
  "mac-monitor",
  "mac-security-audit",
  "faq",
];

export function buildPagePath(langCode, topicSlug = "") {
  const lang = LANG_BY_CODE[langCode] || LANG_BY_CODE.en;
  const prefix = lang.slug ? `/${lang.slug}` : "";
  if (!topicSlug) return prefix ? `${prefix}/` : "/";
  return `${prefix}/${topicSlug}/`;
}

export function buildCanonicalUrl(langCode, topicSlug = "") {
  return `${SITE_ORIGIN}${buildPagePath(langCode, topicSlug)}`;
}

export function buildHreflangLinksHtml(topicSlug = "") {
  const tags = SEO_LANGS.map(
    (l) => `  <link rel="alternate" hreflang="${l.hreflang}" href="${buildCanonicalUrl(l.code, topicSlug)}" />`
  );
  tags.push(`  <link rel="alternate" hreflang="x-default" href="${buildCanonicalUrl("en", topicSlug)}" />`);
  return tags.join("\n");
}

/**
 * Home page language-specific SEO metadata tailored around Mac / Apple computer cleaning tools.
 */
export const HOME_SEO = {
  en: {
    title: "PopMac — Free AI-Powered Mac Cleaner for macOS Sequoia & Apple Silicon (M1–M4)",
    description:
      "Free native SwiftUI Mac cleaner & MacBook optimizer for macOS Sequoia, Sonoma & Ventura (M1–M4 & Intel). Clear System Data, caches, duplicates & leftover apps, monitor CPU temperature, audit XProtect/YARA—100% local with zero file uploads. Optional $1.99 Lifetime AI.",
    keywords:
      "Mac cleaner, free Mac cleaner, best Mac cleaner, AI Mac cleaner, MacBook cleaner, macOS Sequoia cleaner, clear system data on mac, clean Mac cache, Apple Silicon M4 cleaner, Mac app uninstaller, Mac duplicate file finder, CleanMyMac alternative, Apple XProtect YARA scanner",
    heroTitle1: "AI-Powered Native Mac Cleaner",
    heroTitle2: "Clean, Monitor & Understand Every Item",
    heroSub:
      "Pure SwiftUI Mac cleaner for macOS Sequoia & Apple Silicon (M1–M4): 100% local scanning with Apple XProtect & Elastic YARA, zero file uploads, free disk cleanup & telemetry—plus built-in AI to explain any cache, port, or LaunchAgent.",
    featTitle: "Nine native modules supercharged by built-in AI",
    priceTitle: "Free Core Mac Cleaner, $1.99 Lifetime AI",
  },
  zh: {
    title: "PopMac — 免费 AI 苹果电脑清理工具 | Mac 清理软件、系统数据释放与性能监控（M1–M4）",
    description:
      "专为 macOS Sequoia / Sonoma 与 Apple Silicon (M1–M4) 打造的免费原生苹果电脑清理工具：深度清理 Mac 系统数据、微信与 Xcode/Homebrew/npm 缓存、SHA-256 重复文件与软件卸载残留，本地运行 Apple XProtect & Elastic YARA 绝不上传文件，核心免费，$1.99 买断终身 AI。",
    keywords:
      "苹果电脑清理工具, Mac清理软件, 免费Mac清理软件, MacBook清理工具, AI Mac清理, Mac系统数据太大怎么清理, Mac怎么清理缓存, Mac彻底卸载软件, Mac重复文件清理, CleanMyMac免费替代, 柠檬清理替代, Apple Silicon温度监控",
    heroTitle1: "AI 驱动的原生 Mac 清理工具",
    heroTitle2: "缓存、端口与启动项一键看懂",
    heroSub:
      "专为 macOS Sequoia 与 Apple Silicon (M1–M4) 打造的纯 SwiftUI 原生清理管家：全程本地运行、零文件上传，核心垃圾清理、彻底卸载、温度监控与 XProtect/YARA 安全审计永久免费，内置 AI 告别盲删踩坑。",
    featTitle: "九大原生核心能力，全面接入 AI 智能诊断",
    priceTitle: "基础清理永久免费，$1.99 终身解锁 AI",
  },
  "zh-Hant": {
    title: "PopMac — 接入 AI 的原生蘋果電腦清理工具 | 智慧診斷快取、連接埠與效能監控",
    description:
      "接入內建 AI 的原生 SwiftUI 蘋果電腦清理工具：任意快取、程序、連接埠或啟動項一鍵問 AI 或批次分類；深度清理、徹底解除安裝、即時監控與安全稽核永久免費，$1.99 一次買斷終身 AI。",
    keywords:
      "AI蘋果電腦清理工具, AI Mac清理軟體, 蘋果電腦清理工具, Mac清理軟體, macOS系統清理, Mac空間釋放, Mac徹底解除安裝, CleanMyMac替代方案",
    heroTitle1: "AI 驅動的原生 Mac 清理工具",
    heroTitle2: "快取、連接埠與啟動項一鍵看懂",
    heroSub:
      "純 SwiftUI 原生打造：深度快取清理、即時監控、完整解除安裝與安全稽核永久免費；內建 AI 助手支援單筆諮詢與一鍵批次分類，告別盲刪風險。",
    featTitle: "九大原生核心能力，全面接入 AI 智慧診斷",
    priceTitle: "基礎清理永久免費，$1.99 終身解鎖 AI",
  },
  ja: {
    title: "PopMac — AI 搭載ネイティブ Mac クリーナー | キャッシュ・ポート・起動項目を AI が一瞬診断",
    description:
      "AI アドバイザー内蔵の純粋 SwiftUI 製 Mac クリーナー。「これ消して大丈夫？」をキャッシュ・ポート・起動項目ごとに AI が即答＆一括分類。容量解放・完全削除・温度監視・YARA 監査は永久無料、AI は $1.99 買い切り。",
    keywords:
      "AI Mac クリーナー, Mac クリーナー, Mac 掃除 アプリ, macOS 容量 解放, Mac キャッシュ 削除, Mac アプリ 完全削除, CleanMyMac 代替 無料, Apple Silicon 温度 監視, Mac ポート 確認",
    heroTitle1: "AI 搭載ネイティブ Mac クリーナー",
    heroTitle2: "キャッシュもポートも一瞬で判定",
    heroSub:
      "純粋 SwiftUI で作られた Mac クリーナー＆システム管理。容量解放・完全削除・温度監視は永久無料、内蔵 AI が「消して安全か」を個別診断＆一括分類します。",
    featTitle: "内蔵 AI で進化した 9 つのネイティブ機能",
    priceTitle: "基本クリーナー永久無料、$1.99 で AI を永久解放",
  },
  de: {
    title: "PopMac — KI-gestützter nativer Mac Cleaner | Caches, Ports & Autostarts per KI prüfen",
    description:
      "Nativer SwiftUI Mac Cleaner mit integrierter KI: Frag „Kann ich das löschen?“ für jeden Cache, Port oder LaunchAgent oder klassifiziere alles per Klick. Kerntools gratis, $1.99 Lifetime KI ohne Abo.",
    keywords:
      "KI Mac Cleaner, Mac Cleaner, Mac aufräumen, macOS Speicher freigeben, Mac Cache leeren, Mac Apps restlos deinstallieren, CleanMyMac Alternative kostenlos, Apple Silicon Temperatur Monitor",
    heroTitle1: "KI-gestützter nativer Mac Cleaner",
    heroTitle2: "Jeden Cache & Port sofort verstehen",
    heroSub:
      "Reines SwiftUI: Systemreinigung, Echtzeit-Monitor, App-Deinstaller & Sicherheits-Audit dauerhaft gratis — plus integrierter KI-Berater für Einzelprüfung & 1-Klick-Stapelanalyse.",
    featTitle: "Neun native Module verstärkt durch integrierte KI",
    priceTitle: "Kern-Cleaner gratis, $1.99 KI für immer",
  },
  ko: {
    title: "PopMac — AI 탑재 네이티브 맥 클리너 | 캐시·포트·시작 항목을 AI가 즉시 진단",
    description:
      "내장 AI 어드바이저가 결합된 순수 SwiftUI 맥 클리너. 캐시·프로세스·포트·시작 항목을 ‘지워도 되나요?’ 원클릭 AI 진단 및 일괄 분류. 핵심 정리·완전 삭제·모니터링 무료, $1.99 평생 AI 잠금 해제.",
    keywords:
      "AI 맥 클리너, 맥 클리너, 맥북 정리 프로그램, macOS 저장공간 정리, 맥 캐시 삭제, 맥 앱 완전 삭제, CleanMyMac 대안 무료, 애플 실리콘 온도 모니터링",
    heroTitle1: "AI 탑재 네이티브 맥 클리너",
    heroTitle2: "캐시·포트·시작 항목 한눈에 판정",
    heroSub:
      "순수 SwiftUI 네이티브 앱: 핵심 정리·앱 완전 삭제·실시간 모니터링·보안 감사는 평생 무료, 내장 AI가 삭제 안전성과 역할을 즉시 설명해 줍니다.",
    featTitle: "내장 AI로 더 강력해진 9가지 네이티브 핵심 기능",
    priceTitle: "핵심 클리너는 무료, $1.99로 평생 AI 잠금 해제",
  },
  fr: {
    title: "PopMac — Nettoyeur Mac natif avec IA intégrée | Diagnostics caches, ports & surveillance",
    description:
      "Nettoyeur Mac SwiftUI natif propulsé par l'IA : demandez « Puis-je supprimer ceci ? » sur tout cache, port ou LaunchAgent, ou classez tout en un clic. Outils essentiels gratuits, $1.99 IA à vie.",
    keywords:
      "nettoyeur Mac IA, nettoyeur Mac, nettoyer son Mac, libérer espace disque Mac, vider cache Mac, désinstaller app Mac complètement, alternative CleanMyMac gratuite",
    heroTitle1: "Nettoyeur Mac natif avec IA",
    heroTitle2: "Nettoyez et comprenez en un clic",
    heroSub:
      "100 % SwiftUI natif : nettoyage, désinstalleur, télémétrie et audit YARA gratuits à vie, enrichis d'un conseiller IA intégré pour diagnostiquer caches, ports et processus sans erreur.",
    featTitle: "Neuf modules natifs augmentés par l'IA intégrée",
    priceTitle: "Nettoyeur essentiel gratuit, $1.99 IA à vie",
  },
};

/**
 * 8 High-Intent FAQ Q&As in all 7 languages (used both in homepage FAQ, /faq/ page, and FAQPage JSON-LD).
 */
export const FAQ_ITEMS = {
  en: [
    {
      kind: "gatekeeper",
      q: 'macOS says “PopMac” Not Opened (“Apple could not verify PopMac is free of malware”). How do I open it?',
      a: 'Click “Done” (do NOT click Move to Trash), open System Settings → Privacy & Security, scroll to Security, and click “Open Anyway”. Or run xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app in Terminal.',
    },
    {
      q: "What makes PopMac's built-in AI different from traditional Mac cleaners?",
      a: "Traditional cleaners only show cryptic file paths or process names. PopMac integrates an AI System Advisor directly into Space Cleaner, Live Monitor, Port Manager, Startup Items, and Activity Log: click “Safe? AI” on any item to learn its exact purpose and deletion impact, run one-click Batch AI Classification on dozens of ports/daemons, or chat with full Mac telemetry context—using official PopMac Cloud AI or your own DeepSeek / OpenAI / local Ollama model.",
    },
    {
      q: "Is PopMac free? What is included in Free vs $1.99 Lifetime Pro?",
      a: "All core Mac cleaning, large file & duplicate deduplication, real-time CPU/temperature/GPU monitoring, complete app uninstaller, port manager, startup manager, and YARA security audit tools are 100% free forever. Signing in gives 2 free built-in AI trials; a single $1.99 one-time payment unlocks Lifetime Pro (built-in cloud AI + custom DeepSeek/OpenAI/local Ollama models) with zero subscription.",
    },
    {
      q: "Is PopMac safe for cleaning macOS caches? Will it delete personal files?",
      a: "Yes. PopMac only scans rebuildable system logs, browser/app caches, and developer build artifacts—never your Documents, Desktop, or Photos. Every cleanup safely moves files to macOS Trash (reversible) and records every path in the Activity Audit Log.",
    },
    {
      q: "How does PopMac compare to CleanMyMac?",
      a: "PopMac is built 100% natively in Swift & SwiftUI (~7 MB DMG) with zero subscription fees and built-in AI decision support. Core cleaning, app uninstallation, real-time telemetry, port inspection, and YARA malware scanning are completely free, and AI analysis is a one-time $1.99 upgrade instead of an annual subscription.",
    },
    {
      q: "Can PopMac clean Xcode, Homebrew, npm, pnpm, Go, Cargo, Python, and Playwright caches?",
      a: "Yes. PopMac includes dedicated developer cache scanners for Xcode DerivedData, Homebrew downloads, npm/pnpm/yarn, Go module/build caches, Cargo, pip/uv, and Playwright browsers—often reclaiming 10–60 GB on developer Macs.",
    },
    {
      q: "Does PopMac support Apple Silicon (M1, M2, M3, M4) and Intel Macs?",
      a: "Yes. PopMac ships as a single Universal binary DMG supporting both Apple Silicon (arm64, including per-E/P-core CPU and chip temperature telemetry) and Intel Macs (x86_64) running macOS 13 Ventura or later.",
    },
    {
      q: "Why does PopMac ask for Full Disk Access, and can I use it without granting it?",
      a: "You can use Live Monitor, Port Manager, Startup Manager, Developer Cache cleaning, and Large/Duplicate file scans without Full Disk Access. Granting Full Disk Access unlocks deeper Trash, Safari, IM container, and macOS TCC privacy permission audits—with an interactive drag-and-drop setup guide built into PopMac.",
    },
    {
      q: "Does the built-in AI Advisor upload my personal files?",
      a: "Never. PopMac only sends metadata (such as folder path, process name, listening port, or plist label) when you explicitly click Ask AI or Batch Analyze. Your file contents never leave your Mac.",
    },
  ],
  zh: [
    {
      kind: "gatekeeper",
      q: "安装后提示「未打开“PopMac” / Apple 无法验证是否包含恶意软件」怎么解决？",
      a: "弹窗先点「完成」（不要点移到废纸篓）→ 打开「系统设置 → 隐私与安全性」→ 滑到底部安全性区域点击「仍要打开」即可永久放行；也可在终端执行 xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app。",
    },
    {
      q: "PopMac 接入的 AI 功能具体能帮我解决什么痛点？",
      a: "传统清理软件只会列出一堆看不懂的英文缓存路径、进程名和后台 LaunchAgent，用户根本不敢删。PopMac 将 AI 深度嵌入空间清理、实时监控、端口占用、开机启动项与操作日志：任意条目一键点击「能不能删 AI」立刻给出用途与影响评估；支持对几十个端口/启动项一键 AI 批量打标分类；还支持带着本机状态与 AI 对话，既可用官方内置云端 AI，也支持 DeepSeek / OpenAI / 本地 Ollama。",
    },
    {
      q: "PopMac 是免费的吗？免费版和 $1.99 终身会员有什么区别？",
      a: "所有核心苹果电脑清理工具（系统垃圾与开发缓存清理、大文件与重复文件去重、实时 CPU/温度/GPU 监控、软件完整卸载、端口占用管理、开机启动项和 YARA 安全审计）全部永久免费。登录账号可免费试用 2 次内置 AI；仅需 $1.99 一次性买断终身会员，即可永久解锁内置 AI 与自定义 DeepSeek/OpenAI/本地 Ollama 模型，没有任何包月或年费。",
    },
    {
      q: "用 PopMac 清理 Mac 缓存安全吗？会误删个人文档或聊天记录吗？",
      a: "非常安全。PopMac 仅扫描可重建的系统日志、浏览器缓存和开发构建缓存，绝不触碰文稿、桌面与照片。所有清理默认安全移入 macOS 废纸篓（随时可还原），并在操作审计日志中完整记录每一条路径和释放体积。",
    },
    {
      q: "PopMac 和 CleanMyMac 相比有什么优势？",
      a: "PopMac 采用纯 Swift & SwiftUI 原生开发（安装包仅约 7 MB），无后台臃肿进程、无订阅续费，并深度接入 AI 智能决策。核心清理、完整卸载、Apple Silicon 温度监控、端口路径溯源与 YARA 恶意软件扫描全部免费，AI 智能诊断也只需 $1.99 一次性买断。",
    },
    {
      q: "支持清理 Xcode、Homebrew、npm、Go、Cargo、Python 等开发者缓存吗？",
      a: "支持。PopMac 内置开发者专属缓存扫描，覆盖 Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、Python 以及 Playwright 浏览器缓存，开发机通常一次即可释放 10~60 GB 空间。",
    },
    {
      q: "支持 M1 / M2 / M3 / M4 苹果芯片和 Intel Mac 吗？",
      a: "全面支持。官网提供一份 Universal 双架构通用 DMG 安装包，同时原生运行在 Apple Silicon（支持大小核 CPU 与芯片温度监控）与 Intel Mac 上，兼容 macOS 13 及以上系统。",
    },
    {
      q: "为什么会提示授予「完全磁盘访问权限」？不授权能用吗？",
      a: "不授权也能正常使用实时监控、端口管理、启动项管理、大部分开发缓存清理以及大文件/重复文件扫描。授予完全磁盘访问权限后可进一步扫描废纸篓、Safari、微信/钉钉容器以及 macOS TCC 系统隐私授权清单，应用内提供一键动画拖拽引导。",
    },
    {
      q: "内置 AI 诊断会上传我的本地文件内容吗？",
      a: "绝对不会。仅在你主动点击「能不能删 AI」或「一键批量分类」时发送目录路径、进程名、端口号等元信息，绝不读取或上传任何个人文件内容。",
    },
  ],
  "zh-Hant": [
    {
      kind: "gatekeeper",
      q: "安裝後出現「未打開「PopMac」/ Apple 無法驗證是否包含惡意軟體」怎麼辦？",
      a: "先按「完成」（勿按移到垃圾桶）→ 開啟「系統設定 → 隱私權與安全性」→ 捲動至底部安全性區塊點選「強制打開」；或於終端機執行 xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app。",
    },
    {
      q: "PopMac 接入的內建 AI 與傳統 Mac 清理工具有何不同？",
      a: "傳統工具只會列出難懂的英文快取路徑或背景程序。PopMac 把 AI 直接整合進空間清理、即時監控、連接埠、啟動項與操作日誌：任何項目一鍵問 AI 立即了解用途與刪除影響，支援一鍵批次智慧分類，並可用官方雲端 AI 或 DeepSeek / OpenAI / 本地 Ollama。",
    },
    {
      q: "PopMac 免費嗎？免費版與 $1.99 終身會員差在哪裡？",
      a: "所有核心 Mac 清理、大檔案與重複檔案去重、即時 CPU/溫度/GPU 監控、完整移除應用程式、連接埠與啟動項管理及 YARA 安全稽核皆永久免費。登入可免費試用 2 次 AI；只需 $1.99 一次性買斷終身會員即可永久解鎖內建 AI 與自訂模型，無任何訂閱月費。",
    },
    {
      q: "清理 Mac 快取安全嗎？會誤刪重要資料嗎？",
      a: "安全可靠。所有清理預設皆移至 macOS 垃圾桶（可隨時還原），並留存完整操作稽核日誌，絕不碰觸個人文件與照片。",
    },
    {
      q: "PopMac 和 CleanMyMac 有何不同？",
      a: "PopMac 以純 SwiftUI 原生打造（僅約 7 MB）並內建 AI 顧問，核心清理、徹底解除安裝、即時監控與安全稽核皆永久免費，不收年費訂閱，AI 功能亦採 $1.99 一次買斷制。",
    },
    {
      q: "支援清理 Xcode、Homebrew、npm、Go 等開發者快取嗎？",
      a: "支援，涵蓋 Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、Python 與 Playwright 建置快取，輕鬆釋放數十 GB 空間。",
    },
    {
      q: "支援 Apple Silicon (M1–M4) 與 Intel Mac 嗎？",
      a: "支援。單一 Universal 通用 DMG 同時原生支援 Apple Silicon 與 Intel Mac（macOS 13+）。",
    },
    {
      q: "一定要授予完全磁碟取用權嗎？",
      a: "非強制。不授權也可使用即時監控、連接埠、啟動項與多數清理功能；授權後可進一步掃描垃圾桶、Safari 與系統 TCC 隱私資料庫。",
    },
    {
      q: "內建 AI 會上傳我的檔案內容嗎？",
      a: "絕不。僅在主動提問時傳送路徑或程序名稱中繼資料，個人檔案內容永遠留在你的 Mac。",
    },
  ],
  ja: [
    {
      kind: "gatekeeper",
      q: "「“PopMac”は開けません（悪質なソフトウェアか確認できません）」と表示されたら？",
      a: "ダイアログで「完了」を押し（「ゴミ箱に入れる」は押さない）、「システム設定 → プライバシーとセキュリティ」下部の「このまま開く」をクリックしてください。ターミナルで xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app でも起動できます。",
    },
    {
      q: "PopMac の内蔵 AI は従来の Mac クリーナーと何が違いますか？",
      a: "従来のツールは難解なキャッシュパスや常駐プロセスを並べるだけでした。PopMac は清掃・監視・ポート・起動項目すべてに AI を組み込み、「消して安全か」の個別判定、数十件の一括分類、システム診断レポート生成をワンクリックで行えます。公式クラウド AI に加え DeepSeek / OpenAI / ローカル Ollama にも対応。",
    },
    {
      q: "PopMac は無料ですか？$1.99 永久会員との違いは？",
      a: "キャッシュ削除、大容量・重複ファイル検出、CPU/温度/GPU リアルタイム監視、アプリ完全削除、ポート管理、スタートアップ管理、YARA セキュリティ監査は永久無料です。ログインで AI を 2 回無料体験でき、$1.99 の買い切りで内蔵 AI と独自モデルが永久に解放されます。",
    },
    {
      q: "Mac のキャッシュを削除しても安全ですか？",
      a: "はい。再生成可能なキャッシュやログのみを対象とし、削除項目はすべて安全にゴミ箱へ移動され操作ログに記録されます。",
    },
    {
      q: "CleanMyMac と何が違いますか？",
      a: "PopMac は純粋 SwiftUI 製の約 7MB の軽量アプリで、AI 診断を標準搭載しつつサブスク不要。主要クリーナーと監視機能は永久無料、AI も $1.99 の買い切りです。",
    },
    {
      q: "Xcode・Homebrew・npm・Go・Cargo などの開発キャッシュも掃除できますか？",
      a: "はい。開発者向けキャッシュ専用スキャナーを搭載しており、10〜60GB もの空き容量を安全に確保できます。",
    },
    {
      q: "Apple Silicon (M1〜M4) と Intel Mac に対応していますか？",
      a: "はい。1 つの Universal DMG で Apple Silicon と Intel Mac（macOS 13 以降）の両方にネイティブ対応しています。",
    },
    {
      q: "フルディスクアクセスは必須ですか？",
      a: "必須ではありませんが、許可するとゴミ箱や Safari、macOS TCC プライバシー権限の詳細監査まで利用できます。アプリ内にドラッグ＆ドロップ案内を内蔵しています。",
    },
    {
      q: "内蔵 AI は個人ファイルの中身をアップロードしますか？",
      a: "いいえ。相談時のみパス名やプロセス名などのメタデータを送信し、ファイルの中身は一切送信しません。",
    },
  ],
  de: [
    {
      kind: "gatekeeper",
      q: "macOS meldet „PopMac wurde nicht geöffnet / Apple konnte nicht überprüfen...“. Was tun?",
      a: "Klicke auf „Fertig“ (NICHT in den Papierkorb), öffne Systemeinstellungen → Datenschutz & Sicherheit, scrolle nach unten und klicke auf „Dennoch öffnen“. Alternativ im Terminal: xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app.",
    },
    {
      q: "Was unterscheidet die integrierte KI von PopMac von klassischen Mac Cleanern?",
      a: "Klassische Cleaner zeigen nur kryptische Pfade und Prozessnamen. PopMac integriert einen KI-Berater direkt in Cleaner, Monitor, Ports, Autostarts und Aktivitätsprotokoll: Prüfe jedes Objekt per Klick auf Löschsicherheit, klassifiziere Dutzende Ports/Daemons in einem Durchgang oder nutze eigene Modelle (DeepSeek, OpenAI, lokales Ollama).",
    },
    {
      q: "Ist PopMac kostenlos? Was bietet Lifetime Pro für $1.99?",
      a: "Alle Kernmodule (Mac-Reinigung, Duplikate, Echtzeit-Monitor, App-Deinstaller, Port-Manager, Autostart & YARA-Audit) sind dauerhaft kostenlos. Einmalig $1.99 schaltet die integrierte Cloud-KI sowie eigene Modelle lebenslang ohne Abo frei.",
    },
    {
      q: "Ist die Cache-Bereinigung mit PopMac sicher?",
      a: "Ja. Alle Dateien werden sicher in den Papierkorb verschoben und im Aktivitätsprotokoll dokumentiert; persönliche Dokumente bleiben unberührt.",
    },
    {
      q: "Wie unterscheidet sich PopMac von CleanMyMac?",
      a: "PopMac ist eine native ~7 MB SwiftUI-App mit integrierter KI und ohne Jahresabo: alle Kernwerkzeuge sind gratis, und KI kostet einmalig $1.99.",
    },
    {
      q: "Bereinigt PopMac Xcode-, Homebrew-, npm-, Go- und Cargo-Caches?",
      a: "Ja, inklusive Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python und Playwright.",
    },
    {
      q: "Läuft PopMac auf Apple Silicon (M1–M4) und Intel Macs?",
      a: "Ja, eine kompakte Universal-DMG unterstützt Apple Silicon und Intel Macs ab macOS 13.",
    },
    {
      q: "Ist Festplattenvollzugriff zwingend nötig?",
      a: "Nein, viele Module laufen direkt. Mit Festplattenvollzugriff werden zusätzlich Papierkorb, Safari und das macOS-TCC-Datenschutz-Audit freigeschaltet.",
    },
    {
      q: "Lädt die KI-Analyse meine Dateiinhalte hoch?",
      a: "Niemals. Es werden nur Metadaten wie Pfad- oder Prozessnamen analysiert.",
    },
  ],
  ko: [
    {
      kind: "gatekeeper",
      q: "‘PopMac을(를) 열 수 없음 / 악성 소프트웨어 확인 불가’ 경고가 뜰 때 해결 방법은?",
      a: "팝업에서 ‘완료’를 누르고(‘휴지통으로 이동’ 금지), 시스템 설정 → 개인정보 보호 및 보안 하단에서 ‘확인 없이 열기’를 클릭하세요. 또는 터미널에서 xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app 실행.",
    },
    {
      q: "PopMac의 내장 AI는 기존 맥 클리너와 무엇이 다른가요?",
      a: "기존 클리너는 알기 어려운 캐시 경로나 프로세스 이름만 보여줍니다. PopMac은 정리·모니터·포트·시작 항목·로그 전반에 AI를 통합해 ‘지워도 안전한가요?’ 원클릭 진단, 수십 개 항목 일괄 분류, AI 유지보수 요약 리포트를 제공하며 공식 클라우드 AI와 DeepSeek / OpenAI / 로컬 Ollama를 모두 지원합니다.",
    },
    {
      q: "PopMac은 무료인가요? $1.99 평생 회원과 차이는 무엇인가요?",
      a: "핵심 맥 클리너, 대용량·중복 파일 정리, 실시간 CPU/온도/GPU 모니터, 앱 완전 삭제, 포트·시작 항목 관리 및 YARA 보안 감사는 평생 무료입니다. 로그인 시 AI 2회 무료 체험이 제공되며, $1.99 일회성 결제로 구독 없이 평생 AI와 사용자 모델을 잠금 해제합니다.",
    },
    {
      q: "맥 캐시를 정리해도 안전한가요?",
      a: "네. 재생성 가능한 캐시와 로그만 대상으로 하며 모든 삭제 항목은 안전하게 휴지통으로 이동되고 활동 로그에 기록됩니다.",
    },
    {
      q: "CleanMyMac과 어떤 점이 다른가요?",
      a: "PopMac은 약 7MB의 순수 SwiftUI 네이티브 앱에 AI 어드바이저까지 탑재하고 연간 구독료가 없습니다. 핵심 기능은 무료, AI는 단 한 번 $1.99입니다.",
    },
    {
      q: "Xcode, Homebrew, npm, Go, Cargo 개발 캐시도 정리되나요?",
      a: "네. 개발자 전용 캐시 스캐너가 포함되어 있어 10~60GB 공간을 손쉽게 확보할 수 있습니다.",
    },
    {
      q: "Apple Silicon(M1~M4)과 Intel Mac 모두 지원하나요?",
      a: "네. 단일 Universal DMG로 Apple Silicon과 Intel Mac(macOS 13 이상)을 모두 네이티브 지원합니다.",
    },
    {
      q: "전체 디스크 접근 권한이 꼭 필요한가요?",
      a: "필수는 아니며 미허용 상태에서도 모니터·포트·개발 캐시 정리가 동작합니다. 허용 시 휴지통, Safari 및 macOS TCC 개인정보 감사까지 확장됩니다.",
    },
    {
      q: "내장 AI가 내 파일 내용을 서버로 업로드하나요?",
      a: "절대 업로드하지 않습니다. 사용자가 요청할 때만 경로·프로세스 이름 등 메타데이터만 분석합니다.",
    },
  ],
  fr: [
    {
      kind: "gatekeeper",
      q: "macOS affiche « PopMac n'a pas été ouvert / impossible de vérifier l'absence de logiciel malveillant ». Que faire ?",
      a: "Cliquez sur « Terminé » (ne cliquez PAS sur Placer dans la corbeille), ouvrez Réglages Système → Confidentialité et sécurité, puis cliquez sur « Ouvrir quand même ». Ou dans le Terminal : xattr -cr /Applications/PopMac.app && open /Applications/PopMac.app.",
    },
    {
      q: "Qu'apporte l'IA intégrée de PopMac par rapport aux nettoyeurs Mac classiques ?",
      a: "Les nettoyeurs classiques affichent des chemins ou processus obscurs. PopMac intègre un conseiller IA partout (nettoyage, moniteur, ports, démarrages, journal) : vérifiez en un clic si un élément peut être supprimé, classez des dizaines de ports/démons d'un coup ou utilisez DeepSeek, OpenAI et Ollama local.",
    },
    {
      q: "PopMac est-il gratuit ? Que débloque Lifetime Pro à $1.99 ?",
      a: "Tous les outils essentiels (nettoyage Mac, doublons, moniteur CPU/température/GPU, désinstalleur complet, ports, démarrages et audit YARA) sont 100 % gratuits à vie. Un paiement unique de $1.99 sans abonnement débloque l'IA cloud et vos modèles perso.",
    },
    {
      q: "Le nettoyage des caches Mac est-il sûr ?",
      a: "Oui. Chaque fichier nettoyé est déplacé en sécurité dans la Corbeille (réversible) et consigné dans le journal d'audit ; vos documents personnels ne sont jamais touchés.",
    },
    {
      q: "Quelle différence avec CleanMyMac ?",
      a: "PopMac est une app SwiftUI native ultra-légère (~7 Mo) avec IA intégrée et sans abonnement annuel : le nettoyeur, le désinstalleur et le moniteur sont gratuits, et l'IA est à $1.99 en paiement unique.",
    },
    {
      q: "PopMac nettoie-t-il Xcode, Homebrew, npm, Go, Cargo et Playwright ?",
      a: "Oui, il inclut des scanners dédiés aux caches développeur permettant de libérer 10 à 60 Go facilement.",
    },
    {
      q: "Est-il compatible Apple Silicon (M1–M4) et Intel ?",
      a: "Oui, un seul DMG Universal fonctionne nativement sur Apple Silicon et Intel (macOS 13+).",
    },
    {
      q: "L'accès complet au disque est-il obligatoire ?",
      a: "Non, la majorité des modules fonctionnent sans. L'autoriser débloque l'analyse de la Corbeille, Safari et l'audit des permissions TCC macOS.",
    },
    {
      q: "L'IA intégrée envoie-t-elle le contenu de mes fichiers ?",
      a: "Jamais. Seules les métadonnées (chemin, nom de processus ou port) sont envoyées lorsque vous cliquez sur Demander à l'IA.",
    },
  ],
};

/**
 * Dedicated multi-page SEO topic hub content (all 7 languages).
 */
export const TOPIC_PAGES = {
  "ai-mac-cleaner": {
    screenshot: "/screenshots/resources.jpg",
    en: {
      title: "AI Mac Cleaner & Built-in AI System Advisor — Ask “Can I Delete This?” — PopMac",
      description:
        "The first lightweight native SwiftUI Mac cleaner powered by built-in AI: ask AI before deleting caches, batch-classify open ports & LaunchAgents, generate AI maintenance reports, or connect DeepSeek / OpenAI / local Ollama.",
      keywords:
        "AI Mac cleaner, AI macOS assistant, AI disk cleaner Mac, Ask AI before deleting Mac cache, AI port analyzer Mac, AI LaunchAgent audit, Ollama Mac cleaner",
      badge: "AI-Powered Mac Cleaner",
      h1: "Stop Guessing What to Delete — Let Built-in AI Explain Your Mac",
      lead: "Every Mac user has stared at mysterious caches, unknown background daemons, or high-CPU processes wondering if they are safe to remove. PopMac embeds a context-aware AI Advisor across every single cleanup, telemetry, port, and security screen.",
      bullets: [
        "One-Click “Safe? AI” Verdict: click AI on any cache folder, large file, process, listening port, or LaunchAgent for an instant purpose & risk breakdown.",
        "Batch AI Classification: tag dozens of ports, startup daemons, and active processes as Safe / Dev Tool / System Core / Risky in a single pass.",
        "Live Context Chat & Maintenance Reports: chat with AI pre-loaded with your Mac's current storage, ports, and audit logs, or generate a clean maintenance report.",
        "Built-in Cloud AI + Your Own Models: start with 2 free trials, or pay $1.99 once for Lifetime Pro—using official PopMac Cloud AI or your own DeepSeek, OpenAI, Qwen, GLM, or 100% private local Ollama.",
      ],
    },
    zh: {
      title: "AI 苹果电脑清理工具：缓存、端口、进程与开机启动项一键智能诊断 — PopMac",
      description:
        "深度接入 AI 的原生 macOS 清理与系统管家：任意缓存、进程、端口或 LaunchAgent 一键问「能不能删 AI」，支持数十项一键批量智能分类、AI 维护报告与 DeepSeek / OpenAI / 本地 Ollama。",
      keywords:
        "AI苹果电脑清理工具, AI Mac清理软件, Mac缓存能不能删AI, AI诊断Mac进程端口, Ollama Mac工具, DeepSeek Mac助手",
      badge: "核心亮点 · 接入 AI",
      h1: "不再靠猜盲删：把 AI 装进苹果电脑清理工具的每一个角落",
      lead: "清理 Mac 时最头疼的不是扫不出文件，而是不知道神秘的缓存目录、后台启动项和占用端口到底能不能删。PopMac 将 AI 智能顾问深度融入清理、监控、端口、启动项与日志全链路。",
      bullets: [
        "单条一键问「能不能删 AI」：点击任意缓存、进程、端口或启动项旁的 AI 按钮，立刻获得用途解析与删除风险评估。",
        "一键批量 AI 分类：同时对几十个监听端口、活跃进程和后台 LaunchAgent 打上「可关闭 / 开发工具 / 系统核心 / 高危」标签。",
        "带本机上下文的 AI 对话与维护报告：自动附带当前磁盘、端口与风险摘要直接提问，并一键生成可读的系统维护报告。",
        "内置官方云端 AI + 自定义模型：注册免费试用 2 次，$1.99 一次性买断终身会员免配 Key 直用，也可接入 DeepSeek / OpenAI / 通义千问 / 本地 Ollama。",
      ],
    },
    "zh-Hant": {
      title: "AI 蘋果電腦清理工具：快取、連接埠、程序與啟動項一鍵智慧診斷 — PopMac",
      description: "深度整合 AI 的原生 macOS 清理管家：單筆問 AI 刪除風險、一鍵批次分類連接埠與啟動項，支援官方雲端 AI 與本地 Ollama。",
      keywords: "AI蘋果電腦清理工具, AI Mac清理, Mac快取AI診斷, Ollama Mac工具",
      badge: "核心亮點 · 接入 AI",
      h1: "不再盲目亂刪：讓內建 AI 看懂你 Mac 上的每一項狀態",
      lead: "PopMac 將 AI 顧問整合至清理、監控、連接埠、啟動項與日誌每個環節，操作前先給出明確風險評估。",
      bullets: [
        "一鍵問「能不能刪 AI」，清楚解釋用途與後果。",
        "一鍵批次分類數十個連接埠、程序與背景啟動項。",
        "自動攜帶本機狀態上下文對話並產生維護報告。",
        "支援官方雲端 AI 以及 DeepSeek / OpenAI / 本地 Ollama。",
      ],
    },
    ja: {
      title: "AI 搭載 Mac クリーナー｜キャッシュ・ポート・起動項目を AI が一瞬診断 — PopMac",
      description: "「これ消して大丈夫？」を全モジュールで AI に即相談。一括分類・AI メンテナンスレポート・DeepSeek / OpenAI / ローカル Ollama に対応。",
      keywords: "AI Mac クリーナー, Mac AI 診断, キャッシュ 削除 判断 AI, Ollama Mac",
      badge: "コア強み · AI 搭載",
      h1: "勘に頼る削除は卒業。内蔵 AI が Mac のすべてを分かりやすく解説",
      lead: "キャッシュ・プロセス・ポート・起動項目のすべての画面に AI アドバイザーを組み込み、安全な整理を支援します。",
      bullets: [
        "「消して安全？」をワンクリックで個別診断。",
        "数十件のポート・プロセス・起動項目を一括 AI 分類。",
        "Mac の現状コンテキスト付き AI チャット＆レポート生成。",
        "公式クラウド AI に加え DeepSeek / OpenAI / ローカル Ollama 対応。",
      ],
    },
    de: {
      title: "KI Mac Cleaner & integrierter KI-Berater — „Kann ich das löschen?“ — PopMac",
      description: "Nativer SwiftUI Mac Cleaner mit KI in jedem Modul: Einzelprüfung vor dem Löschen, 1-Klick-Stapelklassifizierung für Ports & Autostarts plus DeepSeek / OpenAI / Ollama.",
      keywords: "KI Mac Cleaner, AI Mac Cleaner, Mac Cache KI prüfen, Ollama Mac Cleaner",
      badge: "Highlight · Integrierte KI",
      h1: "Nie wieder raten: Integrierte KI erklärt jeden Cache, Port & Prozess",
      lead: "PopMac verbindet native Systemreinigung mit kontextbewusster KI-Analyse direkt an jeder Schaltfläche.",
      bullets: [
        "1-Klick-Prüfung „Sicher?“ für Caches, Prozesse, Ports & LaunchAgents.",
        "Stapelklassifizierung dutzender Einträge in einem Durchgang.",
        "KI-Chat mit aktuellem Systemkontext & Wartungsbericht.",
        "PopMac Cloud KI plus DeepSeek, OpenAI & lokales Ollama ($1.99 einmalig).",
      ],
    },
    ko: {
      title: "AI 맥 클리너 & 내장 AI 어드바이저 — ‘지워도 안전한가요?’ 원클릭 진단 — PopMac",
      description: "정리·모니터·포트·시작 항목 전반에 AI를 통합한 네이티브 SwiftUI 맥 클리너. 원클릭 안전 판정, 일괄 분류, AI 리포트 및 DeepSeek·OpenAI·Ollama 지원.",
      keywords: "AI 맥 클리너, 맥 AI 정리, 맥 캐시 안전 AI 진단, Ollama 맥 클리너",
      badge: "핵심 강점 · AI 탑재",
      h1: "감으로 지우지 마세요 — 내장 AI가 맥의 모든 항목을 설명합니다",
      lead: "낯선 캐시 폴더부터 백그라운드 데몬과 포트까지, 클릭 한 번으로 AI의 명확한 용도 및 위험 판정을 확인하세요.",
      bullets: [
        "항목별 ‘안전한가요? AI’ 원클릭 용도·위험 분석.",
        "수십 개 포트·프로세스·시작 항목 일괄 AI 분류.",
        "현재 맥 상태가 자동 첨부되는 AI 대화 및 유지보수 리포트.",
        "공식 클라우드 AI 및 DeepSeek / OpenAI / 로컬 Ollama 지원.",
      ],
    },
    fr: {
      title: "Nettoyeur Mac IA & Conseiller IA intégré — « Puis-je supprimer ceci ? » — PopMac",
      description: "Nettoyeur Mac SwiftUI natif propulsé par l'IA : diagnostic unitaire, classification par lot des ports et démons, rapports IA et prise en charge DeepSeek / OpenAI / Ollama.",
      keywords: "nettoyeur Mac IA, assistant IA macOS, diagnostic cache Mac IA, Ollama Mac",
      badge: "Point fort · IA intégrée",
      h1: "Ne devinez plus avant de supprimer : l'IA intégrée explique votre Mac",
      lead: "PopMac place un conseiller IA contextuel dans chaque module de nettoyage, surveillance, ports et sécurité.",
      bullets: [
        "Verdict « Sûr ? IA » en un clic sur tout cache, processus, port ou LaunchAgent.",
        "Classification par lot de dizaines d'éléments en une seule passe.",
        "Chat IA avec contexte système en direct et rapports de maintenance.",
        "PopMac Cloud IA inclus + DeepSeek, OpenAI et Ollama local ($1.99 à vie).",
      ],
    },
  },

  "clear-system-data-mac": {
    screenshot: "/screenshots/cleaner.jpg",
    hasHowTo: true,
    en: {
      title: "How to Clear System Data on Mac (macOS Sequoia & Sonoma) — Manual + Free Tool — PopMac",
      description:
        "Mac Storage Full because System Data grew to 50–150 GB? Learn how to check System Settings > Storage, safely clear ~/Library/Caches, prune Time Machine snapshots, or reclaim space in 1 click with PopMac.",
      keywords:
        "clear system data on mac, reduce system data mac, mac storage full, other storage mac, macos sequoia system data huge, free up mac storage, mac cleaner",
      badge: "Clear Mac System Data",
      h1: "How to Clear Huge “System Data” on Mac Safely (macOS Sequoia & Sonoma)",
      lead: "System Data (formerly “Other”) regularly balloons to 40–120 GB from hidden app caches, logs, orphaned Application Support folders, Xcode/Homebrew artifacts, and local Time Machine snapshots. Follow the manual macOS checklist below or automate it safely with PopMac.",
      bullets: [
        "Step 1 · Check Storage Breakdown: Open Apple Menu → System Settings → General → Storage to confirm how many GB are occupied by System Data.",
        "Step 2 · Inspect ~/Library/Caches & Logs: In Finder press ⌘+Shift+G, go to ~/Library/Caches, and move heavy rebuildable browser, IM, and app cache contents to Trash (never delete the Library folder itself).",
        "Step 3 · Remove Orphaned App Support & Dev Caches: Check ~/Library/Application Support for uninstalled apps, plus Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo & local AI model caches.",
        "Step 4 · 1-Click Safe Cleanup with PopMac: PopMac scans every rebuildable System Data source locally with zero file uploads, moves selected items to Trash, and lets built-in AI explain any unfamiliar folder before you delete.",
      ],
    },
    zh: {
      title: "Mac「系统数据」太大怎么清理？彻底释放 20–100 GB 空间（手动 + 一键免费工具）— PopMac",
      description:
        "苹果电脑磁盘空间不足、系统数据暴涨到几十甚至上百 GB？手把手教你先查「系统设置 → 存储空间」、安全清理 ~/Library/Caches 与开发缓存，或用免费原生工具 PopMac 一键移入废纸篓释放空间。",
      keywords:
        "Mac系统数据太大怎么清理, Mac其他存储空间清理, 苹果电脑磁盘空间不足, macOS Sequoia系统数据占用高, Mac清理软件, 苹果电脑清理工具",
      badge: "Mac 系统数据清理",
      h1: "Mac「系统数据」暴涨几十 GB 怎么清理？手动排查 + 一键安全释放",
      lead: "macOS 的「系统数据」（旧称“其他”）动辄吃掉 40~120 GB，元凶几乎都是应用缓存、微信/浏览器容器、残留 Application Support、Xcode/Homebrew 构建产物和本地时间机器快照。以下提供透明的手动步骤和一键安全方案。",
      bullets: [
        "第 1 步 · 查看系统数据占比：打开左上角苹果图标 → 系统设置 → 通用 → 储存空间，确认「系统数据」实际占用了多少 GB。",
        "第 2 步 · 手动排查 ~/Library/Caches：在访达按 ⌘+Shift+G 输入 ~/Library/Caches，只清理体积巨大的浏览器/应用缓存子内容（切勿误删整个资源库目录）。",
        "第 3 步 · 清理卸载残留与开发构建缓存：排查 ~/Library/Application Support 里早已卸载的软件目录，以及 Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo 和本地 AI 模型缓存。",
        "第 4 步 · 用 PopMac 一键本地安全扫描：纯本地运行零上传，精准区分可重建缓存与个人数据，默认安全移入废纸篓，拿不准的目录一键问内置 AI。",
      ],
    },
    "zh-Hant": {
      title: "Mac「系統資料」太大怎麼清理？安全釋放 20–100 GB 空間指南 — PopMac",
      description: "解決 macOS 系統資料（其他空間）暴漲問題：手動檢查 ~/Library/Caches 與本機快照，或用 PopMac 免費原生工具一鍵安全移至垃圾桶。",
      keywords: "Mac系統資料太大, Mac其他儲存空間清理, 蘋果電腦磁碟空間不足, Mac清理工具",
      badge: "系統資料清理指南",
      h1: "如何安全清理 Mac 爆滿的「系統資料」（macOS Sequoia / Sonoma）",
      lead: "從手動排查系統設定、~/Library/Caches 到一鍵清理開發建置快取，所有刪除皆安全移入垃圾桶。",
      bullets: [
        "第 1 步 · 檢查儲存空間：系統設定 → 一般 → 儲存空間查看系統資料佔用。",
        "第 2 步 · 檢查 ~/Library/Caches：透過 Finder 前往資料夾安全整理大型暫存。",
        "第 3 步 · 清理殘留與開發快取：移除 Xcode DerivedData、Homebrew、npm、Go 與孤兒應用資料。",
        "第 4 步 · PopMac 一鍵掃描：100% 本機運作零上傳，內建 AI 協助辨識不明目錄。",
      ],
    },
    ja: {
      title: "Mac の「システムデータ」を減らす・削除する方法（macOS Sequoia 対応）— PopMac",
      description: "Mac のストレージがいっぱい・システムデータが 50〜100GB に膨らんだ時の安全な対処法。手動手順（~/Library/Caches）と無料ネイティブクリーナー PopMac を解説。",
      keywords: "Mac システムデータ 減らす, Mac システムデータ 削除, Mac ストレージ いっぱい, Mac クリーナー 無料",
      badge: "システムデータ削減",
      h1: "肥大化した Mac の「システムデータ」を安全に減らす 4 ステップ",
      lead: "キャッシュ、ログ、アプリの残骸、Xcode/Homebrew 開発キャッシュがシステムデータを圧迫します。手動確認からワンクリック清掃まで安全に解説します。",
      bullets: [
        "ステップ 1 · ストレージ内訳を確認：システム設定 → 一般 → ストレージでシステムデータ容量を確認。",
        "ステップ 2 · ~/Library/Caches を確認：Finder で ⌘+Shift+G を押し、再生成可能な大容量キャッシュのみ整理。",
        "ステップ 3 · アプリ残骸＆開発キャッシュ整理：Xcode DerivedData・Homebrew・npm・Go キャッシュをクリーン。",
        "ステップ 4 · PopMac でワンクリック安全清掃：完全ローカル動作・ゴミ箱経由、迷うフォルダは内蔵 AI が即解説。",
      ],
    },
    de: {
      title: "Mac „Systemdaten“ löschen & verkleinern (macOS Sequoia & Sonoma) — PopMac",
      description: "Mac-Speicher voll wegen riesiger Systemdaten? Manuelle Schritte (~/Library/Caches, Snapshots) plus kostenloser nativer Mac Cleaner PopMac.",
      keywords: "Mac Systemdaten löschen, Mac Systemdaten verkleinern, Mac Speicher voll, Mac Cleaner kostenlos",
      badge: "Systemdaten bereinigen",
      h1: "Riesige „Systemdaten“ auf dem Mac sicher verkleinern",
      lead: "So findest und entfernst du aufgeblähte Caches, Programmreste und Entwickler-Artefakte sicher über den Papierkorb.",
      bullets: [
        "Schritt 1 · Speicher prüfen: Systemeinstellungen → Allgemein → Speicher öffnen.",
        "Schritt 2 · ~/Library/Caches prüfen: Per ⌘+Shift+G große, neu erstellbare App-Caches leeren.",
        "Schritt 3 · Entwickler- & Restdateien entfernen: Xcode DerivedData, Homebrew, npm, Go & verwaiste App-Daten.",
        "Schritt 4 · 1-Klick-Reinigung mit PopMac: 100 % lokal ohne Uploads, sicher über den Papierkorb plus KI-Erklärung.",
      ],
    },
    ko: {
      title: "맥 ‘시스템 데이터’ 줄이기 및 안전 삭제 가이드 (macOS Sequoia) — PopMac",
      description: "맥 저장공간 부족의 주범인 시스템 데이터 50~100GB 해결법: ~/Library/Caches 수동 점검 방법과 무료 네이티브 맥 클리너 PopMac 원클릭 정리.",
      keywords: "맥 시스템 데이터 줄이기, 맥 시스템 데이터 삭제, 맥 저장공간 부족, 맥 클리너 무료",
      badge: "시스템 데이터 정리",
      h1: "거대해진 맥 ‘시스템 데이터’ 안전하게 줄이는 4단계",
      lead: "숨은 앱 캐시, 잔여 파일, Xcode/Homebrew 빌드 캐시로 불어난 시스템 데이터를 개인 파일 손상 없이 정리하세요.",
      bullets: [
        "1단계 · 저장공간 확인: 시스템 설정 → 일반 → 저장공간에서 시스템 데이터 비중 확인.",
        "2단계 · ~/Library/Caches 점검: Finder에서 ⌘+Shift+G로 재생성 가능한 대형 캐시 확인.",
        "3단계 · 개발 캐시 및 잔여물 정리: Xcode DerivedData, Homebrew, npm, Go 캐시 정리.",
        "4단계 · PopMac 원클릭 로컬 정리: 100% 로컬 실행·휴지통 이동, 헷갈리는 폴더는 내장 AI 즉시 판정.",
      ],
    },
    fr: {
      title: "Comment réduire et nettoyer « Données système » sur Mac (macOS Sequoia) — PopMac",
      description: "Stockage Mac saturé par 50 à 100 Go de Données système ? Étapes manuelles (~/Library/Caches) et nettoyage en 1 clic gratuit avec PopMac.",
      keywords: "nettoyer Données système Mac, réduire Données système macOS, stockage Mac saturé, nettoyeur Mac gratuit",
      badge: "Données système Mac",
      h1: "Comment réduire en toute sécurité les « Données système » sur Mac",
      lead: "Caches applicatifs, résidus d'apps et artefacts Xcode/Homebrew gonflent vos Données système. Voici comment les nettoyer sans risque.",
      bullets: [
        "Étape 1 · Vérifier le stockage : Réglages Système → Général → Stockage.",
        "Étape 2 · Examiner ~/Library/Caches : via ⌘+Shift+G dans le Finder, ne vider que les caches reconstructibles.",
        "Étape 3 · Purger résidus et caches dev : Xcode DerivedData, Homebrew, npm, Go et dossiers orphelins.",
        "Étape 4 · Nettoyage local 1-clic avec PopMac : 100 % local, envoi vers la Corbeille et diagnostic IA intégré.",
      ],
    },
  },

  "clear-mac-cache": {
    screenshot: "/screenshots/cleaner.jpg",
    hasHowTo: true,
    en: {
      title: "How to Clear Cache on Mac Safely & Speed Up a Slow MacBook — PopMac",
      description:
        "Clear user app caches, Safari/Chrome browser caches, WeChat/Slack containers, and Xcode/Homebrew/npm developer caches safely on macOS Sequoia & Apple Silicon (M1–M4).",
      keywords:
        "how to clear cache on mac, clear cache mac, mac cache cleaner, speed up slow mac, clear browser cache mac, clean xcode cache, macbook cleaner free",
      badge: "Clear Mac Cache",
      h1: "How to Clear Cache on Mac Safely & Speed Up a Sluggish MacBook",
      lead: "Stale app caches, bloated browser profiles, and gigabytes of developer build caches slow down backups and eat SSD headroom. PopMac separates safe rebuildable caches from user data automatically.",
      bullets: [
        "User & System App Caches: clear bloated caches in ~/Library/Caches and diagnostic logs safely to Trash.",
        "Browser & Messaging Containers: target Chrome, Safari, Arc, Edge, Slack, and WeChat/DingTalk temporary media caches without touching login sessions.",
        "Developer & AI Caches: clean Xcode DerivedData, Homebrew downloads, npm/pnpm/yarn, Go, Cargo, pip/uv, and Playwright browsers in seconds.",
        "Zero Blind Deletion: click “Safe? AI” next to any cache category to confirm what regenerates automatically and what impacts your workflow.",
      ],
    },
    zh: {
      title: "苹果电脑怎么清理缓存？安全清理 Mac 应用、浏览器、微信与开发缓存 — PopMac",
      description:
        "Mac 变卡、空间告急？一键安全清理苹果电脑用户缓存、Safari/Chrome 浏览器缓存、微信/钉钉容器及 Xcode/Homebrew/npm/Go 开发缓存，纯本地运行零上传，移入废纸篓随时可恢复。",
      keywords:
        "Mac怎么清理缓存, 苹果电脑清理缓存, Mac卡顿变慢怎么清理, Mac微信缓存清理, Xcode缓存清理, Mac缓存清理软件",
      badge: "Mac 缓存清理",
      h1: "苹果电脑怎么安全清理缓存？释放 SSD 空间让 Mac 重回丝滑",
      lead: "浏览器历史缓存、即时通讯容器和开发编译产物会悄悄吞噬几十 GB SSD 空间并拖慢整机读写。PopMac 只针对可重建缓存，绝不误删账号登录态与个人文档。",
      bullets: [
        "系统与应用日志缓存：一键安全清理 ~/Library/Caches 与系统诊断日志，默认移入废纸篓。",
        "浏览器与聊天软件容器：覆盖 Chrome、Safari、微信、钉钉临时缓存，保留聊天记录与登录信息。",
        "开发者与本地 AI 缓存：专项扫描 Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、Python 与 Playwright。",
        "删除前 AI 解释：对任何陌生缓存目录点击「能不能删 AI」，先看清楚用途和后果再点清理。",
      ],
    },
    "zh-Hant": {
      title: "Mac 怎麼清理快取？安全清理應用程式、瀏覽器與開發建置快取 — PopMac",
      description: "安全清理 macOS 應用快取、瀏覽器暫存、通訊容器與 Xcode/Homebrew/npm 開發快取，100% 本機執行零上傳。",
      keywords: "Mac清理快取, 蘋果電腦清理快取, Mac變慢清理, Xcode快取清理",
      badge: "Mac 快取清理",
      h1: "如何安全清理 Mac 快取，釋放 SSD 空間並提升流暢度",
      lead: "自動區分可重建快取與個人資料，所有項目預設移入垃圾桶並留存完整日誌。",
      bullets: [
        "安全清理 ~/Library/Caches 與系統日誌。",
        "清理瀏覽器與通訊容器暫存，保留登入狀態。",
        "一鍵掃描 Xcode、Homebrew、npm、Go、Cargo 與 Python 建置快取。",
        "不確定的快取項目可一鍵詢問內建 AI。",
      ],
    },
    ja: {
      title: "Mac のキャッシュを安全に削除する方法｜重くなった MacBook を高速化 — PopMac",
      description: "アプリキャッシュ、Safari/Chrome、Xcode・Homebrew・npm の開発キャッシュを安全にゴミ箱経由で一括クリーン。",
      keywords: "Mac キャッシュ 削除, Mac 動作 重い 改善, Mac クリーナー キャッシュ, Xcode キャッシュ 削除",
      badge: "Mac キャッシュ削除",
      h1: "Mac のキャッシュを安全に削除して動作を軽快にする方法",
      lead: "再生成可能なキャッシュのみを安全に抽出し、大切なログイン情報や個人ファイルは一切触れません。",
      bullets: [
        "~/Library/Caches と診断ログを安全にゴミ箱へ整理。",
        "ブラウザ・チャットアプリの一時キャッシュのみを安全クリーン。",
        "Xcode DerivedData・Homebrew・npm・Go・Cargo 開発キャッシュに対応。",
        "迷うキャッシュは内蔵 AI にワンクリック相談。",
      ],
    },
    de: {
      title: "Mac Cache sicher leeren & langsames MacBook beschleunigen — PopMac",
      description: "App-Caches, Browser-Caches sowie Xcode-, Homebrew- & npm-Entwickler-Caches auf macOS sicher über den Papierkorb bereinigen.",
      keywords: "Mac Cache leeren, MacBook schneller machen, Mac Cache Cleaner, Xcode Cache löschen",
      badge: "Mac Cache leeren",
      h1: "Mac-Cache sicher leeren und wertvollen SSD-Speicher zurückgewinnen",
      lead: "PopMac trennt wiederherstellbare Caches strikt von persönlichen Daten und arbeitet 100 % lokal.",
      bullets: [
        "~/Library/Caches und Systemlogs sicher in den Papierkorb verschieben.",
        "Browser- und Messenger-Caches bereinigen ohne Sitzungsdaten zu verlieren.",
        "Entwickler-Caches: Xcode, Homebrew, npm/pnpm, Go, Cargo, Python & Playwright.",
        "Integrierte KI erklärt unklare Cache-Ordner vor dem Löschen.",
      ],
    },
    ko: {
      title: "맥 캐시 안전하게 삭제하는 방법 & 느려진 맥북 속도 개선 — PopMac",
      description: "앱 캐시, 브라우저 캐시, Xcode·Homebrew·npm 개발 캐시를 개인 파일 손상 없이 휴지통으로 안전하게 정리하세요.",
      keywords: "맥 캐시 삭제, 맥북 속도 향상, 맥 캐시 정리 프로그램, Xcode 캐시 삭제",
      badge: "맥 캐시 삭제",
      h1: "맥 캐시를 안전하게 삭제하고 느려진 맥북을 쾌적하게",
      lead: "재생성 가능한 캐시만 정확히 골라 100% 로컬에서 안전하게 휴지통으로 정리합니다.",
      bullets: [
        "~/Library/Caches 및 시스템 로그 안전 정리.",
        "브라우저·메신저 임시 캐시만 선별 정리.",
        "Xcode, Homebrew, npm/pnpm, Go, Cargo, Python 개발 캐시 원클릭 정리.",
        "삭제 전 내장 AI로 안전 여부 즉시 확인.",
      ],
    },
    fr: {
      title: "Comment vider le cache sur Mac sans risque et accélérer un Mac lent — PopMac",
      description: "Nettoyez caches applicatifs, navigateurs et caches développeur Xcode/Homebrew/npm sur macOS en toute sécurité et 100 % en local.",
      keywords: "vider cache Mac, nettoyer cache macOS, accélérer Mac lent, nettoyer cache Xcode",
      badge: "Vider le cache Mac",
      h1: "Videz le cache de votre Mac en toute sécurité et gagnez en fluidité",
      lead: "PopMac cible uniquement les caches reconstructibles, sans jamais toucher vos documents ni vos sessions.",
      bullets: [
        "Nettoyage sûr de ~/Library/Caches et des journaux vers la Corbeille.",
        "Caches navigateurs et messageries purgés sans perdre vos connexions.",
        "Caches développeur : Xcode, Homebrew, npm/pnpm, Go, Cargo et Playwright.",
        "Vérification IA en un clic avant chaque suppression.",
      ],
    },
  },

  "mac-duplicate-finder": {
    screenshot: "/screenshots/cleaner.jpg",
    hasHowTo: true,
    en: {
      title: "Free Mac Duplicate File Finder & Large File Cleaner (SHA-256 Verified) — PopMac",
      description:
        "Find exact duplicate files and hidden gigabyte-sized files on Mac for free. PopMac uses 3-stage verification (File Size → Header Hash → Full SHA-256) so you never delete the wrong copy.",
      keywords:
        "mac duplicate file finder free, find duplicate files on mac, mac large file finder, remove duplicate photos mac, free mac cleaner, sha256 duplicate finder mac",
      badge: "Duplicate & Large Files",
      h1: "Find & Remove Exact Duplicate Files and Hidden Large Files on Mac",
      lead: "Duplicate downloads, archive copies, video exports, and forgotten DMG installers quietly consume tens of gigabytes. PopMac verifies byte-for-byte SHA-256 equality and keeps one safe original automatically.",
      bullets: [
        "3-Stage Exact Hash Pipeline: filters by exact file size → fast partial head hash → full cryptographic SHA-256 so zero false positives occur.",
        "Smart Keeper Selection: automatically preserves one original copy per duplicate group while selecting redundant copies for safe removal.",
        "Hidden Large File Scanner: scan any folder (Home, Downloads, Movies, external drives) ranked by size to spot multi-GB space hogs in seconds.",
        "100% Free & Reversible: moves removed copies to macOS Trash and logs every reclaimed byte locally.",
      ],
    },
    zh: {
      title: "免费 Mac 重复文件清理与大文件扫描工具（SHA-256 精确去重）— PopMac",
      description:
        "免费精准找出苹果电脑里的重复文件和隐藏 GB 级大文件：通过「文件大小 → 头部采样 → 完整 SHA-256」三阶段校验保证零误删，自动保留原件，安全移入废纸篓。",
      keywords:
        "Mac重复文件清理, 免费Mac去重软件, Mac查找大文件, 苹果电脑清理重复文件, Mac磁盘空间分析, 免费Mac清理软件",
      badge: "重复文件与大文件",
      h1: "三阶段 SHA-256 零误删去重，秒查 Mac 隐藏大文件",
      lead: "重复下载的安装包、导出的视频副本和历史压缩包往往悄悄占用几十 GB 空间。PopMac 采用逐字节哈希校验，自动保留一份原件，只把多余副本安全移入废纸篓。",
      bullets: [
        "三阶段精确哈希去重：先按文件大小初筛 → 头部快速哈希 → 完整 SHA-256 校验，100% 确认内容完全一致才标记。",
        "智能保留原件：每组重复文件自动锁定保留 1 份原件，绝不会把整组文件全删光。",
        "自定义目录大文件定位：支持扫描主目录、下载文件夹或任意项目目录，按体积从大到小一目了然。",
        "永久免费且可还原：所有清理均先进入废纸篓并在本地审计日志中记录路径与释放空间。",
      ],
    },
    "zh-Hant": {
      title: "免費 Mac 重複檔案清理與大檔案掃描工具（SHA-256 精準去重）— PopMac",
      description: "透過三階段 SHA-256 雜湊校驗零誤刪找出重複副本與隱藏大檔案，自動保留原件，永久免費。",
      keywords: "Mac重複檔案清理, Mac尋找大檔案, 免費Mac去重工具",
      badge: "重複與大檔案",
      h1: "三階段 SHA-256 精準去重，快速找出 Mac 隱藏大檔案",
      lead: "逐位元組校驗確保零誤判，自動保留原件並將多餘副本安全移至垃圾桶。",
      bullets: [
        "大小 → 檔頭取樣 → 完整 SHA-256 三階段精準比對。",
        "自動保留每組原件，避免誤刪唯一檔案。",
        "自由選擇資料夾快速掃描 GB 級大檔案。",
        "完全免費、本機運作、預設移入垃圾桶。",
      ],
    },
    ja: {
      title: "無料 Mac 重複ファイル削除＆大容量ファイル検索（SHA-256 照合）— PopMac",
      description: "サイズ → 先頭ハッシュ → 完全 SHA-256 の 3 段階照合で誤検出ゼロの重複ファイル削除と大容量ファイル探索を無料で。",
      keywords: "Mac 重複ファイル 削除 無料, Mac 大容量ファイル 検索, Mac ストレージ 掃除",
      badge: "重複＆大容量ファイル",
      h1: "SHA-256 完全一致照合で Mac の重複ファイル＆大容量ファイルを安全整理",
      lead: "原本 1 つを自動で保護しながら、無駄なコピーや隠れた数 GB ファイルを安全にゴミ箱へ整理します。",
      bullets: [
        "サイズ → 部分ハッシュ → 完全 SHA-256 の 3 段階検証で誤判定ゼロ。",
        "グループごとに原本を自動保護し、余分なコピーのみ選択。",
        "任意のフォルダから大容量ファイルをサイズ順に抽出。",
        "完全無料・完全ローカル実行・ゴミ箱経由で復元可能。",
      ],
    },
    de: {
      title: "Kostenloser Mac Duplikat-Finder & Große-Dateien-Scanner (SHA-256) — PopMac",
      description: "Finde exakte Dateiduplikate und versteckte Gigabyte-Dateien auf dem Mac kostenlos mit 3-Stufen-SHA-256-Prüfung.",
      keywords: "Mac Duplikate finden kostenlos, Mac große Dateien finden, Mac Speicher aufräumen",
      badge: "Duplikate & Große Dateien",
      h1: "Exakte Duplikate & versteckte Gigabyte-Dateien auf dem Mac sicher finden",
      lead: "3-Stufen-SHA-256-Verifizierung schützt immer ein Original und verschiebt Kopien sicher in den Papierkorb.",
      bullets: [
        "Größe → Teil-Hash → vollständiger SHA-256 ohne Fehlalarme.",
        "Intelligente Original-Erhaltung pro Duplikatgruppe.",
        "Beliebige Ordner nach den größten Speicherfressern durchsuchen.",
        "100 % kostenlos, lokal und über den Papierkorb rückgängig machbar.",
      ],
    },
    ko: {
      title: "무료 맥 중복 파일 제거 & 대용량 파일 찾기 (SHA-256 검증) — PopMac",
      description: "크기 → 부분 해시 → 전체 SHA-256 3단계 검증으로 오탐 없이 맥 중복 파일과 숨은 대용량 파일을 무료로 정리하세요.",
      keywords: "맥 중복 파일 제거 무료, 맥 대용량 파일 찾기, 맥 용량 정리",
      badge: "중복 & 대용량 파일",
      h1: "SHA-256 3단계 검증으로 맥 중복 파일과 대용량 파일 안전 정리",
      lead: "각 그룹의 원본 1개는 자동 보호하고 불필요한 사본만 휴지통으로 안전하게 이동합니다.",
      bullets: [
        "크기 → 헤더 해시 → 전체 SHA-256 3단계 정확 일치 검증.",
        "원본 파일 자동 보존으로 실수 삭제 방지.",
        "원하는 폴더의 GB 단위 대용량 파일 즉시 탐색.",
        "완전 무료·로컬 실행·휴지통 복원 지원.",
      ],
    },
    fr: {
      title: "Chercheur de doublons Mac gratuit & gros fichiers (vérifié SHA-256) — PopMac",
      description: "Détectez les doublons exacts et les gros fichiers cachés sur Mac gratuitement grâce à la vérification SHA-256 en 3 étapes.",
      keywords: "supprimer doublons Mac gratuit, trouver gros fichiers Mac, nettoyer espace Mac",
      badge: "Doublons & Gros fichiers",
      h1: "Trouvez vos doublons exacts et gros fichiers cachés sur Mac",
      lead: "Une vérification SHA-256 en 3 étapes conserve toujours l'original et envoie les copies vers la Corbeille.",
      bullets: [
        "Pipeline Taille → Hash partiel → SHA-256 complet sans faux positifs.",
        "Conservation automatique d'un original par groupe de doublons.",
        "Analyse de n'importe quel dossier par taille décroissante.",
        "100 % gratuit, local et réversible via la Corbeille.",
      ],
    },
  },

  "clean-mac-storage": {
    screenshot: "/screenshots/cleaner.jpg",
    en: {
      title: "How to Free Up Mac Storage & Clean macOS System / Developer Caches — PopMac",
      description:
        "Reclaim 10–60 GB on macOS safely. Clean system logs, browser & IM caches, Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python caches, large files, and exact SHA-256 duplicates.",
      keywords:
        "free up Mac storage, clean Mac cache, macOS System Data cleaner, Xcode DerivedData cleaner, Homebrew cache clean, npm cache Mac, Mac duplicate file finder, Mac large file scanner",
      badge: "Mac Storage & Cache Cleanup Guide",
      h1: "Free Up Mac Storage Safely Without Touching Personal Files",
      lead: "macOS \"System Data\" grows silently from app caches, browser bloat, Xcode DerivedData, Homebrew downloads, and duplicate archives. PopMac scans every rebuildable cache and moves selected items safely to Trash.",
      bullets: [
        "System & Browser Caches: safely clear user caches, diagnostic logs, Safari/Chrome caches, and IM app containers.",
        "Developer Build Caches: reclaim gigabytes from Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python pip/uv, and Playwright.",
        "Large Files & 3-Stage SHA-256 Deduplication: find hidden multi-GB files and verified exact duplicates without false positives.",
        "Reversible & Audited: every cleanup goes to macOS Trash first and writes a timestamped entry to the Activity Audit Log.",
      ],
    },
    zh: {
      title: "苹果电脑存储空间清理指南：安全清理 Mac 系统数据、开发缓存与重复文件 — PopMac",
      description:
        "解决苹果电脑「系统数据」占用过大问题：一键安全扫描并清理 macOS 日志、浏览器与微信/钉钉缓存、Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、大文件及 SHA-256 重复文件。",
      keywords:
        "苹果电脑清理存储空间, Mac系统数据太大怎么清理, Mac缓存清理工具, Xcode DerivedData清理, Mac清理微信缓存, Mac重复文件清理, 苹果电脑清理大文件",
      badge: "苹果电脑存储清理专题",
      h1: "安全释放 Mac 存储空间，彻底治好「系统数据」暴涨",
      lead: "苹果电脑用久了动辄几十 GB 被「系统数据」吃掉，大多来自应用缓存、聊天容器、Xcode 构建产物与重复文件。PopMac 精准识别可重建缓存，默认安全移入废纸篓，绝不误删个人文档。",
      bullets: [
        "系统与应用缓存：覆盖用户缓存、崩溃日志、浏览器缓存及微信/钉钉容器残留。",
        "开发者缓存清理：一键清理 Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、Python 与 Playwright，单次可省 10~60 GB。",
        "大文件定位与三阶段去重：通过「文件大小 → 头部哈希 → 完整 SHA-256」精准揪出重复副本。",
        "全程可还原有记录：所有清理默认进入废纸篓，并在操作审计日志留存完整路径与释放体积。",
      ],
    },
    "zh-Hant": {
      title: "Mac 儲存空間清理指南：安全清理系統資料、開發快取與重複檔案 — PopMac",
      description: "輕鬆釋放 10–60 GB macOS 空間：安全清理系統日誌、瀏覽器快取、Xcode DerivedData、Homebrew、npm/pnpm、大檔案與 SHA-256 重複檔案。",
      keywords: "Mac儲存空間清理, macOS系統資料太大, Mac快取清理, Xcode快取清理, Mac重複檔案去重",
      badge: "Mac 空間清理專題",
      h1: "安全釋放蘋果電腦儲存空間，告別「系統資料」爆滿",
      lead: "PopMac 專為 macOS 打造，精準掃描可重建的系統與開發建置快取，所有項目皆安全移入垃圾桶並保留稽核日誌。",
      bullets: [
        "系統與瀏覽器快取：安全清理日誌、瀏覽器暫存與通訊軟體容器。",
        "開發者建置快取：一鍵清理 Xcode、Homebrew、npm/pnpm、Go、Cargo、Python 與 Playwright。",
        "大檔案與三階段 SHA-256 去重：零誤判找出真正重複的檔案副本。",
        "可還原且透明：預設移至垃圾桶，操作日誌逐筆記錄。",
      ],
    },
    ja: {
      title: "Mac のストレージ空き容量を増やす方法｜システムデータ・開発キャッシュ削除 — PopMac",
      description: "macOS の「システムデータ」肥大化を安全に解消。ブラウザ・Xcode・Homebrew・npm・大容量・重複ファイルをゴミ箱経由で安全クリーン。",
      keywords: "Mac ストレージ 空き容量, macOS システムデータ 削除, Mac キャッシュ 削除, Xcode DerivedData 削除, Mac 重複ファイル 削除",
      badge: "Mac ストレージ解放ガイド",
      h1: "個人ファイルを傷つけず、Mac の空き容量を安全に解放",
      lead: "肥大化した macOS のシステムデータや開発キャッシュを検出し、すべてゴミ箱経由で安全に整理します。",
      bullets: [
        "システム＆ブラウザキャッシュ：ログ・ブラウザ一時ファイル・チャットコンテナを安全に整理。",
        "開発者ビルドキャッシュ：Xcode DerivedData、Homebrew、npm/pnpm、Go、Cargo、Python を一括クリーン。",
        "大容量＆3段階 SHA-256 重複検出：隠れた数 GB ファイルや完全一致コピーを正確に抽出。",
        "復元可能＆監査ログ付き：すべてゴミ箱へ移動し、解放容量を履歴に記録。",
      ],
    },
    de: {
      title: "Mac Speicher freigeben: Systemdaten, Caches & Duplikate sicher bereinigen — PopMac",
      description: "Gib 10–60 GB auf macOS sicher frei: Systemlogs, Browser-Caches, Xcode DerivedData, Homebrew, npm, große Dateien und exakte SHA-256-Duplikate.",
      keywords: "Mac Speicher freigeben, macOS Systemdaten löschen, Mac Cache leeren, Xcode DerivedData löschen, Mac Duplikate finden",
      badge: "Mac-Speicher-Ratgeber",
      h1: "macOS-Speicher sicher freigeben — ohne Risiko für persönliche Daten",
      lead: "PopMac erkennt wiederherstellbare System- und Entwickler-Caches sowie echte Duplikate und verschiebt alles sicher in den Papierkorb.",
      bullets: [
        "System- & Browser-Caches sicher bereinigen.",
        "Entwickler-Caches: Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python & Playwright.",
        "Große Dateien & 3-Stufen-SHA-256-Duplikatsuche ohne Fehlalarme.",
        "Jederzeit wiederherstellbar über den macOS-Papierkorb samt Protokoll.",
      ],
    },
    ko: {
      title: "맥 저장공간 확보 가이드: macOS 시스템 데이터·개발 캐시·중복 파일 안전 정리 — PopMac",
      description: "macOS 시스템 데이터 용량 부족 해결: 브라우저·Xcode·Homebrew·npm 캐시, 대용량 및 SHA-256 중복 파일을 휴지통으로 안전하게 정리하세요.",
      keywords: "맥 저장공간 확보, macOS 시스템 데이터 정리, 맥 캐시 삭제, Xcode 캐시 삭제, 맥 중복 파일 제거",
      badge: "맥 저장공간 정리 가이드",
      h1: "개인 파일 걱정 없이 맥 저장공간을 안전하게 확보하세요",
      lead: "PopMac은 재생성 가능한 시스템·개발 캐시와 정확한 중복 파일만 골라 휴지통으로 안전하게 정리합니다.",
      bullets: [
        "시스템·브라우저·메신저 캐시 정밀 정리.",
        "개발자 캐시: Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python, Playwright 지원.",
        "대용량 파일 탐색 및 3단계 SHA-256 중복 파일 제거.",
        "휴지통 이동 및 전체 활동 감사 로그로 안심 복원 가능.",
      ],
    },
    fr: {
      title: "Comment libérer de l'espace disque sur Mac : caches système, Xcode & doublons — PopMac",
      description: "Récupérez 10 à 60 Go sur macOS en toute sécurité : caches système, navigateurs, Xcode DerivedData, Homebrew, npm, gros fichiers et doublons SHA-256.",
      keywords: "libérer espace disque Mac, nettoyer Données système macOS, vider cache Mac, nettoyer Xcode DerivedData, supprimer doublons Mac",
      badge: "Guide stockage Mac",
      h1: "Libérez l'espace de votre Mac sans jamais toucher vos fichiers personnels",
      lead: "PopMac identifie les caches reconstructibles et les doublons exacts, puis déplace chaque élément en sécurité dans la Corbeille.",
      bullets: [
        "Caches système, journaux, navigateurs et conteneurs de messagerie.",
        "Caches développeur : Xcode DerivedData, Homebrew, npm/pnpm, Go, Cargo, Python et Playwright.",
        "Détection de gros fichiers et déduplication SHA-256 en 3 étapes.",
        "100 % réversible via la Corbeille avec journal d'audit horodaté.",
      ],
    },
  },

  "mac-monitor": {
    screenshot: "/screenshots/resources.jpg",
    en: {
      title: "Mac System Monitor & Apple Silicon Temperature in Menu Bar — PopMac",
      description:
        "Free real-time macOS performance monitor for Apple Silicon (M1–M4) & Intel: per-E/P-core CPU, chip temperature, GPU load, memory pressure & Swap, SSD I/O, network speed & AI process inspector.",
      keywords:
        "Mac system monitor, Apple Silicon temperature monitor, Mac CPU temperature menu bar, iStat Menus free alternative, Mac memory pressure monitor, Mac network speed menu bar",
      badge: "Live Mac Monitor",
      h1: "Real-Time Mac CPU, Apple Silicon Temperature & Menu Bar Telemetry",
      lead: "Track efficiency & performance CPU cores, live M1–M4 chip temperature, GPU render load, memory pressure & Swap, SSD read/write throughput, and live network speed—pinned cleanly in your macOS menu bar.",
      bullets: [
        "Per-Core CPU & Chip Temperature: separate E-core and P-core utilization bars alongside real-time Apple Silicon thermal sensors.",
        "GPU, Memory Pressure & Swap: spot memory leaks and high-VRAM processes instantly with visual breakdown bars.",
        "Customizable Menu Bar Strip: pin CPU %, GPU %, Memory %, Network Speed, Disk %, or Temperature directly to the top menu bar.",
        "Process Inspector & AI Check: double-click any process to inspect its binary path, open files & listening ports, or ask built-in AI before quitting.",
      ],
    },
    zh: {
      title: "Mac 实时性能监控与 Apple Silicon 温度显示（状态栏常驻）— PopMac",
      description:
        "免费轻量原生 macOS 性能监控工具：秒级刷新大小核 CPU、M1–M4 芯片温度、GPU 负载、内存压力与 Swap、SSD 读写与实时网速，支持菜单栏自定义常驻与 AI 进程透视。",
      keywords:
        "Mac性能监控软件, 苹果电脑温度监控, Apple Silicon温度显示, Mac状态栏网速监控, iStat Menus免费替代, Mac查看CPU内存占用",
      badge: "Mac 实时性能监控",
      h1: "秒级监控苹果电脑 CPU、芯片温度、GPU 与状态栏网速",
      lead: "无需购买昂贵的系统监控插件，PopMac 原生提供大小核 CPU、Apple Silicon 实时温度、内存压力与 Swap、磁盘/网络吞吐监控，并支持一键常驻 macOS 顶部状态栏。",
      bullets: [
        "能效核 / 性能核 CPU 与温度：实时读取 Apple Silicon 芯片温度与每颗核心负载曲线。",
        "GPU、内存压力与 Swap 透视：直观显示活跃内存、联动内存、压缩内存与虚拟内存占用。",
        "顶部菜单栏自由组合：自由勾选 CPU、GPU、内存、网速、磁盘或温度常驻状态栏。",
        "进程详情与 AI 诊断：双击任意高占用进程查看命令行路径与端口，一键问 AI 能不能结束。",
      ],
    },
    "zh-Hant": {
      title: "Mac 即時效能監控與 Apple Silicon 溫度顯示（選單列常駐）— PopMac",
      description: "免費原生 macOS 效能監控：即時顯示大小核 CPU、M1–M4 溫度、GPU、記憶體壓力、SSD 讀寫與網速，支援頂部選單列常駐。",
      keywords: "Mac效能監控, Apple Silicon溫度監控, Mac選單列網速, iStat Menus免費替代",
      badge: "即時效能監控",
      h1: "即時掌握 Mac 的 CPU、晶片溫度、GPU 與選單列網速",
      lead: "原生 SwiftUI 打造，支援 Apple Silicon 溫度感測、記憶體壓力與頂部選單列自由常駐。",
      bullets: [
        "分核 CPU 與 Apple Silicon 即時溫度監控。",
        "GPU 負載、記憶體壓力與 Swap 視覺化分析。",
        "頂部選單列自訂顯示 CPU / 網速 / 溫度等指標。",
        "程序詳情透視與內建 AI 輔助判斷。",
      ],
    },
    ja: {
      title: "Mac リソース監視＆Apple Silicon 温度モニター（メニューバー常駐）— PopMac",
      description: "無料の純粋 SwiftUI 製 macOS モニター：コア別 CPU・M1〜M4 チップ温度・GPU・メモリ圧迫・SSD/通信速度をメニューバーに常駐表示。",
      keywords: "Mac CPU 温度 監視, Apple Silicon 温度, Mac メニューバー 監視, iStat Menus 代替 無料",
      badge: "リアルタイム監視",
      h1: "Mac の CPU・Apple Silicon 温度・GPU・通信速度をリアルタイム監視",
      lead: "E/P コア別 CPU、チップ温度、メモリ＆スワップ、ディスク・ネットワーク速度をメニューバーで常時確認できます。",
      bullets: [
        "E/P コア別 CPU 使用率＆Apple Silicon 温度センサー対応。",
        "GPU 負荷・メモリ圧迫度・スワップ使用量を可視化。",
        "メニューバーに表示する項目を自由にオン/オフ。",
        "プロセス詳細表示＆内蔵 AI 診断に対応。",
      ],
    },
    de: {
      title: "Mac System-Monitor & Apple Silicon Temperatur in der Menüleiste — PopMac",
      description: "Kostenloser nativer macOS-Monitor: CPU pro Kern, M1–M4 Temperatur, GPU-Last, Speicherdruck & Swap, SSD-I/O & Netzwerkgeschwindigkeit in der Menüleiste.",
      keywords: "Mac Temperatur Monitor, Apple Silicon Temperatur, Mac Menüleiste Monitor, iStat Menus Alternative kostenlos",
      badge: "Live-Monitor",
      h1: "CPU, Apple-Silicon-Temperatur, GPU & Netzwerk in Echtzeit überwachen",
      lead: "Alle wichtigen Systemwerte auf einen Blick — im Dashboard und kompakt in der macOS-Menüleiste.",
      bullets: [
        "E/P-Kern-CPU-Auslastung und echte Apple-Silicon-Temperatur.",
        "GPU-Last, Speicherdruck & Swap übersichtlich dargestellt.",
        "Frei konfigurierbare Menüleisten-Anzeige.",
        "Prozess-Inspektor mit 1-Klick-KI-Erklärung.",
      ],
    },
    ko: {
      title: "맥 실시간 성능 모니터 & 애플 실리콘 온도 메뉴 막대 표시 — PopMac",
      description: "무료 네이티브 macOS 모니터: 코어별 CPU, M1~M4 칩 온도, GPU 부하, 메모리 압력 및 스왑, SSD·네트워크 속도를 메뉴 막대에 실시간 표시.",
      keywords: "맥 온도 모니터링, 애플 실리콘 온도, 맥 메뉴 막대 모니터, iStat Menus 무료 대안",
      badge: "실시간 모니터링",
      h1: "맥 CPU·애플 실리콘 온도·GPU·네트워크를 메뉴 막대에서 실시간 확인",
      lead: "E/P 코어별 CPU, 칩 온도, 메모리 압력 및 스왑, 디스크·네트워크 처리량을 초 단위로 추적합니다.",
      bullets: [
        "코어별 CPU 사용률 및 Apple Silicon 실시간 온도 지원.",
        "GPU 부하, 메모리 압력, 스왑 사용량 한눈에 확인.",
        "상단 메뉴 막대 표시 항목 자유 선택.",
        "프로세스 상세 추적 및 내장 AI 진단 지원.",
      ],
    },
    fr: {
      title: "Moniteur système Mac & température Apple Silicon dans la barre de menus — PopMac",
      description: "Moniteur macOS natif gratuit : cœurs CPU, température M1–M4, GPU, pression mémoire & Swap, SSD et débit réseau en temps réel dans la barre de menus.",
      keywords: "moniteur température Mac, température Apple Silicon, moniteur barre de menus Mac, alternative gratuite iStat Menus",
      badge: "Moniteur temps réel",
      h1: "Surveillez CPU, température Apple Silicon, GPU et réseau en temps réel",
      lead: "Suivez chaque cœur CPU, la température de la puce, la pression mémoire et les débits directement depuis la barre de menus.",
      bullets: [
        "Cœurs E/P détaillés et capteurs thermiques Apple Silicon en direct.",
        "Charge GPU, pression mémoire et Swap visualisés clairement.",
        "Indicateurs personnalisables dans la barre de menus macOS.",
        "Inspecteur de processus avec diagnostic IA en un clic.",
      ],
    },
  },

  "mac-app-uninstaller": {
    screenshot: "/screenshots/uninstaller.jpg",
    en: {
      title: "Complete Mac App Uninstaller — Remove Leftover Caches, Containers & LaunchAgents — PopMac",
      description:
        "Dragging a Mac app to Trash leaves gigabytes of Containers, Preferences, Caches, and LaunchAgents behind. PopMac matches every leftover artifact accurately for spotless removal.",
      keywords:
        "Mac app uninstaller, completely uninstall Mac apps, remove leftover app files macOS, AppCleaner alternative, delete Mac LaunchAgents, uninstall software on Mac",
      badge: "Complete App Removal",
      h1: "Completely Uninstall Mac Apps & Every Hidden Leftover File",
      lead: "Deleting an app from /Applications leaves orphaned Containers, Application Support data, Preferences, Caches, and background daemons behind. PopMac inspects bundle identifiers precisely so nothing stray remains.",
      bullets: [
        "Automatic Bundle Matching: links each .app to its Containers, Group Containers, Caches, Preferences, Logs, and Application Support.",
        "Background LaunchAgent Cleanup: detects and removes lingering startup agents left behind by removed apps.",
        "Built-in Safety Guards: prevents accidental deletion of Apple system bundles or unrelated shared data.",
        "One-Click AI Check: unsure what a helper folder does? Ask built-in AI before moving it to Trash.",
      ],
    },
    zh: {
      title: "苹果电脑彻底卸载软件工具：清除 Mac 应用残留缓存、容器与后台启动项 — PopMac",
      description:
        "直接把 Mac 应用拖进废纸篓会留下大量 Containers、Preferences、Caches 和开机启动项残留。PopMac 按 Bundle ID 精准匹配全部关联文件，一键彻底卸载不留垃圾。",
      keywords:
        "苹果电脑怎么彻底卸载软件, Mac卸载软件工具, Mac应用残留清理, AppCleaner替代, Mac删除后台启动项, macOS彻底卸载应用",
      badge: "Mac 应用完整卸载",
      h1: "彻底卸载苹果电脑软件，清扫每一处隐藏残留文件",
      lead: "在 macOS 中只把软件拖进废纸篓，仍会在 ~/Library 中留下 Containers、Application Support、偏好设置、缓存和后台 LaunchAgents。PopMac 精准扫描全部关联残留，勾选即可一次性清干净。",
      bullets: [
        "精准关联匹配：自动关联应用本体与 Containers、Caches、Preferences、Logs 及 Application Support。",
        "连带清理后台启动项：自动识别并清理附带的 LaunchAgents / 孤儿残留项。",
        "路径安全防护：内置高危系统目录保护机制，绝不误删系统核心文件。",
        "AI 辅助判断：遇到看不懂的残留文件，一键问内置 AI 确认用途再删。",
      ],
    },
    "zh-Hant": {
      title: "Mac 應用程式完整移除工具：徹底清除殘留快取、容器與背景啟動項 — PopMac",
      description: "別只把 App 拖進垃圾桶！PopMac 精準關聯 Containers、Preferences、Caches 與 LaunchAgents，一鍵徹底解除安裝。",
      keywords: "Mac徹底解除安裝, Mac移除軟體工具, 清理Mac應用殘留, AppCleaner替代",
      badge: "Mac 完整解除安裝",
      h1: "徹底移除 Mac 應用程式與所有隱藏殘留檔案",
      lead: "PopMac 自動比對應用程式本體與所有關聯容器、偏好設定、快取與背景啟動項，一次移至垃圾桶不留痕跡。",
      bullets: [
        "自動比對 Containers、Preferences、Caches 與 Application Support。",
        "同步清查並停用附帶的背景 LaunchAgents。",
        "內建系統安全防護，避免誤刪關鍵系統元件。",
        "內建 AI 協助解釋殘留項目用途。",
      ],
    },
    ja: {
      title: "Mac アプリ完全アンインストーラー｜関連キャッシュ・設定・起動項目まで徹底削除 — PopMac",
      description: "アプリ本体をゴミ箱へ捨てるだけでは残る Containers・Caches・Preferences・LaunchAgents を一括検出して完全にアンインストール。",
      keywords: "Mac アプリ 完全削除, Mac アンインストーラー 無料, AppCleaner 代替, Mac 関連ファイル 削除",
      badge: "Mac 完全アンインストール",
      h1: "Mac アプリを関連キャッシュ・起動項目ごと綺麗に完全削除",
      lead: "アプリ本体に紐づくライブラリ残留ファイルを正確に抽出し、ワンクリックで安全にゴミ箱へ整理します。",
      bullets: [
        "Containers・Preferences・Caches・Application Support を自動紐付け。",
        "孤立した LaunchAgents / バックグラウンド項目も同時に検出。",
        "システム保護ガードにより重要ファイルの誤削除を防止。",
        "不明な残留項目は内蔵 AI にワンクリック相談可能。",
      ],
    },
    de: {
      title: "Mac Apps restlos deinstallieren — Caches, Container & LaunchAgents entfernen — PopMac",
      description: "Entferne Mac-Programme inklusive Containers, Preferences, Caches, Application Support und LaunchAgents sauber über den Papierkorb.",
      keywords: "Mac Apps restlos deinstallieren, Mac App Uninstaller kostenlos, AppCleaner Alternative, Mac Programmreste entfernen",
      badge: "Vollständiger Deinstaller",
      h1: "Mac-Apps samt versteckter Restdateien rückstandslos entfernen",
      lead: "PopMac ordnet jedem Programm präzise alle zugehörigen Library-Ordner und Autostart-Einträge zu.",
      bullets: [
        "Automatische Zuordnung von Containers, Caches, Preferences & Application Support.",
        "Erkennt verwaiste LaunchAgents und Hintergrunddienste.",
        "Integrierter Systemschutz verhindert das Löschen kritischer Dateien.",
        "KI-Erklärung auf Knopfdruck bei unklaren Ordnern.",
      ],
    },
    ko: {
      title: "맥 앱 완전 삭제 프로그램 — 잔여 캐시·컨테이너·시작 항목까지 깔끔 제거 — PopMac",
      description: "앱만 휴지통에 버리면 남는 Containers, Preferences, Caches, LaunchAgents를 정확히 매칭해 한 번에 완전히 삭제합니다.",
      keywords: "맥 앱 완전 삭제, 맥 프로그램 제거, 맥 잔여파일 삭제, AppCleaner 대안",
      badge: "완전한 앱 삭제",
      h1: "맥 앱과 숨은 잔여 파일까지 흔적 없이 완전 삭제",
      lead: "PopMac은 앱 번들 ID를 기준으로 연관된 모든 라이브러리 폴더와 백그라운드 항목을 찾아 안전하게 제거합니다.",
      bullets: [
        "Containers, Preferences, Caches, Application Support 자동 매칭.",
        "남아있는 LaunchAgents 및 고아 시작 항목 함께 정리.",
        "시스템 핵심 경로 보호 가드 내장.",
        "헷갈리는 폴더는 내장 AI에게 원클릭 질문.",
      ],
    },
    fr: {
      title: "Désinstalleur Mac complet — Supprimer caches, conteneurs et LaunchAgents résiduels — PopMac",
      description: "Désinstallez vos apps macOS sans laisser de résidus : PopMac associe automatiquement Containers, Preferences, Caches et LaunchAgents.",
      keywords: "désinstaller app Mac complètement, désinstalleur Mac gratuit, alternative AppCleaner, supprimer résidus app macOS",
      badge: "Désinstallation complète",
      h1: "Désinstallez vos applications Mac et tous leurs fichiers résiduels",
      lead: "Glisser une app dans la Corbeille laisse des gigaoctets dans ~/Library. PopMac identifie précisément chaque fichier lié.",
      bullets: [
        "Association automatique des Containers, Caches, Preferences et Application Support.",
        "Nettoyage des LaunchAgents et services d'arrière-plan orphelins.",
        "Garde-fous système intégrés contre toute suppression risquée.",
        "Vérification IA en un clic avant suppression.",
      ],
    },
  },

  "cleanmymac-alternative": {
    screenshot: "/screenshots/resources.jpg",
    en: {
      title: "PopMac vs CleanMyMac — Lightweight Native Free Alternative with $1.99 Lifetime AI",
      description:
        "Looking for a CleanMyMac alternative without annual subscriptions? Compare PopMac's free native SwiftUI cleaner, monitor, uninstaller, port manager & YARA scanner vs CleanMyMac.",
      keywords:
        "CleanMyMac alternative, free CleanMyMac alternative, CleanMyMac vs PopMac, best Mac cleaner without subscription, lightweight Mac cleaner, native SwiftUI Mac cleaner",
      badge: "Comparison · CleanMyMac Alternative",
      h1: "A Lightweight Native CleanMyMac Alternative — Without Subscriptions",
      lead: "Most Mac cleaners lock basic cache cleanup behind expensive yearly plans. PopMac gives you all core cleaning, real-time telemetry, app uninstall, port management, and YARA malware auditing for free—plus $1.99 one-time AI.",
      bullets: [
        "Pricing: Core tools $0 forever + optional $1.99 one-time Lifetime AI (vs $39+/year subscriptions).",
        "Footprint: ~7 MB pure Swift & SwiftUI Universal binary with zero background bloatware.",
        "Developer-First Extras: built-in TCP/UDP Port Inspector with script path tracing, Xcode/Homebrew/npm/Go/Cargo caches, and Security.framework LaunchAgent verification.",
        "AI Advisor Included: ask 'Can I delete this?' or batch-classify ports & startup items with cloud AI or your own DeepSeek / OpenAI / local Ollama.",
      ],
    },
    zh: {
      title: "CleanMyMac 免费轻量替代方案对比：为什么选择 PopMac — PopMac",
      description:
        "不想每年花几百元续费 CleanMyMac？对比原生 SwiftUI 打造的 PopMac：核心清理、完整卸载、性能监控、端口管理与 YARA 安全审计永久免费，AI 功能仅 $1.99 一次性买断。",
      keywords:
        "CleanMyMac免费替代, CleanMyMac替代软件, 好用的苹果电脑清理工具, Mac清理软件推荐, 不订阅的Mac清理工具, PopMac对比CleanMyMac",
      badge: "横向对比 · CleanMyMac 替代",
      h1: "告别高价年费订阅：更轻、更透明的 CleanMyMac 原生替代方案",
      lead: "传统商业 Mac 清理软件大多绑定高昂年费且后台常驻臃肿。PopMac 以约 7 MB 纯原生 SwiftUI 打造，核心清理、卸载、监控、端口与安全审计全部永久免费，AI 诊断也只需 $1.99 一次性买断。",
      bullets: [
        "费用透明：六大核心工具永久 $0，AI 功能 $1.99 买断终身（告别动辄 ¥200+/年的订阅续费）。",
        "极致轻量化：约 7 MB 原生双架构应用，零 Electron 内存膨胀，随时退出不留常驻。",
        "开发者刚需加分：内置 TCP/UDP 端口溯源、Xcode/Homebrew/npm/Go/Cargo 缓存清理与签名校验。",
        "内置 AI 顾问：不知道某个缓存、端口或启动项能不能关，直接一键问 AI（支持官方 AI 与本地 Ollama）。",
      ],
    },
    "zh-Hant": {
      title: "CleanMyMac 免費輕量替代方案比較：原生 SwiftUI 打造的 PopMac — PopMac",
      description: "不想年年付訂閱費？比較 PopMac 與 CleanMyMac：核心清理、徹底移除、即時監控與安全稽核永久免費，AI 僅 $1.99 一次買斷。",
      keywords: "CleanMyMac替代, 免費Mac清理軟體, 蘋果電腦清理工具推薦, 不訂閱Mac清理",
      badge: "方案比較",
      h1: "免年費訂閱的輕量原生 CleanMyMac 替代工具",
      lead: "約 7 MB 純 SwiftUI 打造，核心清理、解除安裝、效能監控、連接埠與 YARA 安全稽核皆永久免費，AI 僅需 $1.99 一次買斷。",
      bullets: [
        "無年費訂閱：核心工具免費，終身 AI 僅 $1.99。",
        "原生輕巧：約 7 MB 通用安裝包，零 Electron 負擔。",
        "開發者友善：內建連接埠溯源與 Xcode/Homebrew/npm 快取清理。",
        "AI 一鍵解釋：不再盲刪未知檔案或常駐服務。",
      ],
    },
    ja: {
      title: "CleanMyMac の無料・軽量な代替アプリ比較｜サブスク不要の PopMac",
      description: "高額な年間サブスク不要の Mac クリーナー。純粋 SwiftUI 約 7MB の PopMac は基本清掃・完全削除・監視・ポート管理が永久無料、AI も $1.99 買い切り。",
      keywords: "CleanMyMac 代替 無料, CleanMyMac 比較, サブスクなし Mac クリーナー, おすすめ Mac 掃除アプリ",
      badge: "比較 · CleanMyMac 代替",
      h1: "サブスク不要で軽快なネイティブ CleanMyMac 代替アプリ",
      lead: "主要クリーナー・完全アンインストーラー・温度監視・ポート管理・YARA 監査はすべて無料。AI 診断も $1.99 買い切りです。",
      bullets: [
        "年間課金なし：コア機能 0 円＋AI 機能 $1.99 買い切り。",
        "約 7MB の純粋 SwiftUI ネイティブ実装で超軽量。",
        "開発者向けポート追跡・Xcode/Homebrew/npm キャッシュ清掃を標準搭載。",
        "迷った項目は内蔵 AI やローカル Ollama に即相談。",
      ],
    },
    de: {
      title: "CleanMyMac Alternative ohne Abo: PopMac im Vergleich — PopMac",
      description: "Kostenlose native CleanMyMac-Alternative für macOS: ~7 MB SwiftUI-App mit gratis Kernmodulen, Echtzeit-Monitor, Port-Manager & einmalig $1.99 Lifetime KI.",
      keywords: "CleanMyMac Alternative kostenlos, Mac Cleaner ohne Abo, PopMac vs CleanMyMac, bester Mac Cleaner",
      badge: "Vergleich · CleanMyMac Alternative",
      h1: "Die leichtgewichtige native CleanMyMac-Alternative ohne Jahresabo",
      lead: "Alle wichtigen Mac-Reinigungs-, Deinstallations-, Telemetrie- und Sicherheitsfunktionen sind dauerhaft kostenlos — KI gibt es einmalig für $1.99.",
      bullets: [
        "Kein Abo: Kernfunktionen $0, Lifetime-KI einmalig $1.99.",
        "Nur ~7 MB natives SwiftUI ohne Hintergrund-Ballast.",
        "Entwickler-Extras: Port-Inspektor, LaunchAgent-Signaturprüfung & Dev-Caches.",
        "Integrierte KI-Beratung plus BYOK & lokales Ollama.",
      ],
    },
    ko: {
      title: "CleanMyMac 무료 대안 비교: 구독 없는 네이티브 맥 클리너 PopMac",
      description: "비싼 연간 구독 대신 약 7MB 순수 SwiftUI 맥 클리너 PopMac을 사용해 보세요. 핵심 정리·완전 삭제·모니터링·포트 관리 무료, AI는 $1.99 평생 1회 결제.",
      keywords: "CleanMyMac 대안 무료, 맥 클리너 추천, 구독 없는 맥 정리 프로그램, PopMac CleanMyMac 비교",
      badge: "비교 · CleanMyMac 대안",
      h1: "구독 부담 없는 가벼운 네이티브 CleanMyMac 대안",
      lead: "핵심 맥 정리, 앱 완전 삭제, 실시간 모니터링, 포트 관리, YARA 보안 감사는 평생 무료이며 AI도 단 한 번 $1.99 결제입니다.",
      bullets: [
        "구독료 없음: 핵심 도구 평생 무료 + AI $1.99 일회성 결제.",
        "약 7MB 초경량 순수 SwiftUI 네이티브 앱.",
        "개발자 친화적 포트 추적 및 Xcode/Homebrew/npm 캐시 정리.",
        "내장 AI 및 로컬 Ollama 지원.",
      ],
    },
    fr: {
      title: "Alternative gratuite à CleanMyMac sans abonnement : PopMac — PopMac",
      description: "Comparez PopMac à CleanMyMac : app SwiftUI native de ~7 Mo avec nettoyage, désinstalleur, moniteur et audit YARA gratuits, et IA à vie pour $1.99.",
      keywords: "alternative CleanMyMac gratuite, nettoyeur Mac sans abonnement, meilleur nettoyeur Mac, PopMac vs CleanMyMac",
      badge: "Comparatif · Alternative CleanMyMac",
      h1: "Une alternative native et légère à CleanMyMac, sans abonnement",
      lead: "Nettoyage système, désinstallation complète, télémétrie temps réel, ports et audit YARA gratuits à vie — IA débloquée pour $1.99 en paiement unique.",
      bullets: [
        "Zéro abonnement : outils essentiels gratuits + IA à vie à $1.99.",
        "~7 Mo en SwiftUI natif, sans processus lourd en arrière-plan.",
        "Outils développeur intégrés : ports TCP/UDP, caches Xcode/Homebrew/npm.",
        "Conseiller IA intégré + DeepSeek, OpenAI et Ollama local.",
      ],
    },
  },

  "mac-security-audit": {
    screenshot: "/screenshots/ports.jpg",
    en: {
      title: "macOS Security Audit, Port Manager, Startup Items & YARA Malware Scanner — PopMac",
      description:
        "Audit macOS SIP, Gatekeeper, Firewall, XProtect, TCC privacy permissions, LaunchAgents code signatures, TCP/UDP listening ports, and 600+ Elastic YARA malware rules.",
      keywords:
        "macOS security audit, Mac port manager, see what is using port on Mac, Mac startup manager, LaunchAgents code signature check, macOS YARA malware scanner, Mac privacy permissions TCC",
      badge: "macOS Security & Port Inspector",
      h1: "Inspect Open Ports, Startup Daemons & macOS Security in One View",
      lead: "Know exactly what is listening on your network, launching at boot, or holding sensitive TCC privacy grants—backed by native Security.framework signature verification and 600+ Elastic YARA rules.",
      bullets: [
        "Live TCP/UDP Port Inspector: trace listening ports to their real app, Node/Python script, and working directory, flag exposed 0.0.0.0 ports, and release in one click.",
        "Startup & LaunchAgent Manager: verify code signatures natively and clean orphaned background plists safely.",
        "macOS Security & YARA Audit: check SIP, Gatekeeper, Firewall, XProtect, /etc/hosts, proxies, SSH/Crontab persistence, and 600+ YARA threat rules.",
        "TCC Privacy Audit: review which apps hold Full Disk Access, Screen Recording, Accessibility, and Input Monitoring.",
      ],
    },
    zh: {
      title: "Mac 安全体检、端口占用查看、开机启动项与 YARA 恶意软件审计 — PopMac",
      description:
        "一站式核查 macOS SIP、Gatekeeper、防火墙、XProtect、TCC 隐私授权、LaunchAgents 签名真伪、TCP/UDP 端口监听路径与 600+ Elastic YARA 恶意软件规则。",
      keywords:
        "Mac端口占用查看, Mac关闭占用端口, Mac开机启动项管理, macOS安全体检, Mac查杀恶意软件, YARA扫描Mac, macOS隐私权限审计",
      badge: "Mac 安全审计与端口管理",
      h1: "看清 Mac 上的每一个开放端口、开机启动项与安全风险",
      lead: "无需死记 lsof、launchctl 等终端命令，PopMac 直观展示监听端口的真实脚本目录、校验后台启动项签名，并内置 600+ Elastic YARA 规则深度排查持久化后门风险。",
      bullets: [
        "端口占用与脚本溯源：精准定位 TCP/UDP 端口对应的应用、Node/Python 入口和项目目录，标记全网段暴露端口并一键释放。",
        "开机启动项签名核验：调用 macOS 原生 Security.framework 校验 LaunchAgents / LaunchDaemons 签名，一键清理孤儿项。",
        "安全体检与 YARA 审计：联合核查 SIP、Gatekeeper、防火墙、XProtect、hosts/SSH/Crontab 与 600+ YARA 威胁库。",
        "隐私权限审计：统一查看哪些应用拥有完全磁盘访问、屏幕录制、辅助功能与输入监控权限。",
      ],
    },
    "zh-Hant": {
      title: "Mac 安全稽核、連接埠管理、開機啟動項與 YARA 惡意軟體掃描 — PopMac",
      description: "一站檢查 macOS SIP、Gatekeeper、防火牆、TCC 隱私授權、LaunchAgents 簽章與 TCP/UDP 監聽連接埠。",
      keywords: "Mac連接埠佔用, Mac開機啟動項管理, macOS安全稽核, Mac惡意軟體掃描",
      badge: "安全與連接埠管理",
      h1: "一眼掌握 Mac 的開放連接埠、啟動項與系統安全狀態",
      lead: "免背終端機指令，透過原生簽章驗證與 600+ Elastic YARA 規則守護你的 macOS。",
      bullets: [
        "即時 TCP/UDP 連接埠溯源與一鍵釋放。",
        "原生 Security.framework 核驗 LaunchAgents 程式碼簽章。",
        "SIP、Gatekeeper、防火牆、XProtect 與 600+ YARA 惡意軟體規則檢查。",
        "TCC 敏感隱私權限統一盤點。",
      ],
    },
    ja: {
      title: "Mac セキュリティ診断・ポート確認・スタートアップ管理 & YARA スキャン — PopMac",
      description: "TCP/UDP 待ち受けポートのプロセス特定・解放、LaunchAgents 署名検証、SIP/Gatekeeper/TCC 監査、600+ YARA マルウェア検査を一画面で。",
      keywords: "Mac ポート 確認, Mac ポート 解放, Mac スタートアップ 管理, macOS セキュリティ 診断, YARA Mac",
      badge: "セキュリティ＆ポート管理",
      h1: "Mac の開放ポート・起動項目・セキュリティ状態を一画面で可視化",
      lead: "lsof コマンド不要でポートの実行スクリプトまで特定し、署名検証と 600+ YARA ルールで安全を守ります。",
      bullets: [
        "TCP/UDP ポートのプロセス・スクリプト経路特定とワンクリック解放。",
        "Security.framework による LaunchAgents 署名検証と孤立項目整理。",
        "SIP・Gatekeeper・ファイアウォール・600+ YARA マルウェア検査。",
        "TCC プライバシー権限の一覧監査。",
      ],
    },
    de: {
      title: "macOS Sicherheits-Audit, Port-Manager, Autostart & YARA-Malware-Scan — PopMac",
      description: "Prüfe offene TCP/UDP-Ports, LaunchAgents-Codesignaturen, SIP, Gatekeeper, TCC-Datenschutzrechte und 600+ Elastic-YARA-Regeln.",
      keywords: "Mac Port Manager, offene Ports Mac prüfen, Mac Autostart verwalten, macOS Sicherheits-Audit, YARA Malware Scanner Mac",
      badge: "Sicherheit & Port-Inspektor",
      h1: "Offene Ports, Autostarts & macOS-Sicherheit im Blick",
      lead: "Verfolge Ports bis zum Skriptpfad, prüfe Signaturen nativ und scanne mit 600+ YARA-Regeln.",
      bullets: [
        "Echtzeit-TCP/UDP-Port-Inspektor mit 1-Klick-Freigabe.",
        "LaunchAgents-Signaturprüfung über Security.framework.",
        "SIP, Gatekeeper, Firewall, XProtect & 600+ YARA-Regeln.",
        "Übersichtliche TCC-Datenschutz-Prüfung.",
      ],
    },
    ko: {
      title: "macOS 보안 감사·포트 확인·시작 항목 관리 & YARA 악성코드 스캔 — PopMac",
      description: "TCP/UDP 리스닝 포트 추적 및 해제, LaunchAgents 코드 서명 검증, SIP·Gatekeeper·TCC 권한 점검 및 600+ YARA 규칙 스캔.",
      keywords: "맥 포트 확인, 맥 포트 종료, 맥 시작프로그램 관리, macOS 보안 감사, 맥 악성코드 검사",
      badge: "보안 및 포트 관리",
      h1: "맥의 열린 포트, 시작 항목, 보안 상태를 한눈에 점검",
      lead: "복잡한 터미널 명령 없이 포트와 백그라운드 항목을 추적하고 600+ YARA 규칙으로 위협을 탐지합니다.",
      bullets: [
        "TCP/UDP 포트 프로세스·스크립트 경로 추적 및 원클릭 해제.",
        "Security.framework 기반 LaunchAgents 서명 검증.",
        "SIP, Gatekeeper, 방화벽, XProtect 및 600+ YARA 규칙 점검.",
        "TCC 민감 개인정보 권한 감사.",
      ],
    },
    fr: {
      title: "Audit de sécurité macOS, gestionnaire de ports, démarrages & scanner YARA — PopMac",
      description: "Inspectez les ports TCP/UDP ouverts, les signatures LaunchAgents, SIP, Gatekeeper, les accès TCC et plus de 600 règles YARA.",
      keywords: "gestionnaire ports Mac, voir port utilisé Mac, gestionnaire démarrage Mac, audit sécurité macOS, scanner YARA Mac",
      badge: "Sécurité & Ports macOS",
      h1: "Visualisez chaque port ouvert, démon de démarrage et risque macOS",
      lead: "Remontez chaque port jusqu'à son script exact, vérifiez les signatures et auditez votre Mac avec 600+ règles YARA.",
      bullets: [
        "Inspecteur de ports TCP/UDP en temps réel et libération en un clic.",
        "Vérification native des signatures LaunchAgents via Security.framework.",
        "Audit SIP, Gatekeeper, Pare-feu, XProtect et 600+ règles YARA.",
        "Contrôle centralisé des permissions de confidentialité TCC.",
      ],
    },
  },

  faq: {
    screenshot: "/screenshots/security.jpg",
    en: {
      title: "PopMac FAQ — AI Mac Cleaner Safety, Pricing ($1.99 Lifetime Pro), Full Disk Access & Privacy",
      description:
        "Answers to common questions about PopMac AI-powered Mac cleaner: how built-in AI works, Free vs $1.99 Lifetime Pro, cache safety, developer caches, Apple Silicon support, and privacy.",
      keywords:
        "PopMac FAQ, AI Mac cleaner FAQ, Mac cleaner safety, CleanMyMac vs PopMac, Full Disk Access Mac cleaner, Mac cleaner privacy",
      badge: "Questions & Answers",
      h1: "Frequently Asked Questions About PopMac",
      lead: "Everything you need to know about PopMac's built-in AI Advisor, cache cleaning safety, developer caches, Full Disk Access, Apple Silicon & Intel support, and $1.99 one-time Lifetime Pro.",
      bullets: [],
    },
    zh: {
      title: "PopMac 常见问题与解答：AI 清理原理、安全边界、免费版与 $1.99 终身会员说明",
      description:
        "全面解答 PopMac AI 苹果电脑清理工具常见问题：内置 AI 怎么用、核心功能是否永久免费、缓存清理安全性、开发者缓存、Apple Silicon 支持与隐私保护。",
      keywords:
        "PopMac常见问题, AI苹果电脑清理工具安全吗, Mac清理软件FAQ, CleanMyMac对比, 完全磁盘访问权限说明",
      badge: "常见问题与解答",
      h1: "PopMac 常见问题与解答（FAQ）",
      lead: "全面了解 PopMac 内置 AI 智能诊断、缓存清理安全机制、开发者缓存、完全磁盘访问权限及 $1.99 终身买断说明。",
      bullets: [],
    },
    "zh-Hant": {
      title: "PopMac 常見問題與解答：AI 診斷、快取清理安全與 $1.99 終身會員說明",
      description: "完整解答 PopMac 內建 AI 功能、免費版與 $1.99 終身會員差異、快取清理安全性與完全磁碟取用權說明。",
      keywords: "PopMac常見問題, AI Mac清理安全嗎, Mac清理FAQ",
      badge: "常見問題與解答",
      h1: "PopMac 常見問題與解答（FAQ）",
      lead: "快速了解內建 AI 智慧診斷、清理安全性、權限授權與 $1.99 一次性買斷。",
      bullets: [],
    },
    ja: {
      title: "PopMac よくある質問（FAQ）｜AI 診断・キャッシュ削除の安全性・$1.99 買い切り",
      description: "PopMac の内蔵 AI 機能、無料版と $1.99 買い切り永久会員の違い、キャッシュ削除の安全性やプライバシー保護を解説。",
      keywords: "PopMac FAQ, AI Mac クリーナー 安全性, Mac 掃除 アプリ 質問",
      badge: "よくある質問（FAQ）",
      h1: "PopMac よくある質問（FAQ）",
      lead: "内蔵 AI アドバイザーの使い方、キャッシュ削除の安全性、権限と $1.99 買い切りについてまとめました。",
      bullets: [],
    },
    de: {
      title: "PopMac FAQ — KI Mac Cleaner, Sicherheit, $1.99 Lifetime Pro & Datenschutz",
      description: "Antworten rund um PopMac: integrierte KI, sichere Cache-Reinigung, Entwickler-Caches, Festplattenvollzugriff & $1.99 Lifetime Pro ohne Abo.",
      keywords: "PopMac FAQ, KI Mac Cleaner sicher, CleanMyMac Alternative FAQ",
      badge: "FAQ & Antworten",
      h1: "Häufige Fragen zu PopMac (FAQ)",
      lead: "Alle Antworten zu unserem integrierten KI-Berater, sicherer Reinigung, Datenschutz und dem einmaligen $1.99-Upgrade.",
      bullets: [],
    },
    ko: {
      title: "PopMac 자주 묻는 질문(FAQ) — AI 맥 클리너 안전성·가격·개인정보 보호",
      description: "PopMac 내장 AI 기능, 무료 기능과 $1.99 평생 회원 차이, 캐시 정리 안전성 및 개인정보 보호 안내.",
      keywords: "PopMac FAQ, AI 맥 클리너 안전, 맥 정리 프로그램 질문",
      badge: "자주 묻는 질문 (FAQ)",
      h1: "PopMac 자주 묻는 질문 (FAQ)",
      lead: "내장 AI 어드바이저, 캐시 안전성, 개발자 캐시 및 $1.99 평생 회원에 대한 핵심 답변입니다.",
      bullets: [],
    },
    fr: {
      title: "PopMac FAQ — Nettoyeur Mac IA, sécurité du nettoyage, confidentialité & $1.99 à vie",
      description: "Toutes les réponses sur PopMac : fonctionnement de l'IA intégrée, sécurité du nettoyage, Accès complet au disque et Lifetime Pro à $1.99.",
      keywords: "PopMac FAQ, nettoyeur Mac IA sûr, questions fréquentes PopMac",
      badge: "Questions fréquentes",
      h1: "Foire aux questions PopMac (FAQ)",
      lead: "Tout savoir sur le conseiller IA intégré, la sécurité du nettoyage, la confidentialité et le paiement unique de $1.99.",
      bullets: [],
    },
  },
};

export const GATEKEEPER_UI = {
  en: {
    alertTitle: "“PopMac” Not Opened",
    alertBody: "Apple could not verify “PopMac” is free of malware that may harm your Mac or compromise your privacy.",
    btnDone: "Done",
    btnTrash: "Move to Trash",
    clickHint: "Click “Done” (NOT Trash)",
    method1Title: "Method 1 · Click Only (No Terminal, Recommended)",
    method1Steps: [
      "When this macOS alert pops up, click <strong>Done</strong> (do NOT click Move to Trash).",
      "Open <strong>System Settings → Privacy &amp; Security</strong> and scroll to the <strong>Security</strong> section.",
      "Next to <em>“PopMac was blocked”</em>, click <strong>Open Anyway</strong> and confirm with Touch ID / password.",
    ],
    method2Title: "Method 2 · One-Line Terminal Command",
    copy: "Copy",
    copied: "Copied",
  },
  zh: {
    alertTitle: "未打开“PopMac”",
    alertBody: "Apple 无法验证“PopMac”是否包含可能危害 Mac 安全或泄漏隐私的恶意软件。",
    btnDone: "完成",
    btnTrash: "移到废纸篓",
    clickHint: "点「完成」（别点废纸篓）",
    method1Title: "方法一 · 纯点鼠标解决（免终端，推荐）",
    method1Steps: [
      "看到左侧弹窗时，点击<strong>「完成」</strong>（千万不要点「移到废纸篓」）。",
      "打开<strong>系统设置 → 隐私与安全性</strong>，向下滑动找到底部的<strong>「安全性」</strong>区域。",
      "在「已阻止使用 PopMac」右侧点击<strong>「仍要打开」</strong>，输入密码或 Touch ID 即可永久放行。",
    ],
    method2Title: "方法二 · 终端一行命令放行",
    copy: "复制命令",
    copied: "已复制",
  },
  "zh-Hant": {
    alertTitle: "未打開「PopMac」",
    alertBody: "Apple 無法驗證「PopMac」是否包含可能危害 Mac 安全或洩漏隱私的惡意軟體。",
    btnDone: "完成",
    btnTrash: "移到垃圾桶",
    clickHint: "按「完成」（勿移至垃圾桶）",
    method1Title: "方法一 · 免終端機點選解決（推薦）",
    method1Steps: [
      "看到警告請按<strong>「完成」</strong>（切勿按移到垃圾桶）。",
      "開啟<strong>系統設定 → 隱私權與安全性</strong>，捲動至底部<strong>「安全性」</strong>區塊。",
      "點擊<strong>「強制打開」</strong>並驗證密碼或 Touch ID 即可永久放行。",
    ],
    method2Title: "方法二 · 終端機一行指令",
    copy: "複製指令",
    copied: "已複製",
  },
  ja: {
    alertTitle: "“PopMac”は開けません",
    alertBody: "Apple は、“PopMac”に Mac への危害やプライバシー侵害の恐れがある悪質なソフトウェアが含まれていないことを検証できませんでした。",
    btnDone: "完了",
    btnTrash: "ゴミ箱に入れる",
    clickHint: "「完了」をクリック",
    method1Title: "方法 1 · クリックだけで解除（ターミナル不要・推奨）",
    method1Steps: [
      "警告が出たら<strong>「完了」</strong>を押します（「ゴミ箱に入れる」は押さないでください）。",
      "<strong>システム設定 → プライバシーとセキュリティ</strong>を開き、下部の<strong>「セキュリティ」</strong>までスクロールします。",
      "「PopMac の使用はブロックされました」の横にある<strong>「このまま開く」</strong>をクリックして認証します。",
    ],
    method2Title: "方法 2 · ターミナル 1 行コマンド",
    copy: "コピー",
    copied: "コピー済み",
  },
  de: {
    alertTitle: "„PopMac“ wurde nicht geöffnet",
    alertBody: "Apple konnte nicht überprüfen, ob „PopMac“ frei von Malware ist, die deinem Mac schaden oder deine Privatsphäre gefährden könnte.",
    btnDone: "Fertig",
    btnTrash: "In den Papierkorb",
    clickHint: "„Fertig“ klicken",
    method1Title: "Methode 1 · Per Klick (ohne Terminal, empfohlen)",
    method1Steps: [
      "Klicke im Dialog auf <strong>Fertig</strong> (NICHT in den Papierkorb).",
      "Öffne <strong>Systemeinstellungen → Datenschutz &amp; Sicherheit</strong> und scrolle zu <strong>Sicherheit</strong>.",
      "Klicke neben PopMac auf <strong>Dennoch öffnen</strong> und bestätige per Touch ID / Passwort.",
    ],
    method2Title: "Methode 2 · Einzeiler im Terminal",
    copy: "Kopieren",
    copied: "Kopiert",
  },
  ko: {
    alertTitle: "‘PopMac’을(를) 열 수 없음",
    alertBody: "Apple이 ‘PopMac’에 Mac에 해를 끼치거나 개인정보를 침해할 수 있는 악성 소프트웨어가 없는지 확인할 수 없습니다.",
    btnDone: "완료",
    btnTrash: "휴지통으로 이동",
    clickHint: "‘완료’ 클릭 (휴지통 금지)",
    method1Title: "방법 1 · 클릭만으로 해결 (터미널 불필요, 권장)",
    method1Steps: [
      "경고 창이 뜨면 <strong>완료</strong>를 누르세요(‘휴지통으로 이동’ 금지).",
      "<strong>시스템 설정 → 개인정보 보호 및 보안</strong>을 열고 아래 <strong>보안</strong> 영역으로 이동합니다.",
      "PopMac 안내 옆의 <strong>확인 없이 열기</strong>를 클릭하고 Touch ID / 암호로 승인합니다.",
    ],
    method2Title: "방법 2 · 터미널 한 줄 명령",
    copy: "복사",
    copied: "복사됨",
  },
  fr: {
    alertTitle: "« PopMac » n'a pas été ouvert",
    alertBody: "Apple n'a pas pu vérifier que « PopMac » ne contient pas de logiciel malveillant susceptible de nuire à votre Mac ou à votre confidentialité.",
    btnDone: "Terminé",
    btnTrash: "Placer dans la corbeille",
    clickHint: "Cliquez « Terminé »",
    method1Title: "Méthode 1 · Sans Terminal (Recommandé)",
    method1Steps: [
      "Cliquez sur <strong>Terminé</strong> (ne cliquez PAS sur Placer dans la corbeille).",
      "Ouvrez <strong>Réglages Système → Confidentialité et sécurité</strong> puis descendez vers <strong>Sécurité</strong>.",
      "Cliquez sur <strong>Ouvrir quand même</strong> à côté de PopMac et validez avec Touch ID / mot de passe.",
    ],
    method2Title: "Méthode 2 · Commande Terminal en une ligne",
    copy: "Copier",
    copied: "Copié",
  },
};

export const UI_CHROME = {
  en: {
    home: "Home",
    features: "Features",
    ai: "AI Advisor",
    monitor: "Live Monitor",
    pricing: "Pricing & Redeem",
    guides: "Guides",
    faq: "FAQ",
    login: "Sign In",
    langMenuTitle: "Display Language",
    lifetimeNav: "{name} · Lifetime",
    trialNav: "{name} · {n} trials",
    download: "Download for Mac",
    downloadCta: "Download PopMac Free (Universal DMG)",
    allGuides: "Explore More Mac Guides",
    backHome: "← Back to PopMac Home",
    faqSectionTitle: "Frequently Asked Questions",
    faqSectionSub: "Quick answers on macOS Gatekeeper installation, cache safety, Full Disk Access, and $1.99 Lifetime Pro.",
    moreGuidesTitle: "Mac Cleanup & Security Guides",
    moreGuidesSub: "Deep-dive guides tailored for Apple Silicon & Intel Mac users.",
    readGuide: "Read guide →",
    copy: "Copy",
    copied: "Copied",
  },
  zh: {
    home: "首页",
    features: "核心功能",
    ai: "AI 诊断",
    monitor: "实时监控",
    pricing: "定价 & 兑换",
    guides: "清理指南",
    faq: "常见问答",
    login: "登录",
    langMenuTitle: "界面显示语言",
    lifetimeNav: "{name} · 终身会员",
    trialNav: "{name} · 试用剩 {n} 次",
    download: "下载 macOS 版",
    downloadCta: "免费下载 PopMac（双架构通用 DMG）",
    allGuides: "更多苹果电脑清理与安全专题",
    backHome: "← 返回 PopMac 官网首页",
    faqSectionTitle: "常见问题与解答",
    faqSectionSub: "关于首次打开提示「未打开 PopMac」、清理安全性、权限授权与 $1.99 终身会员的快速解答。",
    moreGuidesTitle: "苹果电脑清理与优化专题",
    moreGuidesSub: "围绕 Mac 磁盘清理、软件彻底卸载、CleanMyMac 对比与安全审计的深度指南。",
    readGuide: "查看专题 →",
    copy: "复制命令",
    copied: "已复制",
  },
  "zh-Hant": {
    home: "首頁",
    features: "核心功能",
    ai: "AI 診斷",
    monitor: "即時監控",
    pricing: "定價 & 兌換",
    guides: "清理指南",
    faq: "常見問答",
    login: "登入",
    langMenuTitle: "介面顯示語言",
    lifetimeNav: "{name} · 終身會員",
    trialNav: "{name} · 試用剩 {n} 次",
    download: "下載 macOS 版",
    downloadCta: "免費下載 PopMac（通用 DMG）",
    allGuides: "更多 Mac 清理與安全專題",
    backHome: "← 返回 PopMac 官網首頁",
    faqSectionTitle: "常見問題與解答",
    faqSectionSub: "關於 macOS 首次開啟提示、清理安全性、權限授權與 $1.99 終身會員解答。",
    moreGuidesTitle: "Mac 清理與優化專題",
    moreGuidesSub: "深入了解蘋果電腦空間釋放、徹底移除軟體與系統安全稽核。",
    readGuide: "查看專題 →",
    copy: "複製指令",
    copied: "已複製",
  },
  ja: {
    home: "ホーム",
    features: "機能一覧",
    ai: "AI 診断",
    monitor: "監視",
    pricing: "料金 & 引換",
    guides: "ガイド",
    faq: "FAQ",
    login: "ログイン",
    langMenuTitle: "表示言語",
    lifetimeNav: "{name} · 永久会員",
    trialNav: "{name} · 残り {n} 回",
    download: "Mac 版をダウンロード",
    downloadCta: "PopMac を無料ダウンロード（Universal DMG）",
    allGuides: "その他の Mac クリーニングガイド",
    backHome: "← PopMac ホームへ戻る",
    faqSectionTitle: "よくある質問（FAQ）",
    faqSectionSub: "初回起動時の警告解除、キャッシュ削除の安全性、$1.99 買い切り会員について。",
    moreGuidesTitle: "Mac クリーニング＆セキュリティ特集",
    moreGuidesSub: "Apple Silicon・Intel Mac 向けのストレージ解放・完全削除・安全監査ガイド。",
    readGuide: "詳しく見る →",
    copy: "コピー",
    copied: "コピー済み",
  },
  de: {
    home: "Startseite",
    features: "Funktionen",
    ai: "KI-Berater",
    monitor: "Monitor",
    pricing: "Preise & Code",
    guides: "Ratgeber",
    faq: "FAQ",
    login: "Anmelden",
    langMenuTitle: "Anzeigesprache",
    lifetimeNav: "{name} · Lifetime",
    trialNav: "{name} · {n} Tests",
    download: "Für Mac laden",
    downloadCta: "PopMac kostenlos laden (Universal DMG)",
    allGuides: "Weitere Mac-Ratgeber",
    backHome: "← Zurück zur PopMac-Startseite",
    faqSectionTitle: "Häufige Fragen (FAQ)",
    faqSectionSub: "Antworten zu macOS Gatekeeper, sicherer Cache-Reinigung, Datenschutz & $1.99 Lifetime Pro.",
    moreGuidesTitle: "Mac-Reinigungs- & Sicherheitsratgeber",
    moreGuidesSub: "Praxisnahe Anleitungen für Apple Silicon & Intel Macs.",
    readGuide: "Ratgeber lesen →",
    copy: "Kopieren",
    copied: "Kopiert",
  },
  ko: {
    home: "홈",
    features: "주요 기능",
    ai: "AI 진단",
    monitor: "모니터링",
    pricing: "가격 & 코드",
    guides: "가이드",
    faq: "FAQ",
    login: "로그인",
    langMenuTitle: "표시 언어",
    lifetimeNav: "{name} · 평생 회원",
    trialNav: "{name} · 체험 {n}회",
    download: "Mac용 다운로드",
    downloadCta: "PopMac 무료 다운로드 (Universal DMG)",
    allGuides: "더 많은 맥 정리 가이드",
    backHome: "← PopMac 홈으로 돌아가기",
    faqSectionTitle: "자주 묻는 질문 (FAQ)",
    faqSectionSub: "macOS 첫 실행 경고 해결, 캐시 정리 안전성, 전체 디스크 접근 및 $1.99 평생 회원 안내.",
    moreGuidesTitle: "맥 정리 및 보안 가이드",
    moreGuidesSub: "Apple Silicon & Intel Mac 사용자를 위한 심층 가이드.",
    readGuide: "자세히 보기 →",
    copy: "복사",
    copied: "복사됨",
  },
  fr: {
    home: "Accueil",
    features: "Fonctionnalités",
    ai: "Conseiller IA",
    monitor: "Moniteur",
    pricing: "Tarifs & Code",
    guides: "Guides",
    faq: "FAQ",
    login: "Connexion",
    langMenuTitle: "Langue d'affichage",
    lifetimeNav: "{name} · À vie",
    trialNav: "{name} · {n} essais",
    download: "Télécharger",
    downloadCta: "Télécharger PopMac gratuitement (DMG Universal)",
    allGuides: "Plus de guides Mac",
    backHome: "← Retour à l'accueil PopMac",
    faqSectionTitle: "Questions fréquentes (FAQ)",
    faqSectionSub: "Réponses sur l'alerte Gatekeeper, la sécurité du nettoyage, la confidentialité et Lifetime Pro à $1.99.",
    moreGuidesTitle: "Guides nettoyage & sécurité Mac",
    moreGuidesSub: "Guides détaillés pour les utilisateurs Mac Apple Silicon et Intel.",
    readGuide: "Lire le guide →",
    copy: "Copier",
    copied: "Copié",
  },
};

export function escapeHtml(str) {
  return String(str ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

export const COMPARISON_MATRIX = {
  en: {
    title: "Side-by-Side Comparison: PopMac vs CleanMyMac, BuhoCleaner, Lemon & AppCleaner",
    headers: ["Feature", "PopMac", "CleanMyMac", "BuhoCleaner", "AppCleaner"],
    rows: [
      ["Core Cleaner & Monitor Price", "$0 Free Forever", "$39.95+ / year", "$19.99+ license", "Free (Uninstall only)"],
      ["Built-in AI System Advisor", "✓ $1.99 One-Time (80% Off) + Ollama", "✗ None", "✗ None", "✗ None"],
      ["App Size & Architecture", "~7 MB Native SwiftUI (M1–M4 & Intel)", "~200+ MB", "~60 MB", "~4 MB"],
      ["Developer Caches (Xcode/Brew/npm/Go)", "✓ Dedicated Scanners", "Partial", "Partial", "✗ None"],
      ["Real-Time M1–M4 Temp & Menu Bar", "✓ Free Built-in", "Basic", "Basic", "✗ None"],
      ["TCP/UDP Port Inspector & Script Trace", "✓ Built-in + 1-Click Release", "✗ None", "✗ None", "✗ None"],
      ["Local Security Engines", "Apple XProtect + Elastic YARA + SHA-256", "Moonlock", "✗ None", "✗ None"],
      ["Privacy & File Uploads", "100% Local · Zero File Uploads", "Cloud telemetry", "Local", "Local"],
    ],
  },
  zh: {
    title: "横向实测对比：PopMac vs CleanMyMac、BuhoCleaner、腾讯柠檬清理、AppCleaner",
    headers: ["核心维度", "PopMac", "CleanMyMac", "BuhoCleaner", "腾讯柠檬清理"],
    rows: [
      ["核心清理与监控价格", "核心永久免费 ($0)", "约 ¥260+/年 订阅", "约 ¥130+ 买断", "免费"],
      ["内置 AI 智能诊断（能不能删 AI）", "✓ $1.99 终身买断（原价 $9.99）+ Ollama", "✗ 无", "✗ 无", "✗ 无"],
      ["安装包体积与架构", "约 7 MB 纯原生 SwiftUI（M1–M4 & Intel）", "200+ MB", "约 60 MB", "约 80 MB"],
      ["开发缓存（Xcode/Brew/npm/Go/Cargo）", "✓ 专项深度扫描", "部分支持", "部分支持", "基础支持"],
      ["M1–M4 芯片温度与状态栏监控", "✓ 免费内置（大小核+温度+网速）", "基础菜单", "基础菜单", "支持基础监控"],
      ["端口占用溯源 & 启动项签名校验", "✓ 原生内置 + 一键释放", "✗ 无端口溯源", "✗ 无端口溯源", "✗ 无端口溯源"],
      ["本地安全引擎", "Apple XProtect 600+ YARA + Elastic + SHA-256", "自研引擎", "✗ 无恶意软件库", "✗ 无 YARA 引擎"],
      ["隐私与数据安全", "100% 本地运行 · 零文件上传 · 开源", "商业闭源", "商业闭源", "闭源"],
    ],
  },
};

export function buildSoftwareJsonLd(langCode) {
  const seo = HOME_SEO[langCode] || HOME_SEO.en;
  const canonical = buildCanonicalUrl(langCode);
  return JSON.stringify({
    "@context": "https://schema.org",
    "@type": "SoftwareApplication",
    name: "PopMac",
    alternateName: "PopMac AI Mac Cleaner & System Monitor",
    applicationCategory: "UtilitiesApplication",
    operatingSystem: "macOS 13 Ventura, macOS 14 Sonoma, macOS 15 Sequoia (Apple Silicon M1-M4 & Intel)",
    softwareVersion: "0.0.3",
    fileSize: "7MB",
    url: canonical,
    downloadUrl: `${SITE_ORIGIN}/releases/latest/PopMac.dmg`,
    screenshot: `${SITE_ORIGIN}/screenshots/resources.jpg`,
    inLanguage: (LANG_BY_CODE[langCode] || LANG_BY_CODE.en).hreflang,
    description: seo.description,
    keywords: seo.keywords,
    featureList: [
      "Deep macOS System Data, Junk & Developer Cache Cleaner (Xcode, Homebrew, npm, Go, Cargo)",
      "3-Stage SHA-256 Duplicate File Finder & Large File Scanner",
      "Complete Mac App Uninstaller (Containers, Preferences, Caches, LaunchAgents)",
      "Real-Time Apple Silicon M1-M4 CPU Temperature, GPU, Memory & Menu Bar Monitor",
      "TCP/UDP Listening Port Inspector & LaunchAgent Signature Verifier",
      "Local Apple XProtect (600+ YARA), Elastic macOS YARA & MalwareBazaar SHA-256 Security Audit",
      "Built-in AI System Advisor with PopMac Cloud AI, DeepSeek, OpenAI & Local Ollama",
    ],
    offers: [
      {
        "@type": "Offer",
        name: "Free Core Mac Cleaner",
        price: "0",
        priceCurrency: "USD",
      },
      {
        "@type": "Offer",
        name: "Lifetime Pro AI (80% Off Launch Sale, Regular $9.99)",
        price: "1.99",
        priceCurrency: "USD",
      },
    ],
  });
}

export function buildHowToJsonLd(langCode, topicSlug) {
  const pageConfig = TOPIC_PAGES[topicSlug];
  if (!pageConfig || !pageConfig.hasHowTo) return null;
  const content = pageConfig[langCode] || pageConfig.en;
  if (!content.bullets || !content.bullets.length) return null;
  return JSON.stringify({
    "@context": "https://schema.org",
    "@type": "HowTo",
    name: content.h1,
    description: content.description,
    image: `${SITE_ORIGIN}${pageConfig.screenshot || "/screenshots/cleaner.jpg"}`,
    step: content.bullets.map((b, idx) => {
      const parts = b.split(/[:：]/);
      return {
        "@type": "HowToStep",
        position: idx + 1,
        name: parts.length > 1 ? parts[0].trim() : `Step ${idx + 1}`,
        text: parts.length > 1 ? parts.slice(1).join(":").trim() : b.trim(),
      };
    }),
  });
}

export function buildFaqJsonLd(langCode) {
  const items = FAQ_ITEMS[langCode] || FAQ_ITEMS.en;
  return JSON.stringify({
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: items.map((item) => ({
      "@type": "Question",
      name: item.q,
      acceptedAnswer: {
        "@type": "Answer",
        text: item.a,
      },
    })),
  });
}

export function buildBreadcrumbJsonLd(langCode, topicSlug, pageTitle) {
  const chrome = UI_CHROME[langCode] || UI_CHROME.en;
  return JSON.stringify({
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: [
      {
        "@type": "ListItem",
        position: 1,
        name: `PopMac ${chrome.home}`,
        item: buildCanonicalUrl(langCode),
      },
      {
        "@type": "ListItem",
        position: 2,
        name: pageTitle,
        item: buildCanonicalUrl(langCode, topicSlug),
      },
    ],
  });
}
