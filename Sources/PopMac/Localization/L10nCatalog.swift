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
            uninstallerBlock()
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
            "cat.sub.browser_caches": [
                .en: "Chrome / Edge / Arc / Brave / Safari web caches",
                .zhHans: "Chrome / Edge / Arc / Brave / Safari 缓存",
                .zhHant: "Chrome / Edge / Arc / Brave / Safari 快取",
                .ja: "Chrome / Edge / Arc / Brave / Safari キャッシュ",
                .de: "Chrome / Edge / Arc / Brave / Safari Web-Caches",
                .ko: "Chrome / Edge / Arc / Brave / Safari 웹 캐시",
                .fr: "Caches Chrome / Edge / Arc / Brave / Safari"
            ],
            "cat.sub.wechat_im_caches": [
                .en: "WeChat, WeCom, DingTalk & Lark cache folders",
                .zhHans: "微信、企业微信、钉钉、飞书缓存目录",
                .zhHant: "微信、企業微信、釘釘、飛書快取目錄",
                .ja: "WeChat・DingTalk・Lark 等のキャッシュ",
                .de: "WeChat, WeCom, DingTalk & Lark Cache-Ordner",
                .ko: "WeChat, WeCom, DingTalk, Lark 캐시 폴더",
                .fr: "Caches WeChat, WeCom, DingTalk & Lark"
            ],
            "cat.sub.xcode_junk": [
                .en: "DerivedData, Simulator caches & iOS DeviceSupport",
                .zhHans: "DerivedData、模拟器缓存与旧设备支持文件",
                .zhHant: "DerivedData、模擬器快取與舊裝置支援檔案",
                .ja: "DerivedData・シミュレータ・DeviceSupport",
                .de: "DerivedData, Simulator-Caches & DeviceSupport",
                .ko: "DerivedData, 시뮬레이터 캐시 및 DeviceSupport",
                .fr: "DerivedData, caches Simulateur & DeviceSupport"
            ],
            "cat.sub.brew_node_caches": [
                .en: "Homebrew, npm, pnpm, yarn & bun download caches",
                .zhHans: "Homebrew、npm、pnpm、yarn、bun 下载缓存",
                .zhHant: "Homebrew、npm、pnpm、yarn、bun 下載快取",
                .ja: "Homebrew・npm・pnpm・yarn・bun キャッシュ",
                .de: "Homebrew, npm, pnpm, yarn & bun Download-Caches",
                .ko: "Homebrew, npm, pnpm, yarn, bun 다운로드 캐시",
                .fr: "Caches Homebrew, npm, pnpm, yarn & bun"
            ],
            "cat.sub.dev_lang_caches": [
                .en: "pip, uv, CocoaPods, Go build, Gradle & Cargo caches",
                .zhHans: "pip、uv、CocoaPods、Go build、Gradle 缓存",
                .zhHant: "pip、uv、CocoaPods、Go build、Gradle 快取",
                .ja: "pip・uv・CocoaPods・Go・Gradle・Cargo キャッシュ",
                .de: "pip, uv, CocoaPods, Go, Gradle & Cargo Caches",
                .ko: "pip, uv, CocoaPods, Go, Gradle, Cargo 캐시",
                .fr: "Caches pip, uv, CocoaPods, Go, Gradle & Cargo"
            ],
            "cat.sub.ai_tool_caches": [
                .en: "Playwright, Electron & node-gyp runtime caches",
                .zhHans: "Playwright、Electron 与 node-gyp 运行时缓存",
                .zhHant: "Playwright、Electron 與 node-gyp 執行期快取",
                .ja: "Playwright・Electron・node-gyp キャッシュ",
                .de: "Playwright, Electron & node-gyp Runtime-Caches",
                .ko: "Playwright, Electron, node-gyp 런타임 캐시",
                .fr: "Caches Playwright, Electron & node-gyp"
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
                .en: "Scans rebuildable system caches, logs, browser caches, IM caches & Xcode/Brew/Node/Go/Python build junk. Personal files are never touched.",
                .zhHans: "按需扫描系统缓存、日志、浏览器、微信/IM 以及 Xcode / Brew / Node / Go / Python 等开发构建残留；绝不触碰个人文档与程序。",
                .zhHant: "按需掃描系統快取、日誌、瀏覽器及 Xcode / Brew / Node 等開發殘留；絕不觸碰個人文件與程式。",
                .ja: "システムキャッシュ・ログ・ブラウザ・Xcode/Brew/Node 等の不要データをスキャン。個人ファイルには触れません。",
                .de: "Scannt System-, Browser- und Entwickler-Caches (Xcode, Brew, Node, Go, Python). Persönliche Dateien bleiben sicher.",
                .ko: "시스템 캐시, 로그, 브라우저 및 Xcode/Brew/Node/Go/Python 빌드 잔여물만 안전하게 스캔합니다. 개인 파일은 건드리지 않습니다.",
                .fr: "Analyse les caches système, journaux, navigateurs et caches dev (Xcode, Brew, Node, Go, Python). Vos fichiers restent intacts."
            ],
            "cleaner.scanNowBtn": [
                .en: "Scan Junk Now",
                .zhHans: "开始扫描垃圾",
                .zhHant: "開始掃描垃圾",
                .ja: "ジャンクをスキャン",
                .de: "Jetzt scannen",
                .ko: "지금 정크 스캔",
                .fr: "Lancer l'analyse"
            ],
            "cleaner.scanningTitle": [
                .en: "Scanning System & Developer Caches...",
                .zhHans: "正在安全扫描系统与开发缓存...",
                .zhHant: "正在安全掃描系統與開發快取...",
                .ja: "システムと開発キャッシュをスキャン中...",
                .de: "Scanne System- & Entwickler-Caches...",
                .ko: "시스템 및 개발 캐시를 스캔하는 중...",
                .fr: "Analyse des caches système et dev..."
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
            "cleaner.tab.junk": [.en: "System Junk", .zhHans: "系统垃圾", .zhHant: "系統垃圾", .ja: "システム不要ファイル", .de: "Systemmüll", .ko: "시스템 정크", .fr: "Fichiers inutiles"],
            "cleaner.tab.largeFiles": [.en: "Large Files", .zhHans: "大文件", .zhHant: "大型檔案", .ja: "大容量ファイル", .de: "Große Dateien", .ko: "대용량 파일", .fr: "Gros fichiers"],
            "cleaner.tab.duplicates": [.en: "Duplicates", .zhHans: "重复文件", .zhHant: "重複檔案", .ja: "重複ファイル", .de: "Duplikate", .ko: "중복 파일", .fr: "Doublons"],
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
            "set.privacy1": [.en: "• 100% Local-First: Zero analytics, zero crash tracking, zero hidden network calls.", .zhHans: "• 100% 本地运行：无任何埋点、统计上报、遥测或后台联网请求。", .zhHant: "• 100% 本地運行：無任何埋點、統計上報或背景聯網。", .ja: "• 100% ローカル動作：分析・テレメトリ・バックグラウンド通信一切なし。", .de: "• 100% Lokal: Keine Telemetrie, kein Tracking, keine versteckten Verbindungen.", .ko: "• 100% 로컬 실행: 텔레메트리, 분석 추적, 백그라운드 전송 없음.", .fr: "• 100% Local : aucune télémétrie, aucun pistage ni connexion cachée."],
            "set.privacy2": [.en: "• Trash-First Safety: Caches, large files & duplicates move safely to Trash by default.", .zhHans: "• 软删除优先：缓存、大文件与重复文件默认移入废纸篓，不碰个人文档与应用程序。", .zhHant: "• 軟刪除優先：快取、大型與重複檔案預設移至垃圾桶，不碰個人文件。", .ja: "• ゴミ箱優先設計：キャッシュや重複ファイルは標準でゴミ箱へ安全に移動します。", .de: "• Papierkorb-Prinzip: Alle entfernten Dateien landen sicher im Papierkorb.", .ko: "• 휴지통 우선 안전: 캐시·대용량·중복 파일은 기본적으로 휴지통으로 안전 이동됩니다.", .fr: "• Corbeille par défaut : tous les fichiers supprimés restent récupérables."],
            "set.privacy3": [.en: "• Full Audit Trail: Every cleanup, process quit & startup change is logged locally for review.", .zhHans: "• 完整审计日志：所有清理、结束进程与启动项变更均在本地落盘，可随时查看或导出。", .zhHant: "• 完整稽核日誌：所有操作均在本地記錄，可隨時檢視或匯出。", .ja: "• 完全な操作ログ：すべての削除・終了・変更をローカルに記録し書き出し可能。", .de: "• Vollständiges Protokoll: Jede Aktion wird lokal protokolliert und ist exportierbar.", .ko: "• 완전한 감사 로그: 모든 정리·종료·변경 내역이 로컬에 기록되며 내보내기 가능합니다.", .fr: "• Journal complet : chaque action est enregistrée en local et exportable."]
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
            "fda.dragHintTitle": [.en: "Drag PopMac icon straight into System Settings", .zhHans: "直接把下方 PopMac 图标拖进右侧「完全磁盘访问权限」列表", .zhHant: "直接將下方 PopMac 圖示拖進「完整磁碟存取權限」列表", .ja: "下の PopMac アイコンを「フルディスクアクセス」一覧へ直接ドラッグ", .de: "PopMac-Symbol direkt in die Liste „Festplattenvollzugriff“ ziehen", .ko: "아래 PopMac 아이콘을 '전체 디스크 접근 권한' 목록으로 바로 드래그", .fr: "Glissez l'icône PopMac directement dans la liste Accès complet"],
            "fda.dragHintSub": [.en: "No need to hunt in Finder — grab the glowing icon below and drop it onto the System Settings list. PopMac will be added and enabled automatically.", .zhHans: "无需手动在访达找目录：点击下方按钮打开系统设置后，本引导会自动靠边置顶不遮挡，直接拖进去验证密码/指纹即可。", .zhHant: "無需在 Finder 找路徑：點下方開啟設定後，此引導會自動靠邊置頂不遮擋，拖入驗證即可。", .ja: "Finder で探す必要はありません。下のボタンで設定を開くと案内が横に固定され、そのままドラッグできます。", .de: "Kein Suchen im Finder nötig: Nach Klick auf Öffnen schwebt diese Hilfe seitlich neben den Einstellungen.", .ko: "Finder에서 찾을 필요 없이 아래 버튼을 누르면 안내 창이 옆에 고정되어 바로 드래그할 수 있습니다.", .fr: "Inutile de chercher dans le Finder : cliquez ci-dessous pour épingler ce guide à côté des Réglages."],
            "fda.mockSettings": [.en: "Full Disk Access", .zhHans: "完全磁盘访问权限", .zhHant: "完整磁碟存取權限", .ja: "フルディスクアクセス", .de: "Festplattenvollzugriff", .ko: "전체 디스크 접근 권한", .fr: "Accès complet au disque"],
            "fda.autoPolling": [.en: "Auto-detecting permission every 1s...", .zhHans: "正在每秒自动检测授权状态...", .zhHant: "正在每秒自動偵測授權狀態...", .ja: "1秒ごとに権限を自動チェック中...", .de: "Prüfe Berechtigung jede Sekunde...", .ko: "1초마다 권한 상태를 자동 확인 중...", .fr: "Détection automatique chaque seconde..."],
            "fda.grantedTitle": [.en: "Full Disk Access Granted!", .zhHans: "完全磁盘访问权限已开启！", .zhHant: "完整磁碟存取權限已開啟！", .ja: "フルディスクアクセスが有効になりました！", .de: "Festplattenvollzugriff erteilt!", .ko: "전체 디스크 접근 권한이 허용되었습니다!", .fr: "Accès complet au disque accordé !"],
            "fda.grantedSub": [.en: "PopMac can now deeply scan Trash, Safari & protected app caches.", .zhHans: "现在可以深度扫描废纸篓、Safari 及受保护的应用缓存了。", .zhHant: "現在可深度掃描垃圾桶、Safari 與受保護的應用快取。", .ja: "ゴミ箱や Safari などの保護キャッシュも深くスキャンできます。", .de: "PopMac kann jetzt Papierkorb, Safari & geschützte Caches scannen.", .ko: "이제 휴지통, Safari 및 보호된 앱 캐시를 모두 스캔할 수 있습니다.", .fr: "PopMac peut désormais analyser la Corbeille, Safari et les caches protégés."],
            "fda.companionTitle": [.en: "Drag PopMac to System Settings", .zhHans: "拖拽授权助手（置顶不遮挡）", .zhHant: "拖曳授權助手（置頂不遮擋）", .ja: "ドラッグ権限ガイド（最前面表示）", .de: "Drag-Hilfe (immer im Vordergrund)", .ko: "드래그 권한 도우미 (항상 위)", .fr: "Guide glisser-déposer (épinglé)"],
            "fda.companionStep": [.en: "Grab the PopMac icon below and drop it onto the Full Disk Access list beside this window.", .zhHans: "按住下方 PopMac 图标，直接拖放到旁边「完全磁盘访问权限」列表中松手即可。", .zhHant: "按住下方 PopMac 圖示，直接拖放到旁邊的「完整磁碟存取權限」列表即可。", .ja: "下の PopMac アイコンを掴み、隣の「フルディスクアクセス」一覧へドロップしてください。", .de: "Ziehen Sie das PopMac-Symbol unten direkt in die Liste neben diesem Fenster.", .ko: "아래 PopMac 아이콘을 잡아 옆의 '전체 디스크 접근 권한' 목록에 놓으세요.", .fr: "Attrapez l'icône PopMac ci-dessous et déposez-la dans la liste à côté."],
            "fda.relaunch": [.en: "Relaunch PopMac", .zhHans: "已授权？点此重启生效", .zhHant: "已授權？點此重啟生效", .ja: "再起動して反映", .de: "PopMac neu starten", .ko: "재시작하여 적용", .fr: "Relancer PopMac"],
            "fda.openSettingsAgain": [.en: "Reopen Settings", .zhHans: "再次打开设置", .zhHant: "再次開啟設定", .ja: "設定を再度開く", .de: "Einstellungen öffnen", .ko: "설정 다시 열기", .fr: "Rouvrir Réglages"],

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
            ]
        ]
    }
}
