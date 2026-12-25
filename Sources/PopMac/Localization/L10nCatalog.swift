import Foundation

/// Full 7-language translation catalog (English default, zh-Hans, zh-Hant, ja, de, ko, fr).
/// Split into compact typed blocks so Swift type-checking remains instantaneous.
enum L10nCatalog {
    typealias Dict = [String: [AppLanguage: String]]

    static func buildExtendedTable() -> Dict {
        var result: Dict = [:]
        for part in [
            cleanerAndJunkBlock(),
            largeFilesAndDupBlock(),
            monitorAndPortBlock(),
            riskAndStartupBlock(),
            aiAndSettingsBlock(),
            logsToastsAndFDABlock(),
            uninstallerBlock(),
            resourceOptimizerCoreBlock(),
            resourceOptimizerUIBlock()
        ] {
            for (k, v) in part {
                result[k] = v
            }
        }
        return result
    }

    // MARK: 1. Cleaner & Junk Subtitles / Alerts

    private static func cleanerAndJunkBlock() -> Dict {
        [
            "cat.sub.user_caches": [
                .en: "Rebuildable app caches in ~/Library/Caches",
                .zhHans: "~/Library/Caches 下的可重建缓存",
                .zhHant: "~/Library/Caches 下的可重建快取",
                .ja: "~/Library/Caches 内の再生成可能なキャッシュ",
                .de: "Wiederherstellbare App-Caches in ~/Library/Caches",
                .ko: "~/Library/Caches의 재생성 가능한 앱 캐시",
                .fr: "Caches d'apps régénérables dans ~/Library/Caches"
            ],
            "cat.sub.system_logs": [
                .en: "App logs and diagnostic crash reports in ~/Library/Logs",
                .zhHans: "~/Library/Logs 与崩溃诊断日志",
                .zhHant: "~/Library/Logs 與崩潰診斷日誌",
                .ja: "~/Library/Logs とクラッシュ診断レポート",
                .de: "App-Protokolle und Absturzberichte in ~/Library/Logs",
                .ko: "~/Library/Logs 및 충돌 진단 보고서",
                .fr: "Journaux d'apps et rapports de plantage"
            ],
            "cat.sub.saved_state": [
                .en: "Rebuildable saved window state snapshots",
                .zhHans: "应用退出时的可重建窗口缓存",
                .zhHant: "應用結束時的可重建視窗快取",
                .ja: "終了時に保存されたウィンドウ状態キャッシュ",
                .de: "Wiederherstellbare Fensterzustand-Snapshots",
                .ko: "앱 종료 시 저장된 창 상태 스냅샷",
                .fr: "Instantanés d'états de fenêtres régénérables"
            ],
            "cat.sub.trash_bin": [
                .en: "Deleted items currently waiting inside Trash",
                .zhHans: "已删除待清空的废纸篓文件",
                .zhHant: "已刪除待清空的垃圾桶檔案",
                .ja: "ゴミ箱に入っている削除済みファイル",
                .de: "Gelöschte Dateien im Papierkorb",
                .ko: "휴지통에 대기 중인 삭제된 파일",
                .fr: "Fichiers supprimés en attente dans la Corbeille"
            ],
            "cat.sub.dmg_installers": [
                .en: "Leftover .dmg / .pkg / .iso installers in Downloads",
                .zhHans: "下载文件夹中残留的 .dmg / .pkg",
                .zhHant: "下載資料夾中殘留的 .dmg / .pkg",
                .ja: "ダウンロード内の不要な .dmg / .pkg",
                .de: "Übrige .dmg / .pkg Installer in Downloads",
                .ko: "다운로드 폴더의 남은 .dmg / .pkg 설치 파일",
                .fr: "Installeurs .dmg / .pkg restants dans Téléchargements"
            ],
            "cat.sub.mail_attachments": [
                .en: "Cached Apple Mail attachment previews (re-downloadable from server)",
                .zhHans: "Apple 邮件下载的本地附件缓存（可从邮件服务器重新拉取）",
                .zhHant: "Apple 郵件下載的本機附件快取（可從郵件伺服器重新拉取）",
                .ja: "Apple メールの添付ファイルキャッシュ（サーバーから再取得可能）",
                .de: "Zwischengespeicherte Apple Mail-Anhänge (erneut abrufbar)",
                .ko: "Apple Mail 첨부파일 로컬 캐시 (서버에서 다시 다운로드 가능)",
                .fr: "Pièces jointes Mail en cache (retéléchargeables depuis le serveur)"
            ],
            "cat.sub.ios_backups": [
                .en: "Local iPhone/iPad backups, iOS firmware updates & iPod Photo Cache",
                .zhHans: "本机 iPhone / iPad 备份、iOS 固件更新包与照片同步缓存",
                .zhHant: "本機 iPhone / iPad 備份、iOS 韌體更新包與照片同步快取",
                .ja: "iPhone/iPad ローカルバックアップ・iOS 更新データ・写真キャッシュ",
                .de: "Lokale iPhone/iPad-Backups, iOS-Updates & Foto-Cache",
                .ko: "로컬 iPhone/iPad 백업, iOS 펌웨어 업데이트 및 사진 캐시",
                .fr: "Sauvegardes locales iPhone/iPad, mises à jour iOS et cache photo"
            ],
            "cat.sub.browser_caches": [
                .en: "Safari, Chrome, Edge, Arc, Brave, Firefox, Opera & QQ Browser web caches",
                .zhHans: "Safari / Chrome / Edge / Arc / Brave / Firefox / Opera / QQ 浏览器深层缓存",
                .zhHant: "Safari / Chrome / Edge / Arc / Brave / Firefox / Opera / QQ 瀏覽器深層快取",
                .ja: "Safari・Chrome・Edge・Arc・Brave・Firefox・Opera のキャッシュ",
                .de: "Safari, Chrome, Edge, Arc, Brave, Firefox & Opera Web-Caches",
                .ko: "Safari, Chrome, Edge, Arc, Brave, Firefox, Opera 웹 캐시",
                .fr: "Caches Safari, Chrome, Edge, Arc, Brave, Firefox et Opera"
            ],
            "cat.sub.desktop_app_caches": [
                .en: "Deep cache scan across all installed desktop apps, IDEs (VS Code / Cursor / Trae / Windsurf / JetBrains / Notion) & sandboxed apps",
                .zhHans: "深度扫描本机全部桌面软件、IDE（VS Code / Cursor / Trae / Windsurf / JetBrains / Notion）与沙盒应用纯缓存",
                .zhHant: "深度掃描本機全部桌面軟體、IDE（VS Code / Cursor / Trae / Windsurf / JetBrains / Notion）與沙盒應用純快取",
                .ja: "全アプリ・IDE（VS Code / Cursor / JetBrains / Notion 等）とサンドボックスの再生成可能キャッシュ",
                .de: "Tiefenscan aller installierten Desktop-Apps, IDEs (VS Code / JetBrains / Notion) & Sandbox-Caches",
                .ko: "설치된 모든 데스크톱 앱, IDE(VS Code/Cursor/JetBrains/Notion) 및 샌드박스 캐시 정밀 스캔",
                .fr: "Scan complet des caches d'apps tierces, IDE (VS Code / JetBrains / Notion) et apps sandboxées"
            ],
            "cat.sub.creative_media_caches": [
                .en: "JianyingPro / CapCut render caches, Adobe Media Cache & OBS / Insta360 logs (never touches project drafts)",
                .zhHans: "剪映专业版 / CapCut 渲染缓存与 CEF、Adobe 媒体缓存、OBS / Insta360 日志（绝不碰工程草稿）",
                .zhHant: "剪映專業版 / CapCut 渲染快取與 CEF、Adobe 媒體快取、OBS / Insta360 日誌（絕不碰專案草稿）",
                .ja: "CapCut・Adobe メディアキャッシュ・OBS / Insta360 ログ（プロジェクトデータは除外）",
                .de: "CapCut Render-Caches, Adobe Media-Cache & OBS / Insta360 Logs (Projekte bleiben unberührt)",
                .ko: "CapCut 렌더 캐시, Adobe 미디어 캐시 및 OBS/Insta360 로그 (프로젝트 초안 제외)",
                .fr: "Caches de rendu CapCut, Adobe Media Cache et journaux OBS / Insta360 (sans toucher vos projets)"
            ],
            "cat.sub.wechat_im_caches": [
                .en: "WeChat, WeCom, DingTalk, Telegram, Lark/Feishu, QQ & WhatsApp caches (never touches chat DB)",
                .zhHans: "微信、企业微信、钉钉、Telegram、飞书、QQ、WhatsApp 缓存与媒体目录（不碰聊天库）",
                .zhHant: "微信、企業微信、釘釘、Telegram、飛書、QQ、WhatsApp 快取與媒體目錄（不碰聊天庫）",
                .ja: "WeChat・DingTalk・Telegram・Lark・QQ・WhatsApp のキャッシュ（トークDB除外）",
                .de: "WeChat, DingTalk, Telegram, Lark, QQ & WhatsApp Caches (ohne Chat-Datenbanken)",
                .ko: "WeChat, DingTalk, Telegram, Lark, QQ, WhatsApp 캐시 (채팅 DB 제외)",
                .fr: "Caches WeChat, DingTalk, Telegram, Lark, QQ & WhatsApp (sans toucher les BDD)"
            ],
            "cat.sub.xcode_junk": [
                .en: "DerivedData, Archives, Simulators, SwiftUI Previews, SwiftPM & DeviceSupport",
                .zhHans: "DerivedData、Archives 归档、模拟器、SwiftUI 预览、SwiftPM 与旧设备支持文件",
                .zhHant: "DerivedData、Archives 歸檔、模擬器、SwiftUI 預覽、SwiftPM 與舊裝置支援檔案",
                .ja: "DerivedData・Archives・シミュレータ・Previews・SwiftPM・DeviceSupport",
                .de: "DerivedData, Archives, Simulatoren, Previews, SwiftPM & DeviceSupport",
                .ko: "DerivedData, Archives, 시뮬레이터, Previews, SwiftPM 및 DeviceSupport",
                .fr: "DerivedData, Archives, Simulateurs, Previews, SwiftPM & DeviceSupport"
            ],
            "cat.sub.brew_node_caches": [
                .en: "Homebrew, npm, pnpm, yarn, bun & deno global package caches",
                .zhHans: "Homebrew、npm、pnpm、yarn、bun 与 deno 全局包缓存",
                .zhHant: "Homebrew、npm、pnpm、yarn、bun 與 deno 全域套件快取",
                .ja: "Homebrew・npm・pnpm・yarn・bun・deno パッケージキャッシュ",
                .de: "Homebrew, npm, pnpm, yarn, bun & deno Paket-Caches",
                .ko: "Homebrew, npm, pnpm, yarn, bun, deno 글로벌 캐시",
                .fr: "Caches Homebrew, npm, pnpm, yarn, bun & deno"
            ],
            "cat.sub.dev_lang_caches": [
                .en: "pip, uv, Poetry, CocoaPods, Go build, Gradle, Cargo, Dart/Flutter, Maven & NuGet",
                .zhHans: "pip、uv、Poetry、CocoaPods、Go build、Gradle、Cargo、Flutter、Maven 与 NuGet 缓存",
                .zhHant: "pip、uv、Poetry、CocoaPods、Go build、Gradle、Cargo、Flutter、Maven 與 NuGet 快取",
                .ja: "pip・uv・Poetry・CocoaPods・Go・Gradle・Cargo・Flutter・Maven・NuGet",
                .de: "pip, uv, Poetry, CocoaPods, Go, Gradle, Cargo, Flutter, Maven & NuGet",
                .ko: "pip, uv, Poetry, CocoaPods, Go, Gradle, Cargo, Flutter, Maven, NuGet 캐시",
                .fr: "Caches pip, uv, Poetry, CocoaPods, Go, Gradle, Cargo, Flutter, Maven & NuGet"
            ],
            "cat.sub.ai_tool_caches": [
                .en: "Playwright, Puppeteer, Electron, Docker/OrbStack logs & runtime caches (protects AI models)",
                .zhHans: "Playwright、Puppeteer、Electron、Docker/OrbStack 日志与运行时缓存（自动保护 AI 模型权重）",
                .zhHant: "Playwright、Puppeteer、Electron、Docker/OrbStack 日誌與執行期快取（自動保護 AI 模型權重）",
                .ja: "Playwright・Puppeteer・Electron・Docker/OrbStack ログ等（AI モデルは保護）",
                .de: "Playwright, Puppeteer, Electron, Docker/OrbStack-Logs & Caches (schützt KI-Modelle)",
                .ko: "Playwright, Puppeteer, Electron, Docker/OrbStack 로그 및 캐시 (AI 모델 보호)",
                .fr: "Playwright, Puppeteer, Electron, logs Docker/OrbStack et caches (protège les modèles IA)"
            ],
            "cleaner.confirmTitle": [
                .en: "Confirm Safe Cleanup?",
                .zhHans: "确认执行安全清理？",
                .zhHant: "確認執行安全清理？",
                .ja: "安全なクリーンアップを実行しますか？",
                .de: "Sichere Bereinigung bestätigen?",
                .ko: "안전 정리를 실행할까요?",
                .fr: "Confirmer le nettoyage sûr ?"
            ],
            "cleaner.confirmBtn": [
                .en: "Clean Selected (%@)",
                .zhHans: "确认清理 (%@)",
                .zhHant: "確認清理 (%@)",
                .ja: "選択項目を削除 (%@)",
                .de: "Auswahl bereinigen (%@)",
                .ko: "선택 항목 정리 (%@)",
                .fr: "Nettoyer la sélection (%@)"
            ],
            "cleaner.confirmMsg": [
                .en: "This will clean %d selected items (~%@). Except for Trash Bin itself, all items are safely moved to Trash and logged.",
                .zhHans: "将清理已勾选的 %d 项缓存/文件，预计释放 %@。除废纸篓外，其余文件均安全移入废纸篓，可在日志中追溯。",
                .zhHant: "將清理已勾選的 %d 項快取/檔案，預計釋放 %@。除垃圾桶外，其餘均安全移至垃圾桶並記錄日誌。",
                .ja: "選択された %d 件（約 %@）を処理します。ゴミ箱以外はすべて安全にゴミ箱へ移動され、ログに記録されます。",
                .de: "%d gewählte Einträge (~%@) werden bereinigt. Außer dem Papierkorb selbst wird alles sicher in den Papierkorb verschoben.",
                .ko: "선택한 %d개 항목(약 %@)을 정리합니다. 휴지통 비우기를 제외한 모든 항목은 안전하게 휴지통으로 이동됩니다.",
                .fr: "%d éléments sélectionnés (~%@) seront nettoyés. Hors Corbeille, tout est déplacé en toute sécurité vers la Corbeille."
            ],
            "cleaner.detailHeader": [
                .en: "%@ · %d items (%@)",
                .zhHans: "%@ · 共 %d 项 (%@)",
                .zhHant: "%@ · 共 %d 項 (%@)",
                .ja: "%@ · %d 件 (%@)",
                .de: "%@ · %d Einträge (%@)",
                .ko: "%@ · %d개 항목 (%@)",
                .fr: "%@ · %d éléments (%@)"
            ],
            "cleaner.idleTitle": [
                .en: "Smart Safe Junk Scan",
                .zhHans: "智能安全垃圾扫描",
                .zhHant: "智慧安全垃圾掃描",
                .ja: "スマート安全ジャンクスキャン",
                .de: "Intelligenter sicherer Scan",
                .ko: "스마트 안전 정크 스캔",
                .fr: "Analyse intelligente et sûre"
            ],
            "cleaner.idleSub": [
                .en: "Scans both System Junk and App Junk in one pass — system caches, logs, Trash, browsers, WeChat/DingTalk, desktop apps & dev caches. Switch tabs to review and clean separately.",
                .zhHans: "一次扫描同时完成「系统垃圾」与「应用垃圾」深度排查（系统缓存、日志、废纸篓、浏览器、微信/钉钉、桌面应用与开发缓存），扫完可在顶部两个标签分开查看与各自清理。",
                .zhHant: "一次掃描同時完成「系統垃圾」與「應用垃圾」深度排查，掃描完成後可在頂部兩個分頁分開檢視與各自清理。",
                .ja: "システム不要ファイルとアプリ不要ファイルを一度にスキャン。完了後は上部のタブで分けて確認・クリーンできます。",
                .de: "Scannt System- und App-Datenmüll in einem Durchgang — danach oben getrennt prüfen und bereinigen.",
                .ko: "시스템 정크와 앱 정크를 한 번에 스캔한 뒤, 상단 탭에서 각각 확인하고 정리할 수 있습니다.",
                .fr: "Analyse les fichiers système et d'apps en un seul passage, puis consultez et nettoyez chaque onglet séparément."
            ],
            "cleaner.scanNowBtn": [
                .en: "Smart Scan",
                .zhHans: "智能扫描",
                .zhHant: "智慧掃描",
                .ja: "スマートスキャン",
                .de: "Smart-Scan",
                .ko: "스마트 스캔",
                .fr: "Scan intelligent"
            ],
            "cleaner.scanningTitle": [
                .en: "Smart Scanning System & App Junk...",
                .zhHans: "正在智能扫描系统与应用垃圾...",
                .zhHant: "正在智慧掃描系統與應用垃圾...",
                .ja: "システムとアプリの不要ファイルをスマートスキャン中...",
                .de: "Smart-Scan für System- & App-Datenmüll läuft...",
                .ko: "시스템 및 앱 정크를 스마트 스캔하는 중...",
                .fr: "Scan intelligent des fichiers système et d'apps..."
            ],
            "cleaner.scanningSub": [
                .en: "Inspecting rebuildable cache directories safely without modifying any files.",
                .zhHans: "只读统计各分类可释放空间，不会对任何文件执行改动。",
                .zhHant: "唯讀統計各分類可釋放空間，不會對任何檔案執行變動。",
                .ja: "読み取り専用で容量を計算しています。ファイルは変更されません。",
                .de: "Schreibgeschützte Größenberechnung — es werden keine Dateien verändert.",
                .ko: "읽기 전용으로 정리 가능한 용량을 계산 중이며 파일을 변경하지 않습니다.",
                .fr: "Calcul en lecture seule — aucun fichier n'est modifié."
            ],
            "cleaner.scanningFoundSoFar": [
                .en: "Found %@ (%d items)",
                .zhHans: "已发现 %@（%d 项）",
                .zhHant: "已發現 %@（%d 項）",
                .ja: "%@ 検出（%d 件）",
                .de: "%@ gefunden (%d Einträge)",
                .ko: "%@ 발견 (%d개)",
                .fr: "%@ trouvés (%d éléments)"
            ],
            "common.revealFinder": [
                .en: "Reveal in Finder", .zhHans: "在 Finder 中定位", .zhHant: "在 Finder 中顯示", .ja: "Finder で表示", .de: "Im Finder zeigen", .ko: "Finder에서 보기", .fr: "Afficher dans le Finder"
            ]
        ]
    }

    // MARK: 2. Large Files & Duplicate Files

    private static func largeFilesAndDupBlock() -> Dict {
        [
            "lf.heroSub": [
                .en: "Find oversized videos, disk images, archives & AI models filling your SSD. Nothing is auto-selected; ask AI or move safely to Trash.",
                .zhHans: "快速揪出占满 SSD 的视频、镜像、压缩包与模型文件；默认不自动勾选，每项支持「能不能删 AI」研判并安全移入废纸篓",
                .zhHant: "快速找出佔滿 SSD 的影片、映像、壓縮檔與模型檔案；預設不自動勾選，每項支援 AI 研判並安全移至垃圾桶",
                .ja: "SSD を圧迫する動画・イメージ・アーカイブ・モデルファイルを検出。自動選択せず安全にゴミ箱へ移動できます。",
                .de: "Findet große Videos, Disk-Images, Archive & KI-Modelle. Nichts wird automatisch gewählt; alles wandert sicher in den Papierkorb.",
                .ko: "SSD를 차지하는 대용량 동영상·이미지·압축·모델 파일을 빠르게 찾습니다. 자동 선택 없이 안전하게 휴지통으로 이동합니다.",
                .fr: "Repérez vidéos, images disque, archives et modèles volumineux. Rien n'est pré-sélectionné ; suppression sûre vers la Corbeille."
            ],
            "lf.heroFound": [
                .en: "Found %d large files totaling %@ · Selected %@",
                .zhHans: "发现 %d 个大文件共 %@，已选 %@",
                .zhHant: "發現 %d 個大型檔案共 %@，已選 %@",
                .ja: "%d 件の大容量ファイル（計 %@）を検出 · 選択中 %@",
                .de: "%d große Dateien (%@) gefunden · Gewählt %@",
                .ko: "%d개 대용량 파일(%@) 발견 · 선택 %@",
                .fr: "%d gros fichiers (%@) trouvés · Sélection %@"
            ],
            "lf.scanFolder": [
                .en: "Folder: %@ (Threshold %@)",
                .zhHans: "扫描目录：%@（阈值 %@）",
                .zhHant: "掃描目錄：%@（門檻 %@）",
                .ja: "対象：%@（しきい値 %@）",
                .de: "Ordner: %@ (Schwelle %@)",
                .ko: "스캔 폴더: %@ (기준 %@)",
                .fr: "Dossier : %@ (Seuil %@)"
            ],
            "lf.progress": [
                .en: "Scanned %d files · Matched %d (%@)",
                .zhHans: "已扫描 %d 个文件 · 命中 %d 个（%@）",
                .zhHant: "已掃描 %d 個檔案 · 命中 %d 個（%@）",
                .ja: "%d 件走査済 · %d 件ヒット（%@）",
                .de: "%d geprüft · %d Treffer (%@)",
                .ko: "%d개 스캔 · %d개 발견 (%@)",
                .fr: "%d analysés · %d trouvés (%@)"
            ],
            "lf.emptyTitle": [
                .en: "No Large Files Scanned Yet",
                .zhHans: "尚未扫描大文件",
                .zhHant: "尚未掃描大型檔案",
                .ja: "まだスキャンされていません",
                .de: "Noch kein Scan durchgeführt",
                .ko: "아직 대용량 파일을 스캔하지 않았습니다",
                .fr: "Aucune analyse effectuée"
            ],
            "lf.emptySub": [
                .en: "Choose a size threshold (50MB / 100MB / 500MB / 1GB) and folder above, then click Start Scan.",
                .zhHans: "选择上方的阈值（50MB / 100MB / 500MB / 1GB）与快捷目录，点击「开始扫描」即可按类型揪出空间大户。",
                .zhHant: "選擇上方的門檻（50MB / 100MB / 500MB / 1GB）與目錄，點擊「開始掃描」即可找出空間大戶。",
                .ja: "上部のしきい値とフォルダを選び、「スキャン開始」をクリックして容量を消費するファイルを探します。",
                .de: "Wähle oben Schwellenwert und Ordner und klicke auf „Scan starten“, um Speicherfresser zu finden.",
                .ko: "상단에서 크기 기준과 폴더를 선택한 뒤 '스캔 시작'을 눌러 공간을 차지하는 파일을 찾아보세요.",
                .fr: "Choisissez un seuil et un dossier ci-dessus, puis cliquez sur Lancer."
            ],
            "lf.listHeader": [
                .en: "Files (%d matching)",
                .zhHans: "文件明细（当前筛选 %d 项）",
                .zhHant: "檔案明細（目前篩選 %d 項）",
                .ja: "ファイル一覧（%d 件）",
                .de: "Dateien (%d Treffer)",
                .ko: "파일 목록 (%d개)",
                .fr: "Fichiers (%d affichés)"
            ],
            "lf.sortSize": [.en: "Size", .zhHans: "按大小", .zhHant: "按大小", .ja: "サイズ順", .de: "Größe", .ko: "크기순", .fr: "Taille"],
            "lf.sortDate": [.en: "Date", .zhHans: "按时间", .zhHant: "按時間", .ja: "更新日順", .de: "Datum", .ko: "날짜순", .fr: "Date"],
            "lf.searchPlaceholder": [
                .en: "Search filename or path...", .zhHans: "搜索文件名或路径...", .zhHant: "搜尋檔名或路徑...", .ja: "ファイル名やパスを検索...", .de: "Dateiname oder Pfad suchen...", .ko: "파일명 또는 경로 검색...", .fr: "Rechercher un fichier ou chemin..."
            ],
            "lf.confirmTitle": [
                .en: "Move Selected Large Files to Trash?",
                .zhHans: "确认将选中的大文件移入废纸篓？",
                .zhHant: "確認將選取的大型檔案移至垃圾桶？",
                .ja: "選択した大容量ファイルをゴミ箱へ移動しますか？",
                .de: "Ausgewählte Dateien in den Papierkorb verschieben?",
                .ko: "선택한 대용량 파일을 휴지통으로 이동할까요?",
                .fr: "Déplacer les gros fichiers vers la Corbeille ?"
            ],
            "lf.confirmMsg": [
                .en: "%d selected files (%@) will be safely moved to Trash and recorded in Activity Log.",
                .zhHans: "将把已勾选的 %d 个大文件（共 %@）安全移入废纸篓，操作将写入清理日志可随时追溯。",
                .zhHant: "將把已勾選的 %d 個大型檔案（共 %@）安全移至垃圾桶，並寫入清理日誌。",
                .ja: "選択された %d 件（計 %@）を安全にゴミ箱へ移動し、操作ログに記録します。",
                .de: "%d ausgewählte Dateien (%@) werden sicher in den Papierkorb verschoben und protokolliert.",
                .ko: "선택한 %d개 파일(%@)을 안전하게 휴지통으로 이동하고 작업 로그에 기록합니다.",
                .fr: "%d fichiers sélectionnés (%@) seront déplacés vers la Corbeille et enregistrés dans le journal."
            ],
            "lf.catCount": [
                .en: "%d files · %@", .zhHans: "%d 个 · %@", .zhHant: "%d 個 · %@", .ja: "%d 件 · %@", .de: "%d · %@", .ko: "%d개 · %@", .fr: "%d · %@"
            ],

            // Duplicates
            "dup.heroSub": [
                .en: "3-stage engine (Size → 4KB Head/Tail Hash → Full SHA-256). Skips symlinks, hard links & app bundles; always keeps at least 1 original.",
                .zhHans: "采用「文件大小预分组 → 头尾 4KB 快哈希 → 全量 SHA-256 精确校验」，自动跳过软链接/硬链接与 App 包内部，每组强制保留至少 1 份",
                .zhHant: "採用「檔案大小分組 → 頭尾 4KB 快雜湊 → 全量 SHA-256 精確校驗」，自動跳過連結與 App 套件，每組強制保留至少 1 份",
                .ja: "サイズ分類 → 先頭/末尾 4KB ハッシュ → 完全 SHA-256 照合。ハードリンクやアプリ内部を除外し、必ず原本を1つ保持します。",
                .de: "3-Stufen-Prüfung (Größe → 4KB-Schnellhash → SHA-256). Überspringt Links & App-Pakete; behält immer mindestens 1 Original.",
                .ko: "3단계 검증(크기 → 4KB 빠른 해시 → 전체 SHA-256). 링크 및 앱 패키지를 제외하고 그룹당 최소 1개 원본을 보호합니다.",
                .fr: "Moteur en 3 étapes (Taille → Hash 4Ko → SHA-256 complet). Ignore les liens et paquets ; conserve toujours au moins 1 original."
            ],
            "dup.heroFound": [
                .en: "Found %d duplicate groups · Selected to free %@",
                .zhHans: "发现 %d 组重复文件，已选释放 %@",
                .zhHant: "發現 %d 組重複檔案，已選釋放 %@",
                .ja: "%d 組の重複を検出 · 解放予定 %@",
                .de: "%d Duplikat-Gruppen · Auswahl gibt %@ frei",
                .ko: "%d개 중복 그룹 발견 · 선택 확보 %@",
                .fr: "%d groupes de doublons · Sélection %@"
            ],
            "dup.folderLabel": [
                .en: "Target folder: %@", .zhHans: "当前扫描目录：%@", .zhHant: "目前掃描目錄：%@", .ja: "スキャン対象：%@", .de: "Zielordner: %@", .ko: "스캔 대상 폴더: %@", .fr: "Dossier cible : %@"
            ],
            "dup.phasePrepare": [.en: "Preparing scan...", .zhHans: "准备扫描...", .zhHant: "準備掃描...", .ja: "スキャン準備中...", .de: "Scan wird vorbereitet...", .ko: "스캔 준비 중...", .fr: "Préparation..."],
            "dup.phaseSize": [.en: "Grouping by file size...", .zhHans: "正在遍历目录并按大小预分组...", .zhHant: "正在遍歷目錄並按大小預分組...", .ja: "サイズ別に分類中...", .de: "Gruppiere nach Dateigröße...", .ko: "크기별로 분류 중...", .fr: "Regroupement par taille..."],
            "dup.phasePartial": [.en: "Computing fast 4KB head/tail hashes...", .zhHans: "正在执行头尾快速特征比对...", .zhHant: "正在執行頭尾快速特徵比對...", .ja: "高速部分ハッシュ照合中...", .de: "Berechne schnelle Teil-Hashes...", .ko: "빠른 부분 해시 비교 중...", .fr: "Calcul des empreintes rapides..."],
            "dup.phaseFull": [.en: "Verifying full SHA-256 digests...", .zhHans: "正在进行全量 SHA-256 精确校验...", .zhHant: "正在進行全量 SHA-256 精確校驗...", .ja: "完全 SHA-256 照合中...", .de: "Prüfe vollständige SHA-256 Hashes...", .ko: "전체 SHA-256 정밀 검증 중...", .fr: "Vérification SHA-256 complète..."],
            "dup.emptyTitle": [
                .en: "No Duplicate Files Found", .zhHans: "暂无重复文件记录", .zhHant: "尚無重複檔案記錄", .ja: "重複ファイルは見つかりません", .de: "Keine Duplikate gefunden", .ko: "중복 파일이 없습니다", .fr: "Aucun doublon trouvé"
            ],
            "dup.emptySub": [
                .en: "Pick a preset folder above (Downloads / Desktop / Documents) or choose any folder and click Start Scan.",
                .zhHans: "选择上方的快捷目录（下载 / 桌面 / 文稿）或任意文件夹，点击「开始扫描」即可查找字节级完全一致的重复文件。",
                .zhHant: "選擇上方的捷徑目錄或任意資料夾，點擊「開始掃描」即可尋找完全一致的重複檔案。",
                .ja: "上部のフォルダを選択し、「スキャン開始」をクリックして完全一致する重複ファイルを検出します。",
                .de: "Wähle oben einen Ordner und klicke auf „Scan starten“, um byte-identische Duplikate zu finden.",
                .ko: "상단의 폴더를 선택하고 '스캔 시작'을 눌러 바이트 단위로 동일한 중복 파일을 찾으세요.",
                .fr: "Choisissez un dossier ci-dessus et cliquez sur Lancer pour trouver les fichiers identiques."
            ],
            "dup.copiesCount": [.en: "%d identical", .zhHans: "%d 份相同", .zhHant: "%d 份相同", .ja: "%d 件一致", .de: "%d identisch", .ko: "%d개 동일", .fr: "%d identiques"],
            "dup.eachSize": [.en: "%@ each", .zhHans: "单份 %@", .zhHant: "單份 %@", .ja: "各 %@", .de: "Je %@", .ko: "개당 %@", .fr: "%@ / copie"],
            "dup.reclaimable": [.en: "Free %@", .zhHans: "可释放 %@", .zhHant: "可釋放 %@", .ja: "解放 %@", .de: "Frei %@", .ko: "확보 %@", .fr: "Gain %@"],
            "dup.keepBadge": [.en: "Keep", .zhHans: "保留此份", .zhHant: "保留此份", .ja: "保持", .de: "Behalten", .ko: "원본 유지", .fr: "Conserver"],
            "dup.setKeeper": [.en: "Set as Keep", .zhHans: "设为保留", .zhHant: "設為保留", .ja: "保持に設定", .de: "Als Original", .ko: "원본으로 지정", .fr: "Garder celui-ci"],
            "dup.confirmTitle": [
                .en: "Move Duplicate Copies to Trash?", .zhHans: "确认将重复副本移入废纸篓？", .zhHant: "確認將重複副本移至垃圾桶？", .ja: "重複コピーをゴミ箱へ移動しますか？", .de: "Duplikate in den Papierkorb verschieben?", .ko: "중복 복사본을 휴지통으로 이동할까요?", .fr: "Déplacer les doublons vers la Corbeille ?"
            ],
            "dup.confirmMsg": [
                .en: "%d extra copies (%@) will be safely moved to Trash. Every copy marked Keep is strictly protected.",
                .zhHans: "将把已勾选的 %d 个多余副本安全移入废纸篓（预计释放 %@），每组标记「保留」的原件绝不会被删除。",
                .zhHant: "將把已勾選的 %d 個多餘副本安全移至垃圾桶（預計釋放 %@），每組原件絕不會被刪除。",
                .ja: "選択された %d 件の余分なコピー（%@）をゴミ箱へ移動します。「保持」マークの原本は保護されます。",
                .de: "%d überzählige Kopien (%@) werden in den Papierkorb verschoben. Alle Originale bleiben geschützt.",
                .ko: "선택한 %d개의 중복 복사본(%@)을 휴지통으로 이동합니다. 유지로 지정된 원본은 절대 삭제되지 않습니다.",
                .fr: "%d copies excédentaires (%@) seront déplacées vers la Corbeille. Chaque original reste protégé."
            ]
        ]
    }

    // MARK: 3. Resource Monitor & Port Manager

    private static func monitorAndPortBlock() -> Dict {
        [
            "res.userSysCores": [
                .en: "User %.1f%% · System %.1f%% · %d Cores",
                .zhHans: "用户 %.1f%% · 系统 %.1f%% · %d 核心",
                .zhHant: "使用者 %.1f%% · 系統 %.1f%% · %d 核心",
                .ja: "ユーザー %.1f%% · システム %.1f%% · %d コア",
                .de: "Nutzer %.1f%% · System %.1f%% · %d Kerne",
                .ko: "사용자 %.1f%% · 시스템 %.1f%% · %d 코어",
                .fr: "Utilisateur %.1f%% · Système %.1f%% · %d cœurs"
            ],
            "res.userSysEP": [
                .en: "User %.1f%% · Sys %.1f%% · %dE + %dP",
                .zhHans: "用户 %.1f%% · 系统 %.1f%% · %d能效+%d性能",
                .zhHant: "使用者 %.1f%% · 系統 %.1f%% · %d能效+%d效能",
                .ja: "ユーザー %.1f%% · システム %.1f%% · 効率%d+性能%d",
                .de: "Nutzer %.1f%% · Sys %.1f%% · %dE + %dP",
                .ko: "사용자 %.1f%% · 시스템 %.1f%% · 효율%d+성능%d",
                .fr: "Util. %.1f%% · Sys %.1f%% · %dE + %dP"
            ],
            "res.gpuCores": [
                .en: "%d-Core",
                .zhHans: "%d 核",
                .zhHant: "%d 核",
                .ja: "%d コア",
                .de: "%d-Kern",
                .ko: "%d코어",
                .fr: "%d cœurs"
            ],
            "res.gpuRenderTiler": [
                .en: "Renderer %.0f%% · Tiler %.0f%%",
                .zhHans: "渲染 %.0f%% · 分片 %.0f%%",
                .zhHant: "算繪 %.0f%% · 分片 %.0f%%",
                .ja: "レンダラー %.0f%% · タイラー %.0f%%",
                .de: "Renderer %.0f%% · Tiler %.0f%%",
                .ko: "렌더러 %.0f%% · 타일러 %.0f%%",
                .fr: "Rendu %.0f%% · Tiler %.0f%%"
            ],
            "res.gpuMem": [
                .en: "In-use VRAM: %@ · Allocated: %@",
                .zhHans: "显存占用：%@ · 已分配缓冲：%@",
                .zhHant: "顯存佔用：%@ · 已分配緩衝：%@",
                .ja: "使用中 VRAM: %@ · 割当済: %@",
                .de: "Belegter VRAM: %@ · Zugewiesen: %@",
                .ko: "사용 중 VRAM: %@ · 할당됨: %@",
                .fr: "VRAM utilisée : %@ · Allouée : %@"
            ],
            "res.pressure": [
                .en: "Pressure: %@", .zhHans: "压力：%@", .zhHant: "壓力：%@", .ja: "負荷：%@", .de: "Druck: %@", .ko: "압력: %@", .fr: "Pression : %@"
            ],
            "res.pressureNormal": [.en: "Normal", .zhHans: "正常", .zhHant: "正常", .ja: "正常", .de: "Normal", .ko: "정상", .fr: "Normale"],
            "res.pressureWarn": [.en: "Moderate", .zhHans: "中等", .zhHant: "中等", .ja: "中負荷", .de: "Mittel", .ko: "보통", .fr: "Modérée"],
            "res.pressureHigh": [.en: "High", .zhHans: "高负载", .zhHant: "高負載", .ja: "高負荷", .de: "Hoch", .ko: "높음", .fr: "Élevée"],
            "res.memBreakdown": [
                .en: "Active %@ · Wired %@ · Compressed %@",
                .zhHans: "活跃 %@ · 联动 %@ · 压缩 %@",
                .zhHant: "活躍 %@ · 聯動 %@ · 壓縮 %@",
                .ja: "アクティブ %@ · 固定 %@ · 圧縮 %@",
                .de: "Aktiv %@ · Reserviert %@ · Komprimiert %@",
                .ko: "활성 %@ · 와이어드 %@ · 압축 %@",
                .fr: "Active %@ · Résidente %@ · Compressée %@"
            ],
            "res.diskIO": [
                .en: "R %.1f · W %.1f MB/s",
                .zhHans: "读 %.1f · 写 %.1f MB/s",
                .zhHant: "讀 %.1f · 寫 %.1f MB/s",
                .ja: "読 %.1f · 書 %.1f MB/s",
                .de: "L %.1f · S %.1f MB/s",
                .ko: "읽기 %.1f · 쓰기 %.1f MB/s",
                .fr: "L %.1f · É %.1f Mo/s"
            ],
            "res.diskRead": [.en: "R", .zhHans: "读", .zhHant: "讀", .ja: "読", .de: "L", .ko: "읽기", .fr: "L"],
            "res.diskWrite": [.en: "W", .zhHans: "写", .zhHant: "寫", .ja: "書", .de: "S", .ko: "쓰기", .fr: "É"],
            "disk.smartScanJunk": [.en: "Smart Scan", .zhHans: "智能扫描", .zhHant: "智慧掃描", .ja: "スマートスキャン", .de: "Smart-Scan", .ko: "스마트 스캔", .fr: "Scan intelligent"],
            "sidebar.signInTitle": [.en: "Sign In", .zhHans: "登录 PopMac 账号", .zhHant: "登入 PopMac 帳號", .ja: "ログイン", .de: "Anmelden", .ko: "로그인", .fr: "Se connecter"],
            "sidebar.signInSub": [.en: "Unlock built-in AI", .zhHans: "解锁内置 AI 智能分析", .zhHant: "解鎖內建 AI 智慧分析", .ja: "内蔵 AI 分析を解放", .de: "Integrierte KI nutzen", .ko: "내장 AI 분석 잠금 해제", .fr: "Débloquer l'IA intégrée"],
            "sidebar.trialLeft": [.en: "%d free AI trials left", .zhHans: "免费 AI 试用剩 %d 次", .zhHant: "免費 AI 試用剩 %d 次", .ja: "無料 AI 残り %d 回", .de: "Noch %d freie KI-Tests", .ko: "무료 AI 체험 %d회 남음", .fr: "%d essais IA gratuits"],
            "sidebar.upgradePro": [.en: "Upgrade Lifetime Pro", .zhHans: "升级终身会员", .zhHant: "升級終身會員", .ja: "買い切り Pro にアップグレード", .de: "Auf Lifetime Pro upgraden", .ko: "평생 Pro 업그레이드", .fr: "Passer à Pro à vie"],
            // Member Share & Multi-Platform Viral Poster
            "share.centerTitle": [.en: "Member & Share Center", .zhHans: "会员与分享海报中心", .zhHant: "會員與分享海報中心", .ja: "メンバー・共有ポスター", .de: "Mitglieder- & Teilen-Center", .ko: "멤버 및 공유 포스터 센터", .fr: "Centre Membre & Partage"],
            "share.centerSub": [.en: "Share PopMac for friends to use free — earn %d%% commission, withdraw at $10", .zhHans: "一键生成朋友圈/小红书/抖音/X 战绩海报与文案，好友免费使用，升级返佣 %d%%", .zhHant: "一鍵生成朋友圈/小紅書/抖音/X 戰績海報與文案，好友免費使用，升級返佣 %d%%", .ja: "SNS向けポスターと紹介文を即生成・紹介報酬 %d%%", .de: "Teile PopMac kostenlos mit Freunden & verdiene %d%% Provision", .ko: "SNS 포스터·문구 원클릭 생성, 업그레이드 %d%% 수익", .fr: "Générez affiches & textes sociaux et gagnez %d%% de commission"],
            "share.openWebCenter": [.en: "Web Center", .zhHans: "官网会员中心", .zhHant: "官網會員中心", .ja: "Web センター", .de: "Web-Center", .ko: "웹 센터", .fr: "Espace Web"],
            "share.registeredTag": [.en: "Member", .zhHans: "注册用户", .zhHant: "註冊用戶", .ja: "登録済", .de: "Mitglied", .ko: "가입 회원", .fr: "Membre"],
            "share.heroDesc": [.en: "Friends use PopMac free via your link · Earn %d%% on upgrades, withdraw from %@.", .zhHans: "好友通过你的专属链接即可免费使用；好友升级享 %d%% 返佣，满 %@ 即可提现。", .zhHant: "好友透過專屬連結即可免費使用；好友升級享 %d%% 返佣，滿 %@ 即可提現。", .ja: "紹介リンクから無料で利用可能・有料化で %d%% 還元（%@から出金可）。", .de: "Freunde nutzen PopMac kostenlos · %d%% Provision, Auszahlung ab %@.", .ko: "내 링크로 친구 무료 사용 · 업그레이드 %d%% 수익 (%@부터 출금).", .fr: "Vos amis utilisent PopMac gratuitement · %d%% reversés, retrait dès %@."],
            "share.heroPromoPill": [.en: "Earn %d%% on upgrades", .zhHans: "好友升级享 %d%% 返佣", .zhHant: "好友升級享 %d%% 返佣", .ja: "有料アップグレードで %d%% 還元", .de: "%d%% Provision bei Upgrade", .ko: "업그레이드 시 %d%% 수익", .fr: "%d%% reversés sur chaque achat"],
            "share.heroMinWithdrawNote": [.en: "Withdraw from %@", .zhHans: "满 %@ 即可提现", .zhHant: "滿 %@ 即可提現", .ja: "%@ から出金可", .de: "Auszahlung ab %@", .ko: "%@부터 출금", .fr: "Retrait dès %@"],
            "share.heroFreeLinkNote": [.en: "Friends use PopMac free via your exclusive link.", .zhHans: "好友通过你的专属链接即可免费使用。", .zhHant: "好友透過專屬連結即可免費使用。", .ja: "紹介リンクからどなたでも無料で利用できます。", .de: "Freunde nutzen PopMac kostenlos über deinen Link.", .ko: "내 전용 링크로 친구가 무료로 사용할 수 있습니다.", .fr: "Vos amis utilisent PopMac gratuitement via votre lien."],
            "share.payout.availableLabel": [.en: "Available Balance", .zhHans: "可提现返佣", .zhHant: "可提現返佣", .ja: "出金可能残高", .de: "Verfügbar", .ko: "출금 가능 수익", .fr: "Solde disponible"],
            "share.payout.withdrawBtn": [.en: "Withdraw", .zhHans: "申请提现", .zhHant: "申請提現", .ja: "出金申請", .de: "Auszahlen", .ko: "출금 신청", .fr: "Retirer"],
            "share.payout.thresholdHint": [.en: "Withdraw at %@", .zhHans: "满 %@ 可提现", .zhHant: "滿 %@ 可提現", .ja: "%@ から出金可", .de: "Ab %@ auszahlbar", .ko: "%@ 달성 시 출금", .fr: "Retrait dès %@"],
            "share.payout.formTitle": [.en: "Request Commission Withdrawal", .zhHans: "申请返佣提现", .zhHant: "申請返佣提現", .ja: "報酬の出金申請", .de: "Provision auszahlen lassen", .ko: "수익 출금 신청", .fr: "Demander un retrait"],
            "share.payout.availBadge": [.en: "Available %@", .zhHans: "本次提现 %@", .zhHant: "本次提現 %@", .ja: "出金額 %@", .de: "Betrag %@", .ko: "출금액 %@", .fr: "Montant %@"],
            "share.payout.alipay": [.en: "Alipay (China)", .zhHans: "支付宝（国内）", .zhHant: "支付寶（國內）", .ja: "Alipay（中国）", .de: "Alipay (China)", .ko: "알리페이 (중국)", .fr: "Alipay (Chine)"],
            "share.payout.paypal": [.en: "PayPal (Global)", .zhHans: "PayPal（海外）", .zhHant: "PayPal（海外）", .ja: "PayPal（海外）", .de: "PayPal (Global)", .ko: "PayPal (해외)", .fr: "PayPal (International)"],
            "share.payout.alipayAccountPh": [.en: "Alipay account (phone or email)", .zhHans: "支付宝账号（手机号或邮箱）", .zhHant: "支付寶帳號（手機號或郵箱）", .ja: "Alipay アカウント（電話/メール）", .de: "Alipay-Konto (Telefon oder E-Mail)", .ko: "알리페이 계정 (전화번호/이메일)", .fr: "Compte Alipay (tél. ou e-mail)"],
            "share.payout.paypalAccountPh": [.en: "PayPal email (e.g. you@example.com)", .zhHans: "PayPal 收款邮箱（如 you@example.com）", .zhHant: "PayPal 收款郵箱", .ja: "PayPal メールアドレス", .de: "PayPal-E-Mail-Adresse", .ko: "PayPal 이메일 주소", .fr: "E-mail PayPal"],
            "share.payout.realNamePh": [.en: "Account holder name", .zhHans: "收款人实名姓名", .zhHant: "收款人實名姓名", .ja: "受取人氏名", .de: "Kontoinhaber", .ko: "수취인 실명", .fr: "Nom du titulaire"],
            "share.payout.submitBtn": [.en: "Submit Withdrawal", .zhHans: "提交提现申请", .zhHant: "提交提現申請", .ja: "出金申請を送信", .de: "Auszahlung anfordern", .ko: "출금 신청 제출", .fr: "Soumettre le retrait"],
            "share.payout.enterAccountErr": [.en: "Please enter your payout account.", .zhHans: "请填写收款账号", .zhHant: "請填寫收款帳號", .ja: "受取アカウントを入力してください", .de: "Bitte Auszahlungskonto angeben.", .ko: "수취 계정을 입력해 주세요.", .fr: "Veuillez saisir votre compte de paiement."],
            "share.payout.enterNameErr": [.en: "Please enter the Alipay account holder name.", .zhHans: "支付宝提现请填写收款人实名姓名", .zhHant: "支付寶提現請填寫收款人實名姓名", .ja: "Alipay の受取人氏名を入力してください", .de: "Bitte Namen des Alipay-Inhabers angeben.", .ko: "알리페이 수취인 실명을 입력해 주세요.", .fr: "Veuillez saisir le nom du titulaire Alipay."],
            "share.payout.submittedToast": [.en: "Withdrawal request (%@) submitted!", .zhHans: "已提交 %@ 提现申请，预计 1–3 个工作日打款", .zhHant: "已提交 %@ 提現申請，預計 1–3 個工作日打款", .ja: "%@ の出金申請を受け付けました", .de: "Auszahlungsantrag (%@) eingereicht!", .ko: "%@ 출금 신청이 접수되었습니다!", .fr: "Demande de retrait (%@) envoyée !"],
            "share.payout.historyTitle": [.en: "Withdrawal History", .zhHans: "提现记录", .zhHant: "提現紀錄", .ja: "出金履歴", .de: "Auszahlungsverlauf", .ko: "출금 내역", .fr: "Historique des retraits"],
            "share.payout.statusPending": [.en: "Pending", .zhHans: "审核打款中", .zhHant: "審核打款中", .ja: "処理中", .de: "Ausstehend", .ko: "심사 중", .fr: "En attente"],
            "share.payout.statusPaid": [.en: "Paid", .zhHans: "已打款", .zhHant: "已打款", .ja: "送金済", .de: "Ausgezahlt", .ko: "지급 완료", .fr: "Payé"],
            "share.payout.statusRejected": [.en: "Rejected", .zhHans: "已驳回", .zhHant: "已駁回", .ja: "却下", .de: "Abgelehnt", .ko: "반려됨", .fr: "Refusé"],
            "share.codeCardTitle": [.en: "My Share Code & Free Link", .zhHans: "我的专属分享码与免费使用链接", .zhHant: "我的專屬分享碼與免費使用連結", .ja: "専用紹介コード＆リンク", .de: "Mein Code & Gratis-Link", .ko: "내 공유 코드 및 무료 링크", .fr: "Mon code & lien gratuit"],
            "share.customizableTag": [.en: "Custom 4–12 chars", .zhHans: "支持自定义 4–12 位", .zhHant: "支援自訂 4–12 碼", .ja: "4〜12文字で変更可", .de: "4–12 Zeichen anpassbar", .ko: "4~12자 사용자 지정", .fr: "Personnalisable 4–12 car."],
            "share.customCodePh": [.en: "Custom code (e.g. DU88)", .zhHans: "自定义 4–12 位字母/数字", .zhHant: "自訂 4–12 位字母/數字", .ja: "カスタムコード (例: DU88)", .de: "Eigener Code (z. B. DU88)", .ko: "커스텀 코드 (예: DU88)", .fr: "Code perso (ex. DU88)"],
            "share.saveCodeBtn": [.en: "Save", .zhHans: "保存码", .zhHant: "儲存碼", .ja: "保存", .de: "Speichern", .ko: "저장", .fr: "Enregistrer"],
            "share.copyLinkBtn": [.en: "Copy Link", .zhHans: "复制链接", .zhHant: "複製連結", .ja: "リンクコピー", .de: "Link kopieren", .ko: "링크 복사", .fr: "Copier lien"],
            "share.platformTitle": [.en: "Platform Poster & Copy", .zhHans: "四平台专属海报与文案", .zhHant: "四平台專屬海報與文案", .ja: "SNS別ポスター＆紹介文", .de: "Plattform-Poster & Text", .ko: "플랫폼별 포스터·문구", .fr: "Affiche & texte par réseau"],
            "share.platformSub": [.en: "Auto-adapts aspect ratio & anti-limit rules", .zhHans: "自动适配尺寸比例与平台防限流规则", .zhHant: "自動適配比例與防限流規則", .ja: "比率と制限対策を自動最適化", .de: "Passt Format & Plattformregeln automatisch an", .ko: "비율 및 플랫폼 정책 자동 최적화", .fr: "Format et règles adaptés automatiquement"],
            "share.platform.wechat": [.en: "WeChat", .zhHans: "朋友圈", .zhHant: "朋友圈", .ja: "WeChat", .de: "WeChat", .ko: "위챗", .fr: "WeChat"],
            "share.platform.xiaohongshu": [.en: "RED / 小红书", .zhHans: "小红书", .zhHant: "小紅書", .ja: "小紅書", .de: "Xiaohongshu", .ko: "샤오홍슈", .fr: "Xiaohongshu"],
            "share.platform.douyin": [.en: "Douyin", .zhHans: "抖音", .zhHant: "抖音", .ja: "Douyin", .de: "Douyin", .ko: "더우인", .fr: "Douyin"],
            "share.platform.x": [.en: "X", .zhHans: "X", .zhHant: "X", .ja: "X", .de: "X", .ko: "X", .fr: "X"],
            "share.platform.reddit": [.en: "Reddit", .zhHans: "Reddit", .zhHant: "Reddit", .ja: "Reddit", .de: "Reddit", .ko: "Reddit", .fr: "Reddit"],
            "share.platform.threads": [.en: "Threads", .zhHans: "Threads", .zhHant: "Threads", .ja: "Threads", .de: "Threads", .ko: "Threads", .fr: "Threads"],
            "share.platform.link": [.en: "Short Link", .zhHans: "通用短链", .zhHant: "通用短連結", .ja: "汎用リンク", .de: "Kurzlink", .ko: "공유 링크", .fr: "Lien court"],
            "share.tip.wechat": [.en: "3:4 poster with QR code + direct link. Copy image and paste straight into WeChat Moments.", .zhHans: "3:4 竖版战绩海报带高清二维码与直链，点右侧「复制海报」到微信直接 Cmd+V 发送。", .zhHant: "3:4 豎版戰績海報帶高清 QR 碼與直連，複製圖片後在微信直接貼上發送。", .ja: "QRコード付き3:4ポスター。画像をコピーしてそのまま貼り付け可能。", .de: "3:4-Poster mit QR-Code & Direktlink — einfach kopieren und teilen.", .ko: "QR 코드 포함 3:4 포스터. 이미지 복사 후 바로 붙여넣기 가능.", .fr: "Affiche 3:4 avec QR code et lien direct, prête à coller."],
            "share.tip.xiaohongshu": [.en: "3:4 anti-shadowban cover (no QR code) + hashtag copy so posts get full organic reach.", .zhHans: "小红书严控二维码与正文硬外链，海报已自动去二维码防限流，文案附热门标签与搜索引导。", .zhHant: "小紅書嚴控 QR 碼與硬外連，海報已自動去 QR 碼防限流，文案附熱門標籤。", .ja: "小紅書の制限対策としてQRなし3:4表紙＋ハッシュタグ文を生成します。", .de: "3:4-Cover ohne QR-Code (Anti-Limit) plus Hashtag-Text für optimale Reichweite.", .ko: "노출 제한 방지를 위해 QR 없는 3:4 커버 + 해시태그 문구를 생성합니다.", .fr: "Couverture 3:4 sans QR code (anti-restriction) avec hashtags optimisés."],
            "share.tip.douyin": [.en: "9:16 vertical cover (no QR code) ideal for Douyin photo posts or short-video thumbnails.", .zhHans: "9:16 全屏竖版封面无二维码防限流，适合直接发抖音图文或配 15 秒录屏做视频封面。", .zhHant: "9:16 豎版封面無 QR 碼防限流，適合直接發抖音圖文或當影片封面。", .ja: "9:16縦型カバー（QRなし）。ショート動画の表紙や画像投稿に最適。", .de: "9:16-Hochformat-Cover ohne QR-Code für Kurzvideos & Bild-Posts.", .ko: "9:16 세로 커버(QR 제외). 숏폼 썸네일이나 이미지 게시물에 최적화.", .fr: "Couverture verticale 9:16 sans QR code pour posts photo ou vidéos courtes."],
            "share.tip.x": [.en: "16:9 timeline card with QR + direct link. Click Post on X to launch composer instantly.", .zhHans: "16:9 横版信息流高清卡片 + 英文推广文案，点下方「一键发推」直接拉起 X 发帖框。", .zhHant: "16:9 橫版卡片 + 英文推廣文案，點下方「一鍵發推」直接開啟 X 發文。", .ja: "16:9 横長カード＋日本語紹介文。下のボタンで X 投稿画面をすぐ開けます。", .de: "16:9-Timeline-Karte mit QR & Link. Direkt in X öffnen und posten.", .ko: "16:9 가로 카드 + 한국어 문구. 버튼 클릭으로 X 작성 창을 바로 열 수 있습니다.", .fr: "Carte 16:9 avec QR et lien direct. Cliquez pour publier sur X."],
            "share.tip.reddit": [.en: "16:9 clean showcase card + authentic community-friendly text for r/macapps, r/mac, or forums.", .zhHans: "16:9 清晰实测卡片 + 社区自然口吻文案，适合发 Reddit r/macapps 或海外技术论坛。", .zhHant: "16:9 實測卡片 + 社群自然口吻文案，適合發 Reddit 或技術論壇。", .ja: "16:9 紹介カード＋コミュニティ向け自然なレビュー文。Reddit や掲示板投稿に最適です。", .de: "16:9-Übersichtskarte + sachlicher Community-Text für r/macapps, r/mac & Foren.", .ko: "16:9 깔끔한 카드 + 커뮤니티 친화 문구. Reddit r/macapps·클리앙 등 포럼 공유에 적합합니다.", .fr: "Carte 16:9 épurée + texte naturel adapté aux communautés Reddit (r/macapps) et forums."],
            "share.tip.threads": [.en: "3:4 vertical mobile card + punchy short copy. Click Post on Threads to open composer directly.", .zhHans: "3:4 竖版移动卡片 + 精炼短文案，点下方按钮直接拉起 Threads 发帖。", .zhHant: "3:4 豎版卡片 + 精煉短文案，點下方按鈕直接開啟 Threads 發文。", .ja: "3:4 縦型カード＋軽快な短文。ボタン一つで Threads 投稿画面を開けます。", .de: "3:4-Hochformatkarte + kurzer Post-Text. Direkt im Threads-Composer öffnen.", .ko: "3:4 세로 모바일 카드 + 간결한 짧은 문구. 버튼으로 Threads 작성 창 바로 열기.", .fr: "Carte verticale 3:4 + texte court percutant. Ouvrez directement l'éditeur Threads."],
            "share.tip.link": [.en: "Clean 2-line snippet with your direct referral link — ready for Discord, Slack, Note, LINE, KakaoTalk or email.", .zhHans: "精炼两行直链文案 + 16:9 卡片，适合直接发 Discord / Slack / 邮件 / 博客。", .zhHant: "精煉兩行直連文案 + 16:9 卡片，適合發 Discord / Slack / 郵件。", .ja: "簡潔な2行紹介文＋直リンク。LINE・Discord・Slack・Note・メールにそのまま貼れます。", .de: "Kurzer 2-Zeiler mit Direktlink — ideal für Discord, Slack, E-Mail & Blogs.", .ko: "깔끔한 2줄 요약 + 직링크. 카카오톡·디스코드·슬랙·블로그·이메일 공유에 딱 맞습니다.", .fr: "Texte concis en 2 lignes avec lien direct — idéal pour Discord, Slack, e-mail ou blog."],
            "share.copyCopyBtn": [.en: "Copy Post Text", .zhHans: "一键复制文案", .zhHant: "一鍵複製文案", .ja: "紹介文をコピー", .de: "Text kopieren", .ko: "문구 복사", .fr: "Copier le texte"],
            "share.copiedShort": [.en: "Copied", .zhHans: "已复制", .zhHant: "已複製", .ja: "コピー済", .de: "Kopiert", .ko: "복사됨", .fr: "Copié"],
            "share.copiedCopyBtn": [.en: "Copied!", .zhHans: "已复制文案", .zhHant: "已複製文案", .ja: "コピー完了！", .de: "Text kopiert!", .ko: "문구 복사됨!", .fr: "Texte copié !"],
            "share.copiedPosterBtn": [.en: "Image Copied!", .zhHans: "已复制图片", .zhHant: "已複製圖片", .ja: "画像をコピー済", .de: "Bild kopiert!", .ko: "이미지 복사됨!", .fr: "Image copiée !"],
            "share.postToXBtn": [.en: "Post on X", .zhHans: "一键跳转发推", .zhHant: "一鍵跳轉發推", .ja: "X に投稿", .de: "Auf X posten", .ko: "X에 게시", .fr: "Publier sur X"],
            "share.postToThreadsBtn": [.en: "Post on Threads", .zhHans: "发到 Threads", .zhHant: "發到 Threads", .ja: "Threads に投稿", .de: "Auf Threads posten", .ko: "Threads에 게시", .fr: "Publier sur Threads"],
            "share.openRedditBtn": [.en: "Open r/macapps", .zhHans: "前往 Reddit", .zhHant: "前往 Reddit", .ja: "Reddit を開く", .de: "Reddit öffnen", .ko: "Reddit 열기", .fr: "Ouvrir Reddit"],
            "share.poster.tagline": [.en: "Native macOS Cleaner · AI Safe-to-Delete", .zhHans: "原生 macOS 安全清理 · AI 判断能不能删", .zhHant: "原生 macOS 安全清理 · AI 判斷能不能刪", .ja: "ネイティブ macOS クリーナー・AI 削除判定", .de: "Nativer macOS Cleaner · KI-Löschprüfung", .ko: "네이티브 macOS 클리너 · AI 삭제 안전 판단", .fr: "Nettoyeur macOS natif · IA anti-erreur"],
            "share.poster.landscapeTitle": [.en: "PopMac AI · Native macOS Cleaner", .zhHans: "PopMac AI · 原生 macOS 安全清理", .zhHant: "PopMac AI · 原生 macOS 安全清理", .ja: "PopMac AI · ネイティブ Mac クリーナー", .de: "PopMac AI · Nativer macOS Cleaner", .ko: "PopMac AI · 네이티브 macOS 클리너", .fr: "PopMac AI · Nettoyeur macOS natif"],
            "share.poster.badge": [.en: "✨ Disk Space Reclaimed", .zhHans: "✨ Mac 深度体检战绩", .zhHant: "✨ Mac 深度體檢戰績", .ja: "✨ ディスク容量を解放", .de: "✨ Speicherplatz freigegeben", .ko: "✨ 디스크 공간 확보 완료", .fr: "✨ Espace disque libéré"],
            "share.poster.headline": [.en: "Just freed on my Mac", .zhHans: "刚刚成功释放磁盘空间", .zhHant: "剛剛成功釋放磁碟空間", .ja: "Mac の空き容量を増やしました", .de: "Gerade auf meinem Mac freigegeben", .ko: "방금 맥북 저장 공간을 확보했습니다", .fr: "Libéré à l'instant sur mon Mac"],
            "share.poster.b1": [.en: "Smart Scan System, Browser, IM & Dev Caches", .zhHans: "智能扫描系统 / 浏览器 / 聊天 / 开发安全缓存", .zhHant: "智慧掃描系統 / 瀏覽器 / 通訊 / 開發安全快取", .ja: "システム・ブラウザ・Xcode 等のキャッシュを一括スキャン", .de: "Scannt System-, Browser-, Messenger- & Dev-Caches", .ko: "시스템·브라우저·메신저·개발 캐시 원클릭 스캔", .fr: "Analyse caches système, navigateurs, messageries & dev"],
            "share.poster.b2": [.en: "90%+ Face-Aware Similar Photo Finder", .zhHans: "90%+ 人脸校验相似照片，绝不误删回忆", .zhHant: "90%+ 人臉校驗相似照片，絕不誤刪回憶", .ja: "90%+ 顔認識対応の類似写真整理で誤削除を防止", .de: "90%+ ähnliche Fotos mit Gesichtserkennung", .ko: "90%+ 얼굴 인식 유사 사진 정리 (오탐 방지)", .fr: "Photos similaires 90%+ avec détection de visage"],
            "share.poster.b3": [.en: "Live Per-App Disk I/O & Network Monitor", .zhHans: "双击查看实时读写磁盘与跑流量进程", .zhHant: "雙擊查看即時讀寫磁碟與跑流量程序", .ja: "アプリ別リアルタイム ディスク I/O・通信量監視", .de: "Live-Monitor für App-Festplatte & Netzwerk", .ko: "실시간 앱별 디스크 읽기/쓰기 · 트래픽 모니터링", .fr: "Moniteur disque & réseau par app en temps réel"],
            "share.poster.b4": [.en: "Built-in AI explains what's safe · 100% Local", .zhHans: "内置 AI 解释能不能删，100% 本地不传文件", .zhHant: "內建 AI 解釋能不能刪，100% 本機不上傳檔案", .ja: "AI が安全性を即解説・完全ローカルで送信なし", .de: "Integrierte KI erklärt Risiken · 100% lokal", .ko: "내장 AI 삭제 안전성 설명 · 100% 로컬 처리", .fr: "L'IA explique ce qui est sûr · 100% local"],
            "share.poster.ctaQR": [.en: "✨ Scan or use link for free", .zhHans: "✨ 扫码通过此链接免费使用", .zhHant: "✨ 掃碼透過此連結免費使用", .ja: "✨ QR / リンクから無料で利用", .de: "✨ Scannen & kostenlos nutzen", .ko: "✨ QR 또는 링크로 무료 사용", .fr: "✨ Scannez pour utiliser gratuitement"],
            "share.poster.ctaShort": [.en: "Use PopMac for Free", .zhHans: "免费使用 PopMac", .zhHant: "免費使用 PopMac", .ja: "PopMac を無料で使う", .de: "PopMac kostenlos nutzen", .ko: "PopMac 무료로 사용하기", .fr: "Utiliser PopMac gratuitement"],
            "share.poster.codeLabel": [.en: "Share Code", .zhHans: "专属分享码", .zhHant: "專屬分享碼", .ja: "専用コード", .de: "Empfehlungscode", .ko: "전용 공유 코드", .fr: "Code de partage"],
            "share.bindCardTitle": [.en: "Enter a Friend's Share Code", .zhHans: "填写好友分享码", .zhHant: "填寫好友分享碼", .ja: "友達の紹介コードを入力", .de: "Empfehlungscode eingeben", .ko: "친구 공유 코드 입력", .fr: "Saisir le code d'un ami"],
            "share.prePayBindTitle": [.en: "Have a friend's share code? Bind before upgrading", .zhHans: "有好友分享码？升级前先绑定（选填）", .zhHant: "有好友分享碼？升級前先綁定（選填）", .ja: "友達の紹介コードをお持ちですか？（任意）", .de: "Empfehlungscode eines Freundes vor dem Upgrade eingeben", .ko: "친구 공유 코드가 있나요? 업그레이드 전 등록 (선택)", .fr: "Un code d'ami ? Associez-le avant de passer Pro"],
            "share.bindCodePh": [.en: "4-char share code (e.g. K7M3)", .zhHans: "输入好友 4 位分享码（如 K7M3）", .zhHant: "輸入好友 4 位分享碼", .ja: "紹介コード（例: K7M3）", .de: "4-stelliger Code (z. B. K7M3)", .ko: "4자리 공유 코드 (예: K7M3)", .fr: "Code à 4 caractères (ex. K7M3)"],
            "share.bindBtn": [.en: "Bind Code", .zhHans: "绑定", .zhHant: "綁定", .ja: "紐付ける", .de: "Verknüpfen", .ko: "등록", .fr: "Valider"],
            "share.statsTitle": [.en: "My Referrals", .zhHans: "我邀请的好友", .zhHant: "我邀請的好友", .ja: "紹介した友達", .de: "Meine Einladungen", .ko: "내가 초대한 친구", .fr: "Mes parrainages"],
            "share.invitedStat": [.en: "Invited %d", .zhHans: "已邀请 %d 人", .zhHant: "已邀請 %d 人", .ja: "紹介 %d 名", .de: "%d eingeladen", .ko: "초대 %d명", .fr: "%d invités"],
            "share.paidStat": [.en: "Paid %d", .zhHans: "已付费 %d 人", .zhHant: "已付費 %d 人", .ja: "有料化 %d 名", .de: "%d bezahlt", .ko: "유료 전환 %d명", .fr: "%d convertis"],
            "share.statusPaid": [.en: "Pro Member", .zhHans: "已付费会员", .zhHant: "已付費會員", .ja: "Pro 会員", .de: "Pro-Mitglied", .ko: "유료 회원", .fr: "Membre Pro"],
            "share.statusJoined": [.en: "Registered", .zhHans: "已注册使用", .zhHant: "已註冊使用", .ja: "登録済", .de: "Registriert", .ko: "가입 완료", .fr: "Inscrit"],
            "share.emptyInvitees": [.en: "No referrals yet — copy a poster on the right and share it!", .zhHans: "暂无邀请记录，复制右侧战绩海报发一条朋友圈或小红书试试吧！", .zhHant: "暫無邀請紀錄，複製右側戰績海報分享試試吧！", .ja: "まだ紹介実績はありません。右のポスターを共有してみましょう！", .de: "Noch keine Einladungen — teile das Poster rechts!", .ko: "아직 초대 기록이 없습니다. 오른쪽 포스터를 공유해 보세요!", .fr: "Aucun parrainage pour l'instant — partagez l'affiche à droite !"],
            "share.posterTitle": [.en: "Live Poster Preview", .zhHans: "战绩海报实时预览", .zhHant: "戰績海報即時預覽", .ja: "ポスタープレビュー", .de: "Poster-Vorschau", .ko: "포스터 실시간 미리보기", .fr: "Aperçu de l'affiche"],
            "share.freedLabel": [.en: "Reclaimed:", .zhHans: "战绩数据：", .zhHant: "戰績數據：", .ja: "解放容量：", .de: "Freigegeben:", .ko: "정리 용량:", .fr: "Libéré :"],
            "share.copyPosterBtn": [.en: "Copy Image", .zhHans: "复制海报图片", .zhHant: "複製海報圖片", .ja: "画像をコピー", .de: "Bild kopieren", .ko: "이미지 복사", .fr: "Copier l'image"],
            "share.savePosterBtn": [.en: "Save PNG", .zhHans: "保存 PNG", .zhHant: "儲存 PNG", .ja: "PNG 保存", .de: "PNG speichern", .ko: "PNG 저장", .fr: "Enregistrer PNG"],
            "share.postCleanBtn": [.en: "Share Result", .zhHans: "晒战绩海报", .zhHant: "曬戰績海報", .ja: "結果を共有", .de: "Ergebnis teilen", .ko: "정리 결과 공유", .fr: "Partager résultat"],
            "share.codeSavedToast": [.en: "Share code updated to %@", .zhHans: "分享码已更新为 %@", .zhHant: "分享碼已更新為 %@", .ja: "紹介コードを %@ に更新しました", .de: "Code aktualisiert: %@", .ko: "공유 코드가 %@로 저장됨", .fr: "Code mis à jour : %@"],
            "share.bindOkToast": [.en: "Share code bound successfully!", .zhHans: "好友分享码绑定成功！", .zhHant: "好友分享碼綁定成功！", .ja: "紹介コードを紐付けました！", .de: "Code erfolgreich verknüpft!", .ko: "공유 코드가 등록되었습니다!", .fr: "Code enregistré avec succès !"],
            "cloud.loginRequiredClean": [.en: "Please sign in to your PopMac account before cleaning.", .zhHans: "请先登录 PopMac 账号后再执行清理", .zhHant: "請先登入 PopMac 帳號後再執行清理", .ja: "クリーンアップを実行するには PopMac アカウントでログインしてください", .de: "Bitte melde dich vor dem Bereinigen bei PopMac an.", .ko: "정리를 실행하려면 먼저 PopMac 계정에 로그인하세요.", .fr: "Veuillez vous connecter à votre compte PopMac avant de nettoyer."],
            "cloud.loginRequiredShare": [.en: "Please sign in to generate your personal share poster.", .zhHans: "请先登录 PopMac 账号后再生成专属战绩海报", .zhHant: "請先登入 PopMac 帳號後再生成專屬戰績海報", .ja: "共有ポスターを作成するには PopMac アカウントでログインしてください", .de: "Bitte melde dich an, um dein persönliches Poster zu erstellen.", .ko: "공유 포스터를 만들려면 먼저 PopMac 계정에 로그인하세요.", .fr: "Veuillez vous connecter pour générer votre affiche de partage."],
            "share.linkCopiedToast": [.en: "Share link copied", .zhHans: "已复制专属免费使用链接", .zhHant: "已複製專屬免費使用連結", .ja: "紹介リンクをコピーしました", .de: "Link kopiert", .ko: "공유 링크 복사됨", .fr: "Lien copié"],
            "share.copyCopiedToast": [.en: "Share post text copied", .zhHans: "已复制分享文案，可直接粘贴发布", .zhHant: "已複製分享文案，可直接貼上發布", .ja: "紹介文をコピーしました", .de: "Text kopiert", .ko: "공유 문구 복사됨", .fr: "Texte copié"],
            "share.posterCopiedToast": [.en: "Poster image copied — press Cmd+V to paste!", .zhHans: "已复制高清海报，打开微信/小红书直接 Cmd+V 粘贴即可！", .zhHant: "已複製高清海報，直接貼上即可發布！", .ja: "ポスター画像をコピーしました（Cmd+Vで貼り付け可能）", .de: "Poster kopiert — mit Cmd+V einfügen!", .ko: "포스터 이미지 복사됨 — Cmd+V로 바로 붙여넣기!", .fr: "Affiche copiée — Cmd+V pour coller !"],
            "share.posterSavedToast": [.en: "Saved poster: %@", .zhHans: "已保存高清海报：%@", .zhHant: "已儲存高清海報：%@", .ja: "ポスターを保存しました：%@", .de: "Poster gespeichert: %@", .ko: "포스터 저장됨: %@", .fr: "Affiche enregistrée : %@"],
            "share.renderFailed": [.en: "Failed to render poster image", .zhHans: "海报生成失败", .zhHant: "海報生成失敗", .ja: "ポスター生成に失敗しました", .de: "Poster-Erstellung fehlgeschlagen", .ko: "포스터 생성 실패", .fr: "Échec de génération de l'affiche"],
            "cleaner.tab.junk": [.en: "System Junk", .zhHans: "系统垃圾", .zhHant: "系統垃圾", .ja: "システム不要ファイル", .de: "Systemmüll", .ko: "시스템 정크", .fr: "Fichiers système"],
            "cleaner.tab.appJunk": [.en: "App Junk", .zhHans: "应用垃圾", .zhHant: "應用垃圾", .ja: "アプリ不要ファイル", .de: "App-Datenmüll", .ko: "앱 정크", .fr: "Fichiers d'apps"],
            "cleaner.tab.largeFiles": [.en: "Large Files", .zhHans: "大文件", .zhHant: "大型檔案", .ja: "大容量ファイル", .de: "Große Dateien", .ko: "대용량 파일", .fr: "Gros fichiers"],
            "cleaner.tab.duplicates": [.en: "Duplicates", .zhHans: "重复文件", .zhHant: "重複檔案", .ja: "重複ファイル", .de: "Duplikate", .ko: "중복 파일", .fr: "Doublons"],
            "cleaner.tab.similarPhotos": [.en: "Similar Photos", .zhHans: "相似照片", .zhHant: "相似照片", .ja: "類似写真", .de: "Ähnliche Fotos", .ko: "유사 사진", .fr: "Photos similaires"],
            // Similar Photos
            "sim.sensitivity.strict": [.en: "Strict (95%+)", .zhHans: "严格 95%+", .zhHant: "嚴格 95%+", .ja: "厳密 95%+", .de: "Streng 95%+", .ko: "엄격 95%+", .fr: "Strict 95%+"],
            "sim.sensitivity.balanced": [.en: "Recommended (90%+)", .zhHans: "推荐 90%+", .zhHant: "推薦 90%+", .ja: "標準 90%+", .de: "Empfohlen 90%+", .ko: "권장 90%+", .fr: "Recommandé 90%+"],
            "sim.sensitivity.loose": [.en: "Broad (85%+)", .zhHans: "宽松 85%+", .zhHant: "寬鬆 85%+", .ja: "広め 85%+", .de: "Locker 85%+", .ko: "넓게 85%+", .fr: "Large 85%+"],
            "sim.phaseDiscover": [.en: "Discovering photos...", .zhHans: "正在发现本地照片...", .zhHant: "正在探索本機照片...", .ja: "写真を検索中...", .de: "Suche Fotos...", .ko: "로컬 사진 검색 중...", .fr: "Recherche des photos..."],
            "sim.phaseAnalyze": [.en: "Computing perceptual structure & color grid...", .zhHans: "正在本地计算构图哈希与空间色块特征...", .zhHant: "正在本機計算構圖雜湊與空間色塊特徵...", .ja: "構図ハッシュと色分布を解析中...", .de: "Berechne Struktur-Hash & Farbraster...", .ko: "구도 해시 및 공간 색상 특징 계산 중...", .fr: "Calcul de la structure et de la grille couleur..."],
            "sim.phaseCluster": [.en: "Matching near-identical shots & bursts...", .zhHans: "正在高精度匹配连拍与相似原图...", .zhHant: "正在高精度比對連拍與相似原圖...", .ja: "連写・類似写真を高精度マッチング中...", .de: "Vergleiche Serienbilder & Kopien...", .ko: "연사 및 유사 사진 정밀 매칭 중...", .fr: "Regroupement précis des rafales et copies..."],
            "sim.phaseDone": [.en: "Scan complete", .zhHans: "扫描完成", .zhHant: "掃描完成", .ja: "スキャン完了", .de: "Scan abgeschlossen", .ko: "스캔 완료", .fr: "Analyse terminée"],
            "sim.confirmTitle": [.en: "Move Similar Photos to Trash?", .zhHans: "确认清理相似照片？", .zhHant: "確認清理相似照片？", .ja: "類似写真をゴミ箱へ移動しますか？", .de: "Ähnliche Fotos in den Papierkorb?", .ko: "유사 사진을 휴지통으로 이동할까요?", .fr: "Déplacer les photos similaires ?"],
            "sim.confirmMsg": [.en: "Move %d selected similar photos (%@) to Trash? The best keeper photo in each group will never be removed.", .zhHans: "将把选中的 %d 张相似照片（%@）移入废纸篓；每组推荐保留的原图已锁定保护，不会被删除。", .zhHant: "將把選中的 %d 張相似照片（%@）移至垃圾桶；每組推薦保留的原圖已鎖定保護。", .ja: "選択した %d 枚の類似写真（%@）をゴミ箱へ移動します。各グループのベスト写真は保護されます。", .de: "%d ausgewählte ähnliche Fotos (%@) in den Papierkorb legen? Das beste Foto jeder Gruppe bleibt erhalten.", .ko: "선택한 %d장의 유사 사진(%@)을 휴지통으로 이동합니다. 각 그룹의 추천 보관 사진은 보호됩니다.", .fr: "Déplacer %d photos similaires (%@) vers la Corbeille ? La meilleure photo de chaque groupe est conservée."],
            "sim.heroSub": [.en: "100% local perceptual structure + 32×32 detail & face-crop verification shows only 90%+ true bursts and copies — never mixing different people.", .zhHans: "100% 本地构图哈希 + 32×32 精细像素结构 + 人脸区域特征三重校验，默认只展示 90% 以上真连拍与压缩副本，不把不同人脸误聚成组。", .zhHant: "100% 本機構圖雜湊 + 32×32 精細結構 + 人臉區域特徵三重校驗，預設僅顯示 90% 以上真連拍與壓縮副本，絕不誤聚不同人臉。", .ja: "ローカル構図ハッシュ＋32×32精細比較＋顔領域照合の三重チェック。90%以上の類似写真のみ表示し別人を混同しません。", .de: "100 % lokaler Struktur-Hash + 32×32-Detail- & Gesichtsprüfung: zeigt standardmäßig nur 90 %+ echte Serienbilder und Kopien.", .ko: "100% 로컬 구도 해시 + 32×32 정밀 구조 + 얼굴 영역 대조로 기본 90% 이상 진짜 연사·복사본만 표시하며 다른 인물을 섞지 않습니다.", .fr: "Double vérification locale (structure 32×32 + recadrage visage) : n'affiche par défaut que les vraies rafales et copies à 90 %+."],
            "sim.heroFound": [.en: "Found %d similar photo groups · Reclaimable %@", .zhHans: "发现 %d 组相似照片，预计可释放 %@", .zhHant: "發現 %d 組相似照片，預計可釋放 %@", .ja: "%d 組の類似写真を検出・%@ 解放可能", .de: "%d ähnliche Fotogruppen · %@ freigebbar", .ko: "유사 사진 %d그룹 발견 · %@ 확보 가능", .fr: "%d groupes de photos similaires · %@ récupérables"],
            "sim.folderLabel": [.en: "Folder: %@", .zhHans: "扫描目录：%@", .zhHant: "掃描目錄：%@", .ja: "対象フォルダ：%@", .de: "Ordner: %@", .ko: "스캔 폴더: %@", .fr: "Dossier : %@"],
            "sim.pictures": [.en: "Pictures", .zhHans: "图片", .zhHant: "圖片", .ja: "ピクチャ", .de: "Bilder", .ko: "사진", .fr: "Images"],
            "sim.progressCount": [.en: "Analyzed %d / %d photos", .zhHans: "已分析 %d / %d 张照片", .zhHant: "已分析 %d / %d 張照片", .ja: "%d / %d 枚を解析済", .de: "%d / %d Fotos analysiert", .ko: "%d / %d장 분석 중", .fr: "%d / %d photos analysées"],
            "sim.limitNotice": [.en: "Analyzed the first %d photos in this folder for speed; select a subfolder for deeper photo libraries.", .zhHans: "为保持流畅，本次已分析该目录下前 %d 张照片；如需更细致排查可选择具体子目录。", .zhHant: "為保持流暢，本次已分析該目錄下前 %d 張照片；如需更細緻排查可選擇子目錄。", .ja: "快適さのため先頭 %d 枚を解析しました。詳細に調べるにはサブフォルダを選択してください。", .de: "Für hohe Geschwindigkeit wurden die ersten %d Fotos analysiert; wähle ggf. einen Unterordner.", .ko: "빠른 속도를 위해 상위 %d장을 분석했습니다. 더 세밀히 보려면 하위 폴더를 선택하세요.", .fr: "Les %d premières photos ont été analysées pour rester fluide ; choisissez un sous-dossier si besoin."],
            "sim.emptyTitle": [.en: "Find Burst Shots & Visually Similar Photos", .zhHans: "智能找出连拍与视觉相似照片", .zhHant: "智慧找出連拍與視覺相似照片", .ja: "連写やよく似た写真を自動で発見", .de: "Serienbilder & ähnliche Fotos finden", .ko: "연사 및 시각적 유사 사진 찾기", .fr: "Trouvez les rafales et photos similaires"],
            "sim.emptySub": [.en: "Choose Pictures, Downloads, Desktop, or any folder and click Start Scan. Uses Apple's local Vision framework with zero cloud upload.", .zhHans: "选择「图片」「下载」「桌面」或任意照片目录，点击「开始扫描」即可本地聚类对比缩略图，默认保留清晰度最高的一张。", .zhHant: "選擇「圖片」「下載」「桌面」或任意照片目錄，點擊「開始掃描」即可本機分組對比縮圖，預設保留清晰度最高的一張。", .ja: "ピクチャ・ダウンロード・デスクトップ等のフォルダを選び「スキャン開始」を押すと、ローカルで類似写真を分類します。", .de: "Wähle Bilder, Downloads, Schreibtisch oder einen beliebigen Ordner und starte den lokalen Vision-Scan.", .ko: "사진·다운로드·데스크톱 등 폴더를 선택하고 스캔을 시작하면 로컬에서 썸네일 비교 후 최고 화질 원본을 보존합니다.", .fr: "Sélectionnez Images, Téléchargements, Bureau ou un dossier et lancez l'analyse locale sans aucun envoi cloud."],
            "sim.noneFoundTitle": [.en: "No Similar Photos Found", .zhHans: "未发现相似照片", .zhHant: "未發現相似照片", .ja: "類似写真は見つかりませんでした", .de: "Keine ähnlichen Fotos gefunden", .ko: "유사한 사진이 없습니다", .fr: "Aucune photo similaire trouvée"],
            "sim.noneFoundSub": [.en: "All scanned photos look distinct at the current sensitivity. You can try switching to Broad or choosing another folder.", .zhHans: "当前灵敏度下未发现明显重复或连拍照片；可切换为「宽松」模式或更换其他目录再试。", .zhHant: "目前靈敏度下未發現明顯重複或連拍照片；可切換為「寬鬆」模式或更換目錄再試。", .ja: "現在の感度では類似写真が見つかりませんでした。「広め」に切り替えるか別フォルダでお試しください。", .de: "Mit der aktuellen Empfindlichkeit wurden keine ähnlichen Fotos gefunden. Teste ggf. \"Locker\" oder einen anderen Ordner.", .ko: "현재 민감도에서 유사 사진이 발견되지 않았습니다. '넓게' 모드로 바꾸거나 다른 폴더를 선택해 보세요.", .fr: "Aucune photo similaire avec cette sensibilité. Essayez le mode « Large » ou un autre dossier."],
            "sim.groupTitle": [.en: "Similar Group #%d · %d photos", .zhHans: "相似组 #%d · %d 张照片", .zhHant: "相似組 #%d · %d 張照片", .ja: "類似グループ #%d・%d 枚", .de: "Gruppe #%d · %d Fotos", .ko: "유사 그룹 #%d · %d장", .fr: "Groupe #%d · %d photos"],
            "sim.similarityBadge": [.en: "%d%% Similar", .zhHans: "相似度 %d%%", .zhHant: "相似度 %d%%", .ja: "類似度 %d%%", .de: "%d%% ähnlich", .ko: "유사도 %d%%", .fr: "%d%% similaire"],
            "sim.selectExtras": [.en: "Select Extras", .zhHans: "选多余照片", .zhHant: "選多餘照片", .ja: "余剰を選択", .de: "Duplikate wählen", .ko: "중복 선택", .fr: "Sélectionner extras"],
            "sim.bestBadge": [.en: "Best", .zhHans: "推荐保留", .zhHant: "推薦保留", .ja: "ベスト", .de: "Beste", .ko: "추천 보관", .fr: "Meilleure"],
            "sim.willTrash": [.en: "Clean", .zhHans: "待清理", .zhHant: "待清理", .ja: "削除予定", .de: "Löschen", .ko: "정리 예정", .fr: "Nettoyer"],
            "sim.keepPhoto": [.en: "Keep", .zhHans: "保留", .zhHant: "保留", .ja: "残す", .de: "Behalten", .ko: "보관", .fr: "Garder"],
            "sim.clickToPreview": [.en: "Click to open full preview", .zhHans: "点击查看大图预览", .zhHant: "點擊檢視大圖預覽", .ja: "クリックしてプレビューを開く", .de: "Klicken für Vollbild-Vorschau", .ko: "클릭하여 원본 미리보기", .fr: "Cliquer pour ouvrir l'aperçu"],
            "sim.trashDoneToast": [.en: "Moved %d similar photos to Trash · Freed %@", .zhHans: "已将 %d 张相似照片移入废纸篓 · 释放 %@", .zhHant: "已將 %d 張相似照片移至垃圾桶 · 釋放 %@", .ja: "%d 枚の類似写真をゴミ箱へ移動・%@ 解放", .de: "%d ähnliche Fotos in den Papierkorb gelegt · %@ frei", .ko: "유사 사진 %d장 휴지통 이동 완료 · %@ 확보", .fr: "%d photos similaires déplacées · %@ libérés"],
            "res.showMoreProcs": [.en: "Show Top %d Processes", .zhHans: "展开显示前 %d 个进程", .zhHant: "展開顯示前 %d 個處理程序", .ja: "上位 %d 件のプロセスを表示", .de: "Top %d Prozesse anzeigen", .ko: "상위 %d개 프로세스 표시", .fr: "Afficher le Top %d"],
            "res.showTop10Procs": [.en: "Show Top 10 Only", .zhHans: "收起，仅显示 Top 10", .zhHant: "收合，僅顯示 Top 10", .ja: "Top 10 のみに折りたたむ", .de: "Nur Top 10 anzeigen", .ko: "Top 10만 보기", .fr: "Réduire au Top 10"],
            "cleaner.app.idleTitle": [.en: "Scan App & Developer Caches", .zhHans: "扫描应用与开发缓存", .zhHant: "掃描應用與開發快取", .ja: "アプリ・開発キャッシュをスキャン", .de: "App- & Entwickler-Caches scannen", .ko: "앱 및 개발 캐시 스캔", .fr: "Analyser les caches d'apps"],
            "cleaner.app.idleSub": [.en: "Finds rebuildable caches from browsers, DingTalk, WeChat, IDE/Electron apps, Xcode, Homebrew, Node, Python & Go without touching user data.", .zhHans: "精准扫描浏览器、钉钉/微信、各类桌面软件（IDE / Electron / 沙盒）、Xcode、Brew、Node、Go、Python 等纯缓存目录，绝不触碰聊天记录与配置。", .zhHant: "精準掃描瀏覽器、釘釘/微信、各類桌面軟體、Xcode、Brew、Node、Go、Python 等純快取目錄，絕不觸碰聊天記錄與設定。", .ja: "ブラウザ・DingTalk・WeChat・IDE/Electron・Xcode・Homebrew・Node 等の再生成可能なキャッシュのみを安全にスキャンします。", .de: "Findet sicher löschbare Caches von Browsern, Messengern, Electron-Apps, Xcode, Homebrew & Node ohne Nutzerdaten anzutasten.", .ko: "브라우저, 메신저, Electron 앱, Xcode, Homebrew, Node 등의 재생성 가능한 캐시만 안전하게 스캔합니다.", .fr: "Analyse uniquement les caches régénérables des navigateurs, messageries, apps Electron, Xcode, Homebrew et Node."],
            "cleaner.app.scanNowBtn": [.en: "Scan App Junk", .zhHans: "开始扫描应用垃圾", .zhHant: "開始掃描應用垃圾", .ja: "アプリ不要ファイルをスキャン", .de: "App-Datenmüll scannen", .ko: "앱 정크 스캔 시작", .fr: "Analyser les fichiers d'apps"],
            "security.tab.risk": [.en: "Risk Audit", .zhHans: "风险检测", .zhHant: "風險偵測", .ja: "リスク検知", .de: "Risikoprüfung", .ko: "위험 감지", .fr: "Risques"],
            "security.tab.privacy": [.en: "Privacy", .zhHans: "隐私权限", .zhHant: "隱私權限", .ja: "プライバシー", .de: "Datenschutz", .ko: "개인정보 권한", .fr: "Confidentialité"],
            "security.tab.ports": [.en: "Ports", .zhHans: "端口占用", .zhHant: "連接埠佔用", .ja: "ポート占有", .de: "Ports", .ko: "포트 점유", .fr: "Ports"],
            "security.tab.startup": [.en: "Startup", .zhHans: "开机启动", .zhHant: "開機啟動", .ja: "起動項目", .de: "Autostart", .ko: "시작 항목", .fr: "Démarrage"],
            "security.privacy.emptyTitle": [.en: "No High-Risk Privacy Permissions Found", .zhHans: "暂未读取到高危隐私授权记录", .zhHant: "暫未讀取到高危隱私授權紀錄", .ja: "高リスクのプライバシー権限はありません", .de: "Keine sensiblen Datenschutzfreigaben gefunden", .ko: "고위험 개인정보 권한 기록이 없습니다", .fr: "Aucune autorisation sensible détectée"],
            "security.privacy.emptySub": [.en: "Click Refresh to inspect macOS Full Disk Access, Screen Recording, Accessibility, and Input Monitoring grants.", .zhHans: "点击右上角「刷新」即可审计完全磁盘访问、屏幕录制、辅助功能与输入监控四类敏感权限。", .zhHant: "點擊右上角「重新整理」即可稽核四類敏感權限。", .ja: "右上の「更新」でフルディスクアクセス・画面収録・アクセシビリティ・入力監視を確認できます。", .de: "Klicke auf Aktualisieren, um Festplattenvollzugriff, Bildschirmaufnahme, Bedienungshilfen & Eingabeüberwachung zu prüfen.", .ko: "우측 상단 새로고침을 눌러 전체 디스크 접근·화면 녹화·손쉬운 사용·입력 모니터링 권한을 점검하세요.", .fr: "Cliquez sur Actualiser pour auditer l'accès complet au disque, l'enregistrement d'écran, l'accessibilité et la saisie."],
            "security.privacy.fdaTitle": [.en: "Full Disk Access Required for Privacy Audit", .zhHans: "需要「完全磁盘访问」权限以审计隐私授权", .zhHant: "需要「完整磁碟存取」權限以稽核隱私授權", .ja: "プライバシー監査にはフルディスクアクセスが必要です", .de: "Festplattenvollzugriff für Datenschutz-Audit erforderlich", .ko: "개인정보 권한 감사를 위해 전체 디스크 접근 권한이 필요합니다", .fr: "Accès complet au disque requis pour l'audit"],
            "security.privacy.fdaSub": [.en: "macOS protects the system TCC privacy database. Click below to open the guided drag-and-drop setup and inspect Full Disk Access, Screen Recording, Accessibility, and Input Monitoring grants.", .zhHans: "macOS 保护系统级 TCC 隐私数据库，未授权时无法读取各应用的敏感权限清单。点击下方按钮打开拖拽引导动画，一键授权后即可全面审计。", .zhHant: "macOS 保護系統級 TCC 隱私資料庫，未授權時無法讀取各應用的敏感權限清單。點擊下方按鈕開啟拖曳引導動畫，一鍵授權後即可全面稽核。", .ja: "macOS のシステム TCC データベースは保護されています。下のボタンからドラッグ案内を開いて許可すると、各種プライバシー権限を監査できます。", .de: "macOS schützt die TCC-Datenschutzdatenbank. Klicke unten für die Drag-and-Drop-Anleitung, um alle sensiblen Berechtigungen zu prüfen.", .ko: "macOS가 시스템 TCC 개인정보 데이터베이스를 보호하고 있습니다. 아래 버튼을 눌러 드래그 안내로 권한을 허용하면 모든 민감 권한을 점검할 수 있습니다.", .fr: "macOS protège la base TCC système. Cliquez ci-dessous pour ouvrir le guide glisser-déposer et auditer toutes les autorisations sensibles."],
            "security.privacy.fdaBannerSub": [.en: "Grant Full Disk Access to also read system-wide TCC privacy permissions.", .zhHans: "开启「完全磁盘访问」权限以完整读取系统级 TCC 隐私授权列表。", .zhHant: "開啟「完整磁碟存取」權限以完整讀取系統級 TCC 隱私授權列表。", .ja: "フルディスクアクセスを許可すると、システム全体の TCC 権限も確認できます。", .de: "Erteile Festplattenvollzugriff, um auch systemweite TCC-Berechtigungen zu prüfen.", .ko: "전체 디스크 접근 권한을 허용하면 시스템 전체 TCC 권한 목록까지 확인할 수 있습니다.", .fr: "Accordez l'accès complet au disque pour lire aussi les autorisations TCC système."],
            "proc.insp.doubleClickHint": [.en: "Double-click row to inspect process details, ports & open files", .zhHans: "双击进程行查看命令行、端口、打开文件与签名详情", .zhHant: "雙擊程序列檢視命令列、連接埠、開啟檔案與簽章詳情", .ja: "ダブルクリックで詳細・ポート・開いているファイルを確認", .de: "Doppelklick für Prozessdetails, Ports & offene Dateien", .ko: "더블클릭하여 프로세스 명령어·포트·열린 파일 상세 보기", .fr: "Double-cliquez pour inspecter les détails, ports et fichiers"],
            "proc.insp.running": [.en: "Running", .zhHans: "运行中", .zhHant: "執行中", .ja: "実行中", .de: "Aktiv", .ko: "실행 중", .fr: "Actif"],
            "proc.insp.exited": [.en: "Exited", .zhHans: "已退出", .zhHant: "已結束", .ja: "終了済", .de: "Beendet", .ko: "종료됨", .fr: "Terminé"],
            "proc.insp.threads": [.en: "Threads", .zhHans: "线程数", .zhHant: "執行緒", .ja: "スレッド", .de: "Threads", .ko: "스레드", .fr: "Threads"],
            "proc.insp.uptime": [.en: "Elapsed", .zhHans: "已运行", .zhHant: "已執行", .ja: "稼働時間", .de: "Laufzeit", .ko: "실행 시간", .fr: "Durée"],
            "proc.insp.tabOverview": [.en: "Overview & Command", .zhHans: "概览与命令", .zhHant: "概覽與命令", .ja: "概要とコマンド", .de: "Übersicht & Befehl", .ko: "개요 및 명령어", .fr: "Aperçu & Commande"],
            "proc.insp.tabNetwork": [.en: "Ports & Network", .zhHans: "端口与网络", .zhHant: "連接埠與網路", .ja: "ポート・通信", .de: "Ports & Netzwerk", .ko: "포트 및 네트워크", .fr: "Ports & Réseau"],
            "proc.insp.tabFiles": [.en: "Open Files", .zhHans: "打开的文件", .zhHant: "開啟的檔案", .ja: "開いているファイル", .de: "Offene Dateien", .ko: "열린 파일", .fr: "Fichiers ouverts"],
            "proc.insp.execPath": [.en: "Executable Path", .zhHans: "可执行路径", .zhHant: "執行檔路徑", .ja: "実行パス", .de: "Ausführbarer Pfad", .ko: "실행 경로", .fr: "Chemin exécutable"],
            "proc.insp.cwd": [.en: "Working Directory", .zhHans: "工作目录 (CWD)", .zhHant: "工作目錄 (CWD)", .ja: "作業ディレクトリ", .de: "Arbeitsverzeichnis", .ko: "작업 디렉터리", .fr: "Répertoire courant"],
            "proc.insp.cmdLine": [.en: "Full Command Line", .zhHans: "完整启动命令", .zhHant: "完整啟動命令", .ja: "完全なコマンドライン", .de: "Vollständiger Befehl", .ko: "전체 실행 명령어", .fr: "Ligne de commande"],
            "proc.insp.parent": [.en: "Parent Process", .zhHans: "父进程", .zhHant: "父程序", .ja: "親プロセス", .de: "Elternprozess", .ko: "부모 프로세스", .fr: "Processus parent"],
            "proc.insp.codeSign": [.en: "Code Signature", .zhHans: "代码签名", .zhHant: "程式碼簽章", .ja: "コード署名", .de: "Code-Signatur", .ko: "코드 서명", .fr: "Signature de code"],
            "proc.insp.cpuTime": [.en: "CPU Time", .zhHans: "累计 CPU 时间", .zhHant: "累計 CPU 時間", .ja: "累計 CPU 時間", .de: "CPU-Zeit", .ko: "누적 CPU 시간", .fr: "Temps CPU"],
            "proc.insp.openFDs": [.en: "Open File Descriptors", .zhHans: "打开句柄数", .zhHant: "開啟控制碼數", .ja: "オープン FD 数", .de: "Offene Handles", .ko: "열린 파일 핸들", .fr: "Descripteurs ouverts"],
            "proc.insp.copyCmd": [.en: "Copy Command", .zhHans: "复制命令", .zhHant: "複製命令", .ja: "コマンドをコピー", .de: "Befehl kopieren", .ko: "명령어 복사", .fr: "Copier commande"],
            "proc.insp.copied": [.en: "Copied to clipboard", .zhHans: "已复制到剪贴板", .zhHant: "已複製到剪貼簿", .ja: "コピーしました", .de: "In Zwischenablage kopiert", .ko: "클립보드에 복사됨", .fr: "Copié"],
            "proc.insp.noSockets": [.en: "No active network sockets or listening ports for this process.", .zhHans: "该进程当前没有监听端口或活跃网络连接。", .zhHant: "此程序目前沒有監聽連接埠或活躍網路連線。", .ja: "このプロセスにアクティブなポート・通信はありません。", .de: "Keine aktiven Netzwerk-Sockets oder Ports.", .ko: "이 프로세스에 활성 네트워크 소켓이나 포트가 없습니다.", .fr: "Aucun port ni socket réseau actif."],
            "proc.insp.noFiles": [.en: "No readable open files reported (may require elevated privileges for system processes).", .zhHans: "未读取到打开的常规文件（部分受 SIP 保护的系统进程可能限制读取）。", .zhHant: "未讀取到開啟的檔案（部分系統程序可能受權限限制）。", .ja: "開いているファイルが取得できませんでした。", .de: "Keine offenen Dateien lesbar.", .ko: "열린 파일 목록을 읽을 수 없습니다.", .fr: "Aucun fichier ouvert lisible."],
            "proc.insp.searchFiles": [.en: "Filter open files...", .zhHans: "筛选打开的文件路径...", .zhHant: "篩選開啟的檔案路徑...", .ja: "ファイルパスを絞り込み...", .de: "Dateien filtern...", .ko: "열린 파일 경로 필터...", .fr: "Filtrer les fichiers..."],
            "proc.insp.askAI": [.en: "Ask AI About Process", .zhHans: "AI 深度解读", .zhHant: "AI 深度解讀", .ja: "AI で詳しく解析", .de: "KI zu Prozess fragen", .ko: "AI 프로세스 분석", .fr: "Analyser avec l'IA"],
            "startup.insp.doubleClickHint": [.en: "Double-click row to inspect plist XML, launch arguments & associated app", .zhHans: "双击启动项查看完整 plist XML 配置、启动参数与关联应用", .zhHant: "雙擊啟動項檢視完整 plist XML 設定、啟動參數與關聯應用", .ja: "ダブルクリックで plist XML・起動引数・関連アプリを確認", .de: "Doppelklick für plist-XML, Startargumente & verknüpfte App", .ko: "더블클릭하여 plist XML·실행 인자·연결 앱 상세 보기", .fr: "Double-cliquez pour voir le XML plist, les arguments et l'app"],
            "startup.insp.tabOverview": [.en: "Overview & Args", .zhHans: "概览与参数", .zhHant: "概覽與參數", .ja: "概要と引数", .de: "Übersicht & Args", .ko: "개요 및 인자", .fr: "Aperçu & Args"],
            "startup.insp.tabXML": [.en: "plist XML Source", .zhHans: "plist XML 原文", .zhHant: "plist XML 原文", .ja: "plist XML 原文", .de: "plist-XML-Quelltext", .ko: "plist XML 원본", .fr: "Source XML plist"],
            "startup.insp.linkedApp": [.en: "Associated App", .zhHans: "关联应用", .zhHant: "關聯應用", .ja: "関連アプリ", .de: "Verknüpfte App", .ko: "연결된 앱", .fr: "Application liée"],
            "startup.insp.program": [.en: "Executable", .zhHans: "执行程序", .zhHant: "執行程式", .ja: "実行プログラム", .de: "Ausführbare Datei", .ko: "실행 프로그램", .fr: "Exécutable"],
            "startup.insp.plistFile": [.en: "Plist File", .zhHans: "配置文件 (plist)", .zhHant: "設定檔 (plist)", .ja: "設定ファイル (plist)", .de: "Plist-Datei", .ko: "설정 파일 (plist)", .fr: "Fichier plist"],
            "startup.insp.arguments": [.en: "Launch Arguments", .zhHans: "启动参数 (ProgramArguments)", .zhHant: "啟動參數 (ProgramArguments)", .ja: "起動引数 (ProgramArguments)", .de: "Startargumente", .ko: "실행 인자 (ProgramArguments)", .fr: "Arguments de lancement"],
            "startup.insp.strategy": [.en: "Trigger & Scope", .zhHans: "触发策略与作用域", .zhHant: "觸發策略與範圍", .ja: "起動条件とスコープ", .de: "Auslöser & Bereich", .ko: "실행 조건 및 범위", .fr: "Déclenchement & Portée"],
            "startup.insp.runAtLoad": [.en: "RunAtLoad", .zhHans: "开机自启 (RunAtLoad)", .zhHant: "開機自啟 (RunAtLoad)", .ja: "起動時実行", .de: "Beim Start", .ko: "로그인 시 실행", .fr: "Au démarrage"],
            "startup.insp.copyXML": [.en: "Copy XML", .zhHans: "复制 XML", .zhHant: "複製 XML", .ja: "XML をコピー", .de: "XML kopieren", .ko: "XML 복사", .fr: "Copier XML"],
            "startup.insp.xmlError": [.en: "Unable to read plist file content.", .zhHans: "无法读取该 plist 文件内容（可能已被删除或权限受限）。", .zhHant: "無法讀取此 plist 檔案內容。", .ja: "plist ファイルの内容を読み取れませんでした。", .de: "Plist-Inhalt konnte nicht gelesen werden.", .ko: "plist 파일 내용을 읽을 수 없습니다.", .fr: "Impossible de lire le contenu du fichier plist."],
            "startup.insp.enableBtn": [.en: "Enable", .zhHans: "启用", .zhHant: "啟用", .ja: "有効化", .de: "Aktivieren", .ko: "활성화", .fr: "Activer"],
            "startup.insp.disableBtn": [.en: "Disable", .zhHans: "禁用", .zhHant: "停用", .ja: "無効化", .de: "Deaktivieren", .ko: "비활성화", .fr: "Désactiver"],
            "res.cpuDetailTitle": [.en: "Live CPU Core Monitor", .zhHans: "CPU 实时核心监控大窗", .zhHant: "CPU 即時核心監控大窗", .ja: "CPU リアルタイムコア監視", .de: "Live CPU-Kern-Monitor", .ko: "실시간 CPU 코어 모니터", .fr: "Moniteur CPU par cœur"],
            "res.cpuDetailHint": [.en: "Double-click to open large real-time per-core CPU monitor", .zhHans: "双击打开 CPU 实时单核监控大窗", .zhHant: "雙擊開啟 CPU 即時單核監控大窗", .ja: "ダブルクリックでリアルタイムコア監視ウィンドウを開く", .de: "Doppelklick für großes Live-CPU-Fenster", .ko: "더블클릭하여 실시간 코어 모니터 큰 창 열기", .fr: "Double-cliquez pour ouvrir le moniteur détaillé"],
            "res.cpuEffCore": [.en: "Efficiency", .zhHans: "能效核", .zhHant: "能效核", .ja: "高効率コア", .de: "Effizienz", .ko: "효율 코어", .fr: "Efficacité"],
            "res.cpuPerfCore": [.en: "Performance", .zhHans: "性能核", .zhHant: "效能核", .ja: "高性能コア", .de: "Leistung", .ko: "성능 코어", .fr: "Performance"],
            "res.cpuPinTop": [.en: "Pin on Top", .zhHans: "窗口置顶", .zhHant: "視窗置頂", .ja: "最前面に固定", .de: "Immer im Vordergrund", .ko: "항상 위 고정", .fr: "Épingler"],
            "res.cpuIdle": [.en: "Idle", .zhHans: "空闲", .zhHant: "閒置", .ja: "アイドル", .de: "Leerlauf", .ko: "유휴", .fr: "Inactif"],
            "res.cardDetailHint": [.en: "Double-click to open large real-time monitor window", .zhHans: "双击打开独立实时监控大窗", .zhHant: "雙擊開啟獨立即時監控大窗", .ja: "ダブルクリックでリアルタイム監視大画面を開く", .de: "Doppelklick für großes Live-Monitor-Fenster", .ko: "더블클릭하여 실시간 모니터링 큰 창 열기", .fr: "Double-cliquez pour ouvrir le moniteur en direct"],
            "res.gpuDetailTitle": [.en: "Live GPU Graphics Monitor", .zhHans: "GPU 实时图形监控大窗", .zhHant: "GPU 即時圖形監控大窗", .ja: "GPU リアルタイム監視", .de: "Live GPU-Monitor", .ko: "실시간 GPU 그래픽 모니터", .fr: "Moniteur GPU en direct"],
            "res.memDetailTitle": [.en: "Live Memory & Swap Monitor", .zhHans: "内存与交换空间实时监控大窗", .zhHant: "記憶體與交換空間即時監控大窗", .ja: "メモリ・スワップリアルタイム監視", .de: "Live Speicher- & Swap-Monitor", .ko: "실시간 메모리 및 스왑 모니터", .fr: "Moniteur Mémoire & Swap"],
            "res.netDetailTitle": [.en: "Live Network & Disk I/O Monitor", .zhHans: "网络与磁盘 I/O 实时监控大窗", .zhHant: "網路與磁碟 I/O 即時監控大窗", .ja: "ネットワーク・ディスク I/O 監視", .de: "Live Netzwerk- & Disk-I/O-Monitor", .ko: "실시간 네트워크 및 디스크 I/O 모니터", .fr: "Moniteur Réseau & Disque"],
            "res.detailPeak": [.en: "Peak", .zhHans: "峰值", .zhHant: "峰值", .ja: "ピーク", .de: "Spitze", .ko: "최대", .fr: "Pic"],
            "res.detailAvg": [.en: "Avg", .zhHans: "均值", .zhHant: "均值", .ja: "平均", .de: "Ø", .ko: "평균", .fr: "Moy."],
            "res.gpuRendererLabel": [.en: "Renderer Load", .zhHans: "渲染器负载", .zhHant: "算繪器負載", .ja: "レンダラー負荷", .de: "Renderer-Last", .ko: "렌더러 부하", .fr: "Charge rendu"],
            "res.gpuTilerLabel": [.en: "Tiler Load", .zhHans: "分片器负载", .zhHant: "分片器負載", .ja: "タイラー負荷", .de: "Tiler-Last", .ko: "타일러 부하", .fr: "Charge Tiler"],
            "res.gpuInUseVRAM": [.en: "In-Use VRAM", .zhHans: "当前显存占用", .zhHant: "目前顯存佔用", .ja: "使用中 VRAM", .de: "Belegter VRAM", .ko: "사용 중 VRAM", .fr: "VRAM utilisée"],
            "res.gpuAllocVRAM": [.en: "Allocated Pool", .zhHans: "已分配显存缓冲", .zhHant: "已分配顯存緩衝", .ja: "割当済バッファ", .de: "Zugewiesener Pool", .ko: "할당된 버퍼", .fr: "Mémoire allouée"],
            "res.memActive": [.en: "Active", .zhHans: "活跃内存", .zhHant: "活躍記憶體", .ja: "アクティブ", .de: "Aktiv", .ko: "활성 메모리", .fr: "Active"],
            "res.memWired": [.en: "Wired", .zhHans: "内核联动", .zhHant: "核心連動", .ja: "確保済み", .de: "Reserviert", .ko: "고정 메모리", .fr: "Résidente"],
            "res.memCompressed": [.en: "Compressed", .zhHans: "已压缩", .zhHant: "已壓縮", .ja: "圧縮済み", .de: "Komprimiert", .ko: "압축됨", .fr: "Compressée"],
            "res.memAvailable": [.en: "Available", .zhHans: "可用空闲", .zhHant: "可用閒置", .ja: "空き容量", .de: "Verfügbar", .ko: "사용 가능", .fr: "Disponible"],
            "res.cpuTopProcs": [.en: "Top 5 CPU Consumers", .zhHans: "CPU 占用 Top 5 进程", .zhHant: "CPU 佔用 Top 5 程序", .ja: "CPU 消費 Top 5 プロセス", .de: "Top 5 CPU-Verbraucher", .ko: "CPU 점유 Top 5 프로세스", .fr: "Top 5 consommation CPU"],
            "res.memTopProcs": [.en: "Top 5 Memory Consumers", .zhHans: "内存占用 Top 5 进程", .zhHant: "記憶體佔用 Top 5 程序", .ja: "メモリ消費 Top 5 プロセス", .de: "Top 5 Speicherverbraucher", .ko: "메모리 점유 Top 5 프로세스", .fr: "Top 5 consommation mémoire"],
            "res.netLiveThroughput": [.en: "Network Throughput (Download / Upload)", .zhHans: "实时网络吞吐（实线下载 / 虚线上传）", .zhHant: "即時網路吞吐（實線下載 / 虛線上傳）", .ja: "リアルタイム通信速度（下り／上り）", .de: "Netzwerk-Durchsatz (Down / Up)", .ko: "실시간 네트워크 속도 (다운 / 업)", .fr: "Débit réseau (Desc. / Mont.)"],
            "res.diskLiveIO": [.en: "Disk Read / Write Throughput", .zhHans: "磁盘实时读写吞吐（实线读 / 虚线写）", .zhHant: "磁碟即時讀寫吞吐（實線讀 / 虛線寫）", .ja: "ディスク読込／書込速度", .de: "Disk Lesen / Schreiben", .ko: "디스크 실시간 읽기 / 쓰기", .fr: "Débit disque (Lecture / Écriture)"],
            "res.diskCardTitle": [.en: "Disk Read / Write", .zhHans: "磁盘读写", .zhHant: "磁碟讀寫", .ja: "ディスク読み書き", .de: "Datenträger I/O", .ko: "디스크 읽기/쓰기", .fr: "Disque (E/S)"],
            "res.netCardTitle": [.en: "Network Traffic", .zhHans: "网络流量", .zhHant: "網路流量", .ja: "ネットワーク通信", .de: "Netzwerkverkehr", .ko: "네트워크 트래픽", .fr: "Trafic réseau"],
            "res.diskDetailTitle": [.en: "Live Disk I/O Monitor", .zhHans: "磁盘实时读写详情", .zhHant: "磁碟即時讀寫詳情", .ja: "ディスク I/O リアルタイム詳細", .de: "Datenträger-E/A-Details", .ko: "실시간 디스크 I/O 상세", .fr: "Détails E/S disque"],
            "res.networkDetailTitle": [.en: "Live Network Traffic Monitor", .zhHans: "网络实时流量详情", .zhHant: "網路即時流量詳情", .ja: "ネットワーク通信リアルタイム詳細", .de: "Netzwerkverkehr-Details", .ko: "실시간 네트워크 트래픽 상세", .fr: "Détails du trafic réseau"],
            "res.diskCardDoubleClickHint": [.en: "Double-click for disk apps", .zhHans: "双击查看实时读写应用", .zhHant: "雙擊檢視即時讀寫應用", .ja: "ダブルクリックで読込/書込アプリ表示", .de: "Doppelklick für aktive Disk-Apps", .ko: "더블클릭해 디스크 사용 앱 보기", .fr: "Double-clic : apps actives disque"],
            "res.netCardDoubleClickHint": [.en: "Double-click for network apps", .zhHans: "双击查看上传下载应用", .zhHant: "雙擊檢視上傳下載應用", .ja: "ダブルクリックで通信中アプリ表示", .de: "Doppelklick für Netzwerk-Apps", .ko: "더블클릭해 네트워크 사용 앱 보기", .fr: "Double-clic : apps réseau actives"],
            "res.diskTopProcs": [.en: "Active Disk Read / Write Apps", .zhHans: "实时磁盘读写应用排行", .zhHant: "即時磁碟讀寫應用排行", .ja: "ディスク読み書き中のアプリ", .de: "Aktive Apps (Datenträger I/O)", .ko: "실시간 디스크 읽기/쓰기 앱 순위", .fr: "Apps actives en lecture/écriture"],
            "res.netTopProcs": [.en: "Active Upload / Download Apps", .zhHans: "实时网络上传下载应用排行", .zhHant: "即時網路上傳下載應用排行", .ja: "送受信中のネットワークアプリ", .de: "Aktive Apps (Upload / Download)", .ko: "실시간 네트워크 송수신 앱 순위", .fr: "Apps actives en envoi/réception"],
            "res.pauseMonitor": [.en: "Pause", .zhHans: "暂停", .zhHant: "暫停", .ja: "一時停止", .de: "Pause", .ko: "일시정지", .fr: "Pause"],
            "res.resumeMonitor": [.en: "Resume", .zhHans: "继续", .zhHant: "繼續", .ja: "再開", .de: "Fortsetzen", .ko: "계속", .fr: "Reprendre"],
            "res.pausedSnapshotAt": [.en: "Paused · %@", .zhHans: "已暂停 · %@", .zhHant: "已暫停 · %@", .ja: "一時停止・%@", .de: "Pausiert · %@", .ko: "일시정지 · %@", .fr: "En pause · %@"],
            "res.sortLiveRate": [.en: "Live Rate", .zhHans: "实时速率", .zhHant: "即時速率", .ja: "現在速度", .de: "Aktuell", .ko: "실시간 속도", .fr: "Temps réel"],
            "res.sortCumulative": [.en: "Cumulative", .zhHans: "累计总量", .zhHant: "累計總量", .ja: "累計", .de: "Gesamt", .ko: "누적량", .fr: "Cumulé"],
            "res.searchProcess": [.en: "Filter apps or PID...", .zhHans: "搜索应用名或 PID...", .zhHant: "搜尋應用名或 PID...", .ja: "アプリ名・PIDで絞り込み...", .de: "App oder PID filtern...", .ko: "앱 이름 또는 PID 검색...", .fr: "Filtrer par app ou PID..."],
            "res.samplingIO": [.en: "Sampling per-app live activity...", .zhHans: "正在采集应用实时占用数据...", .zhHant: "正在採集應用即時佔用資料...", .ja: "アプリ別のリアルタイム通信を計測中...", .de: "Erfasse Live-Aktivität pro App...", .ko: "앱별 실시간 활동 수집 중...", .fr: "Mesure de l'activité en cours..."],
            "res.diskCumTotal": [.en: "Total R %@ · W %@", .zhHans: "累计 读 %@ · 写 %@", .zhHant: "累計 讀 %@ · 寫 %@", .ja: "累計 読 %@・書 %@", .de: "Gesamt L %@ · S %@", .ko: "누적 읽기 %@ · 쓰기 %@", .fr: "Total L %@ · É %@"],
            "res.netCumTotal": [.en: "Total ↓ %@ · ↑ %@", .zhHans: "累计 ↓ %@ · ↑ %@", .zhHant: "累計 ↓ %@ · ↑ %@", .ja: "累計 ↓ %@・↑ %@", .de: "Gesamt ↓ %@ · ↑ %@", .ko: "누적 ↓ %@ · ↑ %@", .fr: "Total ↓ %@ · ↑ %@"],
            "res.netLegend": [
                .en: "Solid: Down / Dashed: Up", .zhHans: "实线下载 / 虚线上传", .zhHant: "實線下載 / 虛線上傳", .ja: "実線:下り / 破線:上り", .de: "Linie: Down / Gestrichelt: Up", .ko: "실선:다운 / 점선:업", .fr: "Plein: Desc. / Pointillé: Mont."
            ],
            "res.sortCPU": [.en: "By CPU", .zhHans: "按 CPU", .zhHant: "按 CPU", .ja: "CPU順", .de: "Nach CPU", .ko: "CPU순", .fr: "Par CPU"],
            "res.sortMem": [.en: "By RAM", .zhHans: "按内存", .zhHant: "按記憶體", .ja: "メモリ順", .de: "Nach RAM", .ko: "메모리순", .fr: "Par RAM"],
            "res.sortPID": [.en: "By PID", .zhHans: "按 PID", .zhHant: "按 PID", .ja: "PID順", .de: "Nach PID", .ko: "PID순", .fr: "Par PID"],
            "res.pauseList": [.en: "Pause", .zhHans: "暂停刷新", .zhHant: "暫停重新整理", .ja: "一時停止", .de: "Pausieren", .ko: "일시정지", .fr: "Pause"],
            "res.resumeList": [.en: "Paused · Resume", .zhHans: "已定格 · 继续", .zhHant: "已定格 · 繼續", .ja: "停止中 · 再開", .de: "Pausiert · Weiter", .ko: "일시정지 · 재개", .fr: "En pause · Reprendre"],
            "res.searchProc": [
                .en: "Search process, PID or path...", .zhHans: "搜索进程名 / PID / 路径...", .zhHant: "搜尋程序名 / PID / 路徑...", .ja: "プロセス名・PID・パスを検索...", .de: "Prozess, PID oder Pfad suchen...", .ko: "프로세스, PID 또는 경로 검색...", .fr: "Rechercher processus, PID..."
            ],
            "res.colProcess": [.en: "Process / App", .zhHans: "进程 / 应用", .zhHant: "程序 / 應用", .ja: "プロセス / アプリ", .de: "Prozess / App", .ko: "프로세스 / 앱", .fr: "Processus / App"],
            "res.colMemory": [.en: "Memory", .zhHans: "内存占用", .zhHant: "記憶體佔用", .ja: "メモリ", .de: "Speicher", .ko: "메모리", .fr: "Mémoire"],
            "res.colAction": [.en: "Actions", .zhHans: "操作", .zhHant: "操作", .ja: "操作", .de: "Aktionen", .ko: "작업", .fr: "Actions"],
            "res.killTitle": [.en: "Quit Process?", .zhHans: "确认结束进程？", .zhHant: "確認結束程序？", .ja: "プロセスを終了しますか？", .de: "Prozess beenden?", .ko: "프로세스를 종료할까요?", .fr: "Quitter le processus ?"],
            "res.killNormal": [.en: "Quit (SIGTERM)", .zhHans: "常规结束 (SIGTERM)", .zhHant: "一般結束 (SIGTERM)", .ja: "通常終了 (SIGTERM)", .de: "Beenden (SIGTERM)", .ko: "일반 종료 (SIGTERM)", .fr: "Quitter (SIGTERM)"],
            "res.killForce": [.en: "Force Quit (SIGKILL)", .zhHans: "强制结束 (SIGKILL)", .zhHant: "強制結束 (SIGKILL)", .ja: "強制終了 (SIGKILL)", .de: "Sofort beenden (SIGKILL)", .ko: "강제 종료 (SIGKILL)", .fr: "Forcer à quitter (SIGKILL)"],
            "res.killMsg": [
                .en: "Terminate %@ (PID %d)? Unsaved work may be lost.",
                .zhHans: "确定结束进程 %@（PID %d）？未保存的数据可能会丢失。",
                .zhHant: "確定結束程序 %@（PID %d）？未儲存的資料可能會遺失。",
                .ja: "プロセス %@ (PID %d) を終了しますか？未保存データは失われる場合があります。",
                .de: "Prozess %@ (PID %d) beenden? Ungespeicherte Daten können verloren gehen.",
                .ko: "프로세스 %@ (PID %d)을(를) 종료할까요? 저장하지 않은 작업이 유실될 수 있습니다.",
                .fr: "Terminer %@ (PID %d) ? Les données non enregistrées pourraient être perdues."
            ],
            "float.help": [
                .en: "Double-click to open PopMac Live Monitor (CPU %d%% · GPU %d%% · RAM %d%%)",
                .zhHans: "双击打开 PopMac 实时监控（CPU %d%% · GPU %d%% · 内存 %d%%）",
                .zhHant: "雙擊開啟 PopMac 即時監控（CPU %d%% · GPU %d%% · 記憶體 %d%%）",
                .ja: "ダブルクリックで PopMac 監視を開く (CPU %d%% · GPU %d%% · メモリ %d%%)",
                .de: "Doppelklick öffnet PopMac Monitor (CPU %d%% · GPU %d%% · RAM %d%%)",
                .ko: "더블클릭하여 PopMac 모니터 열기 (CPU %d%% · GPU %d%% · RAM %d%%)",
                .fr: "Double-clic pour ouvrir PopMac (CPU %d%% · GPU %d%% · RAM %d%%)"
            ],

            // Port Manager
            "ports.search": [
                .en: "Filter by port, process or PID...", .zhHans: "输入端口号、进程名或 PID...", .zhHant: "輸入連接埠、程序名或 PID...", .ja: "ポート・プロセス名・PID で検索...", .de: "Nach Port, Prozess oder PID filtern...", .ko: "포트, 프로세스 또는 PID 검색...", .fr: "Filtrer par port, processus, PID..."
            ],
            "ports.heroSub": [
                .en: "Inspect live TCP/UDP listeners & connections, reveal binaries, ask AI, or terminate occupying processes safely.",
                .zhHans: "实时扫描 TCP / UDP 端口与对应进程，支持定位可执行程序、问 AI 及一键终止进程释放被占端口",
                .zhHant: "即時掃描 TCP / UDP 連接埠與對應程序，支援定位執行檔、問 AI 及一鍵釋放被佔連接埠",
                .ja: "稼働中の TCP/UDP ポートとプロセスを一覧表示。実行ファイルの場所確認やポート解放に対応します。",
                .de: "Prüft aktive TCP/UDP-Ports & Prozesse. Ermöglicht AI-Check, Datei-Anzeige und sicheres Freigeben von Ports.",
                .ko: "실시간 TCP/UDP 포트 및 점유 프로세스를 확인하고 실행 경로 조회 또는 포트 해제를 지원합니다.",
                .fr: "Inspectez les ports TCP/UDP actifs, localisez les binaires, demandez à l'IA ou libérez un port."
            ],
            "ports.heroSummary": [
                .en: "%d Listening Ports · %d Exposed on All Interfaces",
                .zhHans: "当前共监听 %d 个端口，其中 %d 个对全网段开放",
                .zhHant: "目前共監聽 %d 個連接埠，其中 %d 個對全網段開放",
                .ja: "待機中 %d ポート · 全インターフェース公開 %d 件",
                .de: "%d lauschende Ports · %d auf allen Schnittstellen offen",
                .ko: "현재 수신 대기 %d개 포트 · 전체 대역 노출 %d개",
                .fr: "%d ports en écoute · %d exposés sur toutes les interfaces"
            ],
            "ports.filter.listening": [.en: "Listening", .zhHans: "监听端口", .zhHant: "監聽中", .ja: "待機中", .de: "Lauschend", .ko: "수신 대기", .fr: "En écoute"],
            "ports.filter.dev": [.en: "Dev Ports", .zhHans: "开发端口", .zhHant: "開發埠", .ja: "開発用", .de: "Dev-Ports", .ko: "개발 포트", .fr: "Ports Dev"],
            "ports.filter.exposed": [.en: "Exposed", .zhHans: "全网段", .zhHant: "全網段", .ja: "公開中", .de: "Offen", .ko: "외부 노출", .fr: "Exposés"],
            "ports.colPort": [.en: "Port", .zhHans: "端口", .zhHant: "連接埠", .ja: "ポート", .de: "Port", .ko: "포트", .fr: "Port"],
            "ports.colProto": [.en: "Proto / State", .zhHans: "协议 / 状态", .zhHant: "協定 / 狀態", .ja: "プロトコル", .de: "Protokoll", .ko: "프로토콜", .fr: "Protocole"],
            "ports.colAddr": [.en: "Bind Address", .zhHans: "绑定地址", .zhHant: "綁定位址", .ja: "バインド先", .de: "Adresse", .ko: "바인딩 주소", .fr: "Adresse"],
            "ports.exposedTag": [.en: "All Interfaces", .zhHans: "全网段", .zhHant: "全網段", .ja: "全公開", .de: "Alle Netze", .ko: "전체 대역", .fr: "Toutes interfaces"],
            "ports.spawnedBy": [.en: "via %@", .zhHans: "由 %@ 启动", .zhHant: "由 %@ 啟動", .ja: "%@ から起動", .de: "über %@", .ko: "%@에서 실행", .fr: "via %@"],
            "ports.emptyTitle": [.en: "No Matching Ports", .zhHans: "没有匹配的端口占用记录", .zhHant: "沒有符合的連接埠記錄", .ja: "該当するポートはありません", .de: "Keine passenden Ports", .ko: "일치하는 포트 기록이 없습니다", .fr: "Aucun port correspondant"],
            "ports.emptySub": [.en: "Switch filter tabs or clear your search query to view all active sockets.", .zhHans: "可切换上方筛选条件或清空搜索关键字后重新扫描", .zhHant: "可切換上方篩選條件或清空搜尋關鍵字", .ja: "フィルタを切り替えるか検索語をクリアしてください。", .de: "Filter wechseln oder Suchbegriff leeren.", .ko: "상단 필터를 바꾸거나 검색어를 지워보세요.", .fr: "Changez le filtre ou effacez la recherche."],
            "ports.confirmTitle": [.en: "Release Port?", .zhHans: "确认释放端口？", .zhHant: "確認釋放連接埠？", .ja: "ポートを解放しますか？", .de: "Port freigeben?", .ko: "포트를 해제할까요?", .fr: "Libérer ce port ?"],
            "ports.confirmBtn": [.en: "Quit & Free :%d", .zhHans: "结束进程并释放 :%d", .zhHant: "結束並釋放 :%d", .ja: "終了して :%d を解放", .de: "Beenden & :%d freigeben", .ko: "종료 후 :%d 해제", .fr: "Quitter et libérer :%d"],
            "ports.confirmMsg": [.en: "Terminate %@ (PID %d) occupying port %d?", .zhHans: "确定终止进程 %@（PID %d）以释放端口 %d？", .zhHant: "確定終止程序 %@（PID %d）以釋放連接埠 %d？", .ja: "プロセス %@（PID %d）を終了してポート %d を解放しますか？", .de: "Prozess %@ (PID %d) auf Port %d beenden?", .ko: "프로세스 %@ (PID %d)을(를) 종료하여 포트 %d을(를) 해제할까요?", .fr: "Terminer %@ (PID %d) qui occupe le port %d ?"]
        ]
    }

    // MARK: 4. Risk Detection & Startup Items

    private static func riskAndStartupBlock() -> Dict {
        [
            "risk.heroSub": [
                .en: "Audits macOS security switches, startup code signatures, suspicious /tmp processes, exposed sensitive ports & Cron/Shell hooks.",
                .zhHans: "联合检测 macOS 系统安全开关、开机启动项签名、可疑临时目录进程、公网暴露端口与 Crontab / Shell 持久化脚本",
                .zhHant: "聯合檢測 macOS 安全開關、開機啟動項簽章、可疑暫存目錄程序、公開連接埠與 Crontab / Shell 腳本",
                .ja: "macOS セキュリティ設定、起動項目の署名、/tmp の不審プロセス、公開ポート、Cron/Shell フックを総合診断します。",
                .de: "Prüft macOS-Schutzfunktionen, Autostart-Signaturen, /tmp-Prozesse, offene sensible Ports & Cron/Shell-Hooks.",
                .ko: "macOS 보안 설정, 시작 항목 서명, /tmp 의심 프로세스, 노출된 포트 및 Cron/Shell 스크립트를 종합 점검합니다.",
                .fr: "Audite les protections macOS, signatures au démarrage, processus /tmp suspects, ports exposés et scripts Cron/Shell."
            ],
            "risk.highBadge": [.en: "%d High", .zhHans: "%d 项高危", .zhHant: "%d 項高危", .ja: "高リスク %d", .de: "%d Hoch", .ko: "고위험 %d", .fr: "%d Élevés"],
            "risk.medBadge": [.en: "%d Warning", .zhHans: "%d 项注意", .zhHant: "%d 項注意", .ja: "注意 %d", .de: "%d Hinweis", .ko: "주의 %d", .fr: "%d Attention"],
            "risk.healthyBadge": [.en: "System Healthy", .zhHans: "系统状态良好", .zhHant: "系統狀態良好", .ja: "良好", .de: "System sicher", .ko: "시스템 양호", .fr: "Système sain"],
            "risk.openSecSettings": [.en: "Security Settings", .zhHans: "系统安全设置", .zhHant: "系統安全設定", .ja: "セキュリティ設定", .de: "Sicherheitseinstellungen", .ko: "보안 설정 열기", .fr: "Réglages sécurité"],
            "risk.baselinesTitle": [.en: "macOS Security Baselines", .zhHans: "macOS 系统安全底座", .zhHant: "macOS 系統安全底座", .ja: "macOS セキュリティ基盤", .de: "macOS Sicherheits-Basis", .ko: "macOS 기본 보안 상태", .fr: "Protections natives macOS"],
            "risk.findingsTitle": [.en: "Deep Risk Findings (%d)", .zhHans: "深度风险扫描结果（%d 项）", .zhHant: "深度風險掃描結果（%d 項）", .ja: "詳細リスク検出結果（%d 件）", .de: "Detaillierte Risiko-Funde (%d)", .ko: "심층 위험 탐지 결과 (%d개)", .fr: "Résultats de l'audit (%d)"],
            "risk.emptyTitle": [.en: "No Major Risks Detected", .zhHans: "未发现明显高危风险", .zhHant: "未發現明顯高危風險", .ja: "重大なリスクは検出されませんでした", .de: "Keine kritischen Risiken gefunden", .ko: "심각한 위험이 발견되지 않았습니다", .fr: "Aucun risque majeur détecté"],
            "risk.emptySub": [.en: "System baselines, startup signatures, active processes, listening ports, and persistence hooks all look clean.", .zhHans: "系统安全底座、启动项签名、活跃进程、监听端口及持久化脚本均未检出异常。", .zhHant: "系統安全底座、啟動項簽章、程序與連接埠均未檢出異常。", .ja: "セキュリティ基盤・署名・プロセス・ポート・永続化スクリプトに異常はありません。", .de: "Basis-Schutz, Signaturen, Prozesse, Ports und Skripte sind unauffällig.", .ko: "보안 설정, 시작 항목 서명, 프로세스, 포트 및 스크립트에서 이상이 발견되지 않았습니다.", .fr: "Protections, signatures, processus, ports et scripts ne montrent aucune anomalie."],
            "risk.suggestionPrefix": [.en: "Advice: ", .zhHans: "建议：", .zhHant: "建議：", .ja: "推奨：", .de: "Empfehlung: ", .ko: "권장: ", .fr: "Conseil : "],
            "risk.gotoStartup": [.en: "Open Startup Items →", .zhHans: "去启动项管理 →", .zhHant: "前往啟動項 →", .ja: "起動項目を開く →", .de: "Zu Autostart →", .ko: "시작 항목으로 →", .fr: "Voir Démarrage →"],
            "risk.scanningBtn": [.en: "Checking...", .zhHans: "正在体检...", .zhHant: "正在體檢...", .ja: "診断中...", .de: "Prüfe...", .ko: "진단 중...", .fr: "Analyse..."],
            "risk.step1": [.en: "Verifying startup LaunchAgents & code signatures...", .zhHans: "1/4 正在校验开机启动项与二进制代码签名...", .zhHant: "1/4 正在校驗開機啟動項與程式碼簽章...", .ja: "1/4 起動項目とコード署名を検証中...", .de: "1/4 Prüfe Autostart & Codesignaturen...", .ko: "1/4 시작 항목 및 코드 서명 검증 중...", .fr: "1/4 Vérification du démarrage et des signatures..."],
            "risk.step2": [.en: "Scanning active TCP/UDP listening ports...", .zhHans: "2/4 正在扫描本机 TCP / UDP 监听端口...", .zhHant: "2/4 正在掃描本機 TCP / UDP 監聽連接埠...", .ja: "2/4 TCP / UDP ポートをスキャン中...", .de: "2/4 Scanne aktive TCP/UDP-Ports...", .ko: "2/4 TCP / UDP 리스닝 포트 스캔 중...", .fr: "2/4 Analyse des ports TCP / UDP..."],
            "risk.step3": [.en: "Inspecting running processes & suspicious paths...", .zhHans: "3/4 正在排查活跃进程与临时目录可疑程序...", .zhHant: "3/4 正在排查活躍程序與可疑路徑...", .ja: "3/4 実行中プロセスと不審パスを検査中...", .de: "3/4 Prüfe aktive Prozesse & verdächtige Pfade...", .ko: "3/4 실행 중인 프로세스 및 의심 경로 점검 중...", .fr: "3/4 Inspection des processus actifs..."],
            "risk.step4": [.en: "Auditing SIP, Gatekeeper, Firewall, XProtect & Cron hooks...", .zhHans: "4/4 正在核查 SIP / Gatekeeper / 防火墙 / XProtect 与持久化脚本...", .zhHant: "4/4 正在核查 SIP / Gatekeeper / 防火牆 / XProtect 與腳本...", .ja: "4/4 SIP・Gatekeeper・Firewall・XProtect・Cron を監査中...", .de: "4/4 Prüfe SIP, Gatekeeper, Firewall, XProtect & Cron...", .ko: "4/4 SIP·Gatekeeper·방화벽·XProtect 및 스크립트 감사 중...", .fr: "4/4 Audit SIP, Gatekeeper, Pare-feu, XProtect & Cron..."],
            "risk.doneToast": [
                .en: "Health Check complete · Score %d/100 (%d findings)",
                .zhHans: "全面体检完成 · 安全健康分 %d/100（检出 %d 项）",
                .zhHant: "全面體檢完成 · 安全健康分 %d/100（檢出 %d 項）",
                .ja: "診断完了 · スコア %d/100（%d 件検出）",
                .de: "Prüfung abgeschlossen · %d/100 (%d Funde)",
                .ko: "전체 진단 완료 · 보안 점수 %d/100 (%d건 발견)",
                .fr: "Audit terminé · Score %d/100 (%d résultats)"
            ],
            "risk.lastChecked": [.en: "Checked %@", .zhHans: "上次体检 %@", .zhHant: "上次體檢 %@", .ja: "診断時刻 %@", .de: "Geprüft %@", .ko: "진단 시각 %@", .fr: "Vérifié %@"],
            "risk.cat.malwareIOC": [.en: "Malware IOC", .zhHans: "恶意家族特征", .zhHant: "惡意家族特徵", .ja: "マルウェア特徴", .de: "Malware-IOC", .ko: "악성코드 특징", .fr: "IOC Malware"],
            "risk.cat.network": [.en: "Network / Proxy", .zhHans: "网络与代理", .zhHant: "網路與代理", .ja: "ネットワーク", .de: "Netzwerk / Proxy", .ko: "네트워크 / 프록시", .fr: "Réseau / Proxy"],
            "risk.hostsHijackTitle": [.en: "/etc/hosts Suspicious Redirection (%d)", .zhHans: "/etc/hosts 存在异常域名劫持或外网映射（%d 条）", .zhHant: "/etc/hosts 存在異常網域對應（%d 條）", .ja: "/etc/hosts に不審なリダイレクト（%d 件）", .de: "Verdächtige /etc/hosts Einträge (%d)", .ko: "/etc/hosts 의심 도메인 변조 (%d건)", .fr: "Redirections /etc/hosts suspectes (%d)"],
            "risk.hostsHijackAdvice": [.en: "Review /etc/hosts to ensure sensitive domains aren't hijacked.", .zhHans: "请核对 /etc/hosts，确认非本人配置的敏感域名重定向并移除。", .zhHant: "請核對 /etc/hosts，移除非本人設定的異常對應。", .ja: "/etc/hosts を確認し、身に覚えのないエントリを削除してください。", .de: "Prüfen Sie /etc/hosts auf unerwünschte Umleitungen.", .ko: "/etc/hosts를 확인해 본인이 설정하지 않은 항목을 제거하세요.", .fr: "Vérifiez /etc/hosts et supprimez toute entrée suspecte."],
            "risk.proxyTitle": [.en: "System Proxy Points to External Host", .zhHans: "系统全局代理指向未知外网地址", .zhHant: "系統代理指向未知外部主機", .ja: "システムプロキシが外部ホストに設定中", .de: "System-Proxy zeigt auf externen Host", .ko: "시스템 프록시가 외부 호스트로 설정됨", .fr: "Proxy système pointant vers un hôte externe"],
            "risk.proxyAdvice": [.en: "Check System Settings → Network → Proxies if you did not configure this remote proxy.", .zhHans: "若非您主动配置的远程代理，请立即在「系统设置 → 网络 → 代理」中关闭，防止流量劫持。", .zhHant: "若非本人設定，請立即在「系統設定 → 網路 → 代理」中關閉。", .ja: "身に覚えがない場合はネットワーク設定のプロキシを無効にしてください。", .de: "Falls unbekannt, in Systemeinstellungen → Netzwerk → Proxys deaktivieren.", .ko: "본인 설정이 아니면 네트워크 설정에서 프록시를 즉시 끄세요.", .fr: "Désactivez-le dans Réglages Réseau si non configuré par vous."],
            "risk.sshKeysTitle": [.en: "SSH Authorized Public Keys Present (%d)", .zhHans: "检测到 SSH 免密远程登录公钥（%d 把）", .zhHant: "偵測到 SSH 授權公鑰（%d 把）", .ja: "SSH 公開鍵（authorized_keys）を検出（%d 件）", .de: "SSH authorized_keys vorhanden (%d)", .ko: "SSH 인증 공개 키 발견 (%d개)", .fr: "Clés SSH autorisées présentes (%d)"],
            "risk.sshKeysAdvice": [.en: "Audit ~/.ssh/authorized_keys periodically and remove unfamiliar keys.", .zhHans: "请核对 ~/.ssh/authorized_keys，确保每把公钥都是您信任的设备。", .zhHant: "請定期核對 ~/.ssh/authorized_keys，移除陌生金鑰。", .ja: "~/.ssh/authorized_keys を確認し、不明な鍵は削除してください。", .de: "~/.ssh/authorized_keys prüfen und fremde Schlüssel entfernen.", .ko: "~/.ssh/authorized_keys에서 알 수 없는 키를 제거하세요.", .fr: "Vérifiez ~/.ssh/authorized_keys et retirez les clés inconnues."],
            "risk.tcc.title": [.en: "High-Risk Privacy Permissions Audit (%d)", .zhHans: "高危隐私权限审计（共 %d 项授权）", .zhHant: "高危隱私權限審計（共 %d 項授權）", .ja: "高リスクプライバシー権限一覧（%d 件）", .de: "Datenschutz-Berechtigungen (%d)", .ko: "고위험 개인정보 권한 감사 (%d건)", .fr: "Audit des permissions sensibles (%d)"],
            "risk.tcc.summaryTitle": [.en: "High-Risk Privacy Permissions (%d Apps · %d Grants)", .zhHans: "高危隐私权限审计（%d 款应用 · %d 项授权）", .zhHant: "高危隱私權限審計（%d 款應用 · %d 項授權）", .ja: "高リスクプライバシー権限（%d アプリ · %d 件）", .de: "Datenschutz-Berechtigungen (%d Apps · %d Rechte)", .ko: "고위험 개인정보 권한 (%d개 앱 · %d건)", .fr: "Permissions sensibles (%d apps · %d droits)"],
            "risk.tcc.filterAll": [.en: "Active Apps", .zhHans: "生效中应用", .zhHant: "生效中應用", .ja: "有効なアプリ", .de: "Aktive Apps", .ko: "활성 앱", .fr: "Apps actives"],
            "risk.tcc.filterUninstalled": [.en: "DB Ghost Records", .zhHans: "数据库幽灵残留", .zhHant: "資料庫幽靈殘留", .ja: "DB 残存レコード", .de: "DB-Geistereinträge", .ko: "DB 잔여 기록", .fr: "Traces fantômes DB"],
            "risk.tcc.uninstalled": [.en: "Uninstalled", .zhHans: "已卸载", .zhHant: "已卸載", .ja: "削除済", .de: "Entfernt", .ko: "삭제됨", .fr: "Supprimée"],
            "risk.tcc.cliTool": [.en: "CLI", .zhHans: "命令行", .zhHant: "命令列", .ja: "CLI", .de: "CLI", .ko: "CLI", .fr: "CLI"],
            "risk.tcc.openPrivacy": [.en: "Privacy Settings", .zhHans: "系统隐私设置", .zhHant: "系統隱私設定", .ja: "プライバシー設定", .de: "Datenschutz öffnen", .ko: "개인정보 설정", .fr: "Réglages Confidentialité"],
            "risk.tcc.short.fda": [.en: "Full Disk", .zhHans: "完全磁盘", .zhHant: "完整磁碟", .ja: "フルディスク", .de: "Vollzugriff", .ko: "전체 디스크", .fr: "Disque complet"],
            "risk.tcc.short.screen": [.en: "Screen Rec", .zhHans: "屏幕录制", .zhHant: "螢幕錄製", .ja: "画面収録", .de: "Bildschirm", .ko: "화면 기록", .fr: "Écran"],
            "risk.tcc.short.accessibility": [.en: "Accessibility", .zhHans: "辅助功能", .zhHant: "輔助使用", .ja: "アクセシビリティ", .de: "Bedienungshilfe", .ko: "손쉬운 사용", .fr: "Accessibilité"],
            "risk.tcc.short.input": [.en: "Input Monitor", .zhHans: "输入监控", .zhHant: "輸入監控", .ja: "入力監視", .de: "Eingabe", .ko: "입력 모니터링", .fr: "Frappes"],
            "risk.tcc.openPaneTitle": [.en: "Open %@ Settings", .zhHans: "直达「%@」设置", .zhHant: "直達「%@」設定", .ja: "「%@」設定を開く", .de: "„%@“ öffnen", .ko: "'%@' 설정 열기", .fr: "Ouvrir %@"],
            "risk.tcc.companionBtn": [.en: "Side-by-Side Cleanup", .zhHans: "悬浮对照清理", .zhHant: "懸浮對照清理", .ja: "並べて整理", .de: "Seitenliste öffnen", .ko: "비교 정리 창", .fr: "Liste flottante"],
            "risk.tcc.companionTitle": [.en: "Leftover Privacy Cleanup Guide", .zhHans: "已卸载残留对照清单（置顶）", .zhHant: "已卸載殘留對照清單（置頂）", .ja: "削除済み権限の整理ガイド", .de: "Reste-Bereinigung (Angepinnt)", .ko: "삭제된 앱 권한 정리 도우미", .fr: "Guide de nettoyage (Épinglé)"],
            "risk.tcc.companionRemaining": [.en: "%d uninstalled leftover grant(s) remaining", .zhHans: "剩余 %d 项已卸载残留授权（删除后自动刷新）", .zhHant: "剩餘 %d 項已卸載殘留授權", .ja: "残り %d 件の削除済み権限", .de: "Noch %d verwaiste Einträge", .ko: "남은 잔여 권한 %d건", .fr: "%d autorisation(s) restante(s)"],
            "risk.tcc.companionHint": [.en: "Click a tab below to jump straight to that System Settings pane, select leftover rows and click the '−' button at bottom-left.", .zhHans: "点击下方权限标签直达对应系统设置页，在列表选中残留条目后点左下角「−」减号即可彻底移除（删完自动消失）。", .zhHant: "點擊下方標籤直達對應系統設定頁，選取殘留項目點左下角「−」即可徹底移除。", .ja: "下のタブで各設定画面を開き、不要な項目を選択して左下の「−」ボタンで削除してください。", .de: "Tab wählen, um das Einstellungsfenster zu öffnen; Eintrag markieren und unten links auf „−“ klicken.", .ko: "아래 탭으로 해당 설정을 열고 잔여 항목 선택 후 좌측 하단 '−' 버튼을 누르세요.", .fr: "Cliquez sur un onglet pour ouvrir le panneau, sélectionnez l'entrée puis cliquez sur « − »."],
            "risk.tcc.companionPaneClean": [.en: "No leftovers in this category!", .zhHans: "该分类下已无任何卸载残留！", .zhHant: "該分類已無任何卸載殘留！", .ja: "このカテゴリに残存項目はありません！", .de: "Keine Reste in dieser Kategorie!", .ko: "이 분류에 잔여 항목이 없습니다!", .fr: "Aucun résidu dans cette catégorie !"],
            "risk.tcc.openPaneNow": [.en: "Jump to This Pane", .zhHans: "再次打开此设置页", .zhHant: "再次開啟此設定頁", .ja: "この設定画面を開く", .de: "Bereich öffnen", .ko: "이 설정 열기", .fr: "Ouvrir ce panneau"],
            "risk.tcc.autoSync2s": [.en: "Auto-syncs every 2s", .zhHans: "每 2 秒自动同步", .zhHant: "每 2 秒自動同步", .ja: "2秒ごと自動更新", .de: "Sync alle 2s", .ko: "2초마다 자동 동기화", .fr: "Sync auto 2s"],
            "risk.tcc.selectAllInstalled": [.en: "Select Installed (%d)", .zhHans: "全选当前已装 (%d)", .zhHant: "全選目前安裝 (%d)", .ja: "導入済を全選択 (%d)", .de: "Installierte wählen (%d)", .ko: "설치된 앱 전체 선택 (%d)", .fr: "Tout sélectionner (%d)"],
            "risk.tcc.clearSelection": [.en: "Clear", .zhHans: "取消勾选", .zhHant: "取消勾選", .ja: "選択解除", .de: "Leeren", .ko: "선택 해제", .fr: "Effacer"],
            "risk.tcc.revokeSelectedBtn": [.en: "Revoke Selected (%d)", .zhHans: "一键撤销已选权限 (%d)", .zhHant: "一鍵撤銷已選權限 (%d)", .ja: "選択した権限を取消 (%d)", .de: "Auswahl widerrufen (%d)", .ko: "선택 권한 회수 (%d)", .fr: "Révoquer (%d)"],
            "risk.tcc.revokeConfirmTitle": [.en: "Revoke Selected App Permissions?", .zhHans: "确认一键撤销所选应用的隐私权限？", .zhHant: "確認撤銷所選應用的隱私權限？", .ja: "選択したアプリの権限を取り消しますか？", .de: "Ausgewählte Berechtigungen widerrufen?", .ko: "선택한 앱의 권한을 회수할까요?", .fr: "Révoquer les permissions sélectionnées ?"],
            "risk.tcc.revokeConfirmMsg": [.en: "PopMac will run macOS `tccutil reset` for %d selected installed app(s). They will prompt again if they need permission later.", .zhHans: "将通过 macOS 官方 `tccutil reset` 撤销已勾选的 %d 款已安装应用的高危权限（下次使用时软件可重新申请）。系统可能弹出一次指纹/密码确认。", .zhHant: "將透過官方 `tccutil reset` 撤銷 %d 款已安裝應用的權限。", .ja: "macOS 公式の `tccutil reset` で %d 個のアプリの権限を取り消します。", .de: "Widerruft per macOS `tccutil reset` die Rechte von %d App(s).", .ko: "macOS 공식 `tccutil reset`으로 선택한 %d개 앱의 권한을 회수합니다.", .fr: "Révoque via `tccutil reset` les droits de %d app(s) sélectionnée(s)."],
            "risk.tcc.revokeDoneToast": [.en: "Revoked %d permission(s) via tccutil", .zhHans: "已通过 tccutil 撤销 %d 项权限授权", .zhHant: "已撤銷 %d 項權限授權", .ja: "%d 件の権限を取り消しました", .de: "%d Berechtigung(en) widerrufen", .ko: "%d건의 권한을 회수했습니다", .fr: "%d autorisation(s) révoquée(s)"],
            "risk.tcc.resetCategoryBtn": [.en: "Reset Category", .zhHans: "整类重置清空残留", .zhHant: "整類重置清空殘留", .ja: "カテゴリ一括リセット", .de: "Kategorie zurücksetzen", .ko: "분류 전체 초기화", .fr: "Réinitialiser la catégorie"],
            "risk.tcc.resetCategoryTitle": [.en: "Reset All '%@' Permissions?", .zhHans: "确认清空「%@」整类权限？", .zhHant: "確認清空「%@」整類權限？", .ja: "「%@」の権限をすべてリセットしますか？", .de: "Alle „%@“-Rechte zurücksetzen?", .ko: "'%@' 권한을 모두 초기화할까요?", .fr: "Réinitialiser tous les droits « %@ » ?"],
            "risk.tcc.resetCategoryMsg": [.en: "This runs `tccutil reset` for the entire '%@' category (%d apps), instantly wiping all uninstalled leftovers. Currently used apps will ask for permission again next time.", .zhHans: "将执行官方 `tccutil reset` 清空「%@」分类下的全部 %d 项授权（瞬间清光所有已卸载残留）。注意：当前还在用的软件下次需要重新点一次允许。", .zhHant: "將清空「%@」分類下全部 %d 項授權（包含所有卸載殘留），正在使用的軟體下次需重新授權。", .ja: "「%@」カテゴリの全 %d 件をリセットし残存項目を一括消去します。使用中アプリは次回再許可が必要です。", .de: "Setzt die gesamte Kategorie „%@“ (%d Einträge) zurück und löscht alle Reste. Aktive Apps fragen beim nächsten Start neu an.", .ko: "'%@' 분류의 %d개 권한을 모두 초기화해 잔여 항목을 일괄 삭제합니다. 사용 중인 앱은 다음 실행 시 다시 허용해야 합니다.", .fr: "Réinitialise toute la catégorie « %@ » (%d entrées) et supprime tous les résidus. Les apps actives redemanderont l'autorisation."],
            "risk.tcc.resetCategoryDone": [.en: "Reset all '%@' permissions successfully", .zhHans: "已成功重置「%@」整类权限并清空全部残留", .zhHant: "已成功重置「%@」整類權限", .ja: "「%@」の権限をリセットしました", .de: "„%@“-Rechte wurden zurückgesetzt", .ko: "'%@' 권한 초기화 완료", .fr: "Catégorie « %@ » réinitialisée"],
            "risk.tcc.goDeleteBtn": [.en: "Remove", .zhHans: "去删除", .zhHant: "去刪除", .ja: "削除へ", .de: "Entfernen", .ko: "삭제하기", .fr: "Supprimer"],
            "risk.tcc.uninstalledGuide": [.en: "These are hidden ghost rows left in macOS TCC.db after uninstalling apps. macOS System Settings hides them and they can no longer run. To permanently wipe ghost rows in a category, click a one-click reset button below (active apps will simply re-prompt once).", .zhHans: "这些是软件卸载后残留在 macOS 底层 TCC.db 里的隐藏幽灵记录——系统设置界面会自动隐藏它们，且原软件已不存在无法运行。如需彻底抹除，请直接点击下方对应分类的一键清空按钮（该分类下在用软件下次会重新询问一次授权）。", .zhHant: "這些是應用卸載後殘留在 macOS 底層 TCC.db 的隱藏記錄（系統設定會自動隱藏且無法執行）。點下方按鈕可一鍵整類清空。", .ja: "アンインストール後に macOS の TCC.db に残った非表示の幽霊レコードです（システム設定には表示されず実行も不可）。下のボタンでカテゴリ単位に一括消去できます。", .de: "Versteckte Geistereinträge in macOS TCC.db von deinstallierten Apps (in Systemeinstellungen ausgeblendet & inaktiv). Unten per Klick pro Kategorie bereinigen.", .ko: "앱 삭제 후 macOS TCC.db에 남은 숨겨진 잔여 기록입니다(시스템 설정에 표시되지 않으며 실행 불가). 아래 버튼으로 분류별 일괄 초기화할 수 있습니다.", .fr: "Traces fantômes cachées dans macOS TCC.db d'apps supprimées (masquées dans Réglages et inactives). Réinitialisez par catégorie ci-dessous."],
            "risk.tcc.wipeGhostCat": [.en: "Wipe %@ Ghosts (%d)", .zhHans: "清空「%@」幽灵残留 (%d)", .zhHant: "清空「%@」幽靈殘留 (%d)", .ja: "「%@」残存を消去 (%d)", .de: "„%@“-Reste löschen (%d)", .ko: "'%@' 잔여 일괄 삭제 (%d)", .fr: "Effacer « %@ » (%d)"],
            "risk.tcc.sub": [.en: "Third-party apps granted Full Disk Access, Screen Recording, Accessibility, or Input Monitoring (commonly abused by spyware).", .zhHans: "列出已获得「完全磁盘访问 / 屏幕录制 / 辅助功能 / 输入监控」的第三方应用，建议定期撤销不再使用的敏感授权。", .zhHant: "列出已取得完整磁碟存取、螢幕錄製、輔助使用或輸入監控的第三方應用。", .ja: "フルディスクアクセス・画面収録・アクセシビリティ・入力監視が許可された外部アプリ一覧です。", .de: "Drittanbieter-Apps mit Festplattenvollzugriff, Bildschirmaufnahme, Bedienungshilfen oder Eingabeüberwachung.", .ko: "전체 디스크 접근·화면 기록·손쉬운 사용·입력 모니터링 권한을 가진 서드파티 앱 목록입니다.", .fr: "Apps tierces ayant accès au disque, à l'écran, à l'accessibilité ou aux frappes."],
            "risk.tcc.fda": [.en: "Full Disk Access", .zhHans: "完全磁盘访问", .zhHant: "完整磁碟存取", .ja: "フルディスクアクセス", .de: "Festplattenvollzugriff", .ko: "전체 디스크 접근", .fr: "Accès complet au disque"],
            "risk.tcc.screen": [.en: "Screen Recording", .zhHans: "屏幕录制", .zhHant: "螢幕錄製", .ja: "画面収録", .de: "Bildschirmaufnahme", .ko: "화면 기록", .fr: "Enregistrement écran"],
            "risk.tcc.accessibility": [.en: "Accessibility", .zhHans: "辅助功能控制", .zhHant: "輔助使用", .ja: "アクセシビリティ", .de: "Bedienungshilfen", .ko: "손쉬운 사용", .fr: "Accessibilité"],
            "risk.tcc.input": [.en: "Input Monitoring", .zhHans: "输入监控（键盘监听）", .zhHant: "輸入監控", .ja: "入力監視", .de: "Eingabeüberwachung", .ko: "입력 모니터링", .fr: "Surveillance de l'entrée"],
            "risk.intel.dbTitle": [.en: "Malware Signature Databases", .zhHans: "权威恶意软件特征库（可一键更新）", .zhHant: "權威惡意軟體特徵庫（可一鍵更新）", .ja: "マルウェア定義データベース", .de: "Malware-Signaturdatenbanken", .ko: "악성코드 시그니처 데이터베이스", .fr: "Bases de signatures malwares"],
            "risk.intel.updateBtn": [.en: "Update Signatures", .zhHans: "更新特征库", .zhHant: "更新特徵庫", .ja: "定義を更新", .de: "Signaturen aktualisieren", .ko: "특징 DB 업데이트", .fr: "Mettre à jour"],
            "risk.intel.updating": [.en: "Updating DB...", .zhHans: "正在拉取最新库...", .zhHant: "正在更新特徵庫...", .ja: "更新中...", .de: "Aktualisiere...", .ko: "업데이트 중...", .fr: "Mise à jour..."],
            "risk.intel.configKeys": [.en: "Intel API Keys", .zhHans: "配置情报 Key", .zhHant: "設定情報 Key", .ja: "API キー設定", .de: "API-Schlüssel", .ko: "인텔 API 키", .fr: "Clés API"],
            "risk.intel.builtinLocal": [.en: "Local Apple Engine", .zhHans: "系统内置权威规则", .zhHant: "系統內建權威規則", .ja: "Apple 標準ルール", .de: "Apple-Standard", .ko: "Apple 기본 엔진", .fr: "Moteur Apple"],
            "risk.intel.rulesUnit": [.en: "Rules", .zhHans: "条 YARA 规则", .zhHant: "條 YARA 規則", .ja: "件のルール", .de: "Regeln", .ko: "개 규칙", .fr: "règles"],
            "risk.intel.familiesUnit": [.en: "IOC Families", .zhHans: "类内置家族", .zhHant: "類內建家族", .ja: "種の内蔵定義", .de: "IOC-Familien", .ko: "종 내장 특징", .fr: "familles IOC"],
            "risk.intel.clickUpdateFree": [.en: "Free · Click Update to sync 49 macOS rules", .zhHans: "免费免 Key · 点「更新特征库」拉取 49 组官方规则", .zhHant: "免費免 Key · 點更新拉取官方 macOS 規則", .ja: "無料・キー不要 · 更新で公式ルールを取得", .de: "Kostenlos · Jetzt 49 macOS-Regeln laden", .ko: "무료·키 불필요 · 업데이트 클릭해 동기화", .fr: "Gratuit · Cliquez pour synchroniser 49 règles"],
            "risk.intel.apiReady": [.en: "Live SHA-256 Intel Ready", .zhHans: "在线 SHA-256 查毒已就绪", .zhHant: "線上 SHA-256 查毒就緒", .ja: "オンライン照会準備完了", .de: "Live-Hash-Prüfung bereit", .ko: "실시간 SHA-256 조회 준비됨", .fr: "Vérification SHA-256 prête"],
            "risk.intel.hashOnlyOptional": [.en: "Hash-only · Optional Key in Settings", .zhHans: "仅传哈希不传文件 · 可在设置选填 Key", .zhHant: "僅傳雜湊不傳檔 · 設定可選填 Key", .ja: "ハッシュのみ送信 · 設定でキー任意登録", .de: "Nur Hash · Optionaler Key in Einstellungen", .ko: "해시만 전송 · 설정에서 키 선택 입력", .fr: "Hash seul · Clé optionnelle dans Réglages"],
            "risk.intel.bazaarKeyHint": [.en: "Add free auth.abuse.ch key in Settings to sync MalwareBazaar hashes", .zhHans: "在设置填入免费 auth.abuse.ch Auth-Key 即可同步 MalwareBazaar 哈希库", .zhHant: "在設定填入免費 Auth-Key 即可同步 MalwareBazaar", .ja: "設定で無料 Auth-Key を登録すると MalwareBazaar を同期可能", .de: "Kostenlosen auth.abuse.ch Key in Einstellungen eintragen", .ko: "설정에서 무료 Auth-Key 입력 시 MalwareBazaar 동기화 가능", .fr: "Ajoutez une clé auth.abuse.ch gratuite dans Réglages"],
            "risk.intel.updateDone": [.en: "Updated %d Elastic YARA files (%d rules) · %d MalwareBazaar hashes", .zhHans: "特征库更新完成：拉取 %d 个 Elastic YARA 文件（%d 条规则）· %d 条 MalwareBazaar 哈希", .zhHant: "更新完成：%d 個 Elastic YARA（%d 條規則）· %d 條雜湊", .ja: "更新完了：%d 個の Elastic YARA（%d ルール）・%d 件のハッシュ", .de: "Aktualisiert: %d Elastic-Dateien (%d Regeln) · %d Hashes", .ko: "업데이트 완료: Elastic %d파일 (%d규칙) · %d 해시", .fr: "Mis à jour : %d fichiers Elastic (%d règles) · %d hashes"],
            "risk.intel.checkHash": [.en: "SHA-256", .zhHans: "查 SHA-256", .zhHant: "查 SHA-256", .ja: "SHA-256 照会", .de: "SHA-256", .ko: "SHA-256 조회", .fr: "SHA-256"],
            "risk.intel.hashOnlyTip": [.en: "Computes local SHA-256 hash only — never uploads file contents.", .zhHans: "仅在本地计算 SHA-256 哈希并查询情报库，绝不上传任何文件本体。", .zhHant: "僅於本機計算 SHA-256 雜湊查詢，絕不上傳檔案本體。", .ja: "ローカルで SHA-256 のみ算出し、ファイル本体は一切送信しません。", .de: "Berechnet nur lokalen SHA-256-Hash — lädt niemals Dateien hoch.", .ko: "로컬에서 SHA-256 해시만 계산하며 파일 본체는 절대 업로드하지 않습니다.", .fr: "Calcule uniquement le SHA-256 local — n'envoie jamais le fichier."],
            "risk.intel.sheetTitle": [.en: "SHA-256 Threat Intelligence Lookup", .zhHans: "SHA-256 威胁情报与特征库查毒", .zhHant: "SHA-256 威脅情報查毒", .ja: "SHA-256 脅威インテリジェンス照会", .de: "SHA-256 Bedrohungsprüfung", .ko: "SHA-256 위협 인텔리전스 조회", .fr: "Vérification SHA-256"],
            "risk.intel.hashing": [.en: "Computing SHA-256 & scanning YARA / threat feeds...", .zhHans: "正在计算本地 SHA-256 并比对 YARA 规则与情报库...", .zhHant: "正在計算 SHA-256 並比對特徵庫...", .ja: "SHA-256 計算および YARA・脅威DB照会中...", .de: "Berechne SHA-256 & prüfe YARA / Feeds...", .ko: "SHA-256 계산 및 YARA/위협 DB 조회 중...", .fr: "Calcul SHA-256 et analyse YARA..."],
            "risk.intel.verdictHit": [.en: "Threat Indicator Matched!", .zhHans: "命中已知恶意特征或情报库！", .zhHant: "命中已知惡意特徵！", .ja: "既知のマルウェア特徴に一致！", .de: "Bedrohungssignatur erkannt!", .ko: "알려진 악성 특징이 감지됨!", .fr: "Signature malveillante détectée !"],
            "risk.intel.verdictClean": [.en: "No Malware Match Found", .zhHans: "未命中已知恶意特征库", .zhHant: "未命中已知惡意特徵庫", .ja: "既知のマルウェア特徴に不一致", .de: "Keine Malware-Signatur gefunden", .ko: "알려진 악성코드와 일치하지 않음", .fr: "Aucune signature malveillante trouvée"],
            "risk.intel.clean": [.en: "Clean", .zhHans: "未命中", .zhHant: "未命中", .ja: "検出なし", .de: "Unauffällig", .ko: "정상", .fr: "Sain"],
            "risk.intel.cleanNotFound": [.en: "Not in malware DB", .zhHans: "恶意库无记录", .zhHant: "惡意庫無記錄", .ja: "悪性DBに記録なし", .de: "Nicht in Malware-DB", .ko: "악성 DB에 없음", .fr: "Absent de la base"],
            "risk.intel.notConfigured": [.en: "API Key not set", .zhHans: "未配置 Key（可选）", .zhHant: "未設定 Key", .ja: "API キー未設定", .de: "Kein Key gesetzt", .ko: "API 키 미설정", .fr: "Clé non configurée"],
            "risk.intel.fileMissing": [.en: "Target file not found: %@", .zhHans: "目标可执行文件不存在：%@", .zhHant: "目標檔案不存在：%@", .ja: "対象ファイルが見つかりません：%@", .de: "Datei nicht gefunden: %@", .ko: "대상 파일을 찾을 수 없음: %@", .fr: "Fichier introuvable : %@"],
            "risk.deep.btn": [.en: "Deep Malware Scan", .zhHans: "深度病毒查杀", .zhHant: "深度病毒查殺", .ja: "ディープウイルス検査", .de: "Tiefen-Malware-Scan", .ko: "정밀 악성코드 검사", .fr: "Scan antiviral profond"],
            "risk.deep.cancelBtn": [.en: "Cancel Scan", .zhHans: "取消查杀", .zhHant: "取消查殺", .ja: "スキャン中止", .de: "Scan abbrechen", .ko: "검사 취소", .fr: "Annuler le scan"],
            "risk.deep.syncingYara": [.en: "Syncing 49 Elastic macOS YARA rules before scanning...", .zhHans: "首次深度查杀：正在自动同步 49 组 Elastic macOS YARA 特征库...", .zhHant: "正在自動同步 Elastic macOS YARA 特徵庫...", .ja: "Elastic macOS YARA ルールを自動同期中...", .de: "Synchronisiere Elastic macOS YARA-Regeln...", .ko: "Elastic macOS YARA 규칙 자동 동기화 중...", .fr: "Synchronisation des règles YARA Elastic..."],
            "risk.deep.collecting": [.en: "Collecting active processes, startup items, /Applications & ~/Downloads...", .zhHans: "正在采集活跃进程、启动项、/Applications 主程序与 ~/Downloads 可执行文件...", .zhHant: "正在採集活躍程序、啟動項、應用程式與下載目錄目標...", .ja: "実行中プロセス・起動項目・アプリ・ダウンロードを収集中...", .de: "Sammle Prozesse, Autostart, /Applications & ~/Downloads...", .ko: "실행 프로세스, 시작 항목, 응용 프로그램 및 다운로드 수집 중...", .fr: "Collecte des processus, démarrage, apps et téléchargements..."],
            "risk.deep.scanningPhase": [.en: "Deep Malware Scan Running (YARA + IOC + SHA-256)", .zhHans: "深度病毒查杀进行中（Elastic YARA + 内置 IOC + SHA-256）", .zhHant: "深度病毒查殺進行中（YARA + IOC + SHA-256）", .ja: "ディープウイルス検査を実行中（YARA + IOC + SHA-256）", .de: "Tiefenscan läuft (YARA + IOC + SHA-256)", .ko: "정밀 악성코드 검사 중 (YARA + IOC + SHA-256)", .fr: "Scan profond en cours (YARA + IOC + SHA-256)"],
            "risk.deep.scopeProc": [.en: "Active Processes", .zhHans: "活跃进程", .zhHant: "活躍程序", .ja: "実行中プロセス", .de: "Aktive Prozesse", .ko: "실행 프로세스", .fr: "Processus"],
            "risk.deep.scopeStartup": [.en: "Startup Items", .zhHans: "开机启动项", .zhHant: "開機啟動項", .ja: "起動項目", .de: "Autostart", .ko: "시작 항목", .fr: "Démarrage"],
            "risk.deep.scopeApps": [.en: "Applications", .zhHans: "应用主程序", .zhHant: "應用主程式", .ja: "アプリケーション", .de: "Programme", .ko: "응용 프로그램", .fr: "Applications"],
            "risk.deep.scopeDownloads": [.en: "Downloads", .zhHans: "下载目录", .zhHant: "下載目錄", .ja: "ダウンロード", .de: "Downloads", .ko: "다운로드", .fr: "Téléchargements"],
            "risk.deep.currentFile": [.en: "Scanning: %@", .zhHans: "正在扫描：%@", .zhHant: "正在掃描：%@", .ja: "スキャン中：%@", .de: "Prüfe: %@", .ko: "검사 중: %@", .fr: "Analyse : %@"],
            "risk.deep.progressCount": [.en: "%d / %d files · %.1fs", .zhHans: "已扫 %d / %d 个目标 · 耗时 %.1fs", .zhHant: "已掃 %d / %d 個目標 · %.1fs", .ja: "%d / %d 件完了 · %.1f秒", .de: "%d / %d Dateien · %.1fs", .ko: "%d / %d개 검사 · %.1f초", .fr: "%d / %d fichiers · %.1fs"],
            "risk.deep.doneTitle": [.en: "Deep Malware Scan Complete", .zhHans: "深度病毒查杀已完成", .zhHant: "深度病毒查殺已完成", .ja: "ディープウイルス検査完了", .de: "Tiefenscan abgeschlossen", .ko: "정밀 악성코드 검사 완료", .fr: "Scan antiviral profond terminé"],
            "risk.deep.cancelledTitle": [.en: "Deep Malware Scan Cancelled", .zhHans: "已取消深度病毒查杀", .zhHant: "已取消深度病毒查殺", .ja: "ディープウイルス検査を中止しました", .de: "Tiefenscan abgebrochen", .ko: "정밀 악성코드 검사가 취소됨", .fr: "Scan profond annulé"],
            "risk.deep.cleanBanner": [.en: "No known malware signatures matched across all scanned targets.", .zhHans: "全部扫描目标均未命中任何已知恶意软件特征（YARA / IOC / SHA-256）。", .zhHant: "所有掃描目標均未命中任何已知惡意軟體特徵。", .ja: "すべての対象で既知のマルウェア特徴は検出されませんでした。", .de: "Keine bekannten Malware-Signaturen in den geprüften Zielen gefunden.", .ko: "검사한 모든 대상에서 알려진 악성코드 특징이 발견되지 않았습니다.", .fr: "Aucune signature malveillante détectée parmi les cibles analysées."],
            "risk.deep.hitsBanner": [.en: "Detected %d suspicious target(s) — verify SHA-256 or ask AI immediately", .zhHans: "检出 %d 个疑似恶意目标 — 建议立即点击「查 SHA-256」或「问 AI」复核", .zhHant: "檢出 %d 個疑似惡意目標 — 建議立即核查 SHA-256 或問 AI", .ja: "%d 件の不審なファイルを検出 — SHA-256 照会または AI に確認してください", .de: "%d verdächtige Funde — bitte SHA-256 prüfen oder KI fragen", .ko: "%d개의 의심 항목 발견 — 즉시 SHA-256 조회 또는 AI 확인 권장", .fr: "%d cible(s) suspecte(s) détectée(s) — vérifiez SHA-256 ou demandez à l'IA"],
            "risk.deep.summaryMeta": [.en: "Scanned %d files in %.1fs · %d YARA rules · %d hashes", .zhHans: "共深度扫描 %d 个目标（耗时 %.1fs）· %d 条 Elastic YARA 规则 · %d 条恶意哈希", .zhHant: "共掃描 %d 個目標（%.1fs）· %d 條 YARA 規則 · %d 條雜湊", .ja: "%d 件を %.1f 秒で検査 · YARA %d ルール · %d ハッシュ", .de: "%d Dateien in %.1fs geprüft · %d YARA-Regeln · %d Hashes", .ko: "%d개 파일 검사 (%.1f초) · YARA %d규칙 · %d 해시", .fr: "%d fichiers en %.1fs · %d règles YARA · %d hashes"],
            "risk.deep.toastClean": [.en: "Deep scan finished: %d files clean (%.1fs)", .zhHans: "深度病毒查杀完成：已扫 %d 个目标，全部安全（耗时 %.1fs）", .zhHant: "深度查殺完成：%d 個目標全部安全（%.1fs）", .ja: "ディープ検査完了：%d 件すべて安全（%.1f秒）", .de: "Tiefenscan fertig: %d Dateien sauber (%.1fs)", .ko: "정밀 검사 완료: %d개 모두 안전 (%.1f초)", .fr: "Scan profond terminé : %d fichiers sains (%.1fs)"],
            "risk.deep.toastHits": [.en: "Deep scan found %d threat match(es) across %d files", .zhHans: "深度病毒查杀完成：检出 %d 个命中项（共扫描 %d 个目标）！", .zhHant: "深度查殺完成：檢出 %d 個命中項（共掃描 %d 個目標）！", .ja: "ディープ検査：%d 件の脅威を検出（全 %d 件スキャン）！", .de: "Tiefenscan: %d Funde in %d Dateien!", .ko: "정밀 검사: %d건의 위협 탐지 (총 %d개 검사)!", .fr: "Scan profond : %d détection(s) sur %d fichiers !"],
            "common.copy": [.en: "Copy", .zhHans: "复制", .zhHant: "複製", .ja: "コピー", .de: "Kopieren", .ko: "복사", .fr: "Copier"],
            "common.confirm": [.en: "Confirm", .zhHans: "确认执行", .zhHant: "確認執行", .ja: "実行する", .de: "Bestätigen", .ko: "확인", .fr: "Confirmer"],
            "ai.askSafeTitle": [.en: "Ask AI about this permission", .zhHans: "问 AI 该权限是否安全", .zhHant: "問 AI 該權限是否安全", .ja: "この権限の安全性を AI に確認", .de: "KI zur Sicherheit dieser Berechtigung fragen", .ko: "이 권한이 안전한지 AI에게 묻기", .fr: "Demander à l'IA si cette permission est sûre"],
            "common.collapse": [.en: "Collapse", .zhHans: "收起", .zhHant: "收合", .ja: "折りたたむ", .de: "Einklappen", .ko: "접기", .fr: "Réduire"],
            "common.expand": [.en: "Expand", .zhHans: "展开", .zhHant: "展開", .ja: "展開", .de: "Ausklappen", .ko: "펼치기", .fr: "Déplier"],
            "set.intelCard": [.en: "Threat Intelligence & Malware Signatures", .zhHans: "威胁情报与第三方恶意特征库", .zhHant: "威脅情報與第三方特徵庫", .ja: "脅威インテリジェンス・定義DB", .de: "Bedrohungsdatenbanken & Signaturen", .ko: "위협 인텔리전스 및 악성코드 DB", .fr: "Renseignement & Signatures Malwares"],
            "set.intelSub": [.en: "Elastic macOS YARA rules update free with zero key. Optionally add free MalwareBazaar / VirusTotal keys for live SHA-256 lookup (hash only, files are never uploaded).", .zhHans: "Elastic 官方 49 组 macOS YARA 特征库可免费零 Key 直接更新；下方可选填免费的 MalwareBazaar Auth-Key 与 VirusTotal API Key，仅上传 SHA-256 哈希查毒，绝不上传文件本体。", .zhHant: "Elastic 官方 macOS YARA 規則免費零 Key 更新；下方可選填免費 MalwareBazaar 與 VirusTotal Key，僅傳雜湊不傳檔。", .ja: "Elastic macOS YARA ルールはキー不要で無料更新できます。任意で MalwareBazaar / VirusTotal キーを登録するとハッシュ照会が可能です。", .de: "Elastic macOS YARA-Regeln sind kostenlos ohne Key. Optional MalwareBazaar/VirusTotal Keys für reine SHA-256-Abfragen hinzufügen.", .ko: "Elastic macOS YARA 규칙은 키 없이 무료로 업데이트됩니다. 선택적으로 무료 키를 입력해 해시 조회를 활성화할 수 있습니다.", .fr: "Les règles YARA Elastic se mettent à jour gratuitement sans clé. Ajoutez en option vos clés MalwareBazaar / VirusTotal (hash seul)."],
            "set.intelBazaarPlaceholder": [.en: "Optional free Auth-Key from auth.abuse.ch", .zhHans: "选填：在 auth.abuse.ch 免费获取的 Auth-Key", .zhHant: "選填：auth.abuse.ch 免費 Auth-Key", .ja: "任意：auth.abuse.ch の無料 Auth-Key", .de: "Optional: kostenloser Auth-Key von auth.abuse.ch", .ko: "선택: auth.abuse.ch 무료 Auth-Key", .fr: "Optionnel : Auth-Key gratuit sur auth.abuse.ch"],
            "set.intelVTPlaceholder": [.en: "Optional free API Key from virustotal.com (500/day)", .zhHans: "选填：VirusTotal 免费 API Key（每日 500 次哈希查询）", .zhHant: "選填：VirusTotal 免費 API Key", .ja: "任意：VirusTotal 無料 API キー", .de: "Optional: kostenloser VirusTotal API-Key", .ko: "선택: VirusTotal 무료 API 키", .fr: "Optionnel : clé API VirusTotal gratuite"],
            "set.intelStatus": [.en: "Cached: %d Elastic YARA rules · %d malware SHA-256 hashes", .zhHans: "本地已缓存：%d 条 Elastic YARA 规则 · %d 条恶意 SHA-256 哈希", .zhHant: "本機已快取：%d 條 Elastic 規則 · %d 條惡意雜湊", .ja: "ローカル保存済：%d ルール · %d ハッシュ", .de: "Lokal gespeichert: %d YARA-Regeln · %d Hashes", .ko: "로컬 캐시: %d개 YARA 규칙 · %d개 악성 해시", .fr: "En cache : %d règles YARA · %d hashes"],
            "risk.gotoPorts": [.en: "Open Port Manager →", .zhHans: "去端口排查 →", .zhHant: "前往連接埠 →", .ja: "ポート監視を開く →", .de: "Zu Ports →", .ko: "포트 점유로 →", .fr: "Voir Ports →"],
            "risk.port.highTitle": [.en: "High Intrusion Risk: Port %d (%@) Exposed on All Interfaces", .zhHans: "高危易入侵端口：%d（%@）对全网段暴露", .zhHant: "高危易入侵埠：%d（%@）對全網段暴露", .ja: "侵入リスク高：ポート %d（%@）が全公開中", .de: "Hohes Risiko: Port %d (%@) öffentlich erreichbar", .ko: "침입 위험 높음: 포트 %d (%@) 전체 대역 노출", .fr: "Risque élevé : port %d (%@) exposé sur toutes les interfaces"],
            "risk.port.medTitle": [.en: "Network Exposed Port: %d (%@) Open to LAN/Wi-Fi", .zhHans: "局域网可访问暴露端口：%d（%@）", .zhHant: "區域網路可存取暴露埠：%d（%@）", .ja: "ネットワーク公開ポート：%d（%@）", .de: "Offener Netzwerk-Port: %d (%@)", .ko: "네트워크 노출 포트: %d (%@)", .fr: "Port exposé sur le réseau : %d (%@)"],
            "risk.port.otherExposedTitle": [.en: "%d Other App Port(s) Listening on All Network Interfaces", .zhHans: "检测到 %d 个其他应用端口对局域网/全网段开放", .zhHant: "偵測到 %d 個其他應用埠對全網段開放", .ja: "他に %d 件のアプリポートが外部ネットワークに公開中", .de: "%d weitere App-Ports auf allen Schnittstellen offen", .ko: "기타 %d개 앱 포트가 전체 네트워크에 열려 있음", .fr: "%d autre(s) port(s) d'app ouvert(s) sur le réseau"],
            "risk.port.intrusionAdvice": [.en: "Bind service to 127.0.0.1 (localhost only), close unused ports in Port Manager, and keep macOS Firewall enabled on public Wi-Fi.", .zhHans: "建议改为仅监听 127.0.0.1（本机访问），或在「端口占用」中关闭不需要的服务，公共 Wi-Fi 下务必开启防火墙防入侵。", .zhHant: "建議改為僅監聽 127.0.0.1 或在「連接埠」頁關閉，公用網路務必開啟防火牆。", .ja: "127.0.0.1 のみに限定するかポート管理で停止し、公衆 Wi-Fi ではファイアウォールを有効にしてください。", .de: "Auf 127.0.0.1 beschränken oder im Port-Manager schließen; im öffentlichen WLAN Firewall aktivieren.", .ko: "127.0.0.1로만 바인딩하거나 포트 관리에서 종료하고, 공용 Wi-Fi에서는 방화벽을 켜두세요.", .fr: "Limitez à 127.0.0.1 ou fermez le port dans Gestionnaire de ports ; gardez le pare-feu actif."],
            "risk.port.firewallOffNote": [.en: "macOS Firewall is OFF!", .zhHans: "当前未开启防火墙，外部可直接连入！", .zhHant: "未開啟防火牆，外部可直接連入！", .ja: "ファイアウォール無効中！", .de: "Firewall ist AUS!", .ko: "방화벽이 꺼져 있습니다!", .fr: "Pare-feu désactivé !"],
            "risk.wl.addBtn": [.en: "Trust / Whitelist", .zhHans: "加白名单", .zhHant: "加白名單", .ja: "ホワイトリスト", .de: "Vertrauen", .ko: "화이트리스트", .fr: "Liste blanche"],
            "risk.wl.badgeCount": [.en: "Whitelisted (%d)", .zhHans: "已信任白名单 (%d)", .zhHant: "已信任白名單 (%d)", .ja: "ホワイトリスト (%d)", .de: "Vertrauensliste (%d)", .ko: "신뢰 목록 (%d)", .fr: "Liste blanche (%d)"],
            "risk.wl.sectionTitle": [.en: "Trusted Whitelist (Excluded from Alerts & Score)", .zhHans: "已信任白名单（已标记用途，后续扫描不再告警扣分）", .zhHant: "已信任白名單（後續掃描不再告警扣分）", .ja: "ホワイトリスト済み項目（警告・減点の対象外）", .de: "Vertrauensliste (von Warnungen ausgeschlossen)", .ko: "신뢰 화이트리스트 (향후 경고 및 감점 제외)", .fr: "Éléments approuvés (exclus des alertes)"],
            "risk.wl.trustedTag": [.en: "Trusted", .zhHans: "已信任", .zhHant: "已信任", .ja: "信頼済", .de: "Vertraut", .ko: "신뢰됨", .fr: "Approuvé"],
            "risk.wl.editNoteBtn": [.en: "Edit Note", .zhHans: "改备注", .zhHant: "改備註", .ja: "メモ編集", .de: "Notiz", .ko: "메모 수정", .fr: "Modifier"],
            "risk.wl.removeBtn": [.en: "Remove", .zhHans: "移出", .zhHant: "移出", .ja: "解除", .de: "Entfernen", .ko: "제거", .fr: "Retirer"],
            "risk.wl.sheetTitle": [.en: "Add to Trusted Whitelist", .zhHans: "加入风险白名单并标记用途", .zhHant: "加入風險白名單並標記用途", .ja: "ホワイトリストに追加してメモを登録", .de: "Zur Vertrauensliste hinzufügen", .ko: "신뢰 화이트리스트에 추가", .fr: "Ajouter à la liste blanche"],
            "risk.wl.sheetEditTitle": [.en: "Edit Whitelist Purpose Note", .zhHans: "修改白名单用途备注", .zhHant: "修改白名單用途備註", .ja: "用途メモを編集", .de: "Verwendungszweck bearbeiten", .ko: "용도 메모 수정", .fr: "Modifier la note d'usage"],
            "risk.wl.sheetSub": [.en: "Whitelisted items won't alert again or lower your Security Score. You can remove them anytime.", .zhHans: "加入后以后全面风险检测不再对此项告警和扣分，随时可在白名单中查看或移出。", .zhHant: "加入後不再告警與扣分，隨時可移出白名單。", .ja: "登録すると今後の診断で警告・減点されなくなります（いつでも解除可能）。", .de: "Wird künftig nicht mehr gemeldet oder abgezogen (jederzeit widerrufbar).", .ko: "등록하면 이후 검사에서 경고 및 감점되지 않으며 언제든 해제할 수 있습니다.", .fr: "Cet élément ne déclenchera plus d'alerte (révocable à tout moment)."],
            "risk.wl.noteLabel": [.en: "What is this used for? (Optional note)", .zhHans: "标记用途备注（选填，方便以后一眼认出）", .zhHant: "標記用途備註（選填）", .ja: "用途メモ（任意）", .de: "Wofür wird dies verwendet? (Optional)", .ko: "용도 메모 (선택 사항)", .fr: "À quoi sert cet élément ? (Optionnel)"],
            "risk.wl.notePlaceholder": [.en: "e.g. Company printer login script — verified safe", .zhHans: "例如：公司打印驱动登录脚本 / 自用工具，已确认安全", .zhHant: "例如：公司工具腳本，已確認安全", .ja: "例：社内ツール起動スクリプト（確認済）", .de: "z. B. Firmentreiber-Skript — als sicher bestätigt", .ko: "예: 회사 프린터 로그인 스크립트 (안전 확인됨)", .fr: "ex. Script d'outil interne vérifié"],
            "risk.wl.presetOffice": [.en: "Work / Office Tool", .zhHans: "公司/办公软件", .zhHant: "公司/辦公軟體", .ja: "業務・社内ツール", .de: "Arbeits-Tool", .ko: "업무/회사 도구", .fr: "Outil pro"],
            "risk.wl.presetDev": [.en: "Dev Tool", .zhHans: "自用开发工具", .zhHant: "自用開發工具", .ja: "開発ツール", .de: "Entwickler-Tool", .ko: "개발 도구", .fr: "Outil dév"],
            "risk.wl.presetDriver": [.en: "Hardware Driver", .zhHans: "外设/打印驱动", .zhHant: "硬體驅動", .ja: "周辺機器ドライバ", .de: "Gerätetreiber", .ko: "장치 드라이버", .fr: "Pilote matériel"],
            "risk.wl.presetScript": [.en: "Trusted Script", .zhHans: "已知安全脚本", .zhHant: "已知安全腳本", .ja: "確認済スクリプト", .de: "Sicheres Skript", .ko: "안전 확인 스크립트", .fr: "Script sûr"],
            "risk.wl.confirmAddBtn": [.en: "Trust & Ignore Alerts", .zhHans: "加入白名单并忽略提醒", .zhHant: "加入白名單並忽略提醒", .ja: "ホワイトリストに追加", .de: "Vertrauen & ignorieren", .ko: "화이트리스트 추가", .fr: "Approuver et ignorer"],
            "risk.wl.addedToast": [.en: "Whitelisted: %@", .zhHans: "已加入白名单：%@", .zhHant: "已加入白名單：%@", .ja: "ホワイトリストに追加：%@", .de: "Auf Vertrauensliste: %@", .ko: "화이트리스트 추가됨: %@", .fr: "Ajouté à la liste blanche : %@"],
            "risk.wl.noteUpdatedToast": [.en: "Whitelist note updated", .zhHans: "白名单用途备注已更新", .zhHant: "備註已更新", .ja: "メモを更新しました", .de: "Notiz aktualisiert", .ko: "메모가 업데이트되었습니다", .fr: "Note mise à jour"],
            "risk.wl.removedToast": [.en: "Removed from whitelist: %@", .zhHans: "已移出白名单：%@", .zhHant: "已移出白名單：%@", .ja: "ホワイトリストから解除：%@", .de: "Aus Vertrauensliste entfernt: %@", .ko: "화이트리스트에서 제거됨: %@", .fr: "Retiré de la liste blanche : %@"],
            "common.save": [.en: "Save", .zhHans: "保存", .zhHant: "儲存", .ja: "保存", .de: "Speichern", .ko: "저장", .fr: "Enregistrer"],
            "risk.exportBtn": [.en: "Export Report", .zhHans: "导出报告", .zhHant: "匯出報告", .ja: "レポート出力", .de: "Bericht exportieren", .ko: "리포트 내보내기", .fr: "Exporter rapport"],
            "risk.exportPanelTitle": [.en: "Export PopMac Security Audit Report (.md)", .zhHans: "导出 PopMac 安全体检报告（Markdown）", .zhHant: "匯出 PopMac 安全體檢報告（Markdown）", .ja: "PopMac セキュリティ診断レポートを保存 (.md)", .de: "PopMac Sicherheitsbericht exportieren (.md)", .ko: "PopMac 보안 진단 리포트 내보내기 (.md)", .fr: "Exporter le rapport d'audit PopMac (.md)"],
            "risk.exportDoneToast": [.en: "Security report exported: %@", .zhHans: "安全体检报告已导出：%@", .zhHant: "安全報告已匯出：%@", .ja: "セキュリティレポートを保存しました：%@", .de: "Sicherheitsbericht gespeichert: %@", .ko: "보안 리포트 저장 완료: %@", .fr: "Rapport exporté : %@"],
            "risk.sev.high": [.en: "High", .zhHans: "高危", .zhHant: "高危", .ja: "高", .de: "Hoch", .ko: "고위험", .fr: "Élevé"],
            "risk.sev.medium": [.en: "Warning", .zhHans: "注意", .zhHant: "注意", .ja: "注意", .de: "Warnung", .ko: "주의", .fr: "Attention"],
            "risk.sev.low": [.en: "Info", .zhHans: "提示", .zhHant: "提示", .ja: "情報", .de: "Info", .ko: "참고", .fr: "Info"],
            "risk.sev.safe": [.en: "Safe", .zhHans: "安全", .zhHant: "安全", .ja: "安全", .de: "Sicher", .ko: "안전", .fr: "Sûr"],
            "risk.base.enabled": [.en: "Enabled", .zhHans: "已开启", .zhHant: "已開啟", .ja: "有効", .de: "Aktiv", .ko: "활성화됨", .fr: "Activé"],
            "risk.base.disabled": [.en: "Disabled", .zhHans: "未开启", .zhHant: "未開啟", .ja: "無効", .de: "Deaktiviert", .ko: "비활성화", .fr: "Désactivé"],
            "risk.base.encrypted": [.en: "Encrypted", .zhHans: "已加密", .zhHant: "已加密", .ja: "暗号化済", .de: "Verschlüsselt", .ko: "암호화됨", .fr: "Chiffré"],
            "risk.base.installed": [.en: "Installed", .zhHans: "已安装", .zhHant: "已安裝", .ja: "導入済", .de: "Installiert", .ko: "설치됨", .fr: "Installé"],
            "risk.base.sipTitle": [.en: "System Integrity (SIP)", .zhHans: "系统完整性保护 (SIP)", .zhHant: "系統完整性保護 (SIP)", .ja: "システム整合性保護 (SIP)", .de: "Systemintegrität (SIP)", .ko: "시스템 무결성 보호 (SIP)", .fr: "Intégrité système (SIP)"],
            "risk.base.sipOn": [.en: "Core macOS directories and kernel are protected by Apple SIP.", .zhHans: "系统关键目录与内核受 Apple SIP 保护", .zhHant: "系統關鍵目錄與核心受 Apple SIP 保護", .ja: "主要システム領域とカーネルは SIP で保護されています", .de: "Systemverzeichnisse und Kernel sind durch SIP geschützt", .ko: "핵심 시스템 디렉터리와 커널이 Apple SIP로 보호됩니다", .fr: "Le noyau et les dossiers système sont protégés par SIP"],
            "risk.base.sipOff": [.en: "SIP is disabled; core system directories can be modified.", .zhHans: "SIP 已关闭，系统目录存在被篡改风险", .zhHant: "SIP 已關閉，系統目錄存在被竄改風險", .ja: "SIP が無効です。システム改ざんリスクがあります", .de: "SIP ist deaktiviert; Systemdateien sind ungeschützt", .ko: "SIP가 꺼져 있어 시스템 변조 위험이 있습니다", .fr: "SIP est désactivé ; risque de modification du système"],
            "risk.base.gkTitle": [.en: "Gatekeeper", .zhHans: "Gatekeeper 应用防护", .zhHant: "Gatekeeper 應用防護", .ja: "Gatekeeper アプリ保護", .de: "Gatekeeper App-Schutz", .ko: "Gatekeeper 앱 보호", .fr: "Gatekeeper"],
            "risk.base.gkOn": [.en: "Verifies developer signatures before launching apps.", .zhHans: "已开启未知来源应用签名校验", .zhHant: "已開啟未知來源應用簽章校驗", .ja: "アプリ実行前の開発元署名チェックが有効です", .de: "Prüft Entwickler-Signaturen vor dem Starten von Apps", .ko: "알 수 없는 앱 실행 전 서명 검증이 켜져 있습니다", .fr: "Vérifie la signature des apps avant exécution"],
            "risk.base.gkOff": [.en: "Gatekeeper is off; unverified binaries can run freely.", .zhHans: "允许任意来源应用执行，存在恶意软件风险", .zhHant: "允許任意來源應用執行，存在惡意軟體風險", .ja: "未署名アプリが制限なく実行可能な状態です", .de: "Ungeprüfte Apps können ohne Warnung gestartet werden", .ko: "미검증 앱이 제한 없이 실행될 수 있습니다", .fr: "Les apps non vérifiées peuvent s'exécuter librement"],
            "risk.base.fvTitle": [.en: "FileVault Encryption", .zhHans: "FileVault 磁盘加密", .zhHant: "FileVault 磁碟加密", .ja: "FileVault ディスク暗号化", .de: "FileVault Verschlüsselung", .ko: "FileVault 디스크 암호화", .fr: "Chiffrement FileVault"],
            "risk.base.fvOn": [.en: "Startup volume is encrypted at rest.", .zhHans: "启动磁盘已启用全盘加密保护", .zhHant: "啟動磁碟已啟用全碟加密保護", .ja: "起動ディスクは暗号化で保護されています", .de: "Startvolume ist vollständig verschlüsselt", .ko: "시동 디스크가 전체 암호화로 보호됩니다", .fr: "Le volume de démarrage est chiffré"],
            "risk.base.fvOff": [.en: "Enable FileVault to protect local files if your Mac is lost.", .zhHans: "建议开启以防设备遗失导致本地数据泄露", .zhHant: "建議開啟以防裝置遺失導致資料外洩", .ja: "紛失時のデータ漏洩防止のため有効化を推奨します", .de: "Zum Schutz bei Verlust empfohlen", .ko: "분실 시 데이터 유출 방지를 위해 활성화를 권장합니다", .fr: "Recommandé pour protéger vos données en cas de perte"],
            "risk.base.fwTitle": [.en: "Application Firewall", .zhHans: "macOS 应用防火墙", .zhHant: "macOS 應用防火牆", .ja: "macOS ファイアウォール", .de: "macOS Firewall", .ko: "macOS 방화벽", .fr: "Pare-feu macOS"],
            "risk.base.fwOn": [.en: "Blocking unauthorized incoming network connections.", .zhHans: "正在拦截未授权入站网络连接", .zhHant: "正在攔截未授權連入連線", .ja: "不正な着信ネットワーク接続をブロックしています", .de: "Blockiert unerwünschte eingehende Verbindungen", .ko: "승인되지 않은 인바운드 네트워크 연결을 차단 중입니다", .fr: "Bloque les connexions entrantes non autorisées"],
            "risk.base.fwOff": [.en: "Firewall is off; recommended when using public Wi-Fi.", .zhHans: "未拦截入站连接，建议在公共网络下开启", .zhHant: "未攔截連入連線，建議在公共網路下開啟", .ja: "公衆 Wi-Fi 利用時は有効化を推奨します", .de: "In öffentlichen WLANs wird die Aktivierung empfohlen", .ko: "공용 Wi-Fi 사용 시 방화벽 활성화를 권장합니다", .fr: "Recommandé sur les réseaux Wi-Fi publics"],
            "risk.fw.enableNow": [.en: "Enable Now", .zhHans: "一键开启", .zhHant: "一鍵開啟", .ja: "今すぐオン", .de: "Aktivieren", .ko: "원클릭 켜기", .fr: "Activer"],
            "risk.fw.enableFull": [.en: "Enable Firewall", .zhHans: "一键开启防火墙", .zhHant: "一鍵開啟防火牆", .ja: "ファイアウォールを有効化", .de: "Firewall aktivieren", .ko: "방화벽 원클릭 켜기", .fr: "Activer le pare-feu"],
            "risk.fw.enabling": [.en: "Enabling...", .zhHans: "开启中...", .zhHant: "開啟中...", .ja: "有効化中...", .de: "Wird aktiviert...", .ko: "켜는 중...", .fr: "Activation..."],
            "risk.fw.openSettings": [.en: "Open Settings", .zhHans: "去设置手动开", .zhHant: "前往設定開啟", .ja: "設定で手動オン", .de: "Systemeinstellungen", .ko: "설정에서 켜기", .fr: "Ouvrir Réglages"],
            "risk.fw.enableSuccess": [.en: "macOS Firewall is now enabled.", .zhHans: "macOS 应用防火墙已成功开启。", .zhHant: "macOS 應用防火牆已成功開啟。", .ja: "macOS ファイアウォールを有効にしました。", .de: "macOS Firewall wurde aktiviert.", .ko: "macOS 방화벽이 활성화되었습니다.", .fr: "Le pare-feu macOS est maintenant activé."],
            "risk.fw.enableFailed": [.en: "Could not enable automatically. Click \"Open Settings\" to turn it on manually.", .zhHans: "未能自动开启防火墙，可点击「去设置手动开」前往系统设置手动开启。", .zhHant: "未能自動開啟防火牆，可點擊「前往設定開啟」手動開啟。", .ja: "自動で有効化できませんでした。「設定で手動オン」から有効にしてください。", .de: "Konnte nicht automatisch aktiviert werden. Bitte in den Systemeinstellungen einschalten.", .ko: "자동으로 켤 수 없습니다. 「설정에서 켜기」로 수동 활성화하세요.", .fr: "Activation automatique impossible. Cliquez sur « Ouvrir Réglages »."],
            "risk.base.xpTitle": [.en: "XProtect Definitions", .zhHans: "XProtect 恶意软件库", .zhHant: "XProtect 惡意軟體庫", .ja: "XProtect マルウェア定義", .de: "XProtect Malware-Schutz", .ko: "XProtect 악성코드 엔진", .fr: "Définitions XProtect"],
            "risk.base.xpDetail": [.en: "Apple's built-in native malware detection engine.", .zhHans: "macOS 内置原生恶意软件特征检测引擎", .zhHant: "macOS 內建原生惡意軟體特徵檢測引擎", .ja: "macOS 標準内蔵のマルウェア検出エンジン", .de: "Apples integrierte Malware-Erkennung", .ko: "macOS 내장 기본 악성코드 탐지 엔진", .fr: "Moteur natif anti-malware d'Apple"],

            // Startup Items
            "startup.search": [.en: "Search startup item or label...", .zhHans: "搜索启动项名称或 Label...", .zhHant: "搜尋啟動項名稱或 Label...", .ja: "起動項目やラベルを検索...", .de: "Autostart-Eintrag suchen...", .ko: "시작 항목 또는 Label 검색...", .fr: "Rechercher un élément..."],
            "startup.loginSettings": [.en: "Login Items", .zhHans: "系统登录项设置", .zhHant: "系統登入項目", .ja: "ログイン項目設定", .de: "Anmeldeobjekte", .ko: "로그인 항목 설정", .fr: "Ouverture"],
            "startup.heroSub": [
                .en: "Scans user & system LaunchAgents/LaunchDaemons with native Security.framework code signature verification. Toggle user agents safely.",
                .zhHans: "扫描用户与系统 LaunchAgents / LaunchDaemons，自动校验二进制代码签名；用户级启动项支持一键开关启停",
                .zhHant: "掃描使用者與系統 LaunchAgents / LaunchDaemons，自動校驗簽章；使用者級啟動項支援一鍵開關",
                .ja: "LaunchAgents / LaunchDaemons をスキャンしコード署名を検証。ユーザー項目はワンクリックで切替可能です。",
                .de: "Prüft LaunchAgents & LaunchDaemons inkl. Code-Signatur. Benutzer-Agents lassen sich direkt umschalten.",
                .ko: "LaunchAgents/LaunchDaemons를 스캔하고 코드 서명을 검증합니다. 사용자 항목은 바로 켜고 끌 수 있습니다.",
                .fr: "Analyse LaunchAgents & LaunchDaemons avec vérification de signature. Activez/désactivez les agents utilisateur."
            ],
            "startup.heroSummary": [
                .en: "%d Startup Items (%d Enabled · %d Signature Warnings)",
                .zhHans: "共发现 %d 个启动项（已启用 %d 个 · 签名异常 %d 个）",
                .zhHant: "共發現 %d 個啟動項（已啟用 %d 個 · 簽章異常 %d 個）",
                .ja: "%d 件の起動項目（有効 %d · 署名注意 %d）",
                .de: "%d Autostart-Einträge (%d aktiv · %d Signatur-Hinweise)",
                .ko: "%d개 시작 항목 (활성 %d개 · 서명 이상 %d개)",
                .fr: "%d éléments (%d actifs · %d signatures à vérifier)"
            ],
            "startup.dom.user": [.en: "User LaunchAgents (~/Library/LaunchAgents)", .zhHans: "用户启动项 (~/Library/LaunchAgents)", .zhHant: "使用者啟動項 (~/Library/LaunchAgents)", .ja: "ユーザー起動項目 (~/Library/LaunchAgents)", .de: "Benutzer-Autostart (~/Library/LaunchAgents)", .ko: "사용자 시작 항목 (~/Library/LaunchAgents)", .fr: "Agents utilisateur (~/Library/LaunchAgents)"],
            "startup.dom.sysAgent": [.en: "System LaunchAgents (/Library/LaunchAgents)", .zhHans: "全局启动项 (/Library/LaunchAgents)", .zhHant: "全域啟動項 (/Library/LaunchAgents)", .ja: "システム起動項目 (/Library/LaunchAgents)", .de: "System-Autostart (/Library/LaunchAgents)", .ko: "전역 시작 항목 (/Library/LaunchAgents)", .fr: "Agents système (/Library/LaunchAgents)"],
            "startup.dom.sysDaemon": [.en: "System Daemons (/Library/LaunchDaemons)", .zhHans: "后台守护进程 (/Library/LaunchDaemons)", .zhHant: "背景守護程式 (/Library/LaunchDaemons)", .ja: "バックグラウンドデーモン (/Library/LaunchDaemons)", .de: "System-Daemons (/Library/LaunchDaemons)", .ko: "백그라운드 데몬 (/Library/LaunchDaemons)", .fr: "Daemons système (/Library/LaunchDaemons)"],
            "startup.pill.user": [.en: "User LaunchAgents", .zhHans: "用户启动项", .zhHant: "使用者啟動項", .ja: "ユーザー起動項目", .de: "Benutzer-Autostart", .ko: "사용자 시작 항목", .fr: "Agents utilisateur"],
            "startup.pill.sysAgent": [.en: "System LaunchAgents", .zhHans: "全局启动项", .zhHant: "全域啟動項", .ja: "システム起動項目", .de: "System-Autostart", .ko: "전역 시작 항목", .fr: "Agents système"],
            "startup.pill.sysDaemon": [.en: "System Daemons", .zhHans: "后台守护进程", .zhHant: "背景守護程式", .ja: "バックグラウンドデーモン", .de: "System-Daemons", .ko: "백그라운드 데몬", .fr: "Daemons système"],
            "startup.readonly": [.en: "System Read-Only · Reveal to Inspect", .zhHans: "系统只读 · 可定位审阅", .zhHant: "系統唯讀 · 可定位檢視", .ja: "システム読取専用", .de: "System schreibgeschützt", .ko: "시스템 읽기 전용", .fr: "Lecture seule système"],
            "startup.running": [.en: "Running", .zhHans: "运行中", .zhHant: "運行中", .ja: "実行中", .de: "Aktiv", .ko: "실행 중", .fr: "En cours"],
            "startup.keepAlive": [.en: "KeepAlive", .zhHans: "常驻守护", .zhHant: "常駐守護", .ja: "常駐", .de: "Dauerhaft", .ko: "상주 실행", .fr: "Permanent"],
            "startup.revealPlist": [.en: "Reveal plist", .zhHans: "定位 plist", .zhHant: "定位 plist", .ja: "plist を表示", .de: "plist zeigen", .ko: "plist 위치", .fr: "Voir plist"],
            "startup.orphan.filterPill": [.en: "Broken Leftovers", .zhHans: "失效残留", .zhHant: "失效殘留", .ja: "無効な残存", .de: "Verwaiste Einträge", .ko: "만료된 잔여 항목", .fr: "Résidus invalides"],
            "startup.orphan.banner": [.en: "Found %d broken startup plist(s) whose app/binary was uninstalled — safe to move to Trash.", .zhHans: "发现 %d 个失效启动项（对应程序已卸载或缺失，如 ToDesk 等残留 plist），可一键安全移入废纸篓。", .zhHant: "發現 %d 個失效啟動項（原程式已卸載或缺失），可一鍵安全移至垃圾桶。", .ja: "アプリ削除済みの無効な起動項目が %d 件見つかりました。安全にゴミ箱へ移動できます。", .de: "%d verwaiste Autostart-Einträge (fehlende App) gefunden — können sicher in den Papierkorb.", .ko: "앱이 삭제된 무효 시작 항목 %d개를 발견했습니다. 안전하게 휴지통으로 이동할 수 있습니다.", .fr: "%d élément(s) de démarrage orphelin(s) détecté(s) — déplaçables en toute sécurité vers la Corbeille."],
            "startup.orphan.reviewBtn": [.en: "Review & Clean →", .zhHans: "筛选并清理 →", .zhHant: "篩選並清理 →", .ja: "確認して整理 →", .de: "Prüfen & bereinigen →", .ko: "확인 및 정리 →", .fr: "Voir et nettoyer →"],
            "startup.orphan.selectAll": [.en: "Select All (%d)", .zhHans: "全选失效项 (%d)", .zhHant: "全選失效項 (%d)", .ja: "すべて選択 (%d)", .de: "Alle wählen (%d)", .ko: "전체 선택 (%d)", .fr: "Tout sélectionner (%d)"],
            "startup.orphan.safeTip": [.en: "Only broken third-party plists are moved to Trash (recoverable).", .zhHans: "仅清理第三方缺失程序的 plist，移入废纸篓可随时恢复。", .zhHant: "僅移入垃圾桶，可隨時還原。", .ja: "サードパーティ製の無効な plist のみゴミ箱へ移動（復元可能）。", .de: "Nur defekte Drittanbieter-plists werden in den Papierkorb verschoben.", .ko: "서드파티 무효 plist만 휴지통으로 안전하게 이동됩니다.", .fr: "Seuls les fichiers .plist orphelins tiers sont mis à la Corbeille."],
            "startup.orphan.trashBtn": [.en: "Move to Trash (%d)", .zhHans: "一键移入废纸篓 (%d)", .zhHant: "一鍵移至垃圾桶 (%d)", .ja: "ゴミ箱へ移動 (%d)", .de: "In Papierkorb (%d)", .ko: "휴지통으로 이동 (%d)", .fr: "Mettre à la Corbeille (%d)"],
            "startup.orphan.confirmTitle": [.en: "Move Broken Startup Plists to Trash?", .zhHans: "确认将失效启动项移入废纸篓？", .zhHant: "確認將失效啟動項移至垃圾桶？", .ja: "無効な起動項目をゴミ箱へ移動しますか？", .de: "Verwaiste Autostart-Dateien in den Papierkorb?", .ko: "무효 시작 항목을 휴지통으로 이동할까요?", .fr: "Déplacer ces éléments orphelins vers la Corbeille ?"],
            "startup.orphan.confirmMsg": [.en: "Move %d broken LaunchAgent plist(s) to Trash? You can restore them from Trash anytime.", .zhHans: "将把 %d 个原程序已缺失的启动项 plist 移入废纸篓并停止加载（可随时从废纸篓恢复）。", .zhHant: "將把 %d 個失效啟動項 plist 移至垃圾桶（可隨時還原）。", .ja: "%d 件の無効な LaunchAgent plist をゴミ箱へ移動します（いつでも復元可能）。", .de: "%d defekte LaunchAgent-Datei(en) in den Papierkorb verschieben?", .ko: "무효 LaunchAgent plist %d개를 휴지통으로 이동할까요?", .fr: "Déplacer %d fichier(s) LaunchAgent orphelin(s) vers la Corbeille ?"],
            "startup.orphan.confirmMsgAdmin": [.en: "Move %d broken plist(s) to Trash? Includes system-level /Library items, so macOS will ask for Touch ID / password once.", .zhHans: "将把 %d 个失效启动项 plist 移入废纸篓。其中包含 /Library 系统级残留（如 ToDesk 守护进程），macOS 会弹出一次指纹/密码授权。", .zhHant: "將把 %d 個失效 plist 移至垃圾桶（含系統級項目，需驗證一次管理員密碼）。", .ja: "%d 件の無効 plist をゴミ箱へ移動します。/Library 項目を含むため管理者認証が1回表示されます。", .de: "%d defekte plist(s) verschieben? Enthält /Library-Einträge, daher einmalige Admin-Abfrage.", .ko: "%d개의 무효 plist를 이동합니다. /Library 시스템 항목이 포함되어 관리자 인증이 1회 필요합니다.", .fr: "Déplacer %d fichier(s) .plist ? Inclut des éléments /Library (authentification admin requise une fois)."],
            "startup.orphan.doneToast": [.en: "Moved %d broken startup plist(s) to Trash", .zhHans: "已将 %d 个失效启动项安全移入废纸篓", .zhHant: "已將 %d 個失效啟動項移至垃圾桶", .ja: "%d 件の無効な起動項目をゴミ箱へ移動しました", .de: "%d verwaiste Autostart-Einträge in den Papierkorb verschoben", .ko: "무효 시작 항목 %d개를 휴지통으로 이동했습니다", .fr: "%d élément(s) orphelin(s) déplacé(s) vers la Corbeille"],
            "startup.adminRequiredBadge": [.en: "Admin Auth", .zhHans: "需系统授权 · 可开关/删除", .zhHant: "需系統授權 · 可開關/刪除", .ja: "管理者認証で操作可", .de: "Admin-Auth zum Ändern", .ko: "관리자 인증으로 변경 가능", .fr: "Auth. admin requise"],
            "startup.adminRequiredHelp": [
                .en: "System-wide launch items in /Library require a single Touch ID / administrator password prompt to toggle or move to Trash.",
                .zhHans: "/Library 目录下的全局启动项与后台守护进程需要一次 Touch ID / 管理员密码授权即可安全禁用、启用或移入废纸篓。",
                .zhHant: "/Library 目錄下的全域啟動項與背景守護程序需要一次 Touch ID / 管理員密碼授權即可安全停用、啟用或移至垃圾桶。",
                .ja: "/Library 配下の起動項目は Touch ID または管理者パスワードで有効・無効切替やゴミ箱移動が可能です。",
                .de: "Systemweite Startobjekte in /Library lassen sich per Touch ID / Admin-Passwort umschalten oder entfernen.",
                .ko: "/Library의 전역 시작 항목과 데몬은 Touch ID 또는 관리자 암호 인증으로 끄기/켜기 및 휴지통 이동이 가능합니다.",
                .fr: "Les éléments dans /Library nécessitent une autorisation Touch ID / administrateur pour être modifiés ou supprimés."
            ],
            "startup.adminCanceled": [
                .en: "Administrator authorization was canceled.",
                .zhHans: "已取消系统管理员授权。",
                .zhHant: "已取消系統管理員授權。",
                .ja: "管理者認証がキャンセルされました。",
                .de: "Administrator-Authentifizierung abgebrochen.",
                .ko: "관리자 인증이 취소되었습니다.",
                .fr: "Autorisation administrateur annulée."
            ],
            "startup.toastEnabled": [.en: "Enabled: %@", .zhHans: "已开启：%@", .zhHant: "已開啟：%@", .ja: "有効にしました：%@", .de: "Aktiviert: %@", .ko: "활성화됨: %@", .fr: "Activé : %@"],
            "startup.toastDisabled": [.en: "Disabled: %@", .zhHans: "已禁用：%@", .zhHant: "已停用：%@", .ja: "無効にしました：%@", .de: "Deaktiviert: %@", .ko: "비활성화됨: %@", .fr: "Désactivé : %@"],
            "startup.trashOneTooltip": [.en: "Unload and move this launch plist to Trash", .zhHans: "停止并移入废纸篓（可从废纸篓恢复）", .zhHant: "停止並移至垃圾桶（可從垃圾桶恢復）", .ja: "停止してゴミ箱へ移動（復元可能）", .de: "Entladen und in den Papierkorb verschieben", .ko: "중지 후 휴지통으로 이동(복구 가능)", .fr: "Arrêter et déplacer vers la Corbeille"],
            "startup.trashOneConfirmTitle": [.en: "Move Startup Item to Trash?", .zhHans: "确认将该启动项移入废纸篓？", .zhHant: "確認將該啟動項移至垃圾桶？", .ja: "この起動項目をゴミ箱へ移動しますか？", .de: "Startobjekt in den Papierkorb verschieben?", .ko: "이 시작 항목을 휴지통으로 이동할까요?", .fr: "Déplacer cet élément vers la Corbeille ?"],
            "startup.trashOneConfirmMsg": [
                .en: "Will stop \"%@\" and move its plist (%@) safely to Trash. You can restore it from Trash anytime.",
                .zhHans: "将停止「%@」并把配置文件（%@）安全移入废纸篓，随时可从废纸篓放回恢复。",
                .zhHant: "將停止「%@」並把設定檔（%@）安全移至垃圾桶，隨時可從垃圾桶還原。",
                .ja: "「%@」を停止し、設定ファイル（%@）をゴミ箱へ移動します。いつでも復元できます。",
                .de: "„%@“ wird gestoppt und seine Plist (%@) in den Papierkorb verschoben.",
                .ko: "'%@' 항목을 중지하고 plist(%@)를 휴지통으로 이동합니다. 언제든 복구할 수 있습니다.",
                .fr: "« %@ » sera arrêté et son fichier plist (%@) déplacé vers la Corbeille."
            ],
            "startup.trashOneConfirmMsgAdmin": [
                .en: "Will request Touch ID / administrator password once to unload \"%@\" from launchd and move (%@) safely to Trash.",
                .zhHans: "将请求一次系统 Touch ID / 管理员密码，从后台卸载「%@」并把配置文件（%@）安全移入废纸篓。",
                .zhHant: "將請求一次系統 Touch ID / 管理員密碼，從背景卸載「%@」並把設定檔（%@）安全移至垃圾桶。",
                .ja: "Touch ID または管理者パスワードで「%@」を停止し、設定ファイル（%@）をゴミ箱へ移動します。",
                .de: "Fragt einmalig Touch ID / Admin-Passwort ab, um „%@“ zu entladen und (%@) in den Papierkorb zu verschieben.",
                .ko: "Touch ID 또는 관리자 암호를 한 번 확인한 뒤 '%@'을(를) 중지하고 (%@)을(를) 휴지통으로 이동합니다.",
                .fr: "Une autorisation Touch ID / admin sera demandée pour décharger « %@ » et déplacer (%@) vers la Corbeille."
            ],
            "startup.trashOneDoneToast": [.en: "Moved \"%@\" startup plist to Trash", .zhHans: "已将「%@」移入废纸篓并停止后台运行", .zhHant: "已將「%@」移至垃圾桶並停止背景執行", .ja: "「%@」をゴミ箱へ移動し停止しました", .de: "„%@“ in den Papierkorb verschoben", .ko: "'%@' 시작 항목을 휴지통으로 이동했습니다", .fr: "« %@ » déplacé vers la Corbeille"],
            "startup.unknownApp": [.en: "Unknown App", .zhHans: "未知应用", .zhHant: "未知應用", .ja: "不明なアプリ", .de: "Unbekannte App", .ko: "알 수 없는 앱", .fr: "Application inconnue"],
            "startup.sign.apple": [.en: "Apple Signed", .zhHans: "Apple 官方", .zhHant: "Apple 官方", .ja: "Apple 署名", .de: "Apple-Signatur", .ko: "Apple 공식", .fr: "Signé Apple"],
            "startup.sign.valid": [.en: "Signed", .zhHans: "已签名", .zhHant: "已簽章", .ja: "署名済", .de: "Signiert", .ko: "서명됨", .fr: "Signé"],
            "startup.sign.adhoc": [.en: "Ad-Hoc", .zhHans: "自签名", .zhHant: "自簽章", .ja: "自己署名", .de: "Ad-Hoc", .ko: "자체 서명", .fr: "Auto-signé"],
            "startup.sign.unsigned": [.en: "Unsigned", .zhHans: "未签名", .zhHant: "未簽章", .ja: "未署名", .de: "Unsigniert", .ko: "미서명", .fr: "Non signé"],
            "startup.sign.invalid": [.en: "Invalid Sig", .zhHans: "签名失效", .zhHant: "簽章失效", .ja: "署名無効", .de: "Ungültig", .ko: "서명 오류", .fr: "Sig. invalide"],
            "startup.sign.missing": [.en: "Missing Binary", .zhHans: "程序缺失", .zhHant: "程式缺失", .ja: "実行ファイル欠損", .de: "Datei fehlt", .ko: "파일 없음", .fr: "Binaire absent"],
            "startup.sign.unknown": [.en: "Unverified", .zhHans: "未校验", .zhHant: "未校驗", .ja: "未検証", .de: "Ungeprüft", .ko: "미확인", .fr: "Non vérifié"]
        ]
    }

    // MARK: 5. AI Assistant & Settings

    private static func aiAndSettingsBlock() -> Dict {
        [
            "ai.welcomeSub": [
                .en: "Unsure about an unfamiliar cache folder, startup daemon, large file, or open port? Click 'Safe? AI' anywhere or ask right here.",
                .zhHans: "遇到看不懂的缓存目录、陌生启动项、重复文件或端口占用，都可以直接点卡片上的「能不能删 AI」或在这里提问。",
                .zhHant: "遇到看不懂的快取目錄、陌生啟動項、重複檔案或連接埠佔用，都可以直接點「能不能刪 AI」或在這裡提問。",
                .ja: "不明なキャッシュ、起動項目、重複ファイル、ポートについて各所の AI ボタンまたはここで質問できます。",
                .de: "Unsicher bei unbekannten Caches, Autostart-Einträgen oder Ports? Klicke überall auf „AI“ oder frag direkt hier.",
                .ko: "잘 모르는 캐시 폴더, 시작 항목, 중복 파일이나 포트가 있다면 각 카드의 AI 버튼이나 여기에서 물어보세요.",
                .fr: "Un doute sur un cache, un élément de démarrage ou un port ? Cliquez sur IA partout ou posez votre question ici."
            ],
            "ai.setupBanner": [
                .en: "No API Key configured yet. Connect DeepSeek, Qwen, OpenAI, or local Ollama to unlock AI advice.",
                .zhHans: "尚未配置大模型接口，配置 DeepSeek / 通义千问 / OpenAI 或本地 Ollama 即可开启智能问答",
                .zhHant: "尚未設定大模型介面，設定 DeepSeek / 通義千問 / OpenAI 或本地 Ollama 即可開啟智能問答",
                .ja: "AI モデル未設定です。DeepSeek / OpenAI / ローカル Ollama 等を設定して開始しましょう。",
                .de: "Noch kein API-Key eingerichtet. Verbinde DeepSeek, OpenAI oder lokales Ollama für KI-Analysen.",
                .ko: "아직 AI API가 설정되지 않았습니다. DeepSeek / OpenAI 또는 로컬 Ollama를 연결하세요.",
                .fr: "Aucune clé API configurée. Connectez DeepSeek, OpenAI ou Ollama local pour activer l'IA."
            ],
            "ai.setupNow": [.en: "Set Up AI Now", .zhHans: "立即配置 AI", .zhHant: "立即設定 AI", .ja: "今すぐ設定", .de: "Jetzt einrichten", .ko: "지금 AI 설정", .fr: "Configurer"],
            "ai.thinking": [.en: "AI is analyzing your Mac...", .zhHans: "AI 正在分析你的 Mac 数据...", .zhHant: "AI 正在分析你的 Mac 資料...", .ja: "AI が分析中...", .de: "AI analysiert deinen Mac...", .ko: "AI가 Mac 데이터를 분석 중...", .fr: "L'IA analyse votre Mac..."],
            "ai.analyzingItem": [.en: "Analyzing purpose, impact & safety recommendation...", .zhHans: "正在分析用途、影响与安全建议...", .zhHant: "正在分析用途、影響與安全建議...", .ja: "用途・影響・推奨対処を分析中...", .de: "Analysiere Zweck, Auswirkung & Empfehlung...", .ko: "용도, 영향 및 안전 조치를 분석 중...", .fr: "Analyse de l'utilité et des risques..."],
            "ai.sourcePrefix": [.en: "Source: ", .zhHans: "来源：", .zhHant: "來源：", .ja: "モデル：", .de: "Quelle: ", .ko: "출처: ", .fr: "Source : "],
            "ai.configRemote": [.en: "Configure AI →", .zhHans: "配置在线 AI →", .zhHant: "設定線上 AI →", .ja: "AI を設定 →", .de: "AI einrichten →", .ko: "AI 설정 →", .fr: "Configurer IA →"],
            "ai.providerLabel": [.en: "Provider Preset", .zhHans: "模型服务商", .zhHant: "模型服務商", .ja: "プロバイダ", .de: "Anbieter", .ko: "AI 제공업체", .fr: "Fournisseur"],
            "ai.baseURLLabel": [.en: "API Base URL (OpenAI Compatible)", .zhHans: "API Base URL（OpenAI 兼容格式）", .zhHant: "API Base URL（OpenAI 相容格式）", .ja: "API Base URL (OpenAI 互換)", .de: "API Base URL (OpenAI-kompatibel)", .ko: "API Base URL (OpenAI 호환)", .fr: "URL de base API (compatible OpenAI)"],
            "ai.noKeyOllama": [.en: "Not needed for local Ollama", .zhHans: "本地 Ollama 无需 Key", .zhHant: "本地 Ollama 無需 Key", .ja: "ローカル Ollama は不要", .de: "Für lokales Ollama nicht nötig", .ko: "로컬 Ollama는 키 불필요", .fr: "Inutile pour Ollama local"],
            "ai.show": [.en: "Show", .zhHans: "显示", .zhHant: "顯示", .ja: "表示", .de: "Zeigen", .ko: "표시", .fr: "Afficher"],
            "ai.hide": [.en: "Hide", .zhHans: "隐藏", .zhHant: "隱藏", .ja: "隠す", .de: "Verbergen", .ko: "숨기기", .fr: "Masquer"],
            "ai.keyPlaceholder": [.en: "Enter sk-... key (stored locally only)", .zhHans: "输入 sk-... 密钥（仅保存在本机）", .zhHant: "輸入 sk-... 金鑰（僅儲存在本機）", .ja: "sk-... キーを入力（ローカル保存のみ）", .de: "sk-... Schlüssel eingeben (nur lokal)", .ko: "sk-... 키 입력 (로컬에만 저장)", .fr: "Saisir la clé sk-... (stockée en local)"],
            "ai.modelLabel": [.en: "Model Name", .zhHans: "模型名称 (Model)", .zhHant: "模型名稱 (Model)", .ja: "モデル名", .de: "Modellname", .ko: "모델 이름", .fr: "Nom du modèle"],
            "ai.detectOllama": [.en: "Detect Local Ollama Models", .zhHans: "自动探测本机 Ollama 模型", .zhHant: "自動偵測本機 Ollama 模型", .ja: "ローカル Ollama モデルを検出", .de: "Lokale Ollama-Modelle erkennen", .ko: "로컬 Ollama 모델 자동 감지", .fr: "Détecter les modèles Ollama locaux"],
            "ai.privacyNote": [
                .en: "Privacy: Your API key stays on this Mac. Only file names, paths, and your explicit questions are sent when you click Ask AI — never file contents.",
                .zhHans: "隐私说明：API Key 仅保存在本机；仅当你主动点击「能不能删 AI」或发消息时发送路径与提问，绝不上传任何文件内容。",
                .zhHant: "隱私說明：API Key 僅儲存在本機；僅在你主動提問時傳送路徑與問題，絕不上載任何檔案內容。",
                .ja: "プライバシー：API キーは本機のみ保存。質問時のみパス名と質問文を送信し、ファイル内容は送信しません。",
                .de: "Datenschutz: Dein API-Key bleibt lokal. Es werden nur Pfade und Fragen gesendet — niemals Dateiinhalte.",
                .ko: "개인정보: API 키는 이 Mac에만 저장됩니다. 질문 시 파일 경로와 질문만 전송되며 파일 내용은 절대 업로드되지 않습니다.",
                .fr: "Confidentialité : votre clé reste locale. Seuls les noms/chemins et vos questions sont envoyés, jamais vos fichiers."
            ],
            "ai.provider.qwen": [.en: "Qwen (DashScope)", .zhHans: "通义千问", .zhHant: "通義千問", .ja: "Qwen (通義千問)", .de: "Qwen (DashScope)", .ko: "Qwen (통의천문)", .fr: "Qwen"],
            "ai.provider.zhipu": [.en: "Zhipu GLM", .zhHans: "智谱 GLM", .zhHant: "智譜 GLM", .ja: "Zhipu GLM", .de: "Zhipu GLM", .ko: "Zhipu GLM", .fr: "Zhipu GLM"],
            "ai.provider.ollama": [.en: "Local Ollama", .zhHans: "本地 Ollama", .zhHant: "本地 Ollama", .ja: "ローカル Ollama", .de: "Lokales Ollama", .ko: "로컬 Ollama", .fr: "Ollama local"],
            "ai.provider.custom": [.en: "Custom OpenAI", .zhHans: "自定义兼容接口", .zhHant: "自訂相容介面", .ja: "カスタム互換", .de: "Benutzerdefiniert", .ko: "사용자 정의", .fr: "Personnalisé"],

            // Settings
            "set.permCard": [.en: "Permissions & Safety Boundaries", .zhHans: "系统权限与访问边界", .zhHant: "系統權限與存取邊界", .ja: "アクセス権限と安全境界", .de: "Berechtigungen & Sicherheit", .ko: "시스템 권한 및 안전 경계", .fr: "Permissions et sécurité"],
            "set.fdaTitle": [.en: "Full Disk Access (FDA)", .zhHans: "完全磁盘访问权限 (Full Disk Access)", .zhHant: "完整磁碟存取權限 (Full Disk Access)", .ja: "フルディスクアクセス (FDA)", .de: "Festplattenvollzugriff (FDA)", .ko: "전체 디스크 접근 권한 (FDA)", .fr: "Accès complet au disque (FDA)"],
            "set.fdaDesc": [
                .en: "Allows scanning Trash, Safari & protected app caches. Without FDA, Live Monitor, Port Manager, Dev Caches & Duplicates still work fully.",
                .zhHans: "授权后可扫描废纸篓、Safari/微信等沙盒容器缓存；不授权也可正常使用资源监控、端口排查、开发缓存清理和重复文件扫描。",
                .zhHant: "授權後可掃描垃圾桶、Safari/微信等沙盒快取；未授權仍可使用資源監控、連接埠排查、開發快取與重複檔案。",
                .ja: "ゴミ箱や Safari 等の保護キャッシュのスキャンに必要です。未許可でも監視・ポート・開発キャッシュは利用できます。",
                .de: "Ermöglicht Scans von Papierkorb & geschützten App-Caches. Monitor, Ports & Dev-Caches funktionieren auch ohne.",
                .ko: "휴지통 및 Safari 등 보호된 캐시 스캔에 필요합니다. 미허용 시에도 모니터·포트·개발 캐시 기능은 정상 작동합니다.",
                .fr: "Permet d'analyser la Corbeille et les caches protégés. Moniteur, ports et caches dev restent actifs sans FDA."
            ],
            "set.openSetupGuide": [.en: "Setup Guide", .zhHans: "查看授权向导", .zhHant: "檢視授權精靈", .ja: "設定ガイド", .de: "Einrichtungshilfe", .ko: "권한 설정 안내", .fr: "Guide d'accès"],
            "set.monitorCard": [.en: "Live Monitor & Menu Bar", .zhHans: "实时监控与菜单栏", .zhHant: "即時監控與選單列", .ja: "リアルタイム監視 & メニューバー", .de: "Live-Monitor & Menüleiste", .ko: "실시간 모니터 & 메뉴 막대", .fr: "Moniteur & Barre de menus"],
            "set.intervalTitle": [.en: "Sampling Interval", .zhHans: "实时采样频率", .zhHant: "即時採樣頻率", .ja: "更新間隔", .de: "Abtastintervall", .ko: "샘플링 주기", .fr: "Intervalle de rafraîchissement"],
            "set.intervalSub": [.en: "Faster intervals yield smoother charts (1.0s recommended).", .zhHans: "越短曲线越丝滑，CPU 占用略增（推荐 1.0 秒）", .zhHant: "越短曲線越滑順，CPU 佔用略增（推薦 1.0 秒）", .ja: "短いほどグラフが滑らかになります（1.0秒推奨）", .de: "Kürzer = flüssigere Graphen (1,0 s empfohlen)", .ko: "짧을수록 그래프가 부드럽습니다 (1.0초 권장)", .fr: "Plus court = courbes plus fluides (1,0 s recommandé)"],
            "set.exclCard": [.en: "Protected Exclusion List", .zhHans: "防误删排除白名单", .zhHant: "防誤刪排除白名單", .ja: "除外リスト（保護フォルダ）", .de: "Ausschlussliste (Geschützt)", .ko: "삭제 제외 화이트리스트", .fr: "Liste d'exclusion protégée"],
            "set.exclSub": [.en: "Folders listed here are strictly skipped during Junk Cleanup, Large Files & Duplicate removal.", .zhHans: "加入白名单的目录在垃圾清理、大文件与重复文件删除时都会被强制跳过。", .zhHant: "加入白名單的目錄在清理與去重時都會強制跳過。", .ja: "登録したフォルダはすべてのクリーンアップから強制除外されます。", .de: "Hier gelistete Ordner werden bei allen Bereinigungen strikt übersprungen.", .ko: "여기에 등록된 폴더는 모든 정리 작업에서 강제로 제외됩니다.", .fr: "Les dossiers listés ici sont strictement ignorés lors de tout nettoyage."],
            "set.addExcl": [.en: "Add Folder", .zhHans: "添加排除目录", .zhHant: "新增排除目錄", .ja: "フォルダを追加", .de: "Ordner hinzufügen", .ko: "폴더 추가", .fr: "Ajouter dossier"],
            "set.exclEmpty": [.en: "No custom exclusions yet (macOS system paths & home roots are permanently protected by default).", .zhHans: "暂未添加自定义排除路径（系统核心目录与主目录根路径已内置永久保护）。", .zhHant: "尚未新增自訂排除路徑（系統核心與主目錄根路徑已內建永久保護）。", .ja: "カスタム除外は未登録です（システム重要パスは標準保護済）。", .de: "Keine eigenen Ausnahmen (Systempfade sind standardmäßig geschützt).", .ko: "사용자 지정 제외 경로가 없습니다 (시스템 핵심 경로는 기본 보호됨).", .fr: "Aucune exclusion personnalisée (les chemins système sont protégés par défaut)."],
            "set.privacyCard": [.en: "Privacy & Safety Promise", .zhHans: "隐私与安全承诺", .zhHant: "隱私與安全承諾", .ja: "プライバシーと安全のお約束", .de: "Datenschutz-Versprechen", .ko: "개인정보 및 안전 약속", .fr: "Engagement confidentialité"],
            "set.privacy1": [.en: "• No File Uploads: Runs locally with zero analytics or background uploads.", .zhHans: "• 文件不上传：全程本地运行，无埋点、无后台上传。", .zhHant: "• 檔案不上傳：全程本地運行，無埋點、無背景上傳。", .ja: "• ファイル送信なし：完全ローカル動作、分析・裏通信なし。", .de: "• Kein Datei-Upload: Läuft lokal ohne Telemetrie oder Hintergrund-Uploads.", .ko: "• 파일 업로드 없음: 로컬 실행, 추적·백그라운드 전송 없음.", .fr: "• Aucun envoi : exécution locale sans télémétrie ni upload caché."],
            "set.privacy2": [.en: "• Trash-First Safety: Caches, large files & duplicates move safely to Trash by default.", .zhHans: "• 软删除优先：缓存、大文件与重复文件默认移入废纸篓，不碰个人文档与应用程序。", .zhHant: "• 軟刪除優先：快取、大型與重複檔案預設移至垃圾桶，不碰個人文件。", .ja: "• ゴミ箱優先設計：キャッシュや重複ファイルは標準でゴミ箱へ安全に移動します。", .de: "• Papierkorb-Prinzip: Alle entfernten Dateien landen sicher im Papierkorb.", .ko: "• 휴지통 우선 안전: 캐시·대용량·중복 파일은 기본적으로 휴지통으로 안전 이동됩니다.", .fr: "• Corbeille par défaut : tous les fichiers supprimés restent récupérables."],
            "set.privacy3": [.en: "• Full Audit Trail: Every cleanup, process quit & startup change is logged locally for review.", .zhHans: "• 完整审计日志：所有清理、结束进程与启动项变更均在本地落盘，可随时查看或导出。", .zhHant: "• 完整稽核日誌：所有操作均在本地記錄，可隨時檢視或匯出。", .ja: "• 完全な操作ログ：すべての削除・終了・変更をローカルに記録し書き出し可能。", .de: "• Vollständiges Protokoll: Jede Aktion wird lokal protokolliert und ist exportierbar.", .ko: "• 완전한 감사 로그: 모든 정리·종료·변경 내역이 로컬에 기록되며 내보내기 가능합니다.", .fr: "• Journal complet : chaque action est enregistrée en local et exportable."],
            "set.privacy4": [.en: "• Open Source: Full code is public on GitHub for review.", .zhHans: "• 开源可查：源码公开在 GitHub，随时可核验。", .zhHant: "• 開源可查：原始碼公開在 GitHub，隨時可驗證。", .ja: "• ソース公開：GitHub で全コードを誰でも確認できます。", .de: "• Open Source: Quellcode öffentlich auf GitHub prüfbar.", .ko: "• 오픈소스 공개: GitHub에서 전체 코드를 언제든 확인 가능.", .fr: "• Open source : code complet vérifiable sur GitHub."],
            "set.viewSourceBtn": [.en: "View Source", .zhHans: "查看源码", .zhHant: "查看原始碼", .ja: "ソースを見る", .de: "Quellcode", .ko: "소스 보기", .fr: "Voir le code"],
            "set.aiDiskScanToggle": [.en: "Allow AI to trigger local metadata scans", .zhHans: "允许 AI 触发本机元信息扫描", .zhHant: "允許 AI 觸發本機中繼資料掃描", .ja: "AI によるローカルメタデータスキャンを許可", .de: "KI darf lokale Metadaten-Scans starten", .ko: "AI의 로컬 메타데이터 스캔 실행 허용", .fr: "Autoriser l'IA à lancer des scans de métadonnées locaux"],
            "set.aiDiskScanDesc": [.en: "When off, AI can only query system metrics (processes, ports, startup, security). File contents are never read in either mode.", .zhHans: "关闭后，AI 仅可查询系统指标（进程/端口/启动项/安全）；无论开关状态均绝不读取文件内容。", .zhHant: "關閉後，AI 僅可查詢系統指標（程序/連接埠/啟動項/安全）；無論開關狀態皆絕不讀取檔案內容。", .ja: "オフ時はシステム指標（プロセス・ポート・起動項目・安全診断）のみ取得可能。どちらの設定でもファイル内容は一切読み取りません。", .de: "Aus: KI liest nur Systemmetriken (Prozesse, Ports, Autostart, Sicherheit). Dateiinhalte werden nie gelesen.", .ko: "끄면 AI가 시스템 지표(프로세스/포트/시작 항목/보안)만 조회합니다. 파일 내용은 절대 읽지 않습니다.", .fr: "Désactivé : l'IA ne lit que les métriques système (processus, ports, démarrage, sécurité). Le contenu des fichiers n'est jamais lu."]
        ]
    }

    // MARK: 6. Logs, Toasts & Full Disk Access Setup Guide

    private static func logsToastsAndFDABlock() -> Dict {
        [
            "logs.totalFreed": [.en: "Total Freed %@", .zhHans: "累计释放 %@", .zhHant: "累計釋放 %@", .ja: "累計解放 %@", .de: "Gesamt frei %@", .ko: "총 확보 %@", .fr: "Total libéré %@"],
            "logs.search": [.en: "Search path or action...", .zhHans: "搜索路径或操作...", .zhHant: "搜尋路徑或操作...", .ja: "パスや操作を検索...", .de: "Pfad oder Aktion suchen...", .ko: "경로 또는 작업 검색...", .fr: "Rechercher chemin ou action..."],
            "logs.count": [.en: "%d entries", .zhHans: "共 %d 条", .zhHant: "共 %d 條", .ja: "%d 件", .de: "%d Einträge", .ko: "%d개 기록", .fr: "%d entrées"],
            "logs.emptyTitle": [.en: "No Activity Logs Yet", .zhHans: "暂无操作日志", .zhHant: "尚無操作日誌", .ja: "操作ログはまだありません", .de: "Noch keine Protokolle", .ko: "아직 작업 로그가 없습니다", .fr: "Aucune entrée dans le journal"],
            "logs.emptySub": [.en: "Every cleanup, deduplication, port release, process quit, and startup toggle is recorded here for easy auditing.", .zhHans: "每次执行垃圾清理、大文件/去重、端口释放、进程结束或启动项切换都会逐条记录在此，方便随时审计追溯。", .zhHant: "每次清理、去重、釋放連接埠、結束程序或啟動項切換都會記錄在此，方便隨時追溯。", .ja: "クリーンアップ、重複削除、ポート解放、プロセス終了、起動切替の履歴がすべて記録されます。", .de: "Jede Bereinigung, Duplikat-Entfernung, Port-Freigabe und Autostart-Änderung wird hier protokolliert.", .ko: "정리, 중복 제거, 포트 해제, 프로세스 종료, 시작 항목 변경 내역이 모두 이곳에 기록됩니다.", .fr: "Chaque nettoyage, dédoublonnage, libération de port et changement de démarrage est enregistré ici."],
            "logs.aiReportBtn": [.en: "AI Report", .zhHans: "AI 报告", .zhHant: "AI 報告", .ja: "AI レポート", .de: "KI-Bericht", .ko: "AI 리포트", .fr: "Rapport IA"],
            "logs.aiReportTitle": [.en: "AI Maintenance Summary Report", .zhHans: "AI 清理与维护总结报告", .zhHant: "AI 清理與維護總結報告", .ja: "AI メンテナンス総括レポート", .de: "KI-Wartungsbericht", .ko: "AI 정리 및 유지관리 리포트", .fr: "Rapport de maintenance IA"],
            "logs.aiReportGenerating": [.en: "AI is summarizing %d log entries and generating your Mac maintenance report...", .zhHans: "AI 正在汇总分析 %d 条操作日志并撰写维护报告...", .zhHant: "AI 正在彙整分析 %d 條日誌並撰寫維護報告...", .ja: "AI が %d 件の履歴を集計し、メンテナンスレポートを作成中...", .de: "KI fasst %d Einträge zu einem Wartungsbericht zusammen...", .ko: "AI가 %d개 이력을 분석해 유지관리 리포트를 작성 중...", .fr: "L'IA synthétise %d entrées pour générer votre rapport..."],
            "logs.aiReportCopy": [.en: "Copy Markdown", .zhHans: "复制报告", .zhHant: "複製報告", .ja: "レポートをコピー", .de: "Bericht kopieren", .ko: "리포트 복사", .fr: "Copier le rapport"],
            "logs.aiReportCopied": [.en: "Report copied to clipboard", .zhHans: "AI 报告已复制到剪贴板", .zhHant: "AI 報告已複製到剪貼簿", .ja: "レポートをコピーしました", .de: "Bericht in Zwischenablage kopiert", .ko: "리포트가 클립보드에 복사되었습니다", .fr: "Rapport copié dans le presse-papiers"],
            "logs.aiReportExportMd": [.en: "Export .md", .zhHans: "导出 Markdown", .zhHant: "匯出 Markdown", .ja: "Markdown 出力", .de: "Als .md exportieren", .ko: "Markdown 내보내기", .fr: "Exporter .md"],
            "logs.aiReportRegen": [.en: "Regenerate", .zhHans: "重新生成", .zhHant: "重新產生", .ja: "再生成", .de: "Neu erstellen", .ko: "다시 생성", .fr: "Régénérer"],
            "logs.kpiFreed": [.en: "Total Reclaimed", .zhHans: "累计释放空间", .zhHant: "累計釋放空間", .ja: "合計解放容量", .de: "Freigegeben", .ko: "총 확보 공간", .fr: "Espace libéré"],
            "logs.kpiOps": [.en: "Operations", .zhHans: "总操作次数", .zhHant: "總操作次數", .ja: "総操作数", .de: "Aktionen", .ko: "총 작업 수", .fr: "Opérations"],
            "logs.kpiSuccess": [.en: "Success Rate", .zhHans: "操作成功率", .zhHant: "操作成功率", .ja: "成功率", .de: "Erfolgsrate", .ko: "성공률", .fr: "Taux de succès"],
            "logs.kpiDiskFree": [.en: "SSD Available", .zhHans: "当前磁盘可用", .zhHant: "目前磁碟可用", .ja: "SSD 空き容量", .de: "SSD verfügbar", .ko: "SSD 여유 공간", .fr: "SSD disponible"],

            // Full Disk Access Setup Guide (directly solves "Can't see PopMac in FDA list!")
            "fda.title": [.en: "Grant Full Disk Access to PopMac", .zhHans: "为 PopMac 开启完全磁盘访问权限", .zhHant: "為 PopMac 開啟完整磁碟存取權限", .ja: "PopMac にフルディスクアクセスを許可", .de: "Festplattenvollzugriff für PopMac", .ko: "PopMac 전체 디스크 접근 권한 허용", .fr: "Accorder l'accès complet à PopMac"],
            "fda.whyNotListed": [
                .en: "macOS does not auto-add new apps to the Full Disk Access list. Add PopMac once using '+' or drag-and-drop below:",
                .zhHans: "macOS 不会自动把新应用加入「完全磁盘访问权限」列表，按下面 3 步手动拖入或点列表左下角「+」即可：",
                .zhHant: "macOS 不會自動把新應用加入列表，請按下方 3 步拖入或點擊列表左下角「+」加入：",
                .ja: "macOS は新しいアプリを一覧に自動追加しません。以下の手順で「＋」またはドラッグ＆ドロップで追加してください：",
                .de: "macOS fügt neue Apps nicht automatisch hinzu. Füge PopMac einmalig per „+“ oder Drag & Drop hinzu:",
                .ko: "macOS는 새 앱을 목록에 자동 추가하지 않습니다. 아래 3단계로 '+' 버튼 또는 드래그 앤 드롭으로 추가하세요:",
                .fr: "macOS n'ajoute pas automatiquement les nouvelles apps. Ajoutez PopMac via « + » ou glisser-déposer :"
            ],
            "fda.step1": [.en: "1. (Recommended) Copy PopMac.app to /Applications so it stays in a fixed location.", .zhHans: "1.（推荐）先将 PopMac.app 一键复制到「应用程序 (/Applications)」目录，方便授权且路径固定。", .zhHant: "1.（推薦）先將 PopMac.app 一鍵複製到「應用程式 (/Applications)」。", .ja: "1.（推奨）PopMac.app を /Applications にコピーします。", .de: "1. (Empfohlen) PopMac.app in /Applications kopieren.", .ko: "1. (권장) PopMac.app을 /Applications 폴더로 복사합니다.", .fr: "1. (Recommandé) Copiez PopMac.app dans /Applications."],
            "fda.step2": [.en: "2. Click 'Open System Settings' → then drag PopMac.app into the Full Disk Access list (or click '+' at bottom-left).", .zhHans: "2. 点击「打开系统设置」→ 点击「在 Finder 显示 PopMac.app」直接拖进权限列表（或点列表左下角「+」号选取）。", .zhHant: "2. 點擊「開啟系統設定」→ 直接把 PopMac.app 拖進權限列表（或點左下角「+」選取）。", .ja: "2. 「システム設定を開く」→ Finder から PopMac.app を一覧へドラッグ（または左下の「＋」で選択）。", .de: "2. „Systemeinstellungen öffnen“ → PopMac.app in die Liste ziehen (oder unten links „+“ klicken).", .ko: "2. '시스템 설정 열기' → Finder에서 PopMac.app을 목록으로 드래그 (또는 좌측 하단 '+' 클릭).", .fr: "2. Ouvrez Réglages Système → glissez PopMac.app dans la liste (ou cliquez sur « + »)."],
            "fda.step3": [.en: "3. Toggle PopMac ON and click 'Re-check Permission' below.", .zhHans: "3. 打开 PopMac 右侧开关，然后点击下方「重新检测权限」（如提示重新打开应用，同意即可）。", .zhHant: "3. 開啟 PopMac 右側開關，然後點擊下方「重新檢測權限」。", .ja: "3. PopMac のスイッチをオンにし、下の「権限を再確認」をクリックします。", .de: "3. Schalter bei PopMac aktivieren und unten „Erneut prüfen“ klicken.", .ko: "3. PopMac 스위치를 켠 뒤 아래 '권한 다시 확인'을 클릭하세요.", .fr: "3. Activez PopMac puis cliquez sur « Vérifier à nouveau »."],
            "fda.copyApps": [.en: "Copy to /Applications", .zhHans: "一键复制到 /Applications", .zhHant: "一鍵複製到 /Applications", .ja: "/Applications へコピー", .de: "In /Applications kopieren", .ko: "/Applications로 복사", .fr: "Copier dans /Applications"],
            "fda.revealApp": [.en: "Reveal PopMac.app in Finder", .zhHans: "在 Finder 显示 PopMac.app", .zhHant: "在 Finder 顯示 PopMac.app", .ja: "Finder で PopMac.app を表示", .de: "PopMac.app im Finder zeigen", .ko: "Finder에서 PopMac.app 보기", .fr: "Afficher PopMac.app dans Finder"],
            "fda.openSettings": [.en: "Open Settings & Float Drag Guide", .zhHans: "打开系统设置并置顶拖拽引导", .zhHant: "開啟系統設定並置頂拖曳引導", .ja: "設定を開いてドラッグ案内を表示", .de: "Einstellungen + Schwebende Drag-Hilfe", .ko: "설정 열기 & 드래그 안내 띄우기", .fr: "Ouvrir Réglages + Guide flottant"],
            "fda.recheck": [.en: "Re-check Permission", .zhHans: "重新检测权限", .zhHant: "重新檢測權限", .ja: "権限を再確認", .de: "Erneut prüfen", .ko: "권한 다시 확인", .fr: "Vérifier à nouveau"],
            "fda.currentPath": [.en: "Current app path: %@", .zhHans: "当前应用路径：%@", .zhHant: "目前應用路徑：%@", .ja: "現在のアプリ場所：%@", .de: "Aktueller App-Pfad: %@", .ko: "현재 앱 경로: %@", .fr: "Chemin actuel : %@"],
            "fda.dragMe": [.en: "Drag me", .zhHans: "按住拖动我", .zhHant: "按住拖動我", .ja: "ドラッグ", .de: "Zieh mich", .ko: "드래그", .fr: "Glissez-moi"],
            "fda.dragHintTitle": [.en: "Drag PopMac icon straight into System Settings", .zhHans: "直接把 PopMac 图标往右拖进「完全磁盘访问权限」列表", .zhHant: "直接將 PopMac 圖示往右拖進「完整磁碟存取權限」列表", .ja: "PopMac アイコンを右の「フルディスクアクセス」一覧へドラッグ", .de: "PopMac-Symbol nach rechts in „Festplattenvollzugriff“ ziehen", .ko: "PopMac 아이콘을 오른쪽 '전체 디스크 접근 권한' 목록으로 드래그", .fr: "Glissez l'icône PopMac dans la liste Accès complet à droite"],
            "fda.dragHintSub": [.en: "A compact drag card floats right over the left sidebar of System Settings — just drag PopMac straight into the list next to it.", .zhHans: "点击下方按钮打开系统设置后，迷你拖拽卡会自动浮在系统设置左侧栏位置，按住图标往右一拖即可完成授权。", .zhHant: "開啟系統設定後，迷你拖曳卡會自動浮在系統設定左側欄，按住圖示往右拖入列表即可。", .ja: "システム設定の左サイドバー上にミニカードが表示され、右の一覧へすぐドロップできます。", .de: "Eine kompakte Karte erscheint über der linken Seitenleiste der Systemeinstellungen — einfach nach rechts ziehen.", .ko: "시스템 설정 왼쪽 사이드바 위에 미니 카드가 표시되어 바로 오른쪽 목록으로 드래그할 수 있습니다.", .fr: "Une mini-carte s'affiche sur la barre latérale gauche de Réglages Système — glissez simplement vers la droite."],
            "fda.mockSettings": [.en: "Full Disk Access", .zhHans: "完全磁盘访问权限", .zhHant: "完整磁碟存取權限", .ja: "フルディスクアクセス", .de: "Festplattenvollzugriff", .ko: "전체 디스크 접근 권한", .fr: "Accès complet au disque"],
            "fda.autoPolling": [.en: "Auto-detecting permission every 1s...", .zhHans: "正在每秒自动检测授权状态...", .zhHant: "正在每秒自動偵測授權狀態...", .ja: "1秒ごとに権限を自動チェック中...", .de: "Prüfe Berechtigung jede Sekunde...", .ko: "1초마다 권한 상태를 자동 확인 중...", .fr: "Détection automatique chaque seconde..."],
            "fda.grantedTitle": [.en: "Full Disk Access Granted!", .zhHans: "完全磁盘访问权限已开启！", .zhHant: "完整磁碟存取權限已開啟！", .ja: "フルディスクアクセスが有効になりました！", .de: "Festplattenvollzugriff erteilt!", .ko: "전체 디스크 접근 권한이 허용되었습니다!", .fr: "Accès complet au disque accordé !"],
            "fda.grantedSub": [.en: "PopMac can now deeply scan Trash, Safari & protected app caches.", .zhHans: "现在可以深度扫描废纸篓、Safari 及受保护的应用缓存了。", .zhHant: "現在可深度掃描垃圾桶、Safari 與受保護的應用快取。", .ja: "ゴミ箱や Safari などの保護キャッシュも深くスキャンできます。", .de: "PopMac kann jetzt Papierkorb, Safari & geschützte Caches scannen.", .ko: "이제 휴지통, Safari 및 보호된 앱 캐시를 모두 스캔할 수 있습니다.", .fr: "PopMac peut désormais analyser la Corbeille, Safari et les caches protégés."],
            "fda.companionTitle": [.en: "Drag PopMac Up to System Settings", .zhHans: "拖拽授权助手（向上拖入上方列表）", .zhHant: "拖曳授權助手（向上拖入上方列表）", .ja: "ドラッグ権限ガイド（上の設定へドロップ）", .de: "Drag-Hilfe (nach oben in die Liste ziehen)", .ko: "드래그 권한 도우미 (위쪽 목록으로 드래그)", .fr: "Guide glisser-déposer (vers le haut)"],
            "fda.companionStep": [.en: "Hold the PopMac icon below and drag it UP into the Full Disk Access list above.", .zhHans: "按住下方 PopMac 图标，直接往上拖入上方「完全磁盘访问权限」列表中松手即可。", .zhHant: "按住下方 PopMac 圖示，直接往上拖入上方的「完整磁碟存取權限」列表即可。", .ja: "下の PopMac アイコンを掴み、真上の「フルディスクアクセス」一覧へドロップしてください。", .de: "Ziehen Sie das PopMac-Symbol unten direkt nach oben in die Liste darüber.", .ko: "아래 PopMac 아이콘을 잡아 바로 위 '전체 디스크 접근 권한' 목록에 놓으세요.", .fr: "Attrapez l'icône PopMac ci-dessous et glissez-la vers le haut dans la liste au-dessus."],
            "fda.relaunch": [.en: "Relaunch PopMac", .zhHans: "已授权？点此重启生效", .zhHant: "已授權？點此重啟生效", .ja: "再起動して反映", .de: "PopMac neu starten", .ko: "재시작하여 적용", .fr: "Relancer PopMac"],
            "fda.openSettingsAgain": [.en: "Reopen Settings", .zhHans: "再次打开设置", .zhHant: "再次開啟設定", .ja: "設定を再度開く", .de: "Einstellungen öffnen", .ko: "설정 다시 열기", .fr: "Rouvrir Réglages"],
            "fda.alreadyOnTitle": [
                .en: "Already toggled ON in Settings, yet still denied?",
                .zhHans: "系统设置里开关已打开，但仍提示无权限？",
                .zhHant: "系統設定開關已開啟，卻仍提示無權限？",
                .ja: "システム設定でオンなのに権限なしと表示される場合",
                .de: "In den Einstellungen aktiviert, aber weiterhin kein Zugriff?",
                .ko: "시스템 설정에서 켰는데도 권한 없음으로 표시되나요?",
                .fr: "Déjà activé dans Réglages mais toujours refusé ?"
            ],
            "fda.alreadyOnBody": [
                .en: "Updating an ad-hoc signed app changes its signature, so macOS keeps a stale ON entry. Select PopMac in Full Disk Access, click \"-\" at bottom-left to remove it, re-add /Applications/PopMac.app, then relaunch PopMac.",
                .zhHans: "升级覆盖后 macOS 会缓存旧版签名导致开关“假开启”（仅关闭再开通常无效）。请在列表选中 PopMac 点左下角「-」号彻底删除，再重新拖入 /Applications/PopMac.app 并点上方「重启生效」。",
                .zhHant: "升級覆蓋後 macOS 會快取舊版簽名導致開關「假開啟」。請在列表選取 PopMac 點左下角「-」移除舊紀錄，再重新拖入 /Applications/PopMac.app 並重啟 PopMac。",
                .ja: "アップデート後に macOS が旧署名を保持するためオン表示でも無効になることがあります。一覧から PopMac を選び左下の「−」で削除し、/Applications/PopMac.app を追加し直して再起動してください。",
                .de: "Nach Updates speichert macOS die alte Signatur. Wählen Sie PopMac in der Liste, entfernen Sie den Eintrag mit „-“, fügen Sie /Applications/PopMac.app neu hinzu und starten Sie PopMac neu.",
                .ko: "업데이트 후 macOS가 이전 서명을 캐시해 스위치가 켜져 있어도 거부될 수 있습니다. 목록에서 PopMac을 선택해 좌측 하단 '-'로 삭제한 뒤 /Applications/PopMac.app을 다시 추가하고 재시작하세요.",
                .fr: "Après une mise à jour, macOS peut conserver une ancienne signature. Sélectionnez PopMac, cliquez sur « - » pour le supprimer, ajoutez de nouveau /Applications/PopMac.app puis relancez PopMac."
            ],
            "cleaner.goAuthorize": [
                .en: "Grant Access",
                .zhHans: "去授权",
                .zhHant: "去授權",
                .ja: "権限を許可",
                .de: "Erlauben",
                .ko: "권한 허용",
                .fr: "Autoriser"
            ],

            // Menu Bar Display Mode
            "menubar.mode.title": [.en: "Menu Bar Display", .zhHans: "顶部菜单栏显示内容", .zhHant: "頂部選單列顯示內容", .ja: "メニューバー表示", .de: "Menüleisten-Anzeige", .ko: "메뉴 막대 표시", .fr: "Barre des menus"],
            "menubar.mode.sub": [.en: "Show icon only by default, or display a live metric next to the icon", .zhHans: "默认仅显示图标，也可按需在图标旁显示网速、CPU、内存、GPU 或温度", .zhHant: "預設僅顯示圖示，也可按需顯示網速、CPU、記憶體、GPU 或溫度", .ja: "標準はアイコンのみ。通信速度・CPU・メモリ・GPU・温度を表示可能", .de: "Standardmäßig nur Symbol, optional mit Live-Messwert daneben", .ko: "기본값은 아이콘만 표시하며 네트워크·CPU·메모리·GPU·온도를 선택할 수 있습니다", .fr: "Icône seule par défaut, ou affiche une mesure en direct à côté"],
            "menubar.mode.iconOnly": [.en: "Icon Only", .zhHans: "仅图标", .zhHant: "僅圖示", .ja: "アイコンのみ", .de: "Nur Symbol", .ko: "아이콘만", .fr: "Icône seule"],
            "menubar.mode.network": [.en: "Network", .zhHans: "实时网速", .zhHant: "即時網速", .ja: "通信速度", .de: "Netzwerk", .ko: "네트워크", .fr: "Réseau"],
            "menubar.mode.cpu": [.en: "CPU %", .zhHans: "CPU 占用", .zhHant: "CPU 佔用", .ja: "CPU %", .de: "CPU %", .ko: "CPU %", .fr: "CPU %"],
            "menubar.mode.memory": [.en: "RAM %", .zhHans: "内存占用", .zhHant: "記憶體佔用", .ja: "メモリ %", .de: "RAM %", .ko: "메모리 %", .fr: "RAM %"],
            "menubar.mode.gpu": [.en: "GPU %", .zhHans: "GPU 占用", .zhHant: "GPU 佔用", .ja: "GPU %", .de: "GPU %", .ko: "GPU %", .fr: "GPU %"],
            "menubar.mode.cpuMemory": [.en: "CPU · RAM", .zhHans: "CPU · 内存", .zhHant: "CPU · 記憶體", .ja: "CPU · メモリ", .de: "CPU · RAM", .ko: "CPU · 메모리", .fr: "CPU · RAM"],
            "menubar.mode.disk": [.en: "SSD %", .zhHans: "磁盘占用", .zhHant: "磁碟佔用", .ja: "SSD %", .de: "SSD %", .ko: "SSD %", .fr: "SSD %"],
            "menubar.mode.temperature": [.en: "Temp °C", .zhHans: "芯片温度", .zhHant: "晶片溫度", .ja: "温度 °C", .de: "Temp °C", .ko: "온도 °C", .fr: "Temp °C"]
        ]
    }

    // MARK: 7. App Uninstaller

    private static func uninstallerBlock() -> Dict {
        [
            "uninst.search": [.en: "Search installed apps...", .zhHans: "搜索已安装应用...", .zhHant: "搜尋已安裝應用...", .ja: "アプリを検索...", .de: "Installierte Apps suchen...", .ko: "설치된 앱 검색...", .fr: "Rechercher une app..."],
            "uninst.sortName": [.en: "Name", .zhHans: "按名称", .zhHant: "按名稱", .ja: "名前順", .de: "Name", .ko: "이름순", .fr: "Nom"],
            "uninst.sortSize": [.en: "Size", .zhHans: "按大小", .zhHant: "按大小", .ja: "サイズ順", .de: "Größe", .ko: "크기순", .fr: "Taille"],
            "uninst.appsCount": [.en: "%d Installed Apps", .zhHans: "已安装 %d 款应用", .zhHant: "已安裝 %d 款應用", .ja: "%d 個のアプリ", .de: "%d installierte Apps", .ko: "설치된 앱 %d개", .fr: "%d apps installées"],
            "uninst.running": [.en: "Running", .zhHans: "运行中", .zhHant: "運行中", .ja: "実行中", .de: "Aktiv", .ko: "실행 중", .fr: "Actif"],
            "uninst.requiresAdminBadge": [.en: "Admin Auth", .zhHans: "需系统授权", .zhHant: "需系統授權", .ja: "管理者認証", .de: "Admin-Auth", .ko: "시스템 인증 필요", .fr: "Auth. admin"],
            "uninst.requiresAdminHelp": [
                .en: "Installed by root or Mac App Store. Uninstalling will prompt for Touch ID / administrator password once to move it safely to Trash.",
                .zhHans: "该应用由 root 或 Mac App Store 安装，卸载时将弹出一次系统 Touch ID / 密码授权框安全移入废纸篓。",
                .zhHant: "該應用由 root 或 Mac App Store 安裝，解除安裝時將彈出一次系統 Touch ID / 密碼授權框安全移至垃圾桶。",
                .ja: "root または Mac App Store 経由でインストールされています。削除時に管理者認証（Touch ID／パスワード）が1回表示されます。",
                .de: "Über root oder den Mac App Store installiert. Beim Entfernen wird einmalig nach Touch ID / Admin-Passwort gefragt.",
                .ko: "root 또는 Mac App Store를 통해 설치된 앱입니다. 제거 시 Touch ID 또는 관리자 암호 인증 창이 한 번 표시됩니다.",
                .fr: "Installé par root ou le Mac App Store. La désinstallation demandera une autorisation Touch ID / administrateur."
            ],
            "uninst.selectAppTitle": [.en: "Select an App to Inspect", .zhHans: "选择左侧应用查看残留", .zhHant: "選擇左側應用檢視殘留", .ja: "左からアプリを選択してください", .de: "App links auswählen", .ko: "왼쪽에서 앱을 선택하세요", .fr: "Sélectionnez une app à gauche"],
            "uninst.selectAppSub": [.en: "PopMac scans Application Support, Caches, Preferences, Containers, Logs & LaunchAgents so you can uninstall cleanly to Trash.", .zhHans: "自动扫描应用本体及 ~/Library 下的偏好设置、缓存、容器、日志与启动项，勾选后安全移入废纸篓。", .zhHant: "自動掃描應用本體及 ~/Library 下的快取、偏好設定、容器與日誌，安全移至垃圾桶。", .ja: "アプリ本体と Library 内の設定・キャッシュ・コンテナ・ログを検出し、安全にゴミ箱へ移動します。", .de: "Findet App-Bundle sowie Caches, Einstellungen, Container & Logs zum rückstandsfreien Entfernen.", .ko: "앱 본체와 Library 내 캐시, 설정, 컨테이너, 로그를 모두 찾아 안전하게 휴지통으로 제거합니다.", .fr: "Détecte l'app ainsi que ses caches, préférences, conteneurs et journaux pour une suppression propre."],
            "uninst.relatedHeader": [.en: "App & Related Files (%d items · Selected %@)", .zhHans: "应用本体与关联残留（共 %d 项 · 已选 %@）", .zhHant: "應用本體與關聯殘留（共 %d 項 · 已選 %@）", .ja: "本体と関連ファイル（%d 件 · 選択 %@）", .de: "App & zugehörige Dateien (%d · Gewählt %@)", .ko: "앱 본체 및 관련 파일 (%d개 · 선택 %@)", .fr: "App & fichiers associés (%d · Sélection %@)"],
            "uninst.leftoverSummary": [.en: "Total %@ (%d related files)", .zhHans: "总计 %@（含 %d 个关联文件/目录）", .zhHant: "總計 %@（含 %d 個關聯檔案）", .ja: "合計 %@（関連 %d 件）", .de: "Gesamt %@ (%d Einträge)", .ko: "총 %@ (관련 항목 %d개)", .fr: "Total %@ (%d éléments)"],
            "uninst.uninstallBtn": [.en: "Uninstall", .zhHans: "卸载", .zhHant: "解除安裝", .ja: "削除", .de: "Entfernen", .ko: "제거", .fr: "Désinstaller"],
            "uninst.confirmTitle": [.en: "Move App & Selected Files to Trash?", .zhHans: "确认将应用及所选残留移入废纸篓？", .zhHant: "確認將應用及所選殘留移至垃圾桶？", .ja: "アプリと選択ファイルをゴミ箱へ移動しますか？", .de: "App & gewählte Dateien in den Papierkorb?", .ko: "앱과 선택한 파일을 휴지통으로 이동할까요?", .fr: "Déplacer l'app et les fichiers vers la Corbeille ?"],
            "uninst.confirmMsg": [.en: "%@ — %d items (%@) will be moved safely to Trash and logged. Running apps will be quit gracefully first.", .zhHans: "「%@」的 %d 项文件（共 %@）将安全移入废纸篓并写入日志。如应用正在运行，会先自动退出。", .zhHant: "「%@」的 %d 項檔案（共 %@）將安全移至垃圾桶。若正在執行會先退出。", .ja: "「%@」の %d 件（%@）を安全にゴミ箱へ移動します。実行中の場合は先に終了します。", .de: "„%@“ — %d Einträge (%@) werden sicher in den Papierkorb verschoben. Laufende Apps werden zuerst beendet.", .ko: "'%@'의 %d개 항목(%@)을 휴지통으로 이동합니다. 실행 중인 앱은 먼저 종료됩니다.", .fr: "« %@ » — %d éléments (%@) seront déplacés vers la Corbeille. L'app sera quittée d'abord si active."],
            "uninst.kind.appBundle": [.en: "App Bundle", .zhHans: "应用本体", .zhHant: "應用本體", .ja: "アプリ本体", .de: "App-Paket", .ko: "앱 본체", .fr: "Application"],
            "uninst.kind.applicationSupport": [.en: "App Support", .zhHans: "应用支持", .zhHant: "應用支援", .ja: "サポート", .de: "Support", .ko: "앱 지원", .fr: "Support"],
            "uninst.kind.caches": [.en: "Cache", .zhHans: "缓存", .zhHant: "快取", .ja: "キャッシュ", .de: "Cache", .ko: "캐시", .fr: "Cache"],
            "uninst.kind.preferences": [.en: "Preferences", .zhHans: "偏好设置", .zhHant: "偏好設定", .ja: "環境設定", .de: "Einstellungen", .ko: "환경설정", .fr: "Préférences"],
            "uninst.kind.containers": [.en: "Container", .zhHans: "沙盒容器", .zhHant: "沙盒容器", .ja: "コンテナ", .de: "Container", .ko: "컨테이너", .fr: "Conteneur"],
            "uninst.kind.logs": [.en: "Logs", .zhHans: "日志", .zhHant: "日誌", .ja: "ログ", .de: "Logs", .ko: "로그", .fr: "Journaux"],
            "uninst.kind.savedState": [.en: "Saved State", .zhHans: "窗口快照", .zhHant: "視窗快照", .ja: "状態保存", .de: "Zustand", .ko: "창 상태", .fr: "État"],
            "uninst.kind.launchItems": [.en: "Launch Agent", .zhHans: "启动项", .zhHant: "啟動項", .ja: "起動項目", .de: "Autostart", .ko: "시작 항목", .fr: "Démarrage"],
            "uninst.kind.other": [.en: "Other", .zhHans: "其他残留", .zhHant: "其他殘留", .ja: "その他", .de: "Sonstige", .ko: "기타", .fr: "Autre"],

            // AI Batch Analysis & Smart Classification (Ports, Startup, Processes & Junk Detail)
            "ai.batchAnalyze": [.en: "AI Analyze All", .zhHans: "AI 一键分析", .zhHant: "AI 一鍵分析", .ja: "AI で一括分析", .de: "KI Alle analysieren", .ko: "AI 일괄 분석", .fr: "Analyser tout (IA)"],
            "ai.batchAnalyzing": [.en: "Analyzing...", .zhHans: "AI 分析中...", .zhHant: "AI 分析中...", .ja: "AI で分析中...", .de: "KI analysiert...", .ko: "AI 분석 중...", .fr: "Analyse IA..."],
            "ai.batchReanalyze": [.en: "AI Re-analyze", .zhHans: "AI 重新分析", .zhHant: "AI 重新分析", .ja: "AI で再分析", .de: "KI Neu prüfen", .ko: "AI 다시 분석", .fr: "Réanalyser (IA)"],
            "ai.batchDoneToast": [
                .en: "AI analyzed & classified %d items",
                .zhHans: "AI 已完成 %d 项用途分析与智能分类",
                .zhHant: "AI 已完成 %d 項用途分析與智慧分類",
                .ja: "AI が %d 件の用途を分析・分類しました",
                .de: "KI hat %d Einträge analysiert & klassifiziert",
                .ko: "AI가 %d개 항목의 용도와 분류를 완료했습니다",
                .fr: "L'IA a analysé et classé %d éléments"
            ],
            "ai.batchDoneLocalToast": [
                .en: "Classified %d items with built-in rules (configure AI for deeper analysis)",
                .zhHans: "已用内置规则分析 %d 项（配置 AI Key 可获更精准模型解读）",
                .zhHant: "已用內建規則分析 %d 項（設定 AI Key 可獲更精準解讀）",
                .ja: "内蔵ルールで %d 件を分類しました（AI設定でさらに詳細に）",
                .de: "%d Einträge lokal klassifiziert (KI-Key für Tiefenanalyse konfigurieren)",
                .ko: "내장 규칙으로 %d개 분류 완료 (AI 키 설정 시 정밀 분석)",
                .fr: "%d éléments classés localement (configurez l'IA pour plus de détails)"
            ],
            "ai.cat.all": [.en: "All", .zhHans: "全部分类", .zhHant: "全部分類", .ja: "すべて", .de: "Alle", .ko: "전체 분류", .fr: "Toutes"],
            "ai.cat.dangerous": [.en: "Risky", .zhHans: "危险 / 异常", .zhHant: "危險 / 異常", .ja: "危険・注意", .de: "Riskant", .ko: "위험 / 주의", .fr: "À risque"],
            "ai.cat.system": [.en: "System Core", .zhHans: "系统不可关", .zhHant: "系統不可關", .ja: "システム必須", .de: "Systemkern", .ko: "시스템 필수", .fr: "Système"],
            "ai.cat.devTool": [.en: "Dev Tool", .zhHans: "开发调试", .zhHant: "開發除錯", .ja: "開発ツール", .de: "Entwicklung", .ko: "개발 도구", .fr: "Dév / Outils"],
            "ai.cat.commonApp": [.en: "Common App", .zhHans: "常用应用", .zhHant: "常用應用", .ja: "一般アプリ", .de: "Alltags-App", .ko: "일반 앱", .fr: "App courante"],
            "ai.cat.closable": [.en: "Optional", .zhHans: "可按需关闭", .zhHant: "可按需關閉", .ja: "停止可能", .de: "Optional", .ko: "끄기 가능", .fr: "Optionnel"],
            "ai.batchSourceLLM": [.en: "AI Classified", .zhHans: "AI 智能分类", .zhHant: "AI 智慧分類", .ja: "AI 自動分類", .de: "KI-Klassifizierung", .ko: "AI 자동 분류", .fr: "Classé par IA"],
            "ai.batchSourceLocal": [.en: "Built-in Rules", .zhHans: "内置规则分类", .zhHant: "內建規則分類", .ja: "内蔵ルール", .de: "Lokale Regeln", .ko: "내장 규칙", .fr: "Règles locales"],
            "ai.jcat.closable": [.en: "Safe to Delete", .zhHans: "放心可删", .zhHant: "放心可刪", .ja: "安全に削除可", .de: "Sicher löschbar", .ko: "안전하게 삭제", .fr: "Sûr à supprimer"],
            "ai.jcat.devTool": [.en: "Dev Cache", .zhHans: "开发缓存", .zhHant: "開發快取", .ja: "開発キャッシュ", .de: "Dev-Cache", .ko: "개발 캐시", .fr: "Cache dév"],
            "ai.jcat.commonApp": [.en: "App Cache", .zhHans: "应用缓存", .zhHant: "應用快取", .ja: "アプリキャッシュ", .de: "App-Cache", .ko: "앱 캐시", .fr: "Cache app"],
            "ai.jcat.dangerous": [.en: "Caution", .zhHans: "谨慎确认", .zhHant: "謹慎確認", .ja: "要確認", .de: "Vorsicht", .ko: "주의 확인", .fr: "Prudence"],
            "ai.jcat.system": [.en: "Keep", .zhHans: "建议保留", .zhHant: "建議保留", .ja: "保持推奨", .de: "Behalten", .ko: "유지 권장", .fr: "Conserver"],
            "cleaner.detailSearch": [
                .en: "Search item name, path or AI note...",
                .zhHans: "搜索文件夹名称、路径或 AI 用途...",
                .zhHant: "搜尋資料夾名稱、路徑或 AI 用途...",
                .ja: "項目名・パス・AIメモを検索...",
                .de: "Name, Pfad oder KI-Hinweis suchen...",
                .ko: "항목명, 경로 또는 AI 설명 검색...",
                .fr: "Rechercher nom, chemin ou note IA..."
            ],
            "cleaner.detailSelectFiltered": [
                .en: "Select Visible (%d)",
                .zhHans: "全选当前 (%d)",
                .zhHant: "全選目前 (%d)",
                .ja: "表示中を全選択 (%d)",
                .de: "Sichtbare wählen (%d)",
                .ko: "현재 목록 전체 선택 (%d)",
                .fr: "Tout sélectionner (%d)"
            ],
            "cleaner.detailDeleteBtn": [
                .en: "Move to Trash (%d · %@)",
                .zhHans: "移入废纸篓 (%d 项 · %@)",
                .zhHant: "移至垃圾桶 (%d 項 · %@)",
                .ja: "ゴミ箱へ移動 (%d 件 · %@)",
                .de: "In Papierkorb (%d · %@)",
                .ko: "휴지통으로 이동 (%d개 · %@)",
                .fr: "Corbeille (%d · %@)"
            ],
            "cleaner.detailCleanedBanner": [
                .en: "Moved %d items to Trash · Freed %@",
                .zhHans: "已安全移入废纸篓 %d 项 · 释放 %@",
                .zhHant: "已移至垃圾桶 %d 項 · 釋放 %@",
                .ja: "%d 件をゴミ箱へ移動 · %@ 解放",
                .de: "%d Einträge gelöscht · %@ frei",
                .ko: "%d개 항목 이동 완료 · %@ 확보",
                .fr: "%d éléments supprimés · %@ libérés"
            ],
            "cleaner.detailDeleteOne": [
                .en: "Move to Trash",
                .zhHans: "移入废纸篓",
                .zhHant: "移至垃圾桶",
                .ja: "ゴミ箱へ移動",
                .de: "In Papierkorb",
                .ko: "휴지통으로 이동",
                .fr: "Mettre à la Corbeille"
            ],

            // In-App Auto-Update
            "update.checkNow": [
                .en: "Check for Updates",
                .zhHans: "检查新版本",
                .zhHant: "檢查新版本",
                .ja: "アップデートを確認",
                .de: "Nach Updates suchen",
                .ko: "업데이트 확인",
                .fr: "Vérifier les mises à jour"
            ],
            "update.availableTitle": [
                .en: "Update v%@ Ready",
                .zhHans: "发现新版本 v%@",
                .zhHant: "發現新版本 v%@",
                .ja: "新バージョン v%@",
                .de: "Update v%@ verfügbar",
                .ko: "새 버전 v%@ 출시",
                .fr: "Mise à jour v%@"
            ],
            "update.autoUpgradeBtn": [
                .en: "Auto Upgrade",
                .zhHans: "立即自动升级",
                .zhHant: "立即自動升級",
                .ja: "自動アップデート",
                .de: "Automatisch aktualisieren",
                .ko: "지금 자동 업그레이드",
                .fr: "Mettre à jour"
            ],
            "update.viewNotes": [
                .en: "View Release Page",
                .zhHans: "查看版本发布页",
                .zhHant: "檢視版本發佈頁",
                .ja: "リリースノートを見る",
                .de: "Release-Seite öffnen",
                .ko: "릴리스 페이지 열기",
                .fr: "Voir les notes de version"
            ],
            "update.checking": [
                .en: "Checking for updates...",
                .zhHans: "正在检查更新...",
                .zhHant: "正在檢查更新...",
                .ja: "アップデート確認中...",
                .de: "Suche nach Updates...",
                .ko: "업데이트 확인 중...",
                .fr: "Recherche de mises à jour..."
            ],
            "update.downloadingPct": [
                .en: "Downloading %d%%...",
                .zhHans: "正在下载 %d%%...",
                .zhHant: "正在下載 %d%%...",
                .ja: "ダウンロード中 %d%%...",
                .de: "Herunterladen %d%%...",
                .ko: "다운로드 중 %d%%...",
                .fr: "Téléchargement %d%%..."
            ],
            "update.verifying": [
                .en: "Verifying checksum...",
                .zhHans: "正在校验安装包...",
                .zhHant: "正在校驗安裝包...",
                .ja: "チェックサム検証中...",
                .de: "Prüfsumme wird verifiziert...",
                .ko: "체크섬 검증 중...",
                .fr: "Vérification en cours..."
            ],
            "update.installing": [
                .en: "Installing update...",
                .zhHans: "正在安装新版本...",
                .zhHant: "正在安裝新版本...",
                .ja: "アップデート適用中...",
                .de: "Update wird installiert...",
                .ko: "업데이트 설치 중...",
                .fr: "Installation en cours..."
            ],
            "update.relaunching": [
                .en: "Relaunching PopMac...",
                .zhHans: "正在重启 PopMac...",
                .zhHant: "正在重啟 PopMac...",
                .ja: "PopMac を再起動中...",
                .de: "PopMac wird neu gestartet...",
                .ko: "PopMac 다시 시작 중...",
                .fr: "Redémarrage de PopMac..."
            ],
            "update.foundToast": [
                .en: "New version v%@ is available",
                .zhHans: "发现新版本 v%@，可在左下角一键自动升级",
                .zhHant: "發現新版本 v%@，可在左下角一鍵自動升級",
                .ja: "新バージョン v%@ が利用可能です",
                .de: "Neue Version v%@ ist verfügbar",
                .ko: "새 버전 v%@을(를) 사용할 수 있습니다",
                .fr: "Nouvelle version v%@ disponible"
            ],
            "update.upToDateToast": [
                .en: "PopMac v%@ is up to date",
                .zhHans: "当前已是最新版本 v%@",
                .zhHant: "目前已是最新版本 v%@",
                .ja: "PopMac v%@ は最新です",
                .de: "PopMac v%@ ist aktuell",
                .ko: "PopMac v%@은(는) 최신 버전입니다",
                .fr: "PopMac v%@ est à jour"
            ],
            "update.checkFailedToast": [
                .en: "Update check failed: %@",
                .zhHans: "检查更新失败：%@",
                .zhHant: "檢查更新失敗：%@",
                .ja: "アップデート確認失敗：%@",
                .de: "Update-Prüfung fehlgeschlagen: %@",
                .ko: "업데이트 확인 실패: %@",
                .fr: "Échec de vérification : %@"
            ],
            "update.relaunchingToast": [
                .en: "Upgrading to v%@ and relaunching...",
                .zhHans: "正在升级到 v%@ 并自动重启...",
                .zhHant: "正在升級至 v%@ 並自動重啟...",
                .ja: "v%@ へアップグレードして再起動します...",
                .de: "Aktualisiere auf v%@ und starte neu...",
                .ko: "v%@으로 업그레이드 후 다시 시작합니다...",
                .fr: "Mise à jour vers v%@ et redémarrage..."
            ],
            "update.openedDMGToast": [
                .en: "Update DMG downloaded and opened — drag PopMac.app into Applications.",
                .zhHans: "新版本 DMG 已下载并打开，请拖入 Applications 完成覆盖升级",
                .zhHant: "新版本 DMG 已下載並開啟，請拖入 Applications 完成升級",
                .ja: "更新 DMG を開きました。Applications へドラッグしてください。",
                .de: "Update-DMG geöffnet — ziehe PopMac.app in Programme.",
                .ko: "업데이트 DMG가 열렸습니다. Applications로 드래그하세요.",
                .fr: "DMG ouvert — glissez PopMac.app dans Applications."
            ],
            "update.failedToast": [
                .en: "Auto upgrade failed: %@",
                .zhHans: "自动升级失败：%@",
                .zhHant: "自動升級失敗：%@",
                .ja: "自動アップデート失敗：%@",
                .de: "Auto-Update fehlgeschlagen: %@",
                .ko: "자동 업그레이드 실패: %@",
                .fr: "Échec de la mise à jour : %@"
            ],
            "cloud.memberSubtitle": [
                .en: "No API key needed · Full built-in AI unlocked forever",
                .zhHans: "免配 API Key · 全部内置 AI 智能分析已永久解锁",
                .zhHant: "免配 API Key · 全部內建 AI 智能分析已永久解鎖",
                .ja: "API キー不要 · 組み込み AI が永久アンロック済み",
                .de: "Kein API-Key nötig · Volle integrierte KI dauerhaft aktiv",
                .ko: "API 키 불필요 · 내장 AI 전체 영구 잠금 해제됨",
                .fr: "Aucune clé API requise · IA intégrée débloquée à vie"
            ],
            "cloud.trialSubtitle": [
                .en: "Free trial account · Upgrade to $1.99 Lifetime Pro for full AI",
                .zhHans: "免费试用账号 · 升级 $1.99 终身会员永久解锁全部 AI 功能",
                .zhHant: "免費試用帳號 · 升級 $1.99 終身會員永久解鎖全部 AI 功能",
                .ja: "無料トライアル · $1.99 買い切りで全 AI 機能を永久解放",
                .de: "Testkonto · Einmalig 1,99 $ für dauerhafte KI-Freischaltung",
                .ko: "무료 체험 계정 · $1.99 평생 회원으로 모든 AI 영구 해제",
                .fr: "Compte d'essai · 1,99 $ à vie pour débloquer toute l'IA"
            ],
            "cloud.memberBadge": [
                .en: "Lifetime Pro",
                .zhHans: "终身会员",
                .zhHant: "終身會員",
                .ja: "買い切り会員",
                .de: "Lifetime Pro",
                .ko: "평생 회원",
                .fr: "À vie Pro"
            ],
            "cloud.memberUnlocked": [
                .en: "AI Unlocked Forever",
                .zhHans: "AI 已永久解锁",
                .zhHant: "AI 已永久解鎖",
                .ja: "AI 永久アンロック",
                .de: "KI dauerhaft aktiv",
                .ko: "AI 영구 잠금 해제",
                .fr: "IA débloquée à vie"
            ],
            "cloud.trialLeftFmt": [
                .en: "%d left",
                .zhHans: "剩余 %d 次",
                .zhHant: "剩餘 %d 次",
                .ja: "残り %d 回",
                .de: "Noch %d",
                .ko: "%d회 남음",
                .fr: "%d restant(s)"
            ],
            "cloud.trialExhausted": [
                .en: "Trial Used Up",
                .zhHans: "试用已用完",
                .zhHant: "試用已用完",
                .ja: "試用終了",
                .de: "Aufgebraucht",
                .ko: "체험 소진됨",
                .fr: "Essai épuisé"
            ],
            "cloud.trialLabel": [
                .en: "Free AI Trial",
                .zhHans: "AI 免费试用",
                .zhHant: "AI 免費試用",
                .ja: "AI 無料体験",
                .de: "KI-Testversion",
                .ko: "AI 무료 체험",
                .fr: "Essai IA gratuit"
            ],
            "cloud.needUpgrade": [
                .en: "Upgrade Required",
                .zhHans: "需升级终身会员",
                .zhHant: "需升級終身會員",
                .ja: "アップグレードが必要",
                .de: "Upgrade erforderlich",
                .ko: "업그레이드 필요",
                .fr: "Mise à niveau requise"
            ],
            "cloud.redeemTitle": [
                .en: "Activation Code (Unlock Lifetime Pro)",
                .zhHans: "激活码 / 兑换码解锁终身会员",
                .zhHant: "啟用碼 / 兌換碼解鎖終身會員",
                .ja: "アクティベーションコードで永久解放",
                .de: "Aktivierungscode (Lifetime Pro freischalten)",
                .ko: "활성화 코드로 평생 회원 잠금 해제",
                .fr: "Code d'activation (Débloquer À vie Pro)"
            ],
            "cloud.redeemBtn": [
                .en: "Redeem",
                .zhHans: "立即兑换",
                .zhHant: "立即兌換",
                .ja: "適用する",
                .de: "Einlösen",
                .ko: "등록하기",
                .fr: "Activer"
            ],
            "cloud.upgradeBtn": [
                .en: "Upgrade to Lifetime ($1.99)",
                .zhHans: "升级终身会员 ($1.99)",
                .zhHant: "升級終身會員 ($1.99)",
                .ja: "買い切り会員 ($1.99)",
                .de: "Lifetime Pro (1,99 $)",
                .ko: "평생 회원 업그레이드 ($1.99)",
                .fr: "Passer À vie (1,99 $)"
            ],
            "cloud.refreshStatus": [
                .en: "Refresh",
                .zhHans: "刷新状态",
                .zhHant: "重新整理狀態",
                .ja: "状態を更新",
                .de: "Aktualisieren",
                .ko: "상태 새로고침",
                .fr: "Actualiser"
            ],
            "cloud.autoSyncWatching": [
                .en: "Auto-detecting payment...",
                .zhHans: "自动感应付款状态中…",
                .zhHant: "自動感應付款狀態中…",
                .ja: "決済ステータスを自動検知中…",
                .de: "Zahlungsstatus wird automatisch geprüft…",
                .ko: "결제 상태 자동 감지 중…",
                .fr: "Détection automatique du paiement…"
            ],
            "cloud.autoSynced": [
                .en: "Membership synced automatically",
                .zhHans: "会员状态已自动同步",
                .zhHant: "會員狀態已自動同步",
                .ja: "会員ステータス自動同期済み",
                .de: "Mitgliedschaft automatisch synchronisiert",
                .ko: "멤버십 자동 동기화됨",
                .fr: "Abonnement synchronisé automatiquement"
            ],
            "cloud.memberActivatedToast": [
                .en: "Lifetime Pro detected! All AI features are now unlocked.",
                .zhHans: "检测到已升级终身会员！全部 AI 功能已自动解锁",
                .zhHant: "偵測到已升級終身會員！全部 AI 功能已自動解鎖",
                .ja: "買い切り会員へのアップグレードを検知しました！全 AI 機能が利用可能です",
                .de: "Lifetime Pro erkannt! Alle KI-Funktionen sind freigeschaltet.",
                .ko: "평생 회원 업그레이드가 감지되었습니다! 모든 AI 기능이 잠금 해제되었습니다.",
                .fr: "Pro à vie détecté ! Toutes les fonctions IA sont débloquées."
            ],
            "cloud.signOut": [
                .en: "Sign Out",
                .zhHans: "退出登录",
                .zhHant: "登出",
                .ja: "サインアウト",
                .de: "Abmelden",
                .ko: "로그아웃",
                .fr: "Se déconnecter"
            ],
            "cloud.providerOfficial": [
                .en: "PopMac Cloud (Built-in)",
                .zhHans: "PopMac Cloud（官方内置）",
                .zhHant: "PopMac Cloud（官方內建）",
                .ja: "PopMac Cloud（標準内蔵）",
                .de: "PopMac Cloud (Integriert)",
                .ko: "PopMac Cloud (기본 내장)",
                .fr: "PopMac Cloud (Intégré)"
            ],
            "cloud.providerLockedSuffix": [
                .en: " (Lifetime Pro)",
                .zhHans: "（仅限终身会员）",
                .zhHant: "（僅限終身會員）",
                .ja: "（買い切り限定）",
                .de: " (Lifetime Pro)",
                .ko: " (평생 회원 전용)",
                .fr: " (À vie Pro)"
            ],
            "cloud.customUnlockedBadge": [
                .en: "Custom Models Unlocked",
                .zhHans: "已解锁自定义模型",
                .zhHant: "已解鎖自訂模型",
                .ja: "カスタムモデル解放済み",
                .de: "Eigene Modelle freigeschaltet",
                .ko: "사용자 지정 모델 해제됨",
                .fr: "Modèles perso débloqués"
            ],
            "cloud.customLockedBadge": [
                .en: "Custom Models: Lifetime Pro",
                .zhHans: "自定义模型仅限终身会员",
                .zhHant: "自訂模型僅限終身會員",
                .ja: "カスタムモデルは買い切り限定",
                .de: "Eigene Modelle: Lifetime Pro",
                .ko: "사용자 지정 모델: 평생 회원 전용",
                .fr: "Modèles perso : À vie Pro"
            ],
            "cloud.lockedTitleFmt": [
                .en: "%@ requires Lifetime Pro",
                .zhHans: "「%@」为终身会员专属能力",
                .zhHant: "「%@」為終身會員專屬能力",
                .ja: "「%@」は買い切り会員限定です",
                .de: "„%@“ erfordert Lifetime Pro",
                .ko: "'%@'은(는) 평생 회원 전용 기능입니다",
                .fr: "« %@ » nécessite À vie Pro"
            ],
            "cloud.lockedDesc": [
                .en: "Free accounts include 2 PopMac Cloud trials. Upgrade once for $1.99 to unlock custom API keys & local Ollama.",
                .zhHans: "免费账号可使用 PopMac Cloud 试用 2 次；一次性 $1.99 升级终身会员后，即可自由配置自有 API Key 或本地 Ollama 模型。",
                .zhHant: "免費帳號可使用 PopMac Cloud 試用 2 次；一次性 $1.99 升級終身會員後，即可自由設定自有 API Key 或本機 Ollama 模型。",
                .ja: "無料アカウントは 2 回試用可能。$1.99 の買い切りで独自 API キーやローカル Ollama を自由に設定できます。",
                .de: "Kostenlose Konten enthalten 2 PopMac-Cloud-Tests. Für einmalig 1,99 $ lassen sich eigene API-Keys & lokales Ollama nutzen.",
                .ko: "무료 계정은 2회 무료 체험이 제공됩니다. $1.99 평생 회원 업그레이드 시 직접 API 키와 로컬 Ollama를 설정할 수 있습니다.",
                .fr: "Les comptes gratuits incluent 2 essais. Passez À vie pour 1,99 $ afin de configurer vos propres clés API ou Ollama."
            ],
            "cloud.loginTitle": [
                .en: "Sign in to PopMac Cloud AI (2 Free Trials)",
                .zhHans: "登录 PopMac Cloud AI（注册免费试用 2 次）",
                .zhHant: "登入 PopMac Cloud AI（註冊免費試用 2 次）",
                .ja: "PopMac Cloud AI にサインイン（2 回無料体験）",
                .de: "Bei PopMac Cloud AI anmelden (2 Tests gratis)",
                .ko: "PopMac Cloud AI 로그인 (2회 무료 체험)",
                .fr: "Connexion à PopMac Cloud AI (2 essais gratuits)"
            ],
            "cloud.loginDesc": [
                .en: "Authorize on popmac.app in your browser for 2 free AI trials, or upgrade once ($1.99) for Lifetime Pro.",
                .zhHans: "点击按钮将在浏览器打开 popmac.app 完成授权，登录即享 2 次免费试用；升级 $1.99 终身会员永久解锁。",
                .zhHant: "點擊按鈕將在瀏覽器開啟 popmac.app 完成授權，登入即享 2 次免費試用；升級 $1.99 終身會員永久解鎖。",
                .ja: "ブラウザで popmac.app を開いて認証すると 2 回無料体験可能。$1.99 で永久アンロック。",
                .de: "Im Browser auf popmac.app anmelden für 2 kostenlose KI-Tests oder für 1,99 $ dauerhaft freischalten.",
                .ko: "브라우저에서 popmac.app 인증 후 2회 무료 체험을 시작하거나 $1.99로 평생 잠금 해제하세요.",
                .fr: "Connectez-vous sur popmac.app pour 2 essais gratuits ou débloquez l'IA à vie pour 1,99 $."
            ],
            "cloud.waitingBrowser": [
                .en: "Waiting for browser authorization...",
                .zhHans: "正在等待网页授权完成，客户端将自动登录...",
                .zhHant: "正在等待網頁授權完成，用戶端將自動登入...",
                .ja: "ブラウザでの認証を待機しています...",
                .de: "Warte auf Browser-Autorisierung...",
                .ko: "브라우저 인증 완료 대기 중...",
                .fr: "En attente de l'autorisation du navigateur..."
            ],
            "cloud.reopenBrowser": [
                .en: "Reopen Browser",
                .zhHans: "重新打开网页",
                .zhHant: "重新開啟網頁",
                .ja: "ブラウザを再開",
                .de: "Browser erneut öffnen",
                .ko: "브라우저 다시 열기",
                .fr: "Rouvrir le navigateur"
            ],
            "cloud.openingBrowser": [
                .en: "Opening...",
                .zhHans: "正在打开...",
                .zhHant: "正在開啟...",
                .ja: "開いています...",
                .de: "Wird geöffnet...",
                .ko: "여는 중...",
                .fr: "Ouverture..."
            ],
            "cloud.webLoginBtn": [
                .en: "Sign in via Browser",
                .zhHans: "打开网页一键登录",
                .zhHant: "開啟網頁一鍵登入",
                .ja: "ブラウザでサインイン",
                .de: "Im Browser anmelden",
                .ko: "웹 브라우저로 로그인",
                .fr: "Connexion via navigateur"
            ],
            "cloud.viewPricingBtn": [
                .en: "Pricing & Website",
                .zhHans: "查看套餐 / 官网",
                .zhHant: "檢視方案 / 官網",
                .ja: "料金・公式サイト",
                .de: "Preise & Website",
                .ko: "요금제 / 웹사이트",
                .fr: "Tarifs & site web"
            ],
            "cloud.altEmailDisclosure": [
                .en: "Or sign in with 6-digit email code",
                .zhHans: "备选：在应用内直接输入邮箱验证码登录",
                .zhHant: "備選：在應用內直接輸入信箱驗證碼登入",
                .ja: "またはアプリ内でメール認証コードを入力",
                .de: "Alternativ mit 6-stelligem E-Mail-Code anmelden",
                .ko: "또는 앱 내에서 이메일 6자리 코드로 로그인",
                .fr: "Ou se connecter par code e-mail à 6 chiffres"
            ],
            "cloud.sendCode": [
                .en: "Send Code",
                .zhHans: "发送验证码",
                .zhHant: "傳送驗證碼",
                .ja: "コードを送信",
                .de: "Code senden",
                .ko: "코드 전송",
                .fr: "Envoyer le code"
            ],
            "cloud.resendCode": [
                .en: "Resend",
                .zhHans: "重发",
                .zhHant: "重發",
                .ja: "再送",
                .de: "Erneut senden",
                .ko: "재전송",
                .fr: "Renvoyer"
            ],
            "cloud.codePlaceholder": [
                .en: "Enter 6-digit code",
                .zhHans: "输入 6 位数字验证码",
                .zhHant: "輸入 6 位數字驗證碼",
                .ja: "6 桁の認証コードを入力",
                .de: "6-stelligen Code eingeben",
                .ko: "6자리 인증 코드 입력",
                .fr: "Saisissez le code à 6 chiffres"
            ],
            "cloud.verifyLogin": [
                .en: "Verify & Sign In",
                .zhHans: "验证登录",
                .zhHant: "驗證登入",
                .ja: "認証してサインイン",
                .de: "Bestätigen & anmelden",
                .ko: "인증 및 로그인",
                .fr: "Vérifier et se connecter"
            ],
            "cloud.openingBrowserMsg": [
                .en: "Opening browser authorization page...",
                .zhHans: "正在打开浏览器授权页...",
                .zhHant: "正在開啟瀏覽器授權頁...",
                .ja: "ブラウザ認証ページを開いています...",
                .de: "Browser-Autorisierungsseite wird geöffnet...",
                .ko: "브라우저 인증 페이지 여는 중...",
                .fr: "Ouverture de la page d'autorisation..."
            ],
            "cloud.browserOpenedMsg": [
                .en: "Browser opened — PopMac will sign in automatically once approved.",
                .zhHans: "已在浏览器打开授权页，完成后将自动返回登录...",
                .zhHant: "已在瀏覽器開啟授權頁，完成後將自動返回登入...",
                .ja: "ブラウザで認証を完了すると自動的にサインインされます。",
                .de: "Browser geöffnet — PopMac meldet sich nach Freigabe automatisch an.",
                .ko: "브라우저에서 인증을 완료하면 자동으로 로그인됩니다.",
                .fr: "Navigateur ouvert — PopMac se connectera automatiquement après validation."
            ],
            "cloud.authTimeoutMsg": [
                .en: "Browser sign-in timed out. Please try again.",
                .zhHans: "网页授权超时，请重新点击登录",
                .zhHant: "網頁授權逾時，請重新點擊登入",
                .ja: "認証がタイムアウトしました。再度お試しください。",
                .de: "Zeitüberschreitung bei der Anmeldung. Bitte erneut versuchen.",
                .ko: "웹 인증 시간이 초과되었습니다. 다시 시도해 주세요.",
                .fr: "Délai d'autorisation expiré. Veuillez réessayer."
            ],
            "cloud.authExpiredMsg": [
                .en: "Authorization expired. Please sign in again.",
                .zhHans: "网页授权已过期，请重新点击登录",
                .zhHant: "網頁授權已過期，請重新點擊登入",
                .ja: "認証の有効期限が切れました。再度サインインしてください。",
                .de: "Autorisierung abgelaufen. Bitte erneut anmelden.",
                .ko: "웹 인증이 만료되었습니다. 다시 로그인해 주세요.",
                .fr: "Autorisation expirée. Veuillez vous reconnecter."
            ],
            "cloud.signedInMemberFmt": [
                .en: "Signed in as %@ · Lifetime Pro",
                .zhHans: "已登录 %@ · 终身会员",
                .zhHant: "已登入 %@ · 終身會員",
                .ja: "%@ でサインイン済み · 買い切り会員",
                .de: "Angemeldet als %@ · Lifetime Pro",
                .ko: "%@ 로그인됨 · 평생 회원",
                .fr: "Connecté : %@ · À vie Pro"
            ],
            "cloud.signedInTrialFmt": [
                .en: "Signed in as %@ · %d free trial(s) left",
                .zhHans: "已登录 %@ · 剩余 %d 次免费试用",
                .zhHant: "已登入 %@ · 剩餘 %d 次免費試用",
                .ja: "%@ でサインイン済み · 無料体験残り %d 回",
                .de: "Angemeldet als %@ · noch %d Test(s)",
                .ko: "%@ 로그인됨 · 무료 체험 %d회 남음",
                .fr: "Connecté : %@ · %d essai(s) restant(s)"
            ],
            "cloud.enterEmailMsg": [
                .en: "Please enter your email address",
                .zhHans: "请输入邮箱地址",
                .zhHant: "請輸入信箱地址",
                .ja: "メールアドレスを入力してください",
                .de: "Bitte E-Mail-Adresse eingeben",
                .ko: "이메일 주소를 입력해 주세요",
                .fr: "Veuillez saisir votre adresse e-mail"
            ],
            "cloud.loginMemberOk": [
                .en: "Signed in · Lifetime Pro active",
                .zhHans: "登录成功 · 终身会员已激活",
                .zhHant: "登入成功 · 終身會員已啟用",
                .ja: "サインイン成功 · 買い切り会員有効",
                .de: "Angemeldet · Lifetime Pro aktiv",
                .ko: "로그인 성공 · 평생 회원 활성화됨",
                .fr: "Connecté · À vie Pro actif"
            ],
            "cloud.loginTrialGrantedFmt": [
                .en: "Signed in! %d free AI trial(s) unlocked",
                .zhHans: "登录成功！获赠 %d 次免费 AI 试用",
                .zhHant: "登入成功！獲贈 %d 次免費 AI 試用",
                .ja: "サインイン成功！AI 無料体験 %d 回付与",
                .de: "Angemeldet! %d kostenlose KI-Tests erhalten",
                .ko: "로그인 성공! 무료 AI 체험 %d회 지급됨",
                .fr: "Connecté ! %d essai(s) IA gratuit(s) offerts"
            ],
            "cloud.loginTrialLeftFmt": [
                .en: "Signed in · %d free trial(s) left",
                .zhHans: "登录成功 · 剩余 %d 次免费试用",
                .zhHant: "登入成功 · 剩餘 %d 次免費試用",
                .ja: "サインイン成功 · 無料体験残り %d 回",
                .de: "Angemeldet · noch %d KI-Test(s)",
                .ko: "로그인 성공 · 무료 체험 %d회 남음",
                .fr: "Connecté · %d essai(s) restant(s)"
            ],
            "cloud.enterCodeMsg": [
                .en: "Please enter an activation code",
                .zhHans: "请输入激活码 / 兑换码",
                .zhHant: "請輸入啟用碼 / 兌換碼",
                .ja: "アクティベーションコードを入力してください",
                .de: "Bitte Aktivierungscode eingeben",
                .ko: "활성화 코드를 입력해 주세요",
                .fr: "Veuillez saisir un code d'activation"
            ],
            "cloud.signInFirstMsg": [
                .en: "Please sign in to your PopMac account first",
                .zhHans: "请先登录 PopMac 账号",
                .zhHant: "請先登入 PopMac 帳號",
                .ja: "先に PopMac アカウントにサインインしてください",
                .de: "Bitte zuerst bei deinem PopMac-Konto anmelden",
                .ko: "먼저 PopMac 계정에 로그인해 주세요",
                .fr: "Veuillez d'abord vous connecter à votre compte PopMac"
            ],
            "cloud.signedOutMsg": [
                .en: "Signed out of PopMac Cloud",
                .zhHans: "已退出 PopMac Cloud 账号",
                .zhHant: "已登出 PopMac Cloud 帳號",
                .ja: "PopMac Cloud からサインアウトしました",
                .de: "Von PopMac Cloud abgemeldet",
                .ko: "PopMac Cloud에서 로그아웃되었습니다",
                .fr: "Déconnecté de PopMac Cloud"
            ],
            "cloud.redeemOkFallback": [
                .en: "Redeemed! PopMac Lifetime Pro unlocked",
                .zhHans: "兑换成功！已解锁 PopMac 终身会员",
                .zhHant: "兌換成功！已解鎖 PopMac 終身會員",
                .ja: "適用完了！PopMac 買い切り会員が解放されました",
                .de: "Eingelöst! PopMac Lifetime Pro freigeschaltet",
                .ko: "등록 완료! PopMac 평생 회원이 활성화되었습니다",
                .fr: "Activé ! PopMac À vie Pro débloqué"
            ],
            "cloud.deviceWarningTitle": [
                .en: "Multi-Device Sign-In Notice",
                .zhHans: "多设备登录安全提醒",
                .zhHant: "多裝置登入安全提醒",
                .ja: "複数デバイスでのサインイン警告",
                .de: "Hinweis zur Mehrfachanmeldung",
                .ko: "다중 기기 로그인 보안 알림",
                .fr: "Alerte de connexion multi-appareils"
            ],
            "cloud.deviceWarningDismiss": [
                .en: "Got It",
                .zhHans: "我知道了",
                .zhHant: "我知道了",
                .ja: "確認しました",
                .de: "Verstanden",
                .ko: "확인",
                .fr: "Compris"
            ],
            "cloud.deviceWarningFmt": [
                .en: "This account has been used across %d devices (recommended limit: %d). Please do not share your account; frequent device switching may restrict AI access.",
                .zhHans: "安全提醒：检测到当前账号已切换登录过 %d 台设备（建议上限 %d 台）。请勿多人共享账号，继续异常切换设备可能会导致 AI 服务受限。",
                .zhHant: "安全提醒：偵測到目前帳號已切換登入過 %d 台裝置（建議上限 %d 台）。請勿多人共享帳號，繼續異常切換裝置可能會導致 AI 服務受限。",
                .ja: "セキュリティ通知：このアカウントは %d 台のデバイスで使用されています（推奨上限 %d 台）。アカウントの共有はお控えください。頻繁な切り替えにより AI 利用が制限される場合があります。",
                .de: "Sicherheitshinweis: Dieses Konto wurde auf %d Geräten verwendet (empfohlenes Limit: %d). Bitte teile dein Konto nicht; häufige Gerätewechsel können den KI-Zugang einschränken.",
                .ko: "보안 알림: 이 계정은 %d대의 기기에서 로그인되었습니다(권장 한도 %d대). 계정을 공유하지 마세요. 비정상적인 기기 전환이 계속되면 AI 서비스가 제한될 수 있습니다.",
                .fr: "Alerte sécurité : ce compte a été utilisé sur %d appareils (limite recommandée : %d). Merci de ne pas partager votre compte, au risque de limiter l'accès à l'IA."
            ],
            "cloud.deviceBlockedFmt": [
                .en: "This account has reached %d devices (limit: %d) and official AI access is temporarily restricted. Please contact support to unbind old devices.",
                .zhHans: "检测到当前账号已在 %d 台设备上登录使用（上限 %d 台），已暂时限制官方 AI 服务。请勿多人共享账号，如有换机需求请联系管理员解绑旧设备。",
                .zhHant: "偵測到目前帳號已在 %d 台裝置上登入使用（上限 %d 台），已暫時限制官方 AI 服務。請勿多人共享帳號，如有換機需求請聯繫管理員解綁舊裝置。",
                .ja: "このアカウントは %d 台のデバイスで使用されたため（上限 %d 台）、公式 AI 機能が一時的に制限されています。機種変更の場合は管理者へ旧デバイスの解除をご連絡ください。",
                .de: "Dieses Konto wurde auf %d Geräten verwendet (Limit: %d); der offizielle KI-Dienst ist vorübergehend eingeschränkt. Bitte kontaktiere den Support zum Entfernen alter Geräte.",
                .ko: "이 계정은 %d대의 기기에서 사용되어(한도 %d대) 공식 AI 서비스가 일시 제한되었습니다. 기기 변경 시 관리자에게 기존 기기 해제를 요청해 주세요.",
                .fr: "Ce compte a atteint %d appareils (limite : %d) et l'accès IA officiel est temporairement restreint. Contactez le support pour dissocier d'anciens appareils."
            ],

            // Home — One-Click Smart Checkup
            "home.title": [
                .en: "Smart Checkup",
                .zhHans: "一键全盘体检",
                .zhHant: "一鍵全盤體檢",
                .ja: "スマート診断",
                .de: "Schnell-Check",
                .ko: "원클릭 종합 점검",
                .fr: "Bilan intelligent"
            ],
            "home.subtitle": [
                .en: "Run System Junk, App Junk, and Full Risk & Malware Scan in a single click.",
                .zhHans: "一次点击，同步完成系统垃圾扫描、应用垃圾扫描与全面风险检测，快速掌握 Mac 状态。",
                .zhHant: "一次點擊，同步完成系統垃圾掃描、應用垃圾掃描與全面風險檢測，快速掌握 Mac 狀態。",
                .ja: "システム不要ファイル・アプリ不要ファイル・総合リスク診断をワンクリックで一括実行します。",
                .de: "Systemmüll, App-Müll und vollständigen Risiko- & Malware-Scan mit einem Klick starten.",
                .ko: "한 번의 클릭으로 시스템 정크, 앱 정크, 전체 위험·악성코드 검사를 한꺼번에 실행합니다.",
                .fr: "Lancez nettoyage système, cache d'apps et audit de sécurité complet en un seul clic."
            ],
            "home.bigScanBtn": [
                .en: "Smart Scan",
                .zhHans: "一键体检",
                .zhHant: "一鍵體檢",
                .ja: "一括スキャン",
                .de: "Jetzt prüfen",
                .ko: "원클릭 검사",
                .fr: "Analyser"
            ],
            "home.bigScanSub": [
                .en: "3-in-1 Check",
                .zhHans: "3 项同步扫描",
                .zhHant: "3 項同步掃描",
                .ja: "3項目を同時診断",
                .de: "3-in-1 Prüfung",
                .ko: "3가지 동시 점검",
                .fr: "Contrôle 3-en-1"
            ],
            "home.scanningTitle": [
                .en: "Running 3-in-1 Smart Checkup…",
                .zhHans: "正在全面体检 Mac…",
                .zhHant: "正在全面體檢 Mac…",
                .ja: "Mac を総合スキャン中…",
                .de: "Mac-Komplettprüfung läuft…",
                .ko: "Mac 종합 점검 중…",
                .fr: "Analyse complète en cours…"
            ],
            "home.stopBtn": [
                .en: "Stop Scan",
                .zhHans: "停止扫描",
                .zhHant: "停止掃描",
                .ja: "スキャンを停止",
                .de: "Scan stoppen",
                .ko: "검사 중지",
                .fr: "Arrêter"
            ],
            "home.rescanBtn": [
                .en: "Scan Again",
                .zhHans: "重新体检",
                .zhHant: "重新體檢",
                .ja: "再スキャン",
                .de: "Erneut prüfen",
                .ko: "다시 점검",
                .fr: "Relancer"
            ],
            "home.cleanAllBtn": [
                .en: "Clean Selected (%@)",
                .zhHans: "清理选中 (%@)",
                .zhHant: "清理已選 (%@)",
                .ja: "選択分を削除 (%@)",
                .de: "Auswahl bereinigen (%@)",
                .ko: "선택 항목 정리 (%@)",
                .fr: "Nettoyer la sélection (%@)"
            ],
            "home.summaryReadyTitle": [
                .en: "Checkup Complete · %@ Reclaimable",
                .zhHans: "体检完成 · 发现可清理垃圾 %@",
                .zhHant: "體檢完成 · 發現可清理垃圾 %@",
                .ja: "診断完了 · %@ の空き容量を確保可能",
                .de: "Prüfung abgeschlossen · %@ freigebbar",
                .ko: "점검 완료 · %@ 확보 가능",
                .fr: "Bilan terminé · %@ récupérables"
            ],
            "home.summaryHealthyTitle": [
                .en: "Checkup Complete · Your Mac Looks Clean",
                .zhHans: "体检完成 · Mac 状态很干净",
                .zhHant: "體檢完成 · Mac 狀態很乾淨",
                .ja: "診断完了 · Mac は良好な状態です",
                .de: "Prüfung abgeschlossen · Dein Mac ist sauber",
                .ko: "점검 완료 · Mac 상태가 쾌적합니다",
                .fr: "Bilan terminé · Votre Mac est propre"
            ],
            "home.summarySubFmt": [
                .en: "System Junk %@ · App Junk %@ · Security Score %d/100",
                .zhHans: "系统垃圾 %@ · 应用垃圾 %@ · 安全评分 %d 分",
                .zhHant: "系統垃圾 %@ · 應用垃圾 %@ · 安全評分 %d 分",
                .ja: "システム %@ · アプリ %@ · セキュリティ %d 点",
                .de: "System %@ · Apps %@ · Sicherheit %d/100",
                .ko: "시스템 정크 %@ · 앱 정크 %@ · 보안 점수 %d점",
                .fr: "Système %@ · Apps %@ · Sécurité %d/100"
            ],
            "home.card.system.title": [
                .en: "System Junk",
                .zhHans: "系统垃圾",
                .zhHant: "系統垃圾",
                .ja: "システム不要ファイル",
                .de: "Systemmüll",
                .ko: "시스템 정크",
                .fr: "Fichiers système"
            ],
            "home.card.system.desc": [
                .en: "System caches, logs, Trash & temporary files",
                .zhHans: "系统缓存、日志、废纸篓与临时文件",
                .zhHant: "系統快取、日誌、垃圾桶與暫存檔",
                .ja: "システムキャッシュ・ログ・ゴミ箱・一時ファイル",
                .de: "Systemcaches, Logs, Papierkorb & Temp-Dateien",
                .ko: "시스템 캐시, 로그, 휴지통 및 임시 파일",
                .fr: "Caches système, journaux, Corbeille et temporaires"
            ],
            "home.card.app.title": [
                .en: "App Junk",
                .zhHans: "应用垃圾",
                .zhHant: "應用垃圾",
                .ja: "アプリ不要ファイル",
                .de: "App-Datenmüll",
                .ko: "앱 정크",
                .fr: "Fichiers d'apps"
            ],
            "home.card.app.desc": [
                .en: "Browsers, WeChat/DingTalk, IDE & dev caches",
                .zhHans: "浏览器、微信/钉钉、桌面应用与开发缓存",
                .zhHant: "瀏覽器、微信/釘釘、桌面應用與開發快取",
                .ja: "ブラウザ・SNS・開発ツール等のアプリキャッシュ",
                .de: "Browser-, Messenger-, Desktop- & Entwickler-Caches",
                .ko: "브라우저, 메신저, 데스크톱 앱 및 개발 캐시",
                .fr: "Navigateurs, messageries, apps et caches dév"
            ],
            "home.card.risk.title": [
                .en: "Full Risk Detection",
                .zhHans: "全面风险检测",
                .zhHant: "全面風險檢測",
                .ja: "総合リスク診断",
                .de: "Vollständige Risikoanalyse",
                .ko: "전체 위험 정밀 검사",
                .fr: "Audit complet des risques"
            ],
            "home.card.risk.desc": [
                .en: "System baselines, ports, startup & YARA malware scan",
                .zhHans: "安全基线、端口、启动项与 YARA 深度木马查杀",
                .zhHant: "安全基線、連接埠、啟動項與 YARA 深度木馬查殺",
                .ja: "セキュリティ設定・ポート・起動項目・YARA マルウェア検査",
                .de: "Sicherheits-Baselines, Ports, Autostart & YARA-Scan",
                .ko: "보안 설정, 포트, 시작 항목 및 YARA 악성코드 검사",
                .fr: "Réglages sécurité, ports, démarrage et scan YARA"
            ],
            "home.status.ready": [
                .en: "Ready",
                .zhHans: "待扫描",
                .zhHant: "待掃描",
                .ja: "待機中",
                .de: "Bereit",
                .ko: "대기 중",
                .fr: "Prêt"
            ],
            "home.status.scanning": [
                .en: "Scanning…",
                .zhHans: "扫描中…",
                .zhHant: "掃描中…",
                .ja: "スキャン中…",
                .de: "Wird geprüft…",
                .ko: "검사 중…",
                .fr: "Analyse…"
            ],
            "home.status.done": [
                .en: "Completed",
                .zhHans: "已完成",
                .zhHant: "已完成",
                .ja: "完了",
                .de: "Fertig",
                .ko: "완료",
                .fr: "Terminé"
            ],
            "home.status.cancelled": [
                .en: "Stopped",
                .zhHans: "已停止",
                .zhHant: "已停止",
                .ja: "停止済み",
                .de: "Gestoppt",
                .ko: "중지됨",
                .fr: "Arrêté"
            ],
            "home.card.cleanNow": [
                .en: "Clean Selected",
                .zhHans: "清理选中",
                .zhHant: "清理已選",
                .ja: "選択分を削除",
                .de: "Auswahl löschen",
                .ko: "선택 정리",
                .fr: "Nettoyer sélection"
            ],
            "home.card.viewDetails": [
                .en: "View Details",
                .zhHans: "查看详情",
                .zhHant: "檢視詳情",
                .ja: "詳細を見る",
                .de: "Details",
                .ko: "상세 보기",
                .fr: "Voir détails"
            ],
            "home.card.handleRisk": [
                .en: "Review & Fix",
                .zhHans: "查看报告",
                .zhHant: "檢視報告",
                .ja: "レポートを見る",
                .de: "Bericht öffnen",
                .ko: "리포트 보기",
                .fr: "Voir le rapport"
            ],
            "home.card.nothingToClean": [
                .en: "All clean — no junk found",
                .zhHans: "非常干净，未发现垃圾",
                .zhHant: "非常乾淨，未發現垃圾",
                .ja: "クリーンです（不要ファイルなし）",
                .de: "Alles sauber — kein Datenmüll",
                .ko: "깨끗함 — 정크 파일 없음",
                .fr: "Très propre — aucun fichier inutile"
            ],
            "home.card.categoriesFoundFmt": [
                .en: "%d categories · %d items",
                .zhHans: "命中 %d 类 · 共 %d 项",
                .zhHant: "命中 %d 類 · 共 %d 項",
                .ja: "%d カテゴリ · %d 項目",
                .de: "%d Kategorien · %d Elemente",
                .ko: "%d개 분류 · 총 %d개 항목",
                .fr: "%d catégories · %d éléments"
            ],
            "home.card.categoriesSelectedFmt": [
                .en: "%d categories · %@ selected",
                .zhHans: "命中 %d 类 · 已选 %@",
                .zhHant: "命中 %d 類 · 已選 %@",
                .ja: "%d カテゴリ · %@ 選択中",
                .de: "%d Kategorien · %@ gewählt",
                .ko: "%d개 분류 · %@ 선택됨",
                .fr: "%d catégories · %@ sélectionnés"
            ],
            "home.card.scoreSuffix": [
                .en: "pts",
                .zhHans: "分",
                .zhHant: "分",
                .ja: "点",
                .de: "Pkt.",
                .ko: "점",
                .fr: "pts"
            ],
            "home.card.riskSummaryFmt": [
                .en: "%d findings · %d files checked · %d malware hits",
                .zhHans: "%d 项风险提示 · 查杀 %d 个文件 · %d 项木马命中",
                .zhHant: "%d 項風險提示 · 查殺 %d 個檔案 · %d 項木馬命中",
                .ja: "警告 %d 件 · %d ファイル検査 · 脅威 %d 件",
                .de: "%d Hinweise · %d Dateien geprüft · %d Treffer",
                .ko: "위험 %d건 · %d개 파일 검사 · 악성코드 %d건",
                .fr: "%d alertes · %d fichiers analysés · %d menaces"
            ],
            "home.card.riskCleanLine": [
                .en: "Security baselines & YARA deep scan passed",
                .zhHans: "安全基线与 YARA 深度木马查杀全部通过",
                .zhHant: "安全基線與 YARA 深度木馬查殺全部通過",
                .ja: "セキュリティ基準と YARA 深層スキャンをクリア",
                .de: "Baselines & YARA-Tiefenscan ohne Befund",
                .ko: "보안 기준 및 YARA 정밀 검사 모두 통과",
                .fr: "Réglages de sécurité et scan YARA validés"
            ],
            "home.card.malwareHitsBadge": [
                .en: "%d malware hit(s)",
                .zhHans: "命中 %d 个可疑样本",
                .zhHant: "命中 %d 個可疑樣本",
                .ja: "%d 件の脅威を検出",
                .de: "%d Malware-Treffer",
                .ko: "악성 의심 %d건 발견",
                .fr: "%d menace(s) détectée(s)"
            ],
            "home.toastDoneFmt": [
                .en: "Checkup finished · %@ junk found · Security score %d",
                .zhHans: "全盘体检完成 · 发现垃圾 %@ · 安全评分 %d 分",
                .zhHant: "全盤體檢完成 · 發現垃圾 %@ · 安全評分 %d 分",
                .ja: "総合診断完了 · 不要ファイル %@ · セキュリティ %d 点",
                .de: "Prüfung fertig · %@ Datenmüll · Sicherheit %d/100",
                .ko: "종합 점검 완료 · 정크 %@ · 보안 점수 %d점",
                .fr: "Bilan terminé · %@ trouvés · Score %d/100"
            ],
            "home.confirmCleanAllTitle": [
                .en: "Clean Selected Junk?",
                .zhHans: "确认清理选中的垃圾？",
                .zhHant: "確認清理已選的垃圾？",
                .ja: "選択した不要ファイルを削除しますか？",
                .de: "Ausgewählten Datenmüll bereinigen?",
                .ko: "선택한 정크 파일을 정리할까요?",
                .fr: "Nettoyer les fichiers sélectionnés ?"
            ],
            "home.confirmCleanAllMsg": [
                .en: "Will safely move %d selected items (%@) to Trash. You can inspect details first if needed.",
                .zhHans: "将安全移入废纸篓共 %d 项（%@），包含已勾选的系统垃圾与应用垃圾。",
                .zhHant: "將安全移至垃圾桶共 %d 項（%@），包含已勾選的系統垃圾與應用垃圾。",
                .ja: "選択された %d 項目（%@）を安全にゴミ箱へ移動します。",
                .de: "%d ausgewählte Elemente (%@) werden sicher in den Papierkorb verschoben.",
                .ko: "선택된 %d개 항목(%@)을 안전하게 휴지통으로 이동합니다.",
                .fr: "%d éléments sélectionnés (%@) seront déplacés vers la Corbeille."
            ],
            "home.lastCheckupFmt": [
                .en: "Last checkup: %@",
                .zhHans: "上次体检：%@",
                .zhHant: "上次體檢：%@",
                .ja: "前回診断：%@",
                .de: "Letzte Prüfung: %@",
                .ko: "마지막 점검: %@",
                .fr: "Dernier bilan : %@"
            ],
            "settings.followSystem": [
                .en: "Follow System",
                .zhHans: "跟随系统语言",
                .zhHant: "跟隨系統語言",
                .ja: "システム設定に従う",
                .de: "Systemsprache",
                .ko: "시스템 언어 따르기",
                .fr: "Langue du système"
            ],
            "settings.autoBadge": [
                .en: "AUTO",
                .zhHans: "自动",
                .zhHant: "自動",
                .ja: "自動",
                .de: "AUTO",
                .ko: "자동",
                .fr: "AUTO"
            ],

            // Top-Bar Staged Update Pill & Changelog Popover
            "update.pill.clickToRestart": [
                .en: "Click to Restart & Update",
                .zhHans: "点击重启以更新",
                .zhHant: "點擊重啟以更新",
                .ja: "クリックして再起動・更新",
                .de: "Neu starten & aktualisieren",
                .ko: "클릭하여 재시작 및 업데이트",
                .fr: "Redémarrer pour mettre à jour"
            ],
            "update.pill.downloadingFmt": [
                .en: "Preparing update %d%%",
                .zhHans: "正在准备更新 %d%%",
                .zhHant: "正在準備更新 %d%%",
                .ja: "更新を準備中 %d%%",
                .de: "Update wird geladen %d%%",
                .ko: "업데이트 준비 중 %d%%",
                .fr: "Préparation %d%%"
            ],
            "update.pill.current": [
                .en: "current",
                .zhHans: "当前",
                .zhHant: "目前",
                .ja: "現在",
                .de: "aktuell",
                .ko: "현재",
                .fr: "actuel"
            ],
            "update.pill.latest": [
                .en: "latest",
                .zhHans: "最新",
                .zhHant: "最新",
                .ja: "最新",
                .de: "neu",
                .ko: "최신",
                .fr: "nouveau"
            ],
            "update.pill.publishedFmt": [
                .en: "Published on %@",
                .zhHans: "发布于 %@",
                .zhHant: "發佈於 %@",
                .ja: "%@ 公開",
                .de: "Veröffentlicht am %@",
                .ko: "%@ 배포",
                .fr: "Publié le %@"
            ],
            "update.pill.summaryHeader": [
                .en: "What's New · Top 3 Highlights",
                .zhHans: "更新摘要 · 最多 3 条",
                .zhHant: "更新摘要 · 最多 3 條",
                .ja: "主な更新内容（最大3件）",
                .de: "Neuigkeiten · Top 3",
                .ko: "업데이트 요약 · 최대 3개",
                .fr: "Nouveautés · 3 points clés"
            ],
            "update.pill.viewFullNotes": [
                .en: "View full release notes",
                .zhHans: "查看完整更新说明",
                .zhHant: "檢視完整更新說明",
                .ja: "リリースノート全文を見る",
                .de: "Vollständige Versionshinweise",
                .ko: "전체 릴리스 노트 보기",
                .fr: "Voir les notes complètes"
            ],
            "update.pill.restartNowBtn": [
                .en: "Restart Now",
                .zhHans: "立即重启",
                .zhHant: "立即重啟",
                .ja: "今すぐ再起動",
                .de: "Jetzt neu starten",
                .ko: "지금 재시작",
                .fr: "Redémarrer"
            ],
            "update.sidebar.readySubFmt": [
                .en: "Version v%@ is ready",
                .zhHans: "新版本 v%@ 已就绪",
                .zhHant: "新版本 v%@ 已就緒",
                .ja: "新バージョン v%@ 準備完了",
                .de: "Version v%@ ist bereit",
                .ko: "새 버전 v%@ 준비 완료",
                .fr: "Version v%@ prête"
            ],
            "update.sidebar.downloadingSubFmt": [
                .en: "Downloading v%@ in background",
                .zhHans: "正在后台下载 v%@",
                .zhHant: "正在背景下載 v%@",
                .ja: "バックグラウンドで v%@ を取得中",
                .de: "v%@ wird im Hintergrund geladen",
                .ko: "백그라운드에서 v%@ 다운로드 중",
                .fr: "Téléchargement de v%@"
            ],
            "update.popover.readyTitle": [
                .en: "New Update Ready to Install",
                .zhHans: "新版本已准备就绪",
                .zhHant: "新版本已準備就緒",
                .ja: "新しい更新の準備が完了しました",
                .de: "Neues Update ist bereit",
                .ko: "새 업데이트 설치 준비 완료",
                .fr: "Mise à jour prête à installer"
            ],
            "update.readyToastFmt": [
                .en: "PopMac v%@ is ready — click 'Click to Restart & Update' at top-right anytime.",
                .zhHans: "新版本 v%@ 已在后台准备就绪，随时点击右上角「点击重启以更新」即可生效",
                .zhHant: "新版本 v%@ 已在背景準備就緒，點擊右上角「點擊重啟以更新」即可生效",
                .ja: "新バージョン v%@ の準備が完了しました。右上のボタンから再起動して更新できます。",
                .de: "Version v%@ ist bereit — oben rechts klicken, um neu zu starten.",
                .ko: "새 버전 v%@ 준비 완료 — 우측 상단 버튼을 눌러 재시작하세요.",
                .fr: "La v%@ est prête — cliquez en haut à droite pour redémarrer."
            ],

            // TCC Ghost Residuals & Startup Overview in Risk Detection & Quick Check
            "risk.tcc.ghostFindingTitleFmt": [
                .en: "%d uninstalled apps still hold ghost entries in TCC privacy database",
                .zhHans: "检测到 %d 款已卸载应用的隐私权限数据库幽灵残留",
                .zhHant: "偵測到 %d 款已解除安裝應用的隱私權限資料庫幽靈殘留",
                .ja: "削除済みアプリ %d 件の権限レコードが TCC DB に残存",
                .de: "%d deinstallierte Apps haben verwaiste Einträge in der TCC-Datenbank",
                .ko: "삭제된 앱 %d개의 권한 레코드가 TCC DB에 유령 잔류 중",
                .fr: "%d apps désinstallées ont encore des entrées fantômes dans TCC.db"
            ],
            "risk.tcc.ghostFindingAdvice": [
                .en: "Open Privacy Permissions → Ghost DB Residuals to reset stale TCC entries.",
                .zhHans: "前往「隐私权限 → 数据库幽灵残留」一键清理已卸载软件残留记录。",
                .zhHant: "前往「隱私權限 → 資料庫幽靈殘留」一鍵清理已卸載軟體殘留紀錄。",
                .ja: "「プライバシー権限 → DB残存レコード」から一括リセットできます。",
                .de: "Unter „Datenschutz → Verwaiste DB-Einträge“ bereinigen.",
                .ko: "'개인정보 권한 → DB 유령 잔류'에서 일괄 초기화하세요.",
                .fr: "Ouvrez Confidentialité → Entrées fantômes pour nettoyer TCC.db."
            ],
            "risk.gotoPrivacyGhosts": [
                .en: "Clean Ghost Entries",
                .zhHans: "去清理幽灵残留",
                .zhHant: "去清理幽靈殘留",
                .ja: "残存レコードを整理",
                .de: "Einträge bereinigen",
                .ko: "유령 잔류 정리",
                .fr: "Nettoyer les résidus"
            ],
            "risk.startup.orphanFindingTitleFmt": [
                .en: "%d orphan LaunchAgent startup plists point to missing binaries",
                .zhHans: "检测到 %d 项已卸载软件遗留的失效开机启动配置",
                .zhHant: "偵測到 %d 項已解除安裝軟體遺留的失效開機啟動設定",
                .ja: "実行ファイルが失われた孤立起動設定（LaunchAgent）が %d 件残存",
                .de: "%d verwaiste Autostart-Plists verweisen auf fehlende Programme",
                .ko: "실행 파일이 없는 고아 시작 항목(LaunchAgent) %d개 발견",
                .fr: "%d fichiers LaunchAgent orphelins pointent vers des binaires absents"
            ],
            "risk.startup.orphanFindingAdvice": [
                .en: "Open Startup Items to remove leftover orphan LaunchAgent configurations in one click.",
                .zhHans: "前往「开机启动」可一键清理失效的残留启动项配置。",
                .zhHant: "前往「開機啟動」可一鍵清理失效的殘留啟動項設定。",
                .ja: "「起動項目」タブから孤立した起動設定を一括削除できます。",
                .de: "Unter „Autostart“ verwaiste Einträge mit einem Klick entfernen.",
                .ko: "'시작 항목' 탭에서 잔류 설정을 한 번에 정리할 수 있습니다.",
                .fr: "Ouvrez Démarrage pour supprimer ces configurations orphelines."
            ],
            "risk.overview.privacyCardTitle": [
                .en: "Privacy & Ghost DB Residuals",
                .zhHans: "隐私权限与数据库幽灵残留",
                .zhHant: "隱私權限與資料庫幽靈殘留",
                .ja: "プライバシー権限と DB 残存レコード",
                .de: "Datenschutz & Verwaiste TCC-Einträge",
                .ko: "개인정보 권한 및 DB 유령 잔류",
                .fr: "Confidentialité et résidus TCC.db"
            ],
            "risk.overview.activeAppsFmt": [
                .en: "Active Apps %d",
                .zhHans: "生效中应用 %d",
                .zhHant: "生效中應用 %d",
                .ja: "有効アプリ %d",
                .de: "Aktive Apps %d",
                .ko: "활성 앱 %d",
                .fr: "Apps actives %d"
            ],
            "risk.overview.ghostAppsFmt": [
                .en: "Ghost DB Residuals %d",
                .zhHans: "数据库幽灵残留 %d",
                .zhHant: "資料庫幽靈殘留 %d",
                .ja: "DB残存レコード %d",
                .de: "DB-Geistereinträge %d",
                .ko: "DB 유령 잔류 %d",
                .fr: "Résidus fantômes %d"
            ],
            "risk.overview.privacyCleanLine": [
                .en: "No uninstalled ghost TCC records found",
                .zhHans: "未发现已卸载软件的 TCC 幽灵残留记录",
                .zhHant: "未發現已卸載軟體的 TCC 幽靈殘留紀錄",
                .ja: "削除済みアプリの残存 TCC レコードはありません",
                .de: "Keine verwaisten TCC-Einträge gefunden",
                .ko: "삭제된 앱의 유령 TCC 레코드가 없습니다",
                .fr: "Aucun résidu TCC fantôme détecté"
            ],
            "risk.overview.viewPrivacyBtn": [
                .en: "Manage Privacy",
                .zhHans: "查看隐私权限",
                .zhHant: "檢視隱私權限",
                .ja: "権限を管理",
                .de: "Datenschutz prüfen",
                .ko: "권한 관리",
                .fr: "Gérer"
            ],
            "risk.overview.startupCardTitle": [
                .en: "Startup & Background Items",
                .zhHans: "开机启动与后台常驻项",
                .zhHant: "開機啟動與背景常駐項",
                .ja: "起動項目・バックグラウンド常駐",
                .de: "Autostart & Hintergrunddienste",
                .ko: "시작 항목 및 백그라운드 상주",
                .fr: "Éléments de démarrage"
            ],
            "risk.overview.startupStatsFmt": [
                .en: "Total %d · Enabled %d · Running %d",
                .zhHans: "共 %d 项 · 已启用 %d · 运行中 %d",
                .zhHant: "共 %d 項 · 已啟用 %d · 執行中 %d",
                .ja: "計 %d 件 · 有効 %d · 実行中 %d",
                .de: "Gesamt %d · Aktiv %d · Laufend %d",
                .ko: "총 %d개 · 활성화 %d · 실행 중 %d",
                .fr: "Total %d · Activés %d · En cours %d"
            ],
            "risk.overview.startupOrphanBadgeFmt": [
                .en: "%d Orphan",
                .zhHans: "失效残留 %d",
                .zhHant: "失效殘留 %d",
                .ja: "孤立残存 %d",
                .de: "%d Verwaist",
                .ko: "잔류 %d",
                .fr: "%d Orphelin(s)"
            ],
            "risk.overview.startupUnsignedBadgeFmt": [
                .en: "%d Unsigned",
                .zhHans: "未签名 %d",
                .zhHant: "未簽名 %d",
                .ja: "未署名 %d",
                .de: "%d Unsigniert",
                .ko: "미서명 %d",
                .fr: "%d Non signé(s)"
            ],
            "risk.overview.manageStartupBtn": [
                .en: "Manage Startup",
                .zhHans: "管理开机启动",
                .zhHant: "管理開機啟動",
                .ja: "起動項目を管理",
                .de: "Autostart verwalten",
                .ko: "시작 항목 관리",
                .fr: "Gérer le démarrage"
            ],
            "home.risk.ghostPillFmt": [
                .en: "Ghost TCC %d",
                .zhHans: "幽灵残留 %d",
                .zhHant: "幽靈殘留 %d",
                .ja: "権限残存 %d",
                .de: "TCC-Reste %d",
                .ko: "유령 권한 %d",
                .fr: "Résidus TCC %d"
            ],
            "home.risk.startupPillFmt": [
                .en: "Startup %d",
                .zhHans: "开机启动 %d",
                .zhHant: "開機啟動 %d",
                .ja: "起動項目 %d",
                .de: "Autostart %d",
                .ko: "시작 항목 %d",
                .fr: "Démarrage %d"
            ]
        ]
    }

    // MARK: 8. System Resource One-Click Optimizer (Core & Categories)

    private static func resourceOptimizerCoreBlock() -> Dict {
        [
            "opt.title": [
                .en: "One-Click Resource Optimizer",
                .zhHans: "系统资源一键优化",
                .zhHant: "系統資源一鍵優化",
                .ja: "システムリソース一括最適化",
                .de: "Ressourcen-Optimierer",
                .ko: "시스템 리소스 원클릭 최적화",
                .fr: "Optimisation des ressources"
            ],
            "opt.cat.memoryCache": [
                .en: "Memory Cache",
                .zhHans: "内存缓存",
                .zhHant: "記憶體快取",
                .ja: "メモリキャッシュ",
                .de: "Speicher-Cache",
                .ko: "메모리 캐시",
                .fr: "Cache mémoire"
            ],
            "opt.cat.leakedBrowserTab": [
                .en: "Leaked Tab",
                .zhHans: "泄漏标签页",
                .zhHant: "洩漏分頁",
                .ja: "リークタブ",
                .de: "Leck-Tab",
                .ko: "누수 탭",
                .fr: "Onglet bloqué"
            ],
            "opt.cat.heavyBackgroundApp": [
                .en: "Heavy App / VM",
                .zhHans: "高内存应用",
                .zhHant: "高記憶體應用",
                .ja: "高負荷アプリ/VM",
                .de: "Speicher-App/VM",
                .ko: "고메모리 앱/VM",
                .fr: "App / VM lourde"
            ],
            "opt.cat.staleDevProcess": [
                .en: "Stale Dev Process",
                .zhHans: "遗留开发进程",
                .zhHant: "遺留開發程序",
                .ja: "長期残存プロセス",
                .de: "Veralteter Prozess",
                .ko: "장기 방치 프로세스",
                .fr: "Processus inactif"
            ],
            "opt.cat.runawayCPU": [
                .en: "High CPU",
                .zhHans: "高 CPU 占用",
                .zhHant: "高 CPU 佔用",
                .ja: "高CPU負荷",
                .de: "Hohe CPU-Last",
                .ko: "높은 CPU 사용",
                .fr: "CPU élevé"
            ],
            "opt.item.memCacheTitle": [
                .en: "Reclaimable Memory & DNS Cache",
                .zhHans: "系统可回收内存与 DNS 缓存整理",
                .zhHant: "系統可回收記憶體與 DNS 快取整理",
                .ja: "解放可能メモリ＆DNSキャッシュ整理",
                .de: "Freigebbarer Speicher & DNS-Cache",
                .ko: "회수 가능 메모리 및 DNS 캐시 정리",
                .fr: "Cache mémoire et DNS récupérable"
            ],
            "opt.item.memCacheSub": [
                .en: "Gently triggers memory relief and flushes DNS cache without closing any app",
                .zhHans: "温和整理系统可回收页并刷新 DNS 缓存，不关闭任何应用",
                .zhHant: "溫和整理系統可回收頁並重新整理 DNS 快取，不關閉任何應用",
                .ja: "アプリを閉じずにメモリ整理とDNSキャッシュ更新を安全に実行",
                .de: "Gibt Speicher sanft frei und leert den DNS-Cache ohne Apps zu schließen",
                .ko: "앱을 종료하지 않고 메모리 회수 및 DNS 캐시 초기화를 안전하게 수행",
                .fr: "Libère la mémoire et vide le cache DNS sans fermer aucune application"
            ],
            "opt.item.leakedTabTitle": [
                .en: "%@ Leaked Tab (PID %d)",
                .zhHans: "%@ 泄漏标签页 (PID %d)",
                .zhHant: "%@ 洩漏分頁 (PID %d)",
                .ja: "%@ メモリリークタブ (PID %d)",
                .de: "%@ Speicherleck-Tab (PID %d)",
                .ko: "%@ 메모리 누수 탭 (PID %d)",
                .fr: "Onglet %@ surchargé (PID %d)"
            ],
            "opt.item.leakedTabSub": [
                .en: "Ends only this heavy renderer tab; browser stays open and tab can reload",
                .zhHans: "仅结束该异常高占用单标签，不关闭浏览器主窗口，刷新即可恢复",
                .zhHant: "僅結束該異常高佔用單一分頁，不關閉瀏覽器主視窗，重整即可恢復",
                .ja: "このタブのみ終了（ブラウザ本体は維持・再読み込み可能）",
                .de: "Beendet nur diesen Tab; der Browser bleibt geöffnet",
                .ko: "해당 단일 탭만 종료하며 브라우저는 유지됩니다(새로고침으로 복구)",
                .fr: "Ferme uniquement cet onglet ; le navigateur reste ouvert"
            ],
            "opt.runningFor": [
                .en: "Running %@",
                .zhHans: "已运行 %@",
                .zhHant: "已執行 %@",
                .ja: "稼働 %@",
                .de: "Läuft %@",
                .ko: "실행 시간 %@",
                .fr: "Actif depuis %@"
            ],
            "opt.item.runawayCPUSub": [
                .en: "Sustained high CPU load (%@) in background; check before stopping",
                .zhHans: "后台持续高 CPU 占用（%@），建议确认无重要任务后再结束",
                .zhHant: "背景持續高 CPU 佔用（%@），建議確認無重要任務後再結束",
                .ja: "バックグラウンドで高CPU負荷（%@）。確認のうえ終了してください",
                .de: "Dauerhaft hohe CPU-Last (%@) im Hintergrund; vor Beenden prüfen",
                .ko: "백그라운드에서 높은 CPU 사용(%@); 작업 확인 후 종료하세요",
                .fr: "Charge CPU élevée (%@) en arrière-plan ; vérifiez avant d'arrêter"
            ],
            "opt.item.staleDevSub": [
                .en: "Orphaned background dev process running %@; select to terminate gracefully",
                .zhHans: "已持续挂起 %@ 的后台开发进程，勾选后发送 SIGTERM 优雅结束",
                .zhHant: "已持續掛起 %@ 的背景開發程序，勾選後傳送 SIGTERM 優雅結束",
                .ja: "%@ 稼働中の開発プロセス。選択して安全に終了できます",
                .de: "Seit %@ laufender Dev-Prozess; zum sanften Beenden auswählen",
                .ko: "%@ 동안 실행 중인 개발 프로세스입니다. 선택해 안전 종료할 수 있습니다",
                .fr: "Processus de dev actif depuis %@ ; cochez pour l'arrêter proprement"
            ],
            "opt.item.vmFallbackName": [
                .en: "Virtual Machine Runtime",
                .zhHans: "虚拟机运行环境",
                .zhHant: "虛擬機執行環境",
                .ja: "仮想マシンランタイム",
                .de: "Virtuelle Maschine",
                .ko: "가상 머신 런타임",
                .fr: "Machine virtuelle"
            ],
            "opt.item.heavyVMSub": [
                .en: "Virtualization runtime (%d processes) — check to quit gracefully if idle",
                .zhHans: "虚拟化容器环境（含 %d 个关联进程）· 暂不用时可勾选优雅退出释放大块内存",
                .zhHant: "虛擬化容器環境（含 %d 個關聯程序）· 暫不用時可勾選優雅退出釋放大量記憶體",
                .ja: "仮想化環境（%d プロセス）· 不要時はチェックして安全終了",
                .de: "Virtualisierung (%d Prozesse) — bei Bedarf zum Beenden auswählen",
                .ko: "가상화 환경(%d개 프로세스) · 미사용 시 선택해 안전 종료",
                .fr: "Environnement virtuel (%d processus) — cochez pour quitter proprement"
            ],
            "opt.item.heavyAppSub": [
                .en: "Background app (%d processes) — check to quit gracefully without data loss",
                .zhHans: "后台常驻应用（聚合 %d 个进程）· 勾选后优雅退出（未保存文件会提示）",
                .zhHant: "背景常駐應用（聚合 %d 個程序）· 勾選後優雅退出（未儲存檔案會提示）",
                .ja: "バックグラウンドアプリ（%d プロセス）· 選択して安全に終了",
                .de: "Hintergrund-App (%d Prozesse) — sicher beenden ohne Datenverlust",
                .ko: "백그라운드 앱(%d개 프로세스) · 선택 시 데이터 손실 없이 안전 종료",
                .fr: "App en arrière-plan (%d processus) — fermeture propre sans perte"
            ],
            "opt.adv.highSwapTitle": [
                .en: "High Swap Usage Detected (%@)",
                .zhHans: "检测到 Swap 交换空间偏高（%@）",
                .zhHant: "偵測到 Swap 交換空間偏高（%@）",
                .ja: "スワップ使用量が高水準です（%@）",
                .de: "Hohe Swap-Auslastung (%@)",
                .ko: "높은 스왑 사용량 감지 (%@)",
                .fr: "Utilisation Swap élevée (%@)"
            ],
            "opt.adv.highSwapDetail": [
                .en: "Physical RAM is saturated and macOS is heavily paging to SSD. Closing unused heavy apps or VMs will restore responsiveness fastest.",
                .zhHans: "物理内存已被占满，系统正在频繁向硬盘换页导致卡顿；优先关闭暂不用的虚拟机或高内存应用见效最快。",
                .zhHant: "實體記憶體已被佔滿，系統正頻繁向硬碟換頁導致卡頓；優先關閉暫不用的虛擬機或高記憶體應用見效最快。",
                .ja: "物理メモリが逼迫しSSDへのスワップが多発しています。不要な高負荷アプリやVMを閉じると最も効果的です。",
                .de: "Der physische RAM ist ausgelastet. Das Beenden ungenutzter Apps/VMs stellt die Geschwindigkeit am schnellsten wieder her.",
                .ko: "물리 메모리가 부족해 SSD 스왑이 급증했습니다. 미사용 앱이나 VM을 닫으면 가장 빠르게 쾌적해집니다.",
                .fr: "La RAM est saturée et macOS utilise fortement le SSD. Fermez les apps ou VM inutilisées pour retrouver la fluidité."
            ],
            "opt.adv.uptimeTitle": [
                .en: "Mac Running Continuously for %d Days",
                .zhHans: "Mac 已连续开机 %d 天未重启",
                .zhHant: "Mac 已連續開機 %d 天未重啟",
                .ja: "Mac が %d 日間連続稼働中です",
                .de: "Mac läuft seit %d Tagen durchgehend",
                .ko: "Mac이 %d일 연속 실행 중입니다",
                .fr: "Mac actif sans redémarrage depuis %d jours"
            ],
            "opt.adv.uptimeDetail": [
                .en: "System UI processes have grown over time (WindowServer %@ · loginwindow %@). Restarting your Mac when convenient will reset Swap to zero.",
                .zhHans: "系统底层窗口服务已出现累积膨胀（WindowServer %@ · loginwindow %@），受保护进程不可强杀，建议择机重启 Mac 彻底清零 Swap。",
                .zhHant: "系統底層視窗服務已出現累積膨脹（WindowServer %@ · loginwindow %@），受保護程序不可強殺，建議擇機重啟 Mac 徹底清零 Swap。",
                .ja: "システムUIプロセスが肥大化しています（WindowServer %@・loginwindow %@）。都合のよい時に再起動するとスワップが完全に解放されます。",
                .de: "Systemprozesse sind angewachsen (WindowServer %@ · loginwindow %@). Ein Neustart setzt den Swap vollständig zurück.",
                .ko: "시스템 UI 프로세스가 누적 팽창했습니다(WindowServer %@ · loginwindow %@). 편한 시간에 재시동하면 스왑이 초기화됩니다.",
                .fr: "Les services système ont enflé (WindowServer %@ · loginwindow %@). Un redémarrage réinitialisera totalement le Swap."
            ],
            "opt.elapsedDaysHours": [
                .en: "%dd %dh",
                .zhHans: "%d 天 %d 小时",
                .zhHant: "%d 天 %d 小時",
                .ja: "%d日%d時間",
                .de: "%dT %dStd",
                .ko: "%d일 %d시간",
                .fr: "%dj %dh"
            ],
            "opt.elapsedHours": [
                .en: "%dh",
                .zhHans: "%d 小时",
                .zhHant: "%d 小時",
                .ja: "%d時間",
                .de: "%d Std.",
                .ko: "%d시간",
                .fr: "%dh"
            ],
            "opt.elapsedMins": [
                .en: "%dm",
                .zhHans: "%d 分钟",
                .zhHant: "%d 分鐘",
                .ja: "%d分",
                .de: "%d Min.",
                .ko: "%d분",
                .fr: "%d min"
            ]
        ]
    }

    // MARK: 9. System Resource One-Click Optimizer (UI & Menu Bar)

    private static func resourceOptimizerUIBlock() -> Dict {
        [
            "opt.statusSmooth": [
                .en: "Smooth · %d",
                .zhHans: "流畅 · %d 分",
                .zhHant: "流暢 · %d 分",
                .ja: "快適 · %d点",
                .de: "Flüssig · %d",
                .ko: "쾌적 · %d점",
                .fr: "Fluide · %d"
            ],
            "opt.statusWarn": [
                .en: "Heavy · %d",
                .zhHans: "偏高 · %d 分",
                .zhHant: "偏高 · %d 分",
                .ja: "負荷高 · %d点",
                .de: "Ausgelastet · %d",
                .ko: "부하 높음 · %d점",
                .fr: "Chargé · %d"
            ],
            "opt.statusCritical": [
                .en: "Lag Risk · %d",
                .zhHans: "卡顿预警 · %d 分",
                .zhHant: "卡頓預警 · %d 分",
                .ja: "遅延警告 · %d点",
                .de: "Stau-Warnung · %d",
                .ko: "버벅임 경고 · %d점",
                .fr: "Alerte lenteur · %d"
            ],
            "opt.uptimeBadge": [
                .en: "Uptime %dd",
                .zhHans: "已连续开机 %d 天",
                .zhHant: "已連續開機 %d 天",
                .ja: "稼働 %d日",
                .de: "Laufzeit %dT",
                .ko: "연속 가동 %d일",
                .fr: "Actif %dj"
            ],
            "opt.collapseList": [
                .en: "Hide Details",
                .zhHans: "收起明细",
                .zhHant: "收合明細",
                .ja: "詳細を隠す",
                .de: "Details ausblenden",
                .ko: "상세 접기",
                .fr: "Masquer"
            ],
            "opt.expandList": [
                .en: "Details (%d)",
                .zhHans: "查看明细 (%d)",
                .zhHant: "查看明細 (%d)",
                .ja: "詳細 (%d)",
                .de: "Details (%d)",
                .ko: "상세 (%d)",
                .fr: "Détails (%d)"
            ],
            "opt.rescanHint": [
                .en: "Re-diagnose system resource bottlenecks",
                .zhHans: "重新诊断系统资源瓶颈",
                .zhHant: "重新診斷系統資源瓶頸",
                .ja: "リソースボトルネックを再診断",
                .de: "Ressourcenengpässe neu prüfen",
                .ko: "시스템 리소스 병목 다시 진단",
                .fr: "Réanalyser les ressources système"
            ],
            "opt.optimizing": [
                .en: "Optimizing...",
                .zhHans: "正在优化...",
                .zhHant: "正在優化...",
                .ja: "最適化中...",
                .de: "Optimiere...",
                .ko: "최적화 중...",
                .fr: "Optimisation..."
            ],
            "opt.optimizingShort": [
                .en: "Boosting...",
                .zhHans: "加速中",
                .zhHant: "加速中",
                .ja: "実行中",
                .de: "Läuft...",
                .ko: "실행 중",
                .fr: "En cours"
            ],
            "opt.optimizeSelectedBtn": [
                .en: "Optimize (%@)",
                .zhHans: "一键优化 (%@)",
                .zhHant: "一鍵優化 (%@)",
                .ja: "一括最適化 (%@)",
                .de: "Optimieren (%@)",
                .ko: "원클릭 최적화 (%@)",
                .fr: "Optimiser (%@)"
            ],
            "opt.quickBoostBtn": [
                .en: "Quick Safe Boost",
                .zhHans: "一键安全加速",
                .zhHant: "一鍵安全加速",
                .ja: "安全クイック加速",
                .de: "Schnell-Boost",
                .ko: "안전 빠른 가속",
                .fr: "Boost sécurisé"
            ],
            "opt.outcomeBanner": [
                .en: "Boost complete · Reclaimed ~%@ · RAM %@ → %@ · Swap %@ → %@",
                .zhHans: "优化完成 · 释放约 %@ · 内存 %@ → %@ · Swap %@ → %@",
                .zhHant: "優化完成 · 釋放約 %@ · 記憶體 %@ → %@ · Swap %@ → %@",
                .ja: "最適化完了 · 約 %@ 解放 · メモリ %@ → %@ · Swap %@ → %@",
                .de: "Optimiert · ~%@ frei · RAM %@ → %@ · Swap %@ → %@",
                .ko: "최적화 완료 · 약 %@ 확보 · 메모리 %@ → %@ · Swap %@ → %@",
                .fr: "Optimisé · ~%@ libérés · RAM %@ → %@ · Swap %@ → %@"
            ],
            "opt.safetyNote": [
                .en: "Safe items are pre-selected; heavy apps & stale dev processes require manual selection and quit gracefully.",
                .zhHans: "安全项已默认勾选；高内存应用与遗留开发进程需手动勾选，执行时将优雅退出不粗暴强杀。",
                .zhHant: "安全項已預設勾選；高記憶體應用與遺留開發程序需手動勾選，執行時將優雅退出不粗暴強殺。",
                .ja: "安全項目のみ自動選択。高負荷アプリと開発プロセスは手動選択後に安全終了します。",
                .de: "Sichere Punkte sind vorausgewählt; Apps & Dev-Prozesse werden nach Auswahl sanft beendet.",
                .ko: "안전 항목만 기본 선택되며, 고메모리 앱과 개발 프로세스는 선택 후 안전하게 종료됩니다.",
                .fr: "Les éléments sûrs sont présélectionnés ; les apps et processus cochés seront fermés proprement."
            ],
            "opt.selectSafeOnly": [
                .en: "Safe Only",
                .zhHans: "仅选安全项",
                .zhHant: "僅選安全項",
                .ja: "安全項目のみ",
                .de: "Nur Sichere",
                .ko: "안전 항목만",
                .fr: "Sûrs uniquement"
            ],
            "opt.scanningHint": [
                .en: "Analyzing memory footprint, Swap, leaked browser tabs, and background processes...",
                .zhHans: "正在分析真实内存足迹、Swap、泄漏标签页与后台常驻进程...",
                .zhHant: "正在分析真實記憶體足跡、Swap、洩漏分頁與背景常駐程序...",
                .ja: "メモリ使用量・スワップ・リークタブ・常駐プロセスを診断中...",
                .de: "Analysiere Speicher, Swap, Browser-Tabs und Hintergrundprozesse...",
                .ko: "메모리, 스왑, 누수 탭 및 백그라운드 프로세스 분석 중...",
                .fr: "Analyse de la mémoire, du Swap et des processus en arrière-plan..."
            ],
            "opt.summarySmoothSub": [
                .en: "System is running smoothly · RAM %@ · Swap %@ · Click Quick Safe Boost anytime",
                .zhHans: "当前系统运行流畅 · 内存 %@ · Swap %@ · 随时可一键安全整理缓存",
                .zhHant: "目前系統執行流暢 · 記憶體 %@ · Swap %@ · 隨時可一鍵安全整理快取",
                .ja: "システムは快適に稼働中 · メモリ %@ · Swap %@ · いつでも軽量最適化可能",
                .de: "System läuft flüssig · RAM %@ · Swap %@ · Jederzeit Schnell-Boost möglich",
                .ko: "시스템이 쾌적합니다 · 메모리 %@ · Swap %@ · 언제든 안전 가속 가능",
                .fr: "Système fluide · RAM %@ · Swap %@ · Boost sécurisé disponible"
            ],
            "opt.summaryFoundSub": [
                .en: "%d optimizable item(s) · Up to %@ reclaimable · Swap %@",
                .zhHans: "发现 %d 项可优化资源 · 最高可释放 %@ · 当前 Swap %@",
                .zhHant: "發現 %d 項可優化資源 · 最高可釋放 %@ · 目前 Swap %@",
                .ja: "%d 件の最適化候補 · 最大 %@ 解放可能 · Swap %@",
                .de: "%d Optimierungen gefunden · Bis zu %@ frei · Swap %@",
                .ko: "최적화 항목 %d개 · 최대 %@ 확보 가능 · Swap %@",
                .fr: "%d élément(s) optimisable(s) · Jusqu'à %@ · Swap %@"
            ],
            "opt.badgeSafe": [
                .en: "Safe Auto",
                .zhHans: "安全推荐",
                .zhHant: "安全推薦",
                .ja: "安全推奨",
                .de: "Sicher",
                .ko: "안전 추천",
                .fr: "Sûr"
            ],
            "opt.badgeManual": [
                .en: "Optional",
                .zhHans: "按需勾选",
                .zhHant: "按需勾選",
                .ja: "任意選択",
                .de: "Optional",
                .ko: "선택 사항",
                .fr: "Optionnel"
            ],
            "opt.cacheAuto": [
                .en: "Auto",
                .zhHans: "自动整理",
                .zhHant: "自動整理",
                .ja: "自動整理",
                .de: "Auto",
                .ko: "자동 정리",
                .fr: "Auto"
            ],
            "opt.confirmQuitTitle": [
                .en: "Quit Selected Background Apps / Processes?",
                .zhHans: "确认优雅退出所选高内存应用或进程？",
                .zhHant: "確認優雅退出所選高記憶體應用或程序？",
                .ja: "選択したアプリ・プロセスを安全に終了しますか？",
                .de: "Ausgewählte Apps/Prozesse sanft beenden?",
                .ko: "선택한 고메모리 앱/프로세스를 종료할까요?",
                .fr: "Quitter les applications/processus sélectionnés ?"
            ],
            "opt.confirmQuitAction": [
                .en: "Optimize & Quit Selected",
                .zhHans: "确认优化并退出",
                .zhHant: "確認優化並退出",
                .ja: "最適化して終了",
                .de: "Optimieren & Beenden",
                .ko: "최적화 및 종료",
                .fr: "Optimiser et quitter"
            ],
            "opt.confirmQuitMsg": [
                .en: "Will gracefully quit: %@. Unsaved documents will prompt before closing.",
                .zhHans: "将优雅退出：%@。若有未保存文档，对应软件会先弹出保存提示。",
                .zhHant: "將優雅退出：%@。若有未儲存文件，對應軟體會先彈出儲存提示。",
                .ja: "以下を安全に終了します：%@（未保存データは保存確認されます）",
                .de: "Wird sanft beendet: %@. Ungesicherte Dokumente werden vorher abgefragt.",
                .ko: "다음 항목을 안전하게 종료합니다: %@ (저장하지 않은 문서는 확인 창이 뜹니다)",
                .fr: "Fermeture propre de : %@. Les documents non enregistrés demanderont confirmation."
            ],
            "opt.toastSmooth": [
                .en: "System resources look smooth — no bottlenecks detected.",
                .zhHans: "当前系统资源充足流畅，未发现明显卡顿元凶。",
                .zhHant: "目前系統資源充足流暢，未發現明顯卡頓元兇。",
                .ja: "システムリソースは良好です。大きなボトルネックはありません。",
                .de: "Systemressourcen sind optimal — keine Engpässe gefunden.",
                .ko: "시스템 리소스가 쾌적하며 뚜렷한 병목이 없습니다.",
                .fr: "Ressources système optimales — aucun goulot détecté."
            ],
            "opt.toastScanned": [
                .en: "Resource diagnosis complete: %d item(s), up to %@ reclaimable.",
                .zhHans: "资源诊断完成：发现 %d 项可优化，最高可释放 %@。",
                .zhHant: "資源診斷完成：發現 %d 項可優化，最高可釋放 %@。",
                .ja: "リソース診断完了：%d 件、最大 %@ 解放可能です。",
                .de: "Diagnose fertig: %d Einträge, bis zu %@ freigebbar.",
                .ko: "리소스 진단 완료: %d개 항목, 최대 %@ 확보 가능.",
                .fr: "Diagnostic terminé : %d élément(s), jusqu'à %@ libérables."
            ],
            "opt.toastDone": [
                .en: "System boosted: reclaimed ~%@ (RAM now %@).",
                .zhHans: "系统资源优化完成：释放约 %@（当前内存 %@）。",
                .zhHant: "系統資源優化完成：釋放約 %@（目前記憶體 %@）。",
                .ja: "システム最適化完了：約 %@ 解放（現在メモリ %@）。",
                .de: "Optimierung fertig: ~%@ freigegeben (RAM jetzt %@).",
                .ko: "시스템 최적화 완료: 약 %@ 확보 (현재 메모리 %@).",
                .fr: "Système optimisé : ~%@ libérés (RAM %@)."
            ],
            "opt.homeAlertTitle": [
                .en: "System Slowdown / Memory Pressure Detected",
                .zhHans: "检测到系统资源紧张 · 建议优化",
                .zhHant: "偵測到系統資源緊張 · 建議優化",
                .ja: "システム負荷・メモリ逼迫を検出",
                .de: "Hohe Speicherauslastung erkannt",
                .ko: "시스템 메모리 압박 감지 · 최적화 권장",
                .fr: "Tension mémoire / lenteur détectée"
            ],
            "opt.homeMemChip": [
                .en: "RAM %@",
                .zhHans: "内存 %@",
                .zhHant: "記憶體 %@",
                .ja: "メモリ %@",
                .de: "RAM %@",
                .ko: "메모리 %@",
                .fr: "RAM %@"
            ],
            "opt.homeLeakedTabsChip": [
                .en: "%d Leaked Tab(s)",
                .zhHans: "%d 个泄漏标签页",
                .zhHant: "%d 個洩漏分頁",
                .ja: "リークタブ %d件",
                .de: "%d Leck-Tab(s)",
                .ko: "누수 탭 %d개",
                .fr: "%d onglet(s) bloqué(s)"
            ],
            "opt.homeHeavyAppsChip": [
                .en: "%d Heavy App(s)",
                .zhHans: "%d 个高内存大户",
                .zhHant: "%d 個高記憶體大戶",
                .ja: "高負荷アプリ %d件",
                .de: "%d Speicher-App(s)",
                .ko: "고메모리 앱 %d개",
                .fr: "%d app(s) lourde(s)"
            ],
            "opt.homeInspectBtn": [
                .en: "Optimize Details",
                .zhHans: "优化详情",
                .zhHant: "優化詳情",
                .ja: "最適化詳細",
                .de: "Details",
                .ko: "최적화 상세",
                .fr: "Détails"
            ],
            "opt.menubarBoosted": [
                .en: "Boosted · ~%@ freed",
                .zhHans: "已加速 · 释放约 %@",
                .zhHant: "已加速 · 釋放約 %@",
                .ja: "加速済 · 約%@解放",
                .de: "Boost · ~%@ frei",
                .ko: "가속 완료 · 약 %@",
                .fr: "Optimisé · ~%@"
            ],
            "opt.menubarStutterHint": [
                .en: "Memory High · Boost Ready",
                .zhHans: "内存偏紧 · 建议一键加速",
                .zhHant: "記憶體偏緊 · 建議一鍵加速",
                .ja: "メモリ逼迫 · クイック加速",
                .de: "RAM hoch · Boost bereit",
                .ko: "메모리 높음 · 가속 권장",
                .fr: "RAM élevée · Boost prêt"
            ],
            "opt.menubarReadyTitle": [
                .en: "Safe Memory Boost",
                .zhHans: "系统资源一键加速",
                .zhHant: "系統資源一鍵加速",
                .ja: "リソース一括加速",
                .de: "Speicher-Schnellboost",
                .ko: "시스템 빠른 가속",
                .fr: "Boost mémoire rapide"
            ],
            "opt.menubarBoostBtn": [
                .en: "Boost",
                .zhHans: "一键加速",
                .zhHant: "一鍵加速",
                .ja: "加速",
                .de: "Boost",
                .ko: "가속",
                .fr: "Booster"
            ]
        ]
    }
}
