import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case en = "en"
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case ja = "ja"
    case de = "de"
    case ko = "ko"
    case fr = "fr"

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .en: return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .ja: return "日本語"
        case .de: return "Deutsch"
        case .ko: return "한국어"
        case .fr: return "Français"
        }
    }

    var shortBadge: String {
        switch self {
        case .en: return "EN"
        case .zhHans: return "简中"
        case .zhHant: return "繁中"
        case .ja: return "日本語"
        case .de: return "DE"
        case .ko: return "한국어"
        case .fr: return "FR"
        }
    }

    var flagEmoji: String {
        switch self {
        case .en: return "🇺🇸"
        case .zhHans: return "🇨🇳"
        case .zhHant: return "🇹🇼"
        case .ja: return "🇯🇵"
        case .de: return "🇩🇪"
        case .ko: return "🇰🇷"
        case .fr: return "🇫🇷"
        }
    }

    var aiResponseLanguageInstruction: String {
        switch self {
        case .en: return "English"
        case .zhHans: return "Simplified Chinese (简体中文)"
        case .zhHant: return "Traditional Chinese (繁體中文)"
        case .ja: return "Japanese (日本語)"
        case .de: return "German (Deutsch)"
        case .ko: return "Korean (한국어)"
        case .fr: return "French (Français)"
        }
    }

    /// Maps macOS `Locale.preferredLanguages` to the closest supported `AppLanguage`, falling back to `.en`.
    static func detectSystemLanguage(preferredLanguages: [String] = Locale.preferredLanguages) -> AppLanguage {
        for raw in preferredLanguages {
            let normalized = raw
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "_", with: "-")
                .lowercased()
            guard !normalized.isEmpty else { continue }

            if normalized.hasPrefix("zh-hant")
                || normalized.hasPrefix("zh-tw")
                || normalized.hasPrefix("zh-hk")
                || normalized.hasPrefix("zh-mo") {
                return .zhHant
            }
            if normalized == "zh" || normalized.hasPrefix("zh-") {
                return .zhHans
            }
            if normalized == "ja" || normalized.hasPrefix("ja-") {
                return .ja
            }
            if normalized == "de" || normalized.hasPrefix("de-") {
                return .de
            }
            if normalized == "ko" || normalized.hasPrefix("ko-") {
                return .ko
            }
            if normalized == "fr" || normalized.hasPrefix("fr-") {
                return .fr
            }
            if normalized == "en" || normalized.hasPrefix("en-") {
                return .en
            }
        }
        return .en
    }
}

final class L10n: ObservableObject {
    static let shared = L10n()
    private static let legacyStorageKey = "popmac.language.v1"
    private static let manualOverrideKey = "popmac.language.manual.v2"

    /// Thread-safe snapshot for background actors/services.
    nonisolated(unsafe) static var current: AppLanguage = AppLanguage.detectSystemLanguage()

    /// True by default: automatically follows macOS system language unless user explicitly overrides.
    @Published private(set) var followsSystemLanguage: Bool

    @Published var language: AppLanguage {
        didSet {
            Self.current = language
        }
    }

    private init() {
        // Remove legacy v1 key which locked first-launch system language permanently
        UserDefaults.standard.removeObject(forKey: Self.legacyStorageKey)

        if let raw = UserDefaults.standard.string(forKey: Self.manualOverrideKey),
           let saved = AppLanguage(rawValue: raw) {
            self.followsSystemLanguage = false
            self.language = saved
            Self.current = saved
        } else {
            let detected = AppLanguage.detectSystemLanguage()
            self.followsSystemLanguage = true
            self.language = detected
            Self.current = detected
        }
    }

    func applyManualLanguage(_ lang: AppLanguage) {
        followsSystemLanguage = false
        UserDefaults.standard.set(lang.rawValue, forKey: Self.manualOverrideKey)
        language = lang
    }

    func applySystemLanguage() {
        followsSystemLanguage = true
        UserDefaults.standard.removeObject(forKey: Self.manualOverrideKey)
        language = AppLanguage.detectSystemLanguage()
    }

    @discardableResult
    func refreshIfFollowingSystem() -> AppLanguage? {
        guard followsSystemLanguage else { return nil }
        let detected = AppLanguage.detectSystemLanguage()
        if language != detected {
            language = detected
            return detected
        }
        return nil
    }

    static func setLanguage(_ lang: AppLanguage) {
        if Thread.isMainThread {
            shared.language = lang
        } else {
            DispatchQueue.main.async {
                shared.language = lang
            }
        }
    }

    static func t(_ key: String, lang: AppLanguage? = nil) -> String {
        let target = lang ?? current
        if let entry = mergedTable[key] {
            if let value = entry[target] { return value }
            if let en = entry[.en] { return en }
        }
        return key
    }

    static let appVersion: String = {
        if let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
           !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return v
        }
        return "0.0.1"
    }()

    static func fmt(_ key: String, _ args: CVarArg...) -> String {
        let format = t(key)
        return String(format: format, arguments: args)
    }

    private static let mergedTable: [String: [AppLanguage: String]] = {
        var combined = table
        for (k, v) in L10nCatalog.buildExtendedTable() {
            combined[k] = v
        }
        return combined
    }()

    // MARK: - 7-Language Dictionary (EN default, ZH-Hans, ZH-Hant, JA, DE, KO, FR)

    private static let table: [String: [AppLanguage: String]] = [
        // Brand & Sidebar
        "brand.subtitle": [
            .en: "No Uploads · Open Source",
            .zhHans: "文件不上传 · 开源可查",
            .zhHant: "檔案不傳送 · 開源可查",
            .ja: "送信なし · ソース公開",
            .de: "Kein Upload · Open Source",
            .ko: "업로드 없음 · 오픈소스",
            .fr: "Aucun envoi · Open source"
        ],
        "sidebar.localOnly": [
            .en: "v\(appVersion) · Runs Locally",
            .zhHans: "v\(appVersion) · 本地运行",
            .zhHant: "v\(appVersion) · 本地運行",
            .ja: "v\(appVersion) · ローカル動作",
            .de: "v\(appVersion) · Lokal ausgeführt",
            .ko: "v\(appVersion) · 로컬 실행",
            .fr: "v\(appVersion) · 100% Local"
        ],
        "sidebar.noUpload": [
            .en: "No Uploads · Open Source",
            .zhHans: "文件不上传 · 开源可查",
            .zhHant: "檔案不傳送 · 開源可查",
            .ja: "送信なし · ソース公開",
            .de: "Kein Upload · Open Source",
            .ko: "업로드 없음 · 오픈소스",
            .fr: "Aucun envoi · Open source"
        ],
        "sidebar.openSourceHelp": [
            .en: "Never uploads any files. Click to view source code on GitHub.",
            .zhHans: "不联网上传任何文件，点击查看 GitHub 完整源码",
            .zhHant: "不聯網上載任何檔案，點擊查看 GitHub 完整原始碼",
            .ja: "ファイルを一切送信しません。クリックで GitHub のソースを表示",
            .de: "Lädt keinerlei Dateien hoch. Klicken für Quellcode auf GitHub.",
            .ko: "파일을 외부로 업로드하지 않습니다. 클릭하여 GitHub 소스 확인",
            .fr: "N'envoie aucun fichier. Cliquez pour voir le code sur GitHub."
        ],
        "update.justUpdatedBanner": [
            .en: "Updated to the latest version v%@",
            .zhHans: "已更新至新版本 v%@",
            .zhHant: "已更新至新版本 v%@",
            .ja: "最新バージョン v%@ に更新しました",
            .de: "Auf die neueste Version v%@ aktualisiert",
            .ko: "최신 버전 v%@ 로 업데이트되었습니다",
            .fr: "Mis à jour vers la dernière version v%@"
        ],
        "menu.about": [
            .en: "About PopMac", .zhHans: "关于 PopMac", .zhHant: "關於 PopMac",
            .ja: "PopMac について", .de: "Über PopMac", .ko: "PopMac 정보", .fr: "À propos de PopMac"
        ],
        "menu.checkUpdates": [
            .en: "Check for Updates…", .zhHans: "检查更新…", .zhHant: "檢查更新…",
            .ja: "アップデートを確認…", .de: "Nach Updates suchen…", .ko: "업데이트 확인…", .fr: "Rechercher des mises à jour…"
        ],
        "menu.settings": [
            .en: "Settings…", .zhHans: "偏好设置…", .zhHant: "偏好設定…",
            .ja: "設定…", .de: "Einstellungen…", .ko: "설정…", .fr: "Réglages…"
        ],
        "menu.memberCenter": [
            .en: "Membership & Share", .zhHans: "会员与邀请中心", .zhHant: "會員與邀請中心",
            .ja: "メンバーシップ・招待", .de: "Mitgliedschaft & Teilen", .ko: "멤버십 및 초대", .fr: "Abonnement & Partage"
        ],
        "menu.features": [
            .en: "Features", .zhHans: "功能", .zhHant: "功能",
            .ja: "機能", .de: "Funktionen", .ko: "기능", .fr: "Fonctions"
        ],
        "menu.monitors": [
            .en: "Monitors", .zhHans: "监控", .zhHant: "監控",
            .ja: "モニター", .de: "Monitore", .ko: "모니터", .fr: "Moniteurs"
        ],
        "menu.refreshMonitor": [
            .en: "Refresh Live Monitor", .zhHans: "刷新资源监控", .zhHant: "重新整理資源監控",
            .ja: "モニターを更新", .de: "Monitor aktualisieren", .ko: "모니터 새로고침", .fr: "Actualiser le moniteur"
        ],
        "menu.scanJunk": [
            .en: "Quick Scan Junk", .zhHans: "一键扫描垃圾", .zhHant: "一鍵掃描垃圾",
            .ja: "不要ファイルをスキャン", .de: "Datenmüll scannen", .ko: "정크 파일 스캔", .fr: "Analyser les fichiers inutiles"
        ],
        "menu.cpuWindow": [
            .en: "CPU Detail Window", .zhHans: "CPU 核心监控大窗", .zhHant: "CPU 核心監控大窗",
            .ja: "CPU 詳細ウィンドウ", .de: "CPU-Detailfenster", .ko: "CPU 상세 창", .fr: "Fenêtre CPU"
        ],
        "menu.memoryWindow": [
            .en: "Memory Detail Window", .zhHans: "内存监控大窗", .zhHant: "記憶體監控大窗",
            .ja: "メモリ詳細ウィンドウ", .de: "Speicher-Detailfenster", .ko: "메모리 상세 창", .fr: "Fenêtre mémoire"
        ],
        "menu.diskWindow": [
            .en: "Disk Detail Window", .zhHans: "磁盘监控大窗", .zhHant: "磁碟監控大窗",
            .ja: "ディスク詳細ウィンドウ", .de: "Festplatten-Detailfenster", .ko: "디스크 상세 창", .fr: "Fenêtre disque"
        ],
        "menu.networkWindow": [
            .en: "Network Detail Window", .zhHans: "网络监控大窗", .zhHant: "網路監控大窗",
            .ja: "ネットワーク詳細ウィンドウ", .de: "Netzwerk-Detailfenster", .ko: "네트워크 상세 창", .fr: "Fenêtre réseau"
        ],
        "menu.website": [
            .en: "PopMac Website", .zhHans: "PopMac 官网", .zhHant: "PopMac 官網",
            .ja: "PopMac 公式サイト", .de: "PopMac-Website", .ko: "PopMac 웹사이트", .fr: "Site officiel PopMac"
        ],
        "menu.github": [
            .en: "GitHub Open Source", .zhHans: "GitHub 开源仓库", .zhHant: "GitHub 開源儲存庫",
            .ja: "GitHub ソースコード", .de: "GitHub Open Source", .ko: "GitHub 오픈소스", .fr: "Code source GitHub"
        ],
        "menu.language": [
            .en: "Language", .zhHans: "语言", .zhHant: "語言",
            .ja: "言語", .de: "Sprache", .ko: "언어", .fr: "Langue"
        ],
        "menu.file": [
            .en: "File", .zhHans: "文件", .zhHant: "檔案",
            .ja: "ファイル", .de: "Ablage", .ko: "파일", .fr: "Fichier"
        ],
        "menu.edit": [
            .en: "Edit", .zhHans: "编辑", .zhHant: "編輯",
            .ja: "編集", .de: "Bearbeiten", .ko: "편집", .fr: "Édition"
        ],
        "menu.view": [
            .en: "View", .zhHans: "视图", .zhHant: "顯示方式",
            .ja: "表示", .de: "Darstellung", .ko: "보기", .fr: "Présentation"
        ],
        "menu.window": [
            .en: "Window", .zhHans: "窗口", .zhHant: "視窗",
            .ja: "ウインドウ", .de: "Fenster", .ko: "윈도우", .fr: "Fenêtre"
        ],
        "menu.help": [
            .en: "Help", .zhHans: "帮助", .zhHant: "輔助說明",
            .ja: "ヘルプ", .de: "Hilfe", .ko: "도움말", .fr: "Aide"
        ],
        "menu.services": [
            .en: "Services", .zhHans: "服务", .zhHant: "服務",
            .ja: "サービス", .de: "Dienste", .ko: "서비스", .fr: "Services"
        ],
        "menu.hideApp": [
            .en: "Hide PopMac", .zhHans: "隐藏 PopMac", .zhHant: "隱藏 PopMac",
            .ja: "PopMac を隠す", .de: "PopMac ausblenden", .ko: "PopMac 가리기", .fr: "Masquer PopMac"
        ],
        "menu.hideOthers": [
            .en: "Hide Others", .zhHans: "隐藏其他", .zhHant: "隱藏其他",
            .ja: "ほかを隠す", .de: "Andere ausblenden", .ko: "기타 가리기", .fr: "Masquer les autres"
        ],
        "menu.showAll": [
            .en: "Show All", .zhHans: "全部显示", .zhHant: "全部顯示",
            .ja: "すべてを表示", .de: "Alle einblenden", .ko: "모두 보기", .fr: "Tout afficher"
        ],
        "menu.quitApp": [
            .en: "Quit PopMac", .zhHans: "退出 PopMac", .zhHant: "結束 PopMac",
            .ja: "PopMac を終了", .de: "PopMac beenden", .ko: "PopMac 종료", .fr: "Quitter PopMac"
        ],
        "menu.close": [
            .en: "Close", .zhHans: "关闭窗口", .zhHant: "關閉視窗",
            .ja: "閉じる", .de: "Schließen", .ko: "닫기", .fr: "Fermer"
        ],
        "menu.cut": [
            .en: "Cut", .zhHans: "剪切", .zhHant: "剪下",
            .ja: "カット", .de: "Ausschneiden", .ko: "오려두기", .fr: "Couper"
        ],
        "menu.copy": [
            .en: "Copy", .zhHans: "拷贝", .zhHant: "拷貝",
            .ja: "コピー", .de: "Kopieren", .ko: "복사하기", .fr: "Copier"
        ],
        "menu.paste": [
            .en: "Paste", .zhHans: "粘贴", .zhHant: "貼上",
            .ja: "ペースト", .de: "Einsetzen", .ko: "붙여넣기", .fr: "Coller"
        ],
        "menu.delete": [
            .en: "Delete", .zhHans: "删除", .zhHant: "刪除",
            .ja: "削除", .de: "Löschen", .ko: "삭제", .fr: "Supprimer"
        ],
        "menu.selectAll": [
            .en: "Select All", .zhHans: "全选", .zhHant: "全選",
            .ja: "すべてを選択", .de: "Alle auswählen", .ko: "전체 선택", .fr: "Tout sélectionner"
        ],
        "menu.minimize": [
            .en: "Minimize", .zhHans: "最小化", .zhHant: "縮到最小",
            .ja: "しまう", .de: "Im Dock ablegen", .ko: "최소화", .fr: "Placer dans le Dock"
        ],
        "menu.zoom": [
            .en: "Zoom", .zhHans: "缩放", .zhHant: "縮放",
            .ja: "拡大/縮小", .de: "Zoomen", .ko: "확대/축소", .fr: "Réduire/agrandir"
        ],
        "menu.bringAllToFront": [
            .en: "Bring All to Front", .zhHans: "前置全部窗口", .zhHant: "將此程式所有視窗移至最前",
            .ja: "すべてを手前に移動", .de: "Alle nach vorne bringen", .ko: "모두 앞으로 가져오기", .fr: "Tout ramener au premier plan"
        ],
        "menu.fullScreen": [
            .en: "Toggle Full Screen", .zhHans: "切换全屏", .zhHant: "切換全螢幕",
            .ja: "フルスクリーン切替", .de: "Vollbild ein/aus", .ko: "전체 화면 전환", .fr: "Plein écran"
        ],
        "about.versionFmt": [
            .en: "Version %@ (Build %@)", .zhHans: "版本 %@（Build %@）", .zhHant: "版本 %@（Build %@）",
            .ja: "バージョン %@ (Build %@)", .de: "Version %@ (Build %@)", .ko: "버전 %@ (Build %@)", .fr: "Version %@ (Build %@)"
        ],
        "about.sourceBtn": [
            .en: "GitHub Source", .zhHans: "GitHub 源码", .zhHant: "GitHub 原始碼",
            .ja: "GitHub ソース", .de: "GitHub-Code", .ko: "GitHub 소스", .fr: "Code GitHub"
        ],
        "about.websiteBtn": [
            .en: "Website", .zhHans: "官方网站", .zhHant: "官方網站",
            .ja: "公式サイト", .de: "Website", .ko: "공식 사이트", .fr: "Site web"
        ],
        "about.upToDate": [
            .en: "You're up to date", .zhHans: "当前已是最新版本", .zhHant: "目前已經是最新版本",
            .ja: "最新バージョンです", .de: "Auf dem neuesten Stand", .ko: "최신 버전입니다", .fr: "Déjà à jour"
        ],
        "about.updating": [
            .en: "Auto-updating in background…", .zhHans: "正在后台自动升级…", .zhHant: "正在背景自動升級…",
            .ja: "バックグラウンドで自動更新中…", .de: "Automatisches Update läuft…", .ko: "백그라운드 자동 업데이트 중…", .fr: "Mise à jour automatique en cours…"
        ],
        "sidebar.mem": [
            .en: "RAM", .zhHans: "内存", .zhHant: "記憶體", .ja: "メモリ", .de: "RAM", .ko: "메모리", .fr: "RAM"
        ],

        // Navigation Items
        "nav.home": [
            .en: "Quick Check", .zhHans: "一键体检", .zhHant: "一鍵體檢", .ja: "一括診断", .de: "Schnell-Check", .ko: "원클릭 점검", .fr: "Bilan rapide"
        ],
        "nav.cleaner": [
            .en: "Space Cleaner", .zhHans: "空间清理", .zhHant: "空間清理", .ja: "ストレージ整理", .de: "Speicherbereinigung", .ko: "공간 정리", .fr: "Nettoyage"
        ],
        "nav.largeFiles": [
            .en: "Large Files", .zhHans: "大文件清理", .zhHant: "大型檔案", .ja: "大容量ファイル", .de: "Große Dateien", .ko: "대용량 파일", .fr: "Gros fichiers"
        ],
        "nav.uninstaller": [
            .en: "App Uninstaller", .zhHans: "应用卸载", .zhHant: "應用解除安裝", .ja: "アプリ削除", .de: "Deinstaller", .ko: "앱 제거", .fr: "Désinstalleur"
        ],
        "nav.resources": [
            .en: "Live Monitor", .zhHans: "资源监控", .zhHant: "資源監控", .ja: "リソース監視", .de: "Systemmonitor", .ko: "리소스 모니터", .fr: "Moniteur"
        ],
        "nav.ports": [
            .en: "Port Manager", .zhHans: "端口占用", .zhHant: "連接埠占用", .ja: "ポート監視", .de: "Port-Manager", .ko: "포트 점유", .fr: "Ports réseau"
        ],
        "nav.risk": [
            .en: "Security", .zhHans: "安全防护", .zhHant: "安全防護", .ja: "セキュリティ", .de: "Sicherheit", .ko: "보안 보호", .fr: "Sécurité"
        ],
        "nav.startup": [
            .en: "Startup Items", .zhHans: "开机启动", .zhHant: "開機啟動", .ja: "起動項目", .de: "Autostart", .ko: "시작 항목", .fr: "Démarrage"
        ],
        "nav.duplicates": [
            .en: "Duplicates", .zhHans: "重复文件", .zhHant: "重複檔案", .ja: "重複ファイル", .de: "Duplikate", .ko: "중복 파일", .fr: "Doublons"
        ],
        "nav.logs": [
            .en: "Activity Log", .zhHans: "清理日志", .zhHant: "清理日誌", .ja: "操作ログ", .de: "Protokoll", .ko: "정리 로그", .fr: "Journal"
        ],
        "nav.aiAssistant": [
            .en: "AI Assistant", .zhHans: "AI 助手", .zhHant: "AI 助手", .ja: "AI アシスタント", .de: "AI-Assistent", .ko: "AI 어시스턴트", .fr: "Assistant IA"
        ],
        "nav.settings": [
            .en: "Settings", .zhHans: "设置", .zhHant: "設定", .ja: "設定", .de: "Einstellungen", .ko: "설정", .fr: "Réglages"
        ],

        // Common Buttons & Labels
        "common.rescan": [
            .en: "Rescan", .zhHans: "重新扫描", .zhHant: "重新掃描", .ja: "再スキャン", .de: "Neu scannen", .ko: "다시 스캔", .fr: "Rescanner"
        ],
        "common.scanning": [
            .en: "Scanning...", .zhHans: "正在扫描...", .zhHant: "正在掃描...", .ja: "スキャン中...", .de: "Scanne...", .ko: "스캔 중...", .fr: "Analyse..."
        ],
        "common.startScan": [
            .en: "Start Scan", .zhHans: "开始扫描", .zhHant: "開始掃描", .ja: "スキャン開始", .de: "Scan starten", .ko: "스캔 시작", .fr: "Lancer"
        ],
        "common.stopScan": [
            .en: "Stop Scan", .zhHans: "停止扫描", .zhHant: "停止掃描", .ja: "停止", .de: "Stoppen", .ko: "스캔 중지", .fr: "Arrêter"
        ],
        "common.cleanNow": [
            .en: "Clean Now", .zhHans: "立即清理", .zhHant: "立即清理", .ja: "今すぐ削除", .de: "Jetzt bereinigen", .ko: "지금 정리", .fr: "Nettoyer"
        ],
        "common.cleaning": [
            .en: "Cleaning...", .zhHans: "清理中...", .zhHant: "清理中...", .ja: "削除中...", .de: "Bereinige...", .ko: "정리 중...", .fr: "Nettoyage..."
        ],
        "common.moveToTrash": [
            .en: "Move to Trash", .zhHans: "移入废纸篓", .zhHant: "移至垃圾桶", .ja: "ゴミ箱へ移動", .de: "In Papierkorb", .ko: "휴지통으로 이동", .fr: "Corbeille"
        ],
        "common.selectAll": [
            .en: "Select All", .zhHans: "全选", .zhHant: "全選", .ja: "すべて選択", .de: "Alle", .ko: "전체 선택", .fr: "Tout"
        ],
        "common.clearSel": [
            .en: "Deselect", .zhHans: "取消", .zhHant: "取消", .ja: "解除", .de: "Keine", .ko: "선택 해제", .fr: "Aucun"
        ],
        "common.cancel": [
            .en: "Cancel", .zhHans: "取消", .zhHant: "取消", .ja: "キャンセル", .de: "Abbrechen", .ko: "취소", .fr: "Annuler"
        ],
        "common.close": [
            .en: "Close", .zhHans: "关闭", .zhHant: "關閉", .ja: "閉じる", .de: "Schließen", .ko: "닫기", .fr: "Fermer"
        ],
        "common.done": [
            .en: "Done", .zhHans: "完成", .zhHant: "完成", .ja: "完了", .de: "Fertig", .ko: "완료", .fr: "Terminé"
        ],
        "common.reveal": [
            .en: "Reveal", .zhHans: "定位", .zhHant: "定位", .ja: "表示", .de: "Zeigen", .ko: "위치 보기", .fr: "Afficher"
        ],
        "common.chooseFolder": [
            .en: "Choose Folder", .zhHans: "选择目录", .zhHant: "選擇目錄", .ja: "フォルダ選択", .de: "Ordner wählen", .ko: "폴더 선택", .fr: "Dossier"
        ],
        "common.home": [
            .en: "Home", .zhHans: "主目录", .zhHant: "主目錄", .ja: "ホーム", .de: "Benutzer", .ko: "홈", .fr: "Accueil"
        ],
        "common.downloads": [
            .en: "Downloads", .zhHans: "下载", .zhHant: "下載", .ja: "ダウンロード", .de: "Downloads", .ko: "다운로드", .fr: "Téléchargements"
        ],
        "common.desktop": [
            .en: "Desktop", .zhHans: "桌面", .zhHant: "桌面", .ja: "デスクトップ", .de: "Schreibtisch", .ko: "데스크탑", .fr: "Bureau"
        ],
        "common.documents": [
            .en: "Documents", .zhHans: "文稿", .zhHant: "文件", .ja: "書類", .de: "Dokumente", .ko: "문서", .fr: "Documents"
        ],
        "common.all": [
            .en: "All", .zhHans: "全部", .zhHant: "全部", .ja: "すべて", .de: "Alle", .ko: "전체", .fr: "Tout"
        ],
        "common.protected": [
            .en: "Protected", .zhHans: "受保护", .zhHant: "受保護", .ja: "保護中", .de: "Geschützt", .ko: "보호됨", .fr: "Protégé"
        ],
        "common.kill": [
            .en: "Quit", .zhHans: "结束", .zhHant: "結束", .ja: "終了", .de: "Beenden", .ko: "종료", .fr: "Quitter"
        ],
        "common.refresh": [
            .en: "Refresh", .zhHans: "刷新", .zhHant: "重新整理", .ja: "更新", .de: "Aktualisieren", .ko: "새로고침", .fr: "Actualiser"
        ],
        "common.copyCmd": [
            .en: "Copy", .zhHans: "复制命令", .zhHant: "複製指令", .ja: "コピー", .de: "Kopieren", .ko: "복사", .fr: "Copier"
        ],
        "common.copied": [
            .en: "Copied", .zhHans: "已复制", .zhHant: "已複製", .ja: "コピー済", .de: "Kopiert", .ko: "복사됨", .fr: "Copié"
        ],

        // Permissions & Disk
        "perm.fdaGranted": [
            .en: "Full Disk Access", .zhHans: "完全磁盘权限", .zhHant: "完整磁碟權限", .ja: "フルディスク許可済", .de: "Vollzugriff aktiv", .ko: "전체 디스크 권한", .fr: "Accès disque complet"
        ],
        "perm.standard": [
            .en: "Standard Access", .zhHans: "普通权限", .zhHant: "一般權限", .ja: "標準権限", .de: "Standardrechte", .ko: "일반 권한", .fr: "Accès standard"
        ],
        "perm.grantFDA": [
            .en: "Grant Full Disk Access", .zhHans: "授予完全磁盘权限", .zhHant: "授予完整磁碟權限", .ja: "フルディスクアクセスを許可", .de: "Festplattenvollzugriff erlauben", .ko: "전체 디스크 권한 허용", .fr: "Autoriser accès complet"
        ],
        "perm.fdaHint": [
            .en: "Trash & protected containers need FDA",
            .zhHans: "废纸篓与部分容器目录需 FDA 授权",
            .zhHant: "垃圾桶與部分容器目錄需 FDA 授權",
            .ja: "ゴミ箱や一部コンテナは権限が必要です",
            .de: "Papierkorb & Container erfordern Vollzugriff",
            .ko: "휴지통 및 일부 컨테이너에 권한 필요",
            .fr: "Corbeille et conteneurs protégés"
        ],
        "disk.used": [
            .en: "Macintosh HD Used", .zhHans: "Macintosh HD 已用", .zhHant: "Macintosh HD 已用", .ja: "Macintosh HD 使用済", .de: "Macintosh HD Belegt", .ko: "Macintosh HD 사용됨", .fr: "Macintosh HD Utilisé"
        ],
        "disk.total": [
            .en: "Total", .zhHans: "总", .zhHant: "總計", .ja: "合計", .de: "Gesamt", .ko: "전체", .fr: "Total"
        ],
        "disk.available": [
            .en: "Available", .zhHans: "可用", .zhHant: "可用", .ja: "空き容量", .de: "Verfügbar", .ko: "사용 가능", .fr: "Disponible"
        ],

        // Cleaner Page
        "cleaner.foundPrefix": [
            .en: "Found", .zhHans: "发现", .zhHant: "發現", .ja: "検出", .de: "Gefunden:", .ko: "발견", .fr: "Trouvé"
        ],
        "cleaner.reclaimableSelected": [
            .en: "reclaimable · Selected", .zhHans: "可释放，已选择", .zhHant: "可釋放，已選擇", .ja: "解放可能 · 選択中", .de: "freigebbar · Ausgewählt", .ko: "확보 가능 · 선택됨", .fr: "libérables · Sélectionné"
        ],
        "cleaner.heroSub": [
            .en: "Only targets rebuildable caches; personal documents & apps are untouched. Items move safely to Trash with full audit logs.",
            .zhHans: "只清理可重建的缓存，不碰文档与程序；所有删除默认移入废纸篓并逐条写入日志可追溯",
            .zhHant: "只清理可重建的快取，不碰文件與程式；所有刪除預設移至垃圾桶並逐條寫入日誌可追溯",
            .ja: "再生成可能なキャッシュのみ対象。個人ファイルやアプリには触れず、安全にゴミ箱へ移動しログを記録します。",
            .de: "Entfernt nur wiederherstellbare Caches; Dokumente & Apps bleiben sicher. Alles landet mit Protokoll im Papierkorb.",
            .ko: "재생성 가능한 캐시만 정리하며 문서와 앱은 건드리지 않습니다. 삭제 항목은 휴지통으로 이동되고 로그에 기록됩니다.",
            .fr: "Cible uniquement les caches régénérables. Vos documents restent intacts et tout est déplacé vers la Corbeille avec journal."
        ],
        "cleaner.group.system": [
            .en: "System Generated", .zhHans: "系统产生", .zhHant: "系統產生", .ja: "システム生成", .de: "Vom System erzeugt", .ko: "시스템 생성", .fr: "Généré par le système"
        ],
        "cleaner.group.software": [
            .en: "Apps & Developer Tools", .zhHans: "软件与开发产生", .zhHant: "軟體與開發產生", .ja: "アプリ・開発ツール", .de: "Apps & Entwickler-Tools", .ko: "앱 및 개발 도구", .fr: "Apps & Outils dev"
        ],
        "cleaner.clean": [
            .en: "Clean", .zhHans: "很干净", .zhHant: "很乾淨", .ja: "クリーン", .de: "Sauber", .ko: "깨끗함", .fr: "Propre"
        ],
        "cleaner.needsPerm": [
            .en: "Needs Access", .zhHans: "需磁盘权限", .zhHant: "需磁碟權限", .ja: "権限が必要", .de: "Zugriff nötig", .ko: "권한 필요", .fr: "Accès requis"
        ],
        "cleaner.itemsDetail": [
            .en: "%d items", .zhHans: "%d 项明细", .zhHant: "%d 項明細", .ja: "%d 件の詳細", .de: "%d Einträge", .ko: "%d개 항목", .fr: "%d éléments"
        ],
        "cleaner.viewItemsDetail": [
            .en: "View %d items", .zhHans: "查看 %d 项明细", .zhHant: "查看 %d 項明細", .ja: "%d 件の詳細を見る", .de: "%d Einträge ansehen", .ko: "%d개 상세 보기", .fr: "Voir %d éléments"
        ],
        "cleaner.showMoreItems": [
            .en: "Show %d more items (%d total)", .zhHans: "展开其余 %d 项（共 %d 项）", .zhHant: "展開其餘 %d 項（共 %d 項）", .ja: "残り %d 件を表示（全 %d 件）", .de: "%d weitere anzeigen (%d gesamt)", .ko: "나머지 %d개 더 보기 (총 %d개)", .fr: "Afficher %d de plus (%d au total)"
        ],
        "cleaner.collapseList": [
            .en: "Show Less", .zhHans: "收起列表", .zhHant: "收合列表", .ja: "折りたたむ", .de: "Weniger anzeigen", .ko: "접기", .fr: "Réduire"
        ],
        "cleaner.listTitle": [
            .en: "Cleanable Items", .zhHans: "可清理项目", .zhHant: "可清理項目", .ja: "クリーンアップ項目", .de: "Bereinigbare Elemente", .ko: "정리 가능한 항목", .fr: "Éléments nettoyables"
        ],
        "cleaner.hiddenCleanNote": [
            .en: "%d other clean categories hidden", .zhHans: "其余 %d 项很干净，已自动隐藏", .zhHant: "其餘 %d 項很乾淨，已自動隱藏", .ja: "その他 %d 件はクリーンなため非表示", .de: "%d weitere saubere Kategorien ausgeblendet", .ko: "나머지 %d개 깨끗한 항목 자동 숨김", .fr: "%d autres catégories propres masquées"
        ],
        "cleaner.emptyTrashNow": [
            .en: "Empty Now", .zhHans: "直接清空", .zhHant: "直接清空", .ja: "今すぐ空にする", .de: "Sofort leeren", .ko: "바로 비우기", .fr: "Vider"
        ],
        "cleaner.allCleanTitle": [
            .en: "Your Mac is Sparkling Clean!", .zhHans: "你的 Mac 非常干净！", .zhHant: "你的 Mac 非常乾淨！", .ja: "Mac はとてもクリーンです！", .de: "Dein Mac ist blitzsauber!", .ko: "Mac이 매우 깨끗합니다!", .fr: "Votre Mac est impeccable !"
        ],
        "cleaner.allCleanSub": [
            .en: "No reclaimable caches, logs, or Trash items found right now.", .zhHans: "当前未发现需要清理的缓存、日志或废纸篓文件。", .zhHant: "目前未發現需要清理的快取、日誌或垃圾桶檔案。", .ja: "削除可能なキャッシュ・ログ・ゴミ箱項目は見つかりませんでした。", .de: "Derzeit keine löschbaren Caches, Logs oder Papierkorb-Dateien gefunden.", .ko: "현재 정리할 캐시, 로그 또는 휴지통 항목이 없습니다.", .fr: "Aucun cache, journal ou fichier de Corbeille à nettoyer."
        ],
        "cleaner.groupStat": [
            .en: "Total %@ · Selected %@", .zhHans: "共 %@，已选 %@", .zhHant: "共 %@，已選 %@", .ja: "合計 %@ · 選択 %@", .de: "Gesamt %@ · Gewählt %@", .ko: "전체 %@ · 선택 %@", .fr: "Total %@ · Sélection %@"
        ],
        "safety.safe": [
            .en: "Safe", .zhHans: "安全", .zhHant: "安全", .ja: "安全", .de: "Sicher", .ko: "안전", .fr: "Sûr"
        ],
        "safety.caution": [
            .en: "Caution", .zhHans: "注意", .zhHant: "注意", .ja: "注意", .de: "Vorsicht", .ko: "주의", .fr: "Prudence"
        ],
        "safety.userData": [
            .en: "User Data", .zhHans: "用户数据", .zhHant: "使用者資料", .ja: "ユーザーデータ", .de: "Nutzerdaten", .ko: "사용자 데이터", .fr: "Données"
        ],

        // Junk Category Titles
        "cat.user_caches": [
            .en: "User App Caches", .zhHans: "用户应用缓存", .zhHant: "使用者應用快取", .ja: "ユーザーキャッシュ", .de: "App-Caches", .ko: "사용자 앱 캐시", .fr: "Caches d'apps"
        ],
        "cat.system_logs": [
            .en: "App & System Logs", .zhHans: "应用与系统日志", .zhHant: "應用與系統日誌", .ja: "アプリ・システムログ", .de: "System- & App-Logs", .ko: "앱 및 시스템 로그", .fr: "Journaux système"
        ],
        "cat.saved_state": [
            .en: "Saved Window States", .zhHans: "窗口状态快照", .zhHant: "視窗狀態快照", .ja: "ウィンドウ状態キャッシュ", .de: "Fensterzustände", .ko: "창 상태 스냅샷", .fr: "États de fenêtres"
        ],
        "cat.trash_bin": [
            .en: "Trash Bin", .zhHans: "废纸篓", .zhHant: "垃圾桶", .ja: "ゴミ箱", .de: "Papierkorb", .ko: "휴지통", .fr: "Corbeille"
        ],
        "cat.dmg_installers": [
            .en: "Downloaded Installers", .zhHans: "下载目录安装包", .zhHant: "下載目錄安裝包", .ja: "インストーラ (.dmg/.pkg)", .de: "Installer (.dmg/.pkg)", .ko: "설치 파일 (.dmg/.pkg)", .fr: "Installeurs (.dmg)"
        ],
        "cat.mail_attachments": [
            .en: "Mail Downloads", .zhHans: "邮件附件缓存", .zhHant: "郵件附件快取", .ja: "メール添付ファイル", .de: "Mail-Anhänge", .ko: "메일 첨부파일 캐시", .fr: "Pièces jointes Mail"
        ],
        "cat.ios_backups": [
            .en: "iOS Backups & Updates", .zhHans: "iOS 设备备份与固件", .zhHant: "iOS 裝置備份與韌體", .ja: "iOS バックアップ・更新", .de: "iOS-Backups & Updates", .ko: "iOS 백업 및 업데이트", .fr: "Sauvegardes iOS"
        ],
        "cat.browser_caches": [
            .en: "Browser Caches", .zhHans: "浏览器缓存", .zhHant: "瀏覽器快取", .ja: "ブラウザキャッシュ", .de: "Browser-Caches", .ko: "브라우저 캐시", .fr: "Caches navigateurs"
        ],
        "cat.desktop_app_caches": [
            .en: "Third-Party App Caches", .zhHans: "第三方软件缓存", .zhHant: "第三方軟體快取", .ja: "アプリ内部キャッシュ", .de: "App-Caches (Drittanbieter)", .ko: "서드파티 앱 캐시", .fr: "Caches d'apps tierces"
        ],
        "cat.creative_media_caches": [
            .en: "Video & Creative Caches", .zhHans: "剪映 / 创作与媒体缓存", .zhHant: "剪映 / 創作與媒體快取", .ja: "動画・クリエイティブキャッシュ", .de: "Video- & Kreativ-Caches", .ko: "영상 및 크리에이티브 캐시", .fr: "Caches vidéo & création"
        ],
        "cat.wechat_im_caches": [
            .en: "WeChat / IM Caches", .zhHans: "微信 / IM 缓存", .zhHant: "微信 / IM 快取", .ja: "チャットアプリキャッシュ", .de: "Messenger-Caches", .ko: "메신저 / 위챗 캐시", .fr: "Caches messageries"
        ],
        "cat.xcode_junk": [
            .en: "Xcode Build Junk", .zhHans: "Xcode 构建缓存", .zhHant: "Xcode 建置快取", .ja: "Xcode ビルドキャッシュ", .de: "Xcode-Build-Daten", .ko: "Xcode 빌드 캐시", .fr: "Caches Xcode"
        ],
        "cat.brew_node_caches": [
            .en: "Brew & Node Caches", .zhHans: "Brew & Node 缓存", .zhHant: "Brew & Node 快取", .ja: "Brew & Node キャッシュ", .de: "Brew & Node Caches", .ko: "Brew & Node 캐시", .fr: "Caches Brew & Node"
        ],
        "cat.dev_lang_caches": [
            .en: "Go / Cargo / Python", .zhHans: "Go / Cargo / Python 缓存", .zhHant: "Go / Cargo / Python 快取", .ja: "Go / Cargo / Python", .de: "Go / Cargo / Python", .ko: "Go / Cargo / Python", .fr: "Go / Cargo / Python"
        ],
        "cat.ai_tool_caches": [
            .en: "AI & Runtime Caches", .zhHans: "AI 与容器缓存", .zhHant: "AI 與容器快取", .ja: "AI・ランタイムキャッシュ", .de: "AI- & Runtime-Caches", .ko: "AI 및 런타임 캐시", .fr: "Caches IA & Runtime"
        ],

        // AI Buttons & Sheets
        "ai.canDelete": [
            .en: "Safe?", .zhHans: "能不能删", .zhHant: "能不能刪", .ja: "削除OK?", .de: "Löschbar?", .ko: "삭제 가능?", .fr: "Supprimer?"
        ],
        "ai.canDisable": [
            .en: "Disable?", .zhHans: "能不能关", .zhHant: "能不能關", .ja: "停止OK?", .de: "Stoppen?", .ko: "끄기 가능?", .fr: "Désactiver?"
        ],
        "ai.howToFix": [
            .en: "How to Fix", .zhHans: "怎么处理", .zhHant: "怎麼處理", .ja: "対処法", .de: "Beheben?", .ko: "해결 방법", .fr: "Corriger?"
        ],
        "ai.askShort": [
            .en: "Ask", .zhHans: "问", .zhHant: "問", .ja: "質問", .de: "Fragen", .ko: "질문", .fr: "IA"
        ],
        "ai.sheet.deleteTitle": [
            .en: "Ask AI: Safe to Delete?", .zhHans: "AI 帮我看：能不能删？", .zhHant: "AI 幫我看：能不能刪？", .ja: "AI 診断：削除しても大丈夫？", .de: "AI-Check: Sicher löschbar?", .ko: "AI 진단: 삭제해도 될까요?", .fr: "IA : Peut-on supprimer ?"
        ],
        "ai.sheet.disableTitle": [
            .en: "Ask AI: Safe to Disable / Quit?", .zhHans: "AI 帮我看：能不能关？", .zhHant: "AI 幫我看：能不能關？", .ja: "AI 診断：停止しても大丈夫？", .de: "AI-Check: Sicher deaktivierbar?", .ko: "AI 진단: 꺼도 괜찮을까요?", .fr: "IA : Peut-on désactiver ?"
        ],
        "ai.sheet.riskTitle": [
            .en: "Ask AI: How to Resolve?", .zhHans: "AI 帮我看：怎么处理？", .zhHant: "AI 幫我看：怎麼處理？", .ja: "AI 診断：どう対処すべき？", .de: "AI-Check: Wie beheben?", .ko: "AI 진단: 어떻게 처리할까요?", .fr: "IA : Comment corriger ?"
        ],
        "ai.verdict.prefix": [
            .en: "Verdict: ", .zhHans: "判断结论：", .zhHant: "判斷結論：", .ja: "判定：", .de: "Ergebnis: ", .ko: "판정: ", .fr: "Verdict : "
        ],
        "ai.verdict.safeDelete": [
            .en: "Safe to Delete", .zhHans: "可以安全删除", .zhHant: "可以安全刪除", .ja: "安全に削除可能", .de: "Sicher löschbar", .ko: "안전하게 삭제 가능", .fr: "Suppression sûre"
        ],
        "ai.verdict.cautionDelete": [
            .en: "Review Carefully", .zhHans: "建议谨慎确认", .zhHant: "建議謹慎確認", .ja: "慎重に確認", .de: "Sorgfältig prüfen", .ko: "신중히 확인 필요", .fr: "À vérifier"
        ],
        "ai.verdict.keepDelete": [
            .en: "Keep — Do Not Delete", .zhHans: "建议保留不要删", .zhHant: "建議保留不要刪", .ja: "保持推奨（削除不可）", .de: "Behalten — nicht löschen", .ko: "유지 권장 (삭제 금지)", .fr: "À conserver"
        ],
        "ai.verdict.safeDisable": [
            .en: "Safe to Disable / Stop", .zhHans: "可以安全关闭", .zhHant: "可以安全關閉", .ja: "安全に停止可能", .de: "Sicher deaktivierbar", .ko: "안전하게 중지 가능", .fr: "Arrêt sûr"
        ],
        "ai.verdict.cautionDisable": [
            .en: "Disable with Caution", .zhHans: "建议谨慎关闭", .zhHant: "建議謹慎關閉", .ja: "注意して停止", .de: "Mit Vorsicht stoppen", .ko: "주의하여 중지", .fr: "Arrêt prudent"
        ],
        "ai.verdict.keepEnabled": [
            .en: "Keep Running", .zhHans: "建议保持开启", .zhHant: "建議保持開啟", .ja: "有効のまま推奨", .de: "Aktiv lassen", .ko: "유지 권장", .fr: "Garder actif"
        ],
        "ai.verdict.lowRisk": [
            .en: "Low Risk (Optional)", .zhHans: "风险较低，可按需忽略", .zhHant: "風險較低，可按需忽略", .ja: "低リスク（任意対応）", .de: "Geringes Risiko", .ko: "낮은 위험 (선택 대응)", .fr: "Risque faible"
        ],
        "ai.verdict.medRisk": [
            .en: "Recommended to Review", .zhHans: "建议按指引排查处理", .zhHant: "建議按指引排查處理", .ja: "確認・対処を推奨", .de: "Prüfung empfohlen", .ko: "점검 및 조치 권장", .fr: "À examiner"
        ],
        "ai.verdict.highRisk": [
            .en: "High Risk — Act Now", .zhHans: "高风险，建议立即处理", .zhHant: "高風險，建議立即處理", .ja: "高リスク・早急に対処", .de: "Hohes Risiko — sofort handeln", .ko: "고위험 — 즉시 조치 권장", .fr: "Risque élevé — agir vite"
        ],
        "ai.sec.purpose": [
            .en: "What is this for?", .zhHans: "这是做什么用的？", .zhHant: "這是做什麼用的？", .ja: "これは何ですか？", .de: "Wofür wird das benötigt?", .ko: "무엇에 쓰이는 항목인가요?", .fr: "À quoi ça sert ?"
        ],
        "ai.sec.impactDelete": [
            .en: "What happens if deleted?", .zhHans: "删了会有什么影响？", .zhHant: "刪了會有什麼影響？", .ja: "削除するとどうなりますか？", .de: "Folgen beim Löschen?", .ko: "삭제하면 어떤 영향이 있나요?", .fr: "Impact en cas de suppression ?"
        ],
        "ai.sec.impactDisable": [
            .en: "What happens if disabled / stopped?", .zhHans: "关闭后会有什么影响？", .zhHant: "關閉後會有什麼影響？", .ja: "停止するとどうなりますか？", .de: "Folgen beim Deaktivieren?", .ko: "끄면 어떤 영향이 있나요?", .fr: "Impact en cas d'arrêt ?"
        ],
        "ai.sec.impactRisk": [
            .en: "Risk if ignored?", .zhHans: "不处理会有什么风险？", .zhHant: "不處理會有什麼風險？", .ja: "放置するとどうなりますか？", .de: "Risiko bei Nichtbeachtung?", .ko: "방치하면 어떤 위험이 있나요?", .fr: "Risque si ignoré ?"
        ],
        "ai.sec.advice": [
            .en: "Recommended Action", .zhHans: "安全操作建议", .zhHant: "安全操作建議", .ja: "おすすめの対処", .de: "Empfehlung", .ko: "안전 조치 권장", .fr: "Recommandation"
        ],
        "ai.configModel": [
            .en: "Configure AI", .zhHans: "配置 AI 模型", .zhHant: "設定 AI 模型", .ja: "AI モデル設定", .de: "AI konfigurieren", .ko: "AI 모델 설정", .fr: "Configurer IA"
        ],
        "ai.continueChat": [
            .en: "Continue in AI Assistant", .zhHans: "在 AI 助手中继续追问", .zhHant: "在 AI 助手中繼續追問", .ja: "AI アシスタントで質問を続ける", .de: "Im AI-Assistenten weiterfragen", .ko: "AI 어시스턴트에서 계속 묻기", .fr: "Continuer dans l'Assistant IA"
        ],
        "ai.clearChat": [
            .en: "Clear Chat", .zhHans: "清空对话", .zhHant: "清空對話", .ja: "履歴を消去", .de: "Chat leeren", .ko: "대화 지우기", .fr: "Effacer"
        ],
        "ai.send": [
            .en: "Send", .zhHans: "发送", .zhHant: "傳送", .ja: "送信", .de: "Senden", .ko: "전송", .fr: "Envoyer"
        ],
        "ai.inputPlaceholder": [
            .en: "Ask anything about your Mac: caches, ports, high RAM, startup items...",
            .zhHans: "输入你的问题，例如：DerivedData 可以删吗？为什么内存 75%？",
            .zhHant: "輸入你的問題，例如：DerivedData 可以刪嗎？為什麼記憶體 75%？",
            .ja: "Mac について質問（例：DerivedData は削除できますか？メモリが高い理由は？）",
            .de: "Frag etwas über deinen Mac: Caches, Ports, hoher RAM, Autostart...",
            .ko: "Mac에 대해 무엇이든 물어보세요 (예: DerivedData 삭제해도 되나요?)",
            .fr: "Posez une question sur votre Mac : caches, ports, RAM, démarrage..."
        ],
        "ai.notConfigured": [
            .en: "API Key not set · Click to configure",
            .zhHans: "未配置 API Key · 点此配置",
            .zhHant: "未設定 API Key · 點此設定",
            .ja: "API キー未設定 · クリックして設定",
            .de: "Kein API-Key · Jetzt einrichten",
            .ko: "API 키 미설정 · 클릭하여 설정",
            .fr: "Clé API non configurée"
        ],
        "ai.contextAttached": [
            .en: "Live Mac snapshot attached",
            .zhHans: "已自动附带本机概览",
            .zhHant: "已自動附帶本機概覽",
            .ja: "Mac の現在の状態を自動添付",
            .de: "Live-Systemstatus angehängt",
            .ko: "현재 Mac 요약 자동 첨부됨",
            .fr: "Résumé système joint"
        ],
        "ai.metadataOnly": [
            .en: "Metadata only · Never uploads files",
            .zhHans: "仅发送路径与摘要，绝不上传文件内容",
            .zhHant: "僅傳送路徑與摘要，絕不上載檔案內容",
            .ja: "パス情報のみ送信・ファイル本体は非送信",
            .de: "Nur Metadaten · Kein Datei-Upload",
            .ko: "경로와 요약만 전송 · 파일 내용 미전송",
            .fr: "Métadonnées seules · Jamais vos fichiers"
        ],
        "ai.testConnection": [
            .en: "Test Connection", .zhHans: "测试 AI 连通性", .zhHant: "測試 AI 連線", .ja: "接続テスト", .de: "Verbindung testen", .ko: "연결 테스트", .fr: "Tester la connexion"
        ],

        // Resource Monitor
        "res.title": [
            .en: "Live Resource Monitor", .zhHans: "实时资源监控", .zhHant: "即時資源監控", .ja: "リアルタイムリソース監視", .de: "Live-Systemmonitor", .ko: "실시간 리소스 모니터", .fr: "Moniteur en temps réel"
        ],
        "res.cpu": [
            .en: "CPU Processor", .zhHans: "CPU 处理器", .zhHant: "CPU 處理器", .ja: "CPU プロセッサ", .de: "CPU-Prozessor", .ko: "CPU 프로세서", .fr: "Processeur CPU"
        ],
        "res.gpu": [
            .en: "GPU Graphics", .zhHans: "GPU 图形处理器", .zhHant: "GPU 圖形處理器", .ja: "GPU グラフィックス", .de: "GPU-Grafik", .ko: "GPU 그래픽", .fr: "Graphiques GPU"
        ],
        "res.memory": [
            .en: "Memory & Swap", .zhHans: "内存与交换空间", .zhHant: "記憶體與交換空間", .ja: "メモリ & スワップ", .de: "Arbeitsspeicher & Swap", .ko: "메모리 & 스왑", .fr: "Mémoire & Swap"
        ],
        "res.netDisk": [
            .en: "Network & Disk I/O", .zhHans: "网络 & 磁盘实时吞吐", .zhHant: "網路 & 磁碟即時吞吐", .ja: "ネットワーク & ディスク I/O", .de: "Netzwerk & Festplatten-I/O", .ko: "네트워크 & 디스크 I/O", .fr: "Réseau & Disque I/O"
        ],
        "res.processes": [
            .en: "Active Processes", .zhHans: "活跃进程资源排行", .zhHant: "活躍程序資源排行", .ja: "アクティブプロセス一覧", .de: "Aktive Prozesse", .ko: "활성 프로세스 순위", .fr: "Processus actifs"
        ],

        // Large Files Categories
        "lf.video": [.en: "Videos", .zhHans: "视频影音", .zhHant: "影片影音", .ja: "動画", .de: "Videos", .ko: "동영상", .fr: "Vidéos"],
        "lf.diskImage": [.en: "Disk Images & Installers", .zhHans: "镜像与安装包", .zhHant: "映像與安裝包", .ja: "イメージ・インストーラ", .de: "Images & Installer", .ko: "디스크 이미지", .fr: "Images disque"],
        "lf.archive": [.en: "Archives", .zhHans: "压缩归档", .zhHant: "壓縮封存", .ja: "アーカイブ", .de: "Archive", .ko: "압축 파일", .fr: "Archives"],
        "lf.modelData": [.en: "AI Models & Data", .zhHans: "模型与数据", .zhHant: "模型與資料", .ja: "AIモデル・データ", .de: "KI-Modelle & Daten", .ko: "AI 모델 & 데이터", .fr: "Modèles IA & Données"],
        "lf.document": [.en: "Docs & Design", .zhHans: "文档与设计", .zhHant: "文件與設計", .ja: "書類・デザイン", .de: "Dokumente & Design", .ko: "문서 & 디자인", .fr: "Documents & Design"],
        "lf.audio": [.en: "Audio", .zhHans: "音频素材", .zhHant: "音訊素材", .ja: "オーディオ", .de: "Audio", .ko: "오디오", .fr: "Audio"],
        "lf.other": [.en: "Other Files", .zhHans: "其他文件", .zhHant: "其他檔案", .ja: "その他", .de: "Sonstige", .ko: "기타 파일", .fr: "Autres"],

        // Ports / Risk / Startup / Duplicates / Logs / Settings
        "ports.title": [
            .en: "Port Occupancy", .zhHans: "端口占用排查", .zhHant: "連接埠占用排查", .ja: "ポート占有確認", .de: "Port-Belegung", .ko: "포트 점유 확인", .fr: "Occupation des ports"
        ],
        "ports.release": [
            .en: "Release Port", .zhHans: "释放端口", .zhHant: "釋放連接埠", .ja: "ポート解放", .de: "Port freigeben", .ko: "포트 해제", .fr: "Libérer"
        ],
        "risk.title": [
            .en: "Security & Risk Audit", .zhHans: "安全风险检测", .zhHant: "安全風險檢測", .ja: "セキュリティ・リスク診断", .de: "Sicherheits-Audit", .ko: "보안 및 위험 탐지", .fr: "Audit de sécurité"
        ],
        "risk.score": [
            .en: "Security Score", .zhHans: "安全健康分", .zhHant: "安全健康分", .ja: "セキュリティスコア", .de: "Sicherheits-Score", .ko: "보안 건강 점수", .fr: "Score sécurité"
        ],
        "risk.rescan": [
            .en: "Full Risk Scan", .zhHans: "全面风险检测", .zhHant: "全面風險檢測", .ja: "総合リスク診断", .de: "Vollständiger Risiko-Scan", .ko: "전체 위험 정밀 검사", .fr: "Audit complet des risques"
        ],
        "startup.title": [
            .en: "Startup & Launch Items", .zhHans: "开机启动项管理", .zhHant: "開機啟動項管理", .ja: "ログイン項目・起動管理", .de: "Autostart-Verwaltung", .ko: "시작 항목 관리", .fr: "Éléments de démarrage"
        ],
        "dup.title": [
            .en: "Duplicate File Finder", .zhHans: "重复文件清理", .zhHant: "重複檔案清理", .ja: "重複ファイル検索", .de: "Duplikate-Finder", .ko: "중복 파일 정리", .fr: "Recherche de doublons"
        ],
        "logs.title": [
            .en: "Cleanup & Activity Log", .zhHans: "清理与操作日志", .zhHant: "清理與操作日誌", .ja: "クリーンアップ・操作ログ", .de: "Aktivitätsprotokoll", .ko: "정리 및 작업 로그", .fr: "Journal d'activité"
        ],
        "logs.export": [
            .en: "Export Log", .zhHans: "导出日志", .zhHant: "匯出日誌", .ja: "ログを書き出す", .de: "Exportieren", .ko: "로그 내보내기", .fr: "Exporter"
        ],
        "logs.clear": [
            .en: "Clear", .zhHans: "清空记录", .zhHant: "清空記錄", .ja: "消去", .de: "Leeren", .ko: "지우기", .fr: "Effacer"
        ],
        "settings.title": [
            .en: "Settings & Safety", .zhHans: "偏好设置与安全边界", .zhHant: "偏好設定與安全邊界", .ja: "設定とセキュリティ", .de: "Einstellungen & Sicherheit", .ko: "환경설정 및 안전", .fr: "Réglages & Sécurité"
        ],
        "settings.language": [
            .en: "Interface Language", .zhHans: "界面显示语言", .zhHant: "介面顯示語言", .ja: "表示言語", .de: "Anzeigesprache", .ko: "표시 언어", .fr: "Langue de l'interface"
        ],
        "settings.languageSub": [
            .en: "Switch instantly across the entire app and AI responses (default: English)",
            .zhHans: "无需重启，全局界面与 AI 回答语言立即生效（默认英文）",
            .zhHant: "無需重啟，全域介面與 AI 回答語言立即生效（預設英文）",
            .ja: "再起動不要でアプリ全体と AI 応答言語を即座に切り替えます",
            .de: "Sofortige Umstellung für App-Oberfläche und AI-Antworten",
            .ko: "재시작 없이 앱 전체와 AI 응답 언어가 즉시 전환됩니다",
            .fr: "Changement immédiat pour l'interface et les réponses IA"
        ],
        "menubar.open": [
            .en: "Open PopMac", .zhHans: "打开主界面", .zhHant: "開啟主介面", .ja: "PopMac を開く", .de: "PopMac öffnen", .ko: "PopMac 열기", .fr: "Ouvrir PopMac"
        ],
        "menubar.quit": [
            .en: "Quit", .zhHans: "退出", .zhHant: "退出", .ja: "終了", .de: "Beenden", .ko: "종료", .fr: "Quitter"
        ]
    ]
}
