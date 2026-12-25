import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AppViewModel: ObservableObject {
    // Navigation & UI (default to Home Smart Checkup for fastest first-run experience)
    @Published var selectedSection: NavSection = .home {
        didSet {
            completedUnreadSections.remove(selectedSection)
            syncTelemetryTimerState()
            if selectedSection == .resources && oldValue != .resources {
                Task {
                    await self.sampleTelemetryOnce(includeProcesses: !self.isProcessListPaused)
                    await self.scanResourceOptimization(silent: true)
                }
            } else if (selectedSection == .home || selectedSection == .cleaner) && oldValue != selectedSection {
                Task {
                    await self.sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
                    if selectedSection == .home,
                       self.resourceOptReport == nil || Date().timeIntervalSince(self.resourceOptReport?.scannedAt ?? .distantPast) > 20 {
                        await self.scanResourceOptimization(silent: true)
                    }
                }
            }
        }
    }
    @Published var activeCleanupTab: StorageCleanupTab = .junk
    @Published var activeSecurityTab: SecurityCenterTab = .risk
    @Published var preferredTCCFilter: String? = nil
    @Published var completedUnreadSections: Set<NavSection> = []
    @Published var showAboutSheet: Bool = false
    @Published var justUpdatedBannerVersion: String? = nil

    func openStorageTab(_ tab: StorageCleanupTab) {
        selectedSection = .cleaner
        activeCleanupTab = tab
    }

    func openSecurityTab(_ tab: SecurityCenterTab) {
        selectedSection = .risk
        activeSecurityTab = tab
    }

    func openPrivacyGhostResiduals() {
        preferredTCCFilter = "uninstalled"
        activeSecurityTab = .privacy
        selectedSection = .risk
    }
    @Published var followsSystemLanguage: Bool = L10n.shared.followsSystemLanguage
    @Published var language: AppLanguage = L10n.shared.language {
        didSet {
            L10n.setLanguage(language)
            guard language != oldValue else { return }
            MainMenuLocalizer.scheduleApply()
            // Clear cached batch AI text written in the previous language so UI stays 100% language-pure
            portAIAnnotations.removeAll()
            startupAIAnnotations.removeAll()
            processAIAnnotations.removeAll()
            junkItemAIAnnotations.removeAll()
            activityLogAIReport = nil
            if riskReport != nil {
                Task { await self.runRiskScan() }
            }
            if resourceOptReport != nil {
                Task { await self.scanResourceOptimization(silent: true) }
            }
        }
    }

    func selectManualLanguage(_ lang: AppLanguage) {
        L10n.shared.applyManualLanguage(lang)
        followsSystemLanguage = false
        language = lang
    }

    func selectSystemLanguage() {
        L10n.shared.applySystemLanguage()
        followsSystemLanguage = true
        language = L10n.shared.language
    }

    func syncSystemLanguageIfNeeded() {
        guard L10n.shared.followsSystemLanguage else { return }
        followsSystemLanguage = true
        if let updated = L10n.shared.refreshIfFollowingSystem() {
            language = updated
        } else if language != L10n.shared.language {
            language = L10n.shared.language
        }
    }
    @Published var hasFullDiskAccess: Bool = false
    @Published var toastMessage: String? = nil
    @Published var toastIsError: Bool = false
    @Published var menuBarMetrics: Set<MenuBarMetricItem> = [] {
        didSet {
            let raw = menuBarMetrics.map(\.rawValue)
            UserDefaults.standard.set(raw, forKey: "popmac.menuBarMetrics.v1")
            syncTelemetryTimerState()
        }
    }

    func toggleMenuBarMetric(_ metric: MenuBarMetricItem) {
        if menuBarMetrics.contains(metric) {
            menuBarMetrics.remove(metric)
        } else {
            menuBarMetrics.insert(metric)
        }
    }

    func clearMenuBarMetrics() {
        menuBarMetrics.removeAll()
    }
    @Published var refreshInterval: Double = 2.0 {
        didSet {
            UserDefaults.standard.set(refreshInterval, forKey: "popmac.refreshInterval")
            restartTelemetryTimer()
        }
    }
    @Published var exclusionPaths: [String] = [] {
        didSet {
            UserDefaults.standard.set(exclusionPaths, forKey: "popmac.exclusions")
        }
    }

    // Services
    let logStore = ActivityLogStore()
    private let junkService = JunkCleanerService()
    private let telemetryCollector = LiveTelemetryCollector()
    private let processCollector = ProcessMonitorCollector()
    private let resourceOptimizer = ResourceOptimizerService()
    private let diskIOCollector = DiskIOMonitorCollector()
    private let networkIOCollector = NetworkIOMonitorCollector()
    private let portService = PortScannerService()
    private let startupService = StartupManagerService()
    private let riskService = RiskDetectorService()
    private let threatIntelService = ThreatIntelService()
    private let duplicateService = DuplicateScannerService()
    private let largeFileService = LargeFileScannerService()
    private let similarPhotoService = SimilarPhotoService()
    private let uninstallerService = AppUninstallerService()
    private let aiService = AIAssistantService()
    private let updateService = AppUpdateService()
    private let cloudService = PopMacCloudService()

    // PopMac Cloud AI Membership & Referral State
    @Published var cloudAccount: PopMacCloudAccount? = nil
    @Published var isCloudAuthBusy: Bool = false
    @Published var isWaitingBrowserLogin: Bool = false
    @Published var isRedeemingCode: Bool = false
    @Published var cloudStatusMessage: String? = nil
    @Published var referralSummary: PopMacReferralSummary? = nil
    @Published var isLoadingReferral: Bool = false
    @Published var isSavingReferral: Bool = false
    @Published var showMemberShareSheet: Bool = false
    @Published var lastFreedBytesForShare: Int64 = 0
    @Published var deviceWarningMessage: String? = nil
    @Published var deviceWarningCount: Int = 0
    @Published var deviceWarningLimit: Int = 5
    @Published var showDeviceWarningAlert: Bool = false
    private var cloudCreditsObserver: NSObjectProtocol?
    private var cloudDeviceWarningObserver: NSObjectProtocol?
    private var lastDeviceAlertShownAt: Date = .distantPast
    private var incomingURLObserver: NSObjectProtocol?
    private var browserLoginTask: Task<Void, Never>?
    private var pendingBrowserAuthState: String? = nil
    private var pendingBrowserAuthURL: URL? = nil

    // App Version & Auto-Update State
    @Published var availableUpdate: AppReleaseInfo? = nil
    @Published var updatePhase: AppUpdatePhase = .idle
    @Published var isCheckingUpdate: Bool = false
    @Published var lastUpdateCheckAt: Date? = nil

    var isUpdatingApp: Bool {
        switch updatePhase {
        case .downloading, .verifying, .installing, .relaunching:
            return true
        case .idle, .checking, .readyToRestart:
            return false
        }
    }

    var tccGhostAppCount: Int {
        guard let entries = riskReport?.tccEntries else { return 0 }
        return Set(entries.filter { !$0.isInstalled }.map(\.client)).count
    }

    // AI Assistant & Configuration State
    @Published var aiConfig: AIConfig = AIConfig.load() {
        didSet { aiConfig.save() }
    }
    @Published var aiMessages: [AIChatMessage] = []
    @Published var isAIChatLoading: Bool = false
    @Published var aiAskTarget: AIAskTarget? = nil
    @Published var aiAskAnswer: AIQuickAnswer? = nil
    @Published var isAIAskLoading: Bool = false
    @Published var showAIConfigSheet: Bool = false
    @Published var detectedOllamaModels: [String] = []
    @Published var aiTestResultText: String? = nil
    @Published var aiTestSucceeded: Bool = false
    @Published var isTestingAI: Bool = false
    @Published var activityLogAIReport: ActivityLogAIReport? = nil
    @Published var isGeneratingLogReport: Bool = false

    // Home One-Click Smart Checkup State
    @Published var isRunningQuickCheckup: Bool = false
    @Published var quickCheckupSystemState: QuickCheckupStepState = .idle
    @Published var quickCheckupAppState: QuickCheckupStepState = .idle
    @Published var quickCheckupRiskState: QuickCheckupStepState = .idle
    @Published var quickCheckupCompletedAt: Date? = nil

    var hasCompletedQuickCheckup: Bool { quickCheckupCompletedAt != nil }

    var quickCheckupProgress: Double {
        let sysFrac: Double = {
            switch quickCheckupSystemState {
            case .done: return 1.0
            case .scanning: return max(0.08, systemJunkScanProgress?.fraction ?? 0.08)
            default: return 0
            }
        }()
        let appFrac: Double = {
            switch quickCheckupAppState {
            case .done: return 1.0
            case .scanning: return max(0.08, appJunkScanProgress?.fraction ?? 0.08)
            default: return 0
            }
        }()
        let riskFrac: Double = {
            switch quickCheckupRiskState {
            case .done: return 1.0
            case .scanning:
                if isDeepMalwareScanning {
                    return 0.35 + 0.65 * max(0.05, deepMalwareProgress?.fraction ?? 0.05)
                } else {
                    return 0.35 * max(0.10, riskScanProgress)
                }
            default: return 0
            }
        }()
        return min(1.0, max(0.0, sysFrac * 0.30 + appFrac * 0.30 + riskFrac * 0.40))
    }

    // Junk Cleaner State (System Junk & App Junk scan independently)
    @Published var junkCategories: [JunkCategory] = []
    @Published var isScanningSystemJunk: Bool = false
    @Published var isScanningAppJunk: Bool = false
    @Published var systemJunkScanProgress: JunkScanProgress? = nil
    @Published var appJunkScanProgress: JunkScanProgress? = nil
    @Published var isCleaningJunk: Bool = false
    @Published var lastSystemJunkScanAt: Date? = nil
    @Published var lastAppJunkScanAt: Date? = nil

    var isScanningJunk: Bool { isScanningSystemJunk || isScanningAppJunk }
    var lastJunkScanAt: Date? { lastSystemJunkScanAt ?? lastAppJunkScanAt }
    var junkScanProgress: JunkScanProgress? { systemJunkScanProgress ?? appJunkScanProgress }
    @Published var inspectingJunkCategory: JunkCategory? = nil
    @Published var junkItemAIAnnotations: [String: AIBatchAnnotation] = [:]
    @Published var isAnalyzingJunkDetailAI: Bool = false
    @Published var analyzingJunkGroup: JunkGroup? = nil
    @Published var junkDetailAIUsedLLM: Bool = false

    // Real-time Telemetry & Process State
    @Published var telemetry = TelemetrySnapshot()
    @Published var telemetryHistory: [TelemetryPoint] = []
    @Published var processes: [ProcessItem] = []
    @Published var isSamplingProcesses: Bool = false
    @Published var diskIOProcesses: [ProcessDiskIOItem] = []
    @Published var isSamplingDiskIO: Bool = false
    @Published var networkIOProcesses: [ProcessNetworkIOItem] = []
    @Published var isSamplingNetworkIO: Bool = false
    @Published var isProcessListPaused: Bool = false {
        didSet {
            if !isProcessListPaused && oldValue {
                Task { await self.sampleTelemetryOnce(includeProcesses: true) }
            }
        }
    }
    @Published var processAIAnnotations: [String: AIBatchAnnotation] = [:]
    @Published var isAnalyzingProcessesAI: Bool = false
    @Published var processAIUsedLLM: Bool = false

    // System Resource One-Click Optimizer State
    @Published var resourceOptReport: ResourceOptimizationScanReport? = nil
    @Published var isScanningResourceOpt: Bool = false
    @Published var isOptimizingResources: Bool = false
    @Published var lastResourceOptOutcome: ResourceOptimizationOutcome? = nil
    @Published var isMenuBarQuickBoosting: Bool = false
    @Published var isResourceOptExpanded: Bool = false
    private var didAutoExpandResourceOptOnce: Bool = false

    // Port State
    @Published var ports: [PortEntry] = []
    @Published var isScanningPorts: Bool = false
    @Published var portAIAnnotations: [String: AIBatchAnnotation] = [:]
    @Published var isAnalyzingPortsAI: Bool = false
    @Published var portAIUsedLLM: Bool = false

    // Startup State
    @Published var startupItems: [StartupItem] = []
    @Published var isScanningStartup: Bool = false
    @Published var isCleaningStartup: Bool = false
    @Published var startupAIAnnotations: [String: AIBatchAnnotation] = [:]
    @Published var isAnalyzingStartupAI: Bool = false
    @Published var startupAIUsedLLM: Bool = false

    // Risk Detection & Threat Intelligence State
    @Published var riskReport: RiskScanReport? = nil
    @Published var isScanningRisk: Bool = false
    @Published var riskScanStep: String = ""
    @Published var riskScanProgress: Double = 0
    @Published var lastRiskScanAt: Date? = nil
    @Published var threatIntelConfig: ThreatIntelConfig = ThreatIntelConfig.load() {
        didSet { threatIntelConfig.save() }
    }
    @Published var threatDBStatus: ThreatDatabaseStatus = ThreatDatabaseStatus()
    @Published var isUpdatingThreatDB: Bool = false
    @Published var hashLookupFinding: RiskFinding? = nil
    @Published var hashLookupResult: HashLookupResult? = nil
    @Published var hashLookupError: String? = nil
    @Published var isLookingUpHash: Bool = false
    @Published var isDeepMalwareScanning: Bool = false
    @Published var deepMalwareProgress: DeepMalwareScanProgress? = nil
    @Published var deepMalwareResult: DeepMalwareScanResult? = nil
    @Published var isModifyingTCC: Bool = false
    @Published var isEnablingFirewall: Bool = false
    @Published var firewallEnableFailed: Bool = false
    @Published var isSyncingMembership: Bool = false
    @Published var riskWhitelist: [RiskWhitelistEntry] = RiskWhitelistEntry.load() {
        didSet { RiskWhitelistEntry.save(riskWhitelist) }
    }

    // Large Files State
    @Published var largeFileFolder: URL = FileManager.default.homeDirectoryForCurrentUser
    @Published var largeFileThreshold: LargeFileThreshold = .mb100
    @Published var largeFiles: [LargeFileItem] = []
    @Published var isScanningLargeFiles: Bool = false
    @Published var largeFileProgress: LargeFileProgress? = nil
    @Published var isCleaningLargeFiles: Bool = false

    // App Uninstaller State
    @Published var installedApps: [InstalledAppInfo] = []
    @Published var isScanningApps: Bool = false
    @Published var selectedUninstallApp: InstalledAppInfo? = nil
    @Published var appArtifacts: [AppArtifactItem] = []
    @Published var isScanningAppArtifacts: Bool = false
    @Published var isUninstallingApp: Bool = false

    // Duplicate Files State
    @Published var duplicateFolder: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
    @Published var duplicateGroups: [DuplicateGroupModel] = []
    @Published var isScanningDuplicates: Bool = false
    @Published var duplicateProgress: DuplicateProgressInfo? = nil
    @Published var isCleaningDuplicates: Bool = false

    // Similar Photos State
    @Published var similarPhotoFolder: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Pictures")
    @Published var similarPhotoSensitivity: SimilarPhotoSensitivity = .balanced
    @Published var similarPhotoGroups: [SimilarPhotoGroup] = []
    @Published var similarPhotoScannedCount: Int = 0
    @Published var similarPhotoTruncated: Bool = false
    @Published var isScanningSimilarPhotos: Bool = false
    @Published var similarPhotoProgress: SimilarPhotoProgress? = nil
    @Published var isCleaningSimilarPhotos: Bool = false
    @Published var allowAIDiskScanTools: Bool = UserDefaults.standard.object(forKey: "popmac.ai.allowDiskScanTools.v1") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(allowAIDiskScanTools, forKey: "popmac.ai.allowDiskScanTools.v1")
        }
    }

    private var telemetryTimer: Timer?
    private var tickCount: Int = 0
    private var quickCheckupTask: Task<Void, Never>?
    private var smartJunkScanTask: Task<Void, Never>?
    private var systemJunkScanTask: Task<Void, Never>?
    private var appJunkScanTask: Task<Void, Never>?
    private var duplicateScanTask: Task<Void, Never>?
    private var largeFileScanTask: Task<Void, Never>?
    private var similarPhotoScanTask: Task<Void, Never>?
    private var deepMalwareScanTask: Task<Void, Never>?
    private var appActiveObserver: NSObjectProtocol?
    private var windowLifecycleObservers: [NSObjectProtocol] = []
    private var membershipWatchTask: Task<Void, Never>?
    private var lastForegroundSyncAt: Date = .distantPast

    init() {
        if let rawList = UserDefaults.standard.stringArray(forKey: "popmac.menuBarMetrics.v1") {
            self.menuBarMetrics = Set(rawList.compactMap { MenuBarMetricItem(rawValue: $0) })
        }
        let savedInterval = UserDefaults.standard.double(forKey: "popmac.refreshInterval")
        if savedInterval >= 0.5 && savedInterval <= 5.0 {
            self.refreshInterval = savedInterval
        }
        self.exclusionPaths = UserDefaults.standard.stringArray(forKey: "popmac.exclusions")
            ?? UserDefaults.standard.stringArray(forKey: "macpulse.exclusions") ?? []
        self.hasFullDiskAccess = PermissionService.hasFullDiskAccess()
        if let updatedVer = UserDefaults.standard.string(forKey: "popmac.justUpdatedToVersion"), !updatedVer.isEmpty {
            if !AppUpdateService.isNewerVersion(updatedVer, than: L10n.appVersion) {
                self.justUpdatedBannerVersion = L10n.appVersion
            }
            UserDefaults.standard.removeObject(forKey: "popmac.justUpdatedToVersion")
        }

        let initialDisk = LiveTelemetryCollector.readDiskCapacity()
        self.telemetry.diskTotalBytes = initialDisk.total
        self.telemetry.diskAvailableBytes = initialDisk.available
        self.telemetry.diskUsedBytes = initialDisk.used

        restoreQuickCheckupSnapshotIfAvailable()
        startTelemetryTimer()
        cloudCreditsObserver = NotificationCenter.default.addObserver(
            forName: .popMacCloudCreditsUpdated,
            object: nil,
            queue: .main
        ) { [weak self] note in
            if let remaining = note.userInfo?["remaining"] as? Int {
                Task { @MainActor in
                    if self?.cloudAccount?.isLifetimeMember == false {
                        self?.cloudAccount?.trialRemaining = max(0, remaining)
                        self?.cloudAccount?.creditBalance = max(0, remaining)
                    }
                }
            }
        }
        cloudDeviceWarningObserver = NotificationCenter.default.addObserver(
            forName: .popMacCloudDeviceWarning,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let msg = note.userInfo?["message"] as? String, !msg.isEmpty else { return }
            let count = (note.userInfo?["count"] as? Int) ?? 0
            let limit = (note.userInfo?["limit"] as? Int) ?? 5
            let blocked = (note.userInfo?["blocked"] as? Bool) ?? false
            Task { @MainActor in
                guard let self else { return }
                self.deviceWarningMessage = msg
                self.deviceWarningCount = count
                self.deviceWarningLimit = limit
                let now = Date()
                if blocked || now.timeIntervalSince(self.lastDeviceAlertShownAt) >= 8.0 {
                    self.lastDeviceAlertShownAt = now
                    self.showDeviceWarningAlert = true
                }
            }
        }
        incomingURLObserver = NotificationCenter.default.addObserver(
            forName: .popMacIncomingURL,
            object: nil,
            queue: .main
        ) { [weak self] note in
            if let url = note.object as? URL {
                Task { @MainActor in
                    self?.handleIncomingURL(url)
                }
            }
        }
        appActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.syncSystemLanguageIfNeeded()
                self.hasFullDiskAccess = PermissionService.hasFullDiskAccess()
                self.syncTelemetryTimerState()
                guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else { return }
                // Automatically sense membership upgrade right when user returns from checkout in browser
                let now = Date()
                if !self.isLifetimeMember && now.timeIntervalSince(self.lastForegroundSyncAt) >= 2.0 {
                    self.lastForegroundSyncAt = now
                    await self.refreshCloudAccount(notifyOnUpgrade: true)
                }
            }
        }
        let lifecycleNames: [Notification.Name] = [
            NSWindow.willCloseNotification,
            NSWindow.didMiniaturizeNotification,
            NSWindow.didDeminiaturizeNotification,
            NSWindow.didBecomeKeyNotification,
            NSApplication.didHideNotification,
            NSApplication.didUnhideNotification
        ]
        windowLifecycleObservers = lifecycleNames.map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    // Defer one runloop tick so window visibility state has updated
                    try? await Task.sleep(nanoseconds: 50_000_000)
                    self?.syncTelemetryTimerState()
                }
            }
        }
        Task {
            await initialLoad()
        }
    }

    // MARK: - Computed Summaries

    var totalJunkFoundBytes: Int64 {
        junkCategories.reduce(0) { $0 + $1.totalSize }
    }

    var selectedJunkBytes: Int64 {
        junkCategories.reduce(0) { $0 + $1.selectedSize }
    }

    var selectedJunkFileCount: Int {
        junkCategories.reduce(0) { $0 + $1.selectedFileCount }
    }

    func junkCategories(for group: JunkGroup) -> [JunkCategory] {
        junkCategories.filter { $0.group == group }
    }

    func totalJunkBytes(for group: JunkGroup) -> Int64 {
        junkCategories(for: group).reduce(0) { $0 + $1.totalSize }
    }

    func selectedJunkBytes(for group: JunkGroup) -> Int64 {
        junkCategories(for: group).reduce(0) { $0 + $1.selectedSize }
    }

    func selectedJunkFileCount(for group: JunkGroup) -> Int {
        junkCategories(for: group).reduce(0) { $0 + $1.selectedFileCount }
    }

    func isScanningJunk(for group: JunkGroup) -> Bool {
        group == .system ? isScanningSystemJunk : isScanningAppJunk
    }

    func junkScanProgress(for group: JunkGroup) -> JunkScanProgress? {
        group == .system ? systemJunkScanProgress : appJunkScanProgress
    }

    func lastJunkScanAt(for group: JunkGroup) -> Date? {
        group == .system ? lastSystemJunkScanAt : lastAppJunkScanAt
    }

    var listeningPortCount: Int {
        ports.filter(\.isListening).count
    }

    var highRiskCount: Int {
        riskReport?.findings.filter { $0.severity >= .medium }.count ?? 0
    }

    var totalDuplicateReclaimBytes: Int64 {
        duplicateGroups.reduce(0) { $0 + $1.reclaimableBytes }
    }

    var totalSimilarPhotoReclaimBytes: Int64 {
        similarPhotoGroups.reduce(0) { $0 + $1.reclaimableBytes }
    }

    var selectedSimilarPhotosCount: Int {
        similarPhotoGroups.reduce(0) { $0 + $1.selectedRemovalCount }
    }

    var totalLargeFilesBytes: Int64 {
        largeFiles.reduce(0) { $0 + $1.size }
    }

    var selectedLargeFilesBytes: Int64 {
        largeFiles.filter(\.isSelected).reduce(0) { $0 + $1.size }
    }

    var selectedLargeFilesCount: Int {
        largeFiles.filter(\.isSelected).count
    }

    var selectedUninstallBytes: Int64 {
        appArtifacts.filter(\.isSelected).reduce(0) { $0 + $1.size }
    }

    var selectedUninstallCount: Int {
        appArtifacts.filter(\.isSelected).count
    }

    // MARK: - Bootstrap & Telemetry Timer

    func initialLoad() async {
        await sampleTelemetryOnce(includeProcesses: true, forceDiskCapacity: true)
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.scanPorts() }
            group.addTask { await self.scanStartupItems() }
            group.addTask { await self.scanResourceOptimization(silent: true) }
        }
        let needsGhostMigrationRefresh: Bool = {
            guard let rep = riskReport else { return true }
            let hasGhostEntries = rep.tccEntries.contains { !$0.isInstalled }
            let hasGhostFinding = rep.findings.contains { $0.id == "tcc:ghost_residuals" }
            let hasWhitelistedGhost = riskWhitelist.contains { $0.findingID == "tcc:ghost_residuals" }
            return hasGhostEntries && !hasGhostFinding && !hasWhitelistedGhost
        }()
        if needsGhostMigrationRefresh {
            await runRiskScan()
        }
        startPeriodicUpdateChecker()
        Task { await refreshCloudAccount() }
    }

    // MARK: - App Version Check & Auto-Upgrade

    private func startPeriodicUpdateChecker() {
        Task { [weak self] in
            // Delay slightly after bootstrap so initial scans stay snappy
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            while !Task.isCancelled {
                guard let self else { return }
                await self.checkForUpdates(manual: false)
                // Re-check every 6 hours while PopMac stays running
                try? await Task.sleep(nanoseconds: 6 * 3600 * 1_000_000_000)
            }
        }
    }

    func checkForUpdates(manual: Bool = false) async {
        guard !isCheckingUpdate, !isUpdatingApp else { return }
        isCheckingUpdate = true
        if manual {
            updatePhase = .checking
        }
        let result = await updateService.checkForUpdate(currentVersion: L10n.appVersion)
        isCheckingUpdate = false
        if updatePhase == .checking {
            updatePhase = .idle
        }
        lastUpdateCheckAt = Date()

        switch result {
        case .success(let release):
            availableUpdate = release
            if let release {
                if case .readyToRestart(let staged) = updatePhase,
                   staged.version == release.version,
                   FileManager.default.fileExists(atPath: staged.stagedAppPath) {
                    if manual {
                        showToast(L10n.fmt("update.readyToastFmt", release.version))
                    }
                    return
                }
                if manual {
                    showToast(L10n.fmt("update.foundToast", release.version))
                }
                // Silently download & stage new version in background; user clicks top-right pill to restart anytime
                await startAutoUpgrade(silent: !manual)
            } else if manual {
                showToast(L10n.fmt("update.upToDateToast", L10n.appVersion))
            }
        case .failure(let error):
            if manual {
                showToast(L10n.fmt("update.checkFailedToast", error.localizedDescription), isError: true)
            }
        }
    }

    func startAutoUpgrade(silent: Bool = false) async {
        guard let release = availableUpdate, !isUpdatingApp else { return }
        updatePhase = .downloading(progress: 0, receivedBytes: 0, totalBytes: release.sizeBytes)

        let result = await updateService.downloadAndStage(release) { [weak self] phase in
            Task { @MainActor in
                self?.updatePhase = phase
            }
        }

        switch result {
        case .success(.staged(let staged)):
            updatePhase = .readyToRestart(staged)
            logStore.append(
                module: "Updater",
                action: "Update Staged & Ready",
                target: "v\(L10n.appVersion) -> v\(release.version)",
                succeeded: true
            )
            if !silent {
                showToast(L10n.fmt("update.readyToastFmt", release.version))
            }
        case .success(.openedInstallerDMG(let dmgPath)):
            updatePhase = .idle
            logStore.append(
                module: "Updater",
                action: "Download Update DMG",
                target: dmgPath,
                succeeded: true
            )
            if !silent {
                showToast(L10n.t("update.openedDMGToast"))
            }
        case .failure(let error):
            updatePhase = .idle
            logStore.append(
                module: "Updater",
                action: "Auto Upgrade Failed",
                target: "v\(release.version)",
                succeeded: false,
                note: error.localizedDescription
            )
            if !silent {
                showToast(L10n.fmt("update.failedToast", error.localizedDescription), isError: true)
            }
        }
    }

    func confirmRestartToApplyUpdate() {
        guard case .readyToRestart(let staged) = updatePhase else {
            if availableUpdate != nil && !isUpdatingApp {
                Task { await startAutoUpgrade(silent: false) }
            }
            return
        }
        updatePhase = .relaunching
        Task {
            do {
                UserDefaults.standard.set(staged.version, forKey: "popmac.justUpdatedToVersion")
                try await updateService.relaunchIntoStagedUpdate(staged)
                logStore.append(
                    module: "Updater",
                    action: "Restart & Apply Update",
                    target: "v\(L10n.appVersion) -> v\(staged.version) (\(staged.targetAppPath))",
                    succeeded: true
                )
                showToast(L10n.fmt("update.relaunchingToast", staged.version))
                try? await Task.sleep(nanoseconds: 180_000_000)
                NSApp.terminate(nil)
            } catch {
                updatePhase = .idle
                showToast(L10n.fmt("update.failedToast", error.localizedDescription), isError: true)
            }
        }
    }

    func openUpdateReleasePage() {
        let url = availableUpdate?.releasePageURL ?? AppUpdateService.defaultReleasePageURL
        NSWorkspace.shared.open(url)
    }

    func refreshPermissionStatus() {
        hasFullDiskAccess = PermissionService.hasFullDiskAccess()
    }

    func isSectionBusy(_ section: NavSection) -> Bool {
        switch section {
        case .home: return isRunningQuickCheckup
        case .resources: return isAnalyzingProcessesAI || isOptimizingResources
        case .cleaner:
            return isScanningJunk || isCleaningJunk || isAnalyzingJunkDetailAI
                || isScanningLargeFiles || isCleaningLargeFiles
                || isScanningDuplicates || isCleaningDuplicates
                || isScanningSimilarPhotos || isCleaningSimilarPhotos
        case .uninstaller: return isScanningApps || isUninstallingApp
        case .risk:
            return isScanningRisk || isUpdatingThreatDB || isDeepMalwareScanning
                || isScanningPorts || isAnalyzingPortsAI
                || isScanningStartup || isCleaningStartup || isAnalyzingStartupAI
        case .logs: return isGeneratingLogReport
        case .aiAssistant: return isAIChatLoading
        default: return false
        }
    }

    func markSectionCompleted(_ section: NavSection) {
        if selectedSection != section {
            completedUnreadSections.insert(section)
        }
    }

    func openFullDiskAccessGuide() {
        refreshPermissionStatus()
        if hasFullDiskAccess {
            PermissionService.openFullDiskAccessSettings()
            showToast(L10n.t("fda.grantedTitle"))
            return
        }
        FDACompanionPanelController.shared.openInsideSettingsSidebar(viewModel: self)
    }

    private var isMonitoringPageActive: Bool {
        let hasVisibleMainWindow = (NSApp?.windows ?? []).contains {
            $0.isVisible && !$0.isMiniaturized && $0.level == .normal
        }
        return (hasVisibleMainWindow && selectedSection == .resources)
            || HardwareDetailWindowController.shared.hasOpenWindows
    }

    private var shouldRunTelemetryTimer: Bool {
        isMonitoringPageActive || !menuBarMetrics.isEmpty
    }

    func syncTelemetryTimerState() {
        if shouldRunTelemetryTimer {
            if telemetryTimer == nil {
                startTelemetryTimer()
            }
        } else {
            telemetryTimer?.invalidate()
            telemetryTimer = nil
        }
    }

    func startTelemetryTimer() {
        telemetryTimer?.invalidate()
        telemetryTimer = nil
        guard shouldRunTelemetryTimer else { return }

        let timer = Timer(timeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if !self.shouldRunTelemetryTimer {
                    self.telemetryTimer?.invalidate()
                    self.telemetryTimer = nil
                    return
                }
                self.tickCount += 1

                let onResources = self.isMonitoringPageActive
                // When NOT on Resource Monitor (only Menu Bar live metrics enabled): sample lightly every 2nd tick, no process list
                if !onResources && self.tickCount % 2 != 0 {
                    return
                }

                let needProcs = HardwareDetailWindowController.shared.isOpen(.cpu)
                    || HardwareDetailWindowController.shared.isOpen(.memory)
                let shouldSampleProc = needProcs && !self.isProcessListPaused && (self.tickCount % 2 == 0)
                await self.sampleTelemetryOnce(includeProcesses: shouldSampleProc, forceDiskCapacity: false)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        telemetryTimer = timer
    }

    private func restartTelemetryTimer() {
        if shouldRunTelemetryTimer {
            startTelemetryTimer()
        } else {
            telemetryTimer?.invalidate()
            telemetryTimer = nil
        }
    }

    func sampleTelemetryOnce(includeProcesses: Bool, forceDiskCapacity: Bool = false) async {
        let onResources = isMonitoringPageActive
        let needTemp = onResources || menuBarMetrics.contains(.temperature)
        let needGPU = menuBarMetrics.contains(.gpu)
        let needNet = onResources || menuBarMetrics.contains(.network)
        let needForceDisk = forceDiskCapacity || self.telemetry.diskTotalBytes == 0
        let needDisk = onResources || menuBarMetrics.contains(.disk) || needForceDisk

        let snap = await telemetryCollector.sample(
            includeTemp: needTemp,
            includeGPU: needGPU,
            includeDisk: needDisk,
            forceDiskCapacity: needForceDisk,
            includeNetwork: needNet
        )
        self.telemetry = snap

        // Only maintain chart history when on Resource Monitor to avoid unnecessary array churn & view redraws
        if onResources || self.telemetryHistory.isEmpty {
            let point = TelemetryPoint(
                timestamp: Date(),
                cpuPercent: snap.cpuTotalPercent,
                gpuPercent: snap.gpuDevicePercent,
                memoryPercent: snap.memoryPercent,
                diskReadMBps: snap.diskReadMBps,
                diskWriteMBps: snap.diskWriteMBps,
                netDownBps: snap.netDownBps,
                netUpBps: snap.netUpBps,
                cpuPerCore: snap.cpuPerCore
            )
            self.telemetryHistory.append(point)
            if self.telemetryHistory.count > 45 {
                self.telemetryHistory.removeFirst(self.telemetryHistory.count - 45)
            }
        }

        if includeProcesses && !isSamplingProcesses {
            isSamplingProcesses = true
            let procs = await processCollector.sampleProcesses()
            self.processes = procs
            isSamplingProcesses = false
        }

        // On-demand per-process Disk I/O & Network I/O (only sampled while respective detail window is open)
        if HardwareDetailWindowController.shared.isOpen(.disk) {
            await sampleDiskIOProcessesOnce()
        }
        if HardwareDetailWindowController.shared.isOpen(.network) {
            await sampleNetworkIOProcessesOnce()
        }
    }

    func sampleDiskIOProcessesOnce() async {
        guard !isSamplingDiskIO else { return }
        isSamplingDiskIO = true
        let items = await diskIOCollector.sampleDiskIO()
        self.diskIOProcesses = items
        isSamplingDiskIO = false
    }

    func sampleNetworkIOProcessesOnce() async {
        guard !isSamplingNetworkIO else { return }
        isSamplingNetworkIO = true
        let items = await networkIOCollector.sampleNetworkIO()
        self.networkIOProcesses = items
        isSamplingNetworkIO = false
    }

    // MARK: - System Resource One-Click Optimizer Actions

    func openResourceOptimizer() {
        selectedSection = .resources
        isResourceOptExpanded = true
        Task {
            await sampleTelemetryOnce(includeProcesses: !isProcessListPaused)
            await scanResourceOptimization(silent: true)
        }
    }

    func scanResourceOptimization(silent: Bool = false) async {
        guard !isScanningResourceOpt, !isOptimizingResources else { return }
        isScanningResourceOpt = true
        defer { isScanningResourceOpt = false }

        // Ensure telemetry memory/swap numbers are fresh before diagnosing
        if telemetry.memoryTotalBytes == 0 || !silent {
            await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: false)
        }

        let frontBundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        let previousSelection: [String: Bool] = Dictionary(
            uniqueKeysWithValues: (resourceOptReport?.items ?? []).map { ($0.id, $0.isSelected) }
        )

        var report = await resourceOptimizer.scan(
            telemetry: telemetry,
            liveProcesses: processes,
            frontmostBundleID: frontBundle
        )

        // Preserve user's manual checkbox choices across refreshes when the same item is still present
        if !previousSelection.isEmpty {
            for idx in report.items.indices {
                if let prev = previousSelection[report.items[idx].id] {
                    report.items[idx].isSelected = prev
                }
            }
        }

        self.resourceOptReport = report
        if !didAutoExpandResourceOptOnce && report.hasStutterRisk && report.items.count > 1 {
            didAutoExpandResourceOptOnce = true
            isResourceOptExpanded = true
        }
        if !silent {
            if report.items.isEmpty && !report.hasStutterRisk {
                showToast(L10n.t("opt.toastSmooth"))
            } else {
                showToast(L10n.fmt("opt.toastScanned", report.items.count, ByteFormatter.memoryString(report.totalReclaimableBytes)))
            }
        }
    }

    func toggleResourceOptItem(_ id: String) {
        guard var report = resourceOptReport,
              let idx = report.items.firstIndex(where: { $0.id == id }) else { return }
        report.items[idx].isSelected.toggle()
        resourceOptReport = report
    }

    func selectSafeResourceOptItemsOnly() {
        guard var report = resourceOptReport else { return }
        for idx in report.items.indices {
            report.items[idx].isSelected = report.items[idx].isSafeAuto
        }
        resourceOptReport = report
    }

    func setAllResourceOptItemsSelected(_ selected: Bool) {
        guard var report = resourceOptReport else { return }
        for idx in report.items.indices {
            report.items[idx].isSelected = selected
        }
        resourceOptReport = report
    }

    func dismissResourceOptOutcome() {
        lastResourceOptOutcome = nil
    }

    func runSelectedResourceOptimization() async {
        guard !isOptimizingResources else { return }
        if resourceOptReport == nil {
            await scanResourceOptimization(silent: true)
        }
        guard let report = resourceOptReport else { return }
        let selected = report.selectedItems
        guard !selected.isEmpty else {
            // Fall back to safe memory relief if user clicked optimize with no optional apps checked
            await runQuickSafeResourceBoost(fromMenuBar: false)
            return
        }
        await executeResourceOptimization(items: selected, fromMenuBar: false)
    }

    func runQuickSafeResourceBoost(fromMenuBar: Bool = false) async {
        guard !isOptimizingResources else { return }
        if fromMenuBar { isMenuBarQuickBoosting = true }
        defer { if fromMenuBar { isMenuBarQuickBoosting = false } }

        await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: false)
        await scanResourceOptimization(silent: true)

        var safeItems = resourceOptReport?.safeAutoItems ?? []
        if safeItems.isEmpty {
            // Always allow safe memory cache & DNS relief when explicitly triggered
            safeItems = [
                ResourceOptimizationItem(
                    id: "opt.system.memory_cache",
                    category: .memoryCache,
                    title: L10n.t("opt.item.memCacheTitle"),
                    subtitle: L10n.t("opt.item.memCacheSub"),
                    memoryBytes: max(0, resourceOptReport?.reclaimableCacheBytes ?? 0),
                    cpuPercent: 0,
                    pids: [],
                    processCount: 0,
                    appBundlePath: nil,
                    bundleIdentifier: nil,
                    elapsedSeconds: 0,
                    isSafeAuto: true,
                    isSelected: true
                )
            ]
        }
        await executeResourceOptimization(items: safeItems, fromMenuBar: fromMenuBar)
    }

    private func executeResourceOptimization(items: [ResourceOptimizationItem], fromMenuBar: Bool) async {
        isOptimizingResources = true
        defer { isOptimizingResources = false }

        await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: false)
        let beforeSnap = telemetry

        let outcome = await resourceOptimizer.optimize(
            items: items,
            beforeTelemetry: beforeSnap,
            telemetryCollector: telemetryCollector
        )

        await sampleTelemetryOnce(includeProcesses: isMonitoringPageActive && !isProcessListPaused, forceDiskCapacity: false)
        self.lastResourceOptOutcome = outcome

        let targetDesc = outcome.summaryLines.isEmpty
            ? L10n.t("opt.item.memCacheTitle")
            : outcome.summaryLines.joined(separator: ", ")
        let note = String(
            format: "Memory %.0f%% -> %.0f%%, Swap %@ -> %@",
            outcome.beforeMemoryPercent,
            outcome.afterMemoryPercent,
            ByteFormatter.memoryString(outcome.beforeSwapBytes),
            ByteFormatter.memoryString(outcome.afterSwapBytes)
        )
        logStore.append(
            module: "Resource Optimizer",
            action: fromMenuBar ? "Menu Bar Quick Boost" : "One-Click System Boost",
            target: targetDesc,
            bytesFreed: outcome.effectiveReclaimedBytes,
            succeeded: outcome.executedCount > 0,
            note: note
        )

        // Refresh optimization report so cleaned items disappear immediately
        let frontBundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        self.resourceOptReport = await resourceOptimizer.scan(
            telemetry: telemetry,
            liveProcesses: processes,
            frontmostBundleID: frontBundle
        )

        if !fromMenuBar {
            showToast(L10n.fmt(
                "opt.toastDone",
                ByteFormatter.memoryString(outcome.effectiveReclaimedBytes),
                String(format: "%.0f%%", outcome.afterMemoryPercent)
            ))
        }
    }

    // MARK: - Home One-Click Smart Checkup & Unified Scan/Clean Result Persistence

    private struct WorkspaceScanCacheSnapshot: Codable {
        var quickCheckupCompletedAt: Date?
        var lastSystemJunkScanAt: Date?
        var lastAppJunkScanAt: Date?
        var categories: [PersistedJunkCategoryRecord]
        var riskReport: RiskScanReport?
        var deepMalwareResult: DeepMalwareScanResult?
        var largeFileFolderPath: String?
        var largeFileThreshold: LargeFileThreshold?
        var largeFiles: [LargeFileItem]?
        var duplicateFolderPath: String?
        var duplicateGroups: [DuplicateGroupModel]?
        var similarPhotoFolderPath: String?
        var similarPhotoSensitivity: SimilarPhotoSensitivity?
        var similarPhotoScannedCount: Int?
        var similarPhotoTruncated: Bool?
        var similarPhotoGroups: [SimilarPhotoGroup]?
    }

    private struct LegacyQuickCheckupSnapshot: Codable {
        let completedAt: Date
        let categories: [PersistedJunkCategoryRecord]
        let riskReport: RiskScanReport?
        let deepMalwareResult: DeepMalwareScanResult?
    }

    private static var workspaceScanCacheURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent("PopMac", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("workspace_scan_cache.v1.json")
    }

    private static var legacyQuickCheckupSnapshotURL: URL {
        workspaceScanCacheURL.deletingLastPathComponent().appendingPathComponent("quick_checkup_snapshot.v1.json")
    }

    func saveQuickCheckupSnapshotIfNeeded() {
        saveWorkspaceScanCache()
    }

    func saveWorkspaceScanCache() {
        let snap = WorkspaceScanCacheSnapshot(
            quickCheckupCompletedAt: quickCheckupCompletedAt,
            lastSystemJunkScanAt: lastSystemJunkScanAt,
            lastAppJunkScanAt: lastAppJunkScanAt,
            categories: JunkCleanerService.serializeCategories(junkCategories),
            riskReport: riskReport,
            deepMalwareResult: deepMalwareResult,
            largeFileFolderPath: largeFileFolder.path,
            largeFileThreshold: largeFileThreshold,
            largeFiles: largeFiles,
            duplicateFolderPath: duplicateFolder.path,
            duplicateGroups: duplicateGroups,
            similarPhotoFolderPath: similarPhotoFolder.path,
            similarPhotoSensitivity: similarPhotoSensitivity,
            similarPhotoScannedCount: similarPhotoScannedCount,
            similarPhotoTruncated: similarPhotoTruncated,
            similarPhotoGroups: similarPhotoGroups
        )
        let url = Self.workspaceScanCacheURL
        Task.detached(priority: .utility) {
            if let data = try? JSONEncoder().encode(snap) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    private func restoreQuickCheckupSnapshotIfAvailable() {
        let url = Self.workspaceScanCacheURL
        if let data = try? Data(contentsOf: url),
           let snap = try? JSONDecoder().decode(WorkspaceScanCacheSnapshot.self, from: data) {
            applyRestoredWorkspaceCache(snap)
            return
        }

        // Seamless migration from v1 quick checkup snapshot if present
        let legacyURL = Self.legacyQuickCheckupSnapshotURL
        if let data = try? Data(contentsOf: legacyURL),
           let legacy = try? JSONDecoder().decode(LegacyQuickCheckupSnapshot.self, from: data) {
            let migrated = WorkspaceScanCacheSnapshot(
                quickCheckupCompletedAt: legacy.completedAt,
                lastSystemJunkScanAt: legacy.completedAt,
                lastAppJunkScanAt: legacy.completedAt,
                categories: legacy.categories,
                riskReport: legacy.riskReport,
                deepMalwareResult: legacy.deepMalwareResult
            )
            applyRestoredWorkspaceCache(migrated)
            saveWorkspaceScanCache()
        }
    }

    private func applyRestoredWorkspaceCache(_ snap: WorkspaceScanCacheSnapshot) {
        let restoredCats = JunkCleanerService.restoreCategories(snap.categories)
        if !restoredCats.isEmpty {
            self.junkCategories = restoredCats
        }
        self.lastSystemJunkScanAt = snap.lastSystemJunkScanAt
        self.lastAppJunkScanAt = snap.lastAppJunkScanAt

        if let report = snap.riskReport {
            self.riskReport = report
            self.threatDBStatus = report.dbStatus
            self.lastRiskScanAt = report.scannedAt
        }
        if let deep = snap.deepMalwareResult {
            self.deepMalwareResult = deep
        }

        if let lfPath = snap.largeFileFolderPath, Darwin.access(lfPath, F_OK) == 0 {
            self.largeFileFolder = URL(fileURLWithPath: lfPath)
        }
        if let threshold = snap.largeFileThreshold {
            self.largeFileThreshold = threshold
        }
        if let savedLF = snap.largeFiles {
            self.largeFiles = savedLF.filter { Darwin.access($0.url.path, F_OK) == 0 }
        }

        if let dupPath = snap.duplicateFolderPath, Darwin.access(dupPath, F_OK) == 0 {
            self.duplicateFolder = URL(fileURLWithPath: dupPath)
        }
        if let savedDups = snap.duplicateGroups {
            self.duplicateGroups = savedDups.compactMap { group in
                var g = group
                g.files = g.files.filter { Darwin.access($0.url.path, F_OK) == 0 }
                guard g.files.count >= 2 else { return nil }
                if !g.files.contains(where: \.isKeeper) {
                    g.files[0].isKeeper = true
                    g.files[0].isSelectedForRemoval = false
                }
                return g
            }
        }

        if let simPath = snap.similarPhotoFolderPath, Darwin.access(simPath, F_OK) == 0 {
            self.similarPhotoFolder = URL(fileURLWithPath: simPath)
        }
        if let sens = snap.similarPhotoSensitivity {
            self.similarPhotoSensitivity = sens
        }
        if let count = snap.similarPhotoScannedCount {
            self.similarPhotoScannedCount = count
        }
        if let trunc = snap.similarPhotoTruncated {
            self.similarPhotoTruncated = trunc
        }
        if let savedSim = snap.similarPhotoGroups {
            self.similarPhotoGroups = savedSim.compactMap { group in
                var g = group
                g.photos = g.photos.filter { Darwin.access($0.url.path, F_OK) == 0 }
                guard g.photos.count >= 2 else { return nil }
                if !g.photos.contains(where: \.isBestKeeper) {
                    g.photos[0].isBestKeeper = true
                    g.photos[0].isSelectedForRemoval = false
                }
                return g
            }
        }

        self.quickCheckupCompletedAt = snap.quickCheckupCompletedAt
        if snap.quickCheckupCompletedAt != nil {
            self.quickCheckupSystemState = .done
            self.quickCheckupAppState = .done
            self.quickCheckupRiskState = .done
        } else {
            if snap.lastSystemJunkScanAt != nil { self.quickCheckupSystemState = .done }
            if snap.lastAppJunkScanAt != nil { self.quickCheckupAppState = .done }
            if snap.riskReport != nil && snap.deepMalwareResult != nil { self.quickCheckupRiskState = .done }
        }
    }

    func startQuickCheckup() {
        refreshPermissionStatus()
        quickCheckupTask?.cancel()
        smartJunkScanTask?.cancel()
        systemJunkScanTask?.cancel()
        appJunkScanTask?.cancel()
        deepMalwareScanTask?.cancel()

        let exclusions = exclusionPaths
        isRunningQuickCheckup = true
        quickCheckupSystemState = .scanning
        quickCheckupAppState = .idle
        quickCheckupRiskState = .scanning

        isScanningSystemJunk = true
        isScanningAppJunk = false
        systemJunkScanProgress = nil
        appJunkScanProgress = nil

        quickCheckupTask = Task { [weak self] in
            guard let self else { return }

            await withTaskGroup(of: Void.self) { group in
                // Pillar 1 & 2: System Junk first (fast feedback), then App Junk
                group.addTask { [weak self] in
                    guard let self else { return }
                    let sysCats = await self.junkService.scanAll(group: .system, exclusions: exclusions) { [weak self] prog in
                        Task { @MainActor [weak self] in
                            self?.systemJunkScanProgress = prog
                        }
                    }
                    if Task.isCancelled { return }
                    await MainActor.run {
                        self.mergeScannedCategories(sysCats, for: .system)
                        self.lastSystemJunkScanAt = Date()
                        self.isScanningSystemJunk = false
                        self.systemJunkScanProgress = nil
                        self.quickCheckupSystemState = .done
                        self.saveWorkspaceScanCache()
                        self.quickCheckupAppState = .scanning
                        self.isScanningAppJunk = true
                        self.appJunkScanProgress = nil
                    }

                    let appCats = await self.junkService.scanAll(group: .software, exclusions: exclusions) { [weak self] prog in
                        Task { @MainActor [weak self] in
                            self?.appJunkScanProgress = prog
                        }
                    }
                    if Task.isCancelled { return }
                    await MainActor.run {
                        self.mergeScannedCategories(appCats, for: .software)
                        self.lastAppJunkScanAt = Date()
                        self.isScanningAppJunk = false
                        self.appJunkScanProgress = nil
                        self.quickCheckupAppState = .done
                        self.saveWorkspaceScanCache()
                    }
                }

                // Pillar 3: Full Risk Detection (Posture Audit + Elastic YARA / IOC Deep Malware Scan)
                group.addTask { [weak self] in
                    guard let self else { return }
                    // Wait if bootstrap initialLoad() risk scan is currently in flight
                    while await MainActor.run(body: { self.isScanningRisk }) && !Task.isCancelled {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                    }
                    if Task.isCancelled { return }
                    await self.runRiskScan(forceRefresh: true, showFeedback: false)
                    if Task.isCancelled { return }
                    await self.runDeepMalwareScanCore(suppressToast: true)
                    if Task.isCancelled { return }
                    await MainActor.run {
                        if self.deepMalwareResult?.wasCancelled == true {
                            self.quickCheckupRiskState = .cancelled
                        } else {
                            self.quickCheckupRiskState = .done
                        }
                    }
                }
            }

            if Task.isCancelled {
                self.isRunningQuickCheckup = false
                self.isScanningSystemJunk = false
                self.isScanningAppJunk = false
                self.systemJunkScanProgress = nil
                self.appJunkScanProgress = nil
                self.isDeepMalwareScanning = false
                self.deepMalwareProgress = nil
                if self.quickCheckupSystemState == .scanning || self.quickCheckupSystemState == .idle {
                    self.quickCheckupSystemState = .cancelled
                }
                if self.quickCheckupAppState == .scanning || self.quickCheckupAppState == .idle {
                    self.quickCheckupAppState = .cancelled
                }
                if self.quickCheckupRiskState == .scanning || self.quickCheckupRiskState == .idle {
                    self.quickCheckupRiskState = .cancelled
                }
                return
            }

            await self.sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
            await self.scanResourceOptimization(silent: true)
            self.isRunningQuickCheckup = false
            self.quickCheckupCompletedAt = Date()
            self.quickCheckupTask = nil
            self.saveQuickCheckupSnapshotIfNeeded()
            self.markSectionCompleted(.home)
            self.showToast(L10n.fmt(
                "home.toastDoneFmt",
                ByteFormatter.string(self.totalJunkFoundBytes),
                self.riskReport?.score ?? 100
            ))
        }
    }

    func stopQuickCheckup() {
        quickCheckupTask?.cancel()
        quickCheckupTask = nil
        smartJunkScanTask?.cancel()
        smartJunkScanTask = nil
        systemJunkScanTask?.cancel()
        systemJunkScanTask = nil
        appJunkScanTask?.cancel()
        appJunkScanTask = nil
        deepMalwareScanTask?.cancel()
        deepMalwareScanTask = nil
        isRunningQuickCheckup = false
        isScanningSystemJunk = false
        isScanningAppJunk = false
        systemJunkScanProgress = nil
        appJunkScanProgress = nil
        isDeepMalwareScanning = false
        deepMalwareProgress = nil
        if quickCheckupSystemState == .scanning || quickCheckupSystemState == .idle {
            quickCheckupSystemState = .cancelled
        }
        if quickCheckupAppState == .scanning || quickCheckupAppState == .idle {
            quickCheckupAppState = .cancelled
        }
        if quickCheckupRiskState == .scanning || quickCheckupRiskState == .idle {
            quickCheckupRiskState = .cancelled
        }
    }

    // MARK: - Junk Cleaner Actions (Unified Smart Scan for System + App Junk, Separate Cleaning per Tab)

    private func mergeScannedCategories(_ scanned: [JunkCategory], for group: JunkGroup) {
        let otherGroup = junkCategories.filter { $0.group != group }
        if group == .system {
            junkCategories = scanned + otherGroup
        } else {
            junkCategories = otherGroup + scanned
        }
    }

    /// Unified Smart Scan: scans both System Junk and App Junk in one single pass,
    /// populating both top tabs simultaneously while keeping per-tab viewing and cleaning separate.
    func startSmartJunkScan() {
        refreshPermissionStatus()
        let exclusions = exclusionPaths
        smartJunkScanTask?.cancel()
        systemJunkScanTask?.cancel()
        appJunkScanTask?.cancel()

        isScanningSystemJunk = true
        isScanningAppJunk = true
        systemJunkScanProgress = nil
        appJunkScanProgress = nil

        smartJunkScanTask = Task { [weak self] in
            guard let self else { return }
            let cats = await self.junkService.scanAll(group: nil, exclusions: exclusions) { [weak self] prog in
                Task { @MainActor [weak self] in
                    self?.systemJunkScanProgress = prog
                    self?.appJunkScanProgress = prog
                }
            }
            if !Task.isCancelled {
                let now = Date()
                self.junkCategories = cats
                self.lastSystemJunkScanAt = now
                self.lastAppJunkScanAt = now
                self.isScanningSystemJunk = false
                self.isScanningAppJunk = false
                self.systemJunkScanProgress = nil
                self.appJunkScanProgress = nil
                self.smartJunkScanTask = nil
                self.quickCheckupSystemState = .done
                self.quickCheckupAppState = .done
                self.saveWorkspaceScanCache()
                self.markSectionCompleted(.cleaner)
            }
        }
    }

    func startJunkScan(group: JunkGroup) {
        refreshPermissionStatus()
        let exclusions = exclusionPaths
        smartJunkScanTask?.cancel()
        if group == .system {
            systemJunkScanTask?.cancel()
            isScanningSystemJunk = true
            systemJunkScanProgress = nil
            systemJunkScanTask = Task { [weak self] in
                guard let self else { return }
                let cats = await self.junkService.scanAll(group: .system, exclusions: exclusions) { [weak self] prog in
                    Task { @MainActor [weak self] in
                        self?.systemJunkScanProgress = prog
                    }
                }
                if !Task.isCancelled {
                    self.mergeScannedCategories(cats, for: .system)
                    self.lastSystemJunkScanAt = Date()
                    self.isScanningSystemJunk = false
                    self.systemJunkScanProgress = nil
                    self.quickCheckupSystemState = .done
                    self.saveWorkspaceScanCache()
                    self.markSectionCompleted(.cleaner)
                }
            }
        } else {
            appJunkScanTask?.cancel()
            isScanningAppJunk = true
            appJunkScanProgress = nil
            appJunkScanTask = Task { [weak self] in
                guard let self else { return }
                let cats = await self.junkService.scanAll(group: .software, exclusions: exclusions) { [weak self] prog in
                    Task { @MainActor [weak self] in
                        self?.appJunkScanProgress = prog
                    }
                }
                if !Task.isCancelled {
                    self.mergeScannedCategories(cats, for: .software)
                    self.lastAppJunkScanAt = Date()
                    self.isScanningAppJunk = false
                    self.appJunkScanProgress = nil
                    self.quickCheckupAppState = .done
                    self.saveWorkspaceScanCache()
                    self.markSectionCompleted(.cleaner)
                }
            }
        }
    }

    func stopJunkScan(group: JunkGroup) {
        if smartJunkScanTask != nil {
            stopJunkScan()
            return
        }
        if group == .system {
            systemJunkScanTask?.cancel()
            systemJunkScanTask = nil
            isScanningSystemJunk = false
            systemJunkScanProgress = nil
        } else {
            appJunkScanTask?.cancel()
            appJunkScanTask = nil
            isScanningAppJunk = false
            appJunkScanProgress = nil
        }
    }

    func startJunkScan() {
        startSmartJunkScan()
    }

    func stopJunkScan() {
        smartJunkScanTask?.cancel()
        smartJunkScanTask = nil
        systemJunkScanTask?.cancel()
        systemJunkScanTask = nil
        appJunkScanTask?.cancel()
        appJunkScanTask = nil
        isScanningSystemJunk = false
        isScanningAppJunk = false
        systemJunkScanProgress = nil
        appJunkScanProgress = nil
    }

    func scanJunk(group: JunkGroup? = nil) async {
        refreshPermissionStatus()
        if let target = group {
            guard !isScanningJunk(for: target) else { return }
            if target == .system {
                isScanningSystemJunk = true
                systemJunkScanProgress = nil
            } else {
                isScanningAppJunk = true
                appJunkScanProgress = nil
            }
            let cats = await junkService.scanAll(group: target, exclusions: exclusionPaths) { [weak self] prog in
                Task { @MainActor [weak self] in
                    if target == .system {
                        self?.systemJunkScanProgress = prog
                    } else {
                        self?.appJunkScanProgress = prog
                    }
                }
            }
            mergeScannedCategories(cats, for: target)
            if target == .system {
                lastSystemJunkScanAt = Date()
                isScanningSystemJunk = false
                systemJunkScanProgress = nil
            } else {
                lastAppJunkScanAt = Date()
                isScanningAppJunk = false
                appJunkScanProgress = nil
            }
        } else {
            guard !isScanningJunk else { return }
            isScanningSystemJunk = true
            isScanningAppJunk = true
            systemJunkScanProgress = nil
            appJunkScanProgress = nil
            let cats = await junkService.scanAll(group: nil, exclusions: exclusionPaths) { [weak self] prog in
                Task { @MainActor [weak self] in
                    self?.systemJunkScanProgress = prog
                    self?.appJunkScanProgress = prog
                }
            }
            let now = Date()
            junkCategories = cats
            lastSystemJunkScanAt = now
            lastAppJunkScanAt = now
            isScanningSystemJunk = false
            isScanningAppJunk = false
            systemJunkScanProgress = nil
            appJunkScanProgress = nil
        }
        saveWorkspaceScanCache()
        markSectionCompleted(.cleaner)
    }

    func toggleJunkCategory(id: String) {
        guard let idx = junkCategories.firstIndex(where: { $0.id == id }) else { return }
        if junkCategories[idx].totalSize == 0 || junkCategories[idx].accessDenied { return }
        let selectAll = !junkCategories[idx].isAllSelected
        junkCategories[idx].isSelected = selectAll
        for i in junkCategories[idx].items.indices {
            junkCategories[idx].items[i].isSelected = selectAll
        }
        saveWorkspaceScanCache()
    }

    func toggleJunkItemSelection(categoryID: String, itemPath: String) {
        guard let catIdx = junkCategories.firstIndex(where: { $0.id == categoryID }),
              let itemIdx = junkCategories[catIdx].items.firstIndex(where: { $0.path == itemPath }) else { return }
        junkCategories[catIdx].items[itemIdx].isSelected.toggle()
        junkCategories[catIdx].isSelected = junkCategories[catIdx].items.contains(where: \.isSelected)
        saveWorkspaceScanCache()
    }

    func setAllJunkSelection(selected: Bool) {
        for idx in junkCategories.indices {
            if junkCategories[idx].totalSize > 0 && !junkCategories[idx].accessDenied {
                junkCategories[idx].isSelected = selected
                for i in junkCategories[idx].items.indices {
                    junkCategories[idx].items[i].isSelected = selected
                }
            }
        }
        saveWorkspaceScanCache()
    }

    func setGroupSelection(group: JunkGroup, selected: Bool) {
        for idx in junkCategories.indices where junkCategories[idx].group == group {
            if junkCategories[idx].totalSize > 0 && !junkCategories[idx].accessDenied {
                junkCategories[idx].isSelected = selected
                for i in junkCategories[idx].items.indices {
                    junkCategories[idx].items[i].isSelected = selected
                }
            }
        }
        saveWorkspaceScanCache()
    }

    func cleanSelectedJunk(group: JunkGroup? = nil) async {
        guard ensureSignedInOrPrompt() else { return }
        guard !isCleaningJunk else { return }
        let selectedCats = junkCategories.filter { cat in
            if let group, cat.group != group { return false }
            return cat.selectedFileCount > 0
        }
        guard !selectedCats.isEmpty else {
            showToast("Select at least one category first.", isError: true)
            return
        }
        isCleaningJunk = true
        let summary = await junkService.clean(categories: selectedCats, exclusions: exclusionPaths)
        for item in summary.details.prefix(80) {
            logStore.append(
                module: "cleaner",
                action: item.succeeded ? "Trash" : "Failed",
                target: item.path,
                bytesFreed: item.size,
                succeeded: item.succeeded,
                note: item.error ?? ""
            )
        }

        // Update UI in-place immediately without blocking on a slow full-disk rescan
        let succeededPaths = Set(summary.details.filter(\.succeeded).map(\.path))
        if !succeededPaths.isEmpty {
            for idx in junkCategories.indices {
                junkCategories[idx].items.removeAll { succeededPaths.contains($0.path) }
                junkCategories[idx].totalSize = junkCategories[idx].items.reduce(0) { $0 + $1.size }
                junkCategories[idx].isSelected = junkCategories[idx].items.contains(where: \.isSelected)
            }
            for p in succeededPaths {
                junkItemAIAnnotations.removeValue(forKey: p)
            }
        }

        isCleaningJunk = false
        if summary.bytesFreed > 0 {
            lastFreedBytesForShare = summary.bytesFreed
        }
        saveQuickCheckupSnapshotIfNeeded()
        showToast("Cleaned \(summary.cleanedCount) items · Freed \(ByteFormatter.string(summary.bytesFreed))" + (summary.failedCount > 0 ? " (\(summary.failedCount) skipped)" : ""), isError: false)
        await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
    }

    /// Instantly empties all items in the Trash Bin category using parallel native deletion.
    func emptyTrashBinImmediately() async {
        guard ensureSignedInOrPrompt() else { return }
        guard !isCleaningJunk,
              let idx = junkCategories.firstIndex(where: { $0.id == "trash_bin" }),
              !junkCategories[idx].items.isEmpty else { return }
        let allPaths = Set(junkCategories[idx].items.map(\.path))
        _ = await cleanSpecificJunkItems(categoryID: "trash_bin", itemPaths: allPaths)
    }

    /// Safely trashes specific chosen items inside a JunkCategory detail sheet and updates state live.
    func cleanSpecificJunkItems(categoryID: String, itemPaths: Set<String>) async -> (cleaned: Int, failed: Int, freed: Int64) {
        guard ensureSignedInOrPrompt() else { return (0, 0, 0) }
        guard !isCleaningJunk, !itemPaths.isEmpty,
              let idx = junkCategories.firstIndex(where: { $0.id == categoryID }) else {
            return (0, 0, 0)
        }

        var subset = junkCategories[idx]
        subset.isSelected = true
        subset.items = subset.items
            .filter { itemPaths.contains($0.path) }
            .map { item in
                var copy = item
                copy.isSelected = true
                return copy
            }
        guard !subset.items.isEmpty else { return (0, 0, 0) }

        isCleaningJunk = true
        let summary = await junkService.clean(categories: [subset], exclusions: exclusionPaths)
        for detail in summary.details.prefix(80) {
            logStore.append(
                module: "cleaner",
                action: detail.succeeded ? "Trash" : "Failed",
                target: detail.path,
                bytesFreed: detail.size,
                succeeded: detail.succeeded,
                note: detail.error ?? ""
            )
        }

        let succeededPaths = Set(summary.details.filter(\.succeeded).map(\.path))
        if !succeededPaths.isEmpty, let liveIdx = junkCategories.firstIndex(where: { $0.id == categoryID }) {
            junkCategories[liveIdx].items.removeAll { succeededPaths.contains($0.path) }
            junkCategories[liveIdx].totalSize = junkCategories[liveIdx].items.reduce(0) { $0 + $1.size }
            junkCategories[liveIdx].isSelected = junkCategories[liveIdx].items.contains(where: \.isSelected)
            if inspectingJunkCategory?.id == categoryID {
                inspectingJunkCategory = junkCategories[liveIdx]
            }
            for p in succeededPaths {
                junkItemAIAnnotations.removeValue(forKey: p)
            }
        }

        isCleaningJunk = false
        if summary.bytesFreed > 0 {
            lastFreedBytesForShare = summary.bytesFreed
        }
        saveQuickCheckupSnapshotIfNeeded()
        if summary.cleanedCount > 0 {
            showToast(L10n.fmt("cleaner.detailCleanedBanner", summary.cleanedCount, ByteFormatter.string(summary.bytesFreed)))
            await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
        } else if summary.failedCount > 0 {
            showToast(summary.details.first?.error ?? "Unable to delete selected items", isError: true)
        }
        return (summary.cleanedCount, summary.failedCount, summary.bytesFreed)
    }

    // MARK: - Process Termination

    func terminateProcess(_ process: ProcessItem, force: Bool = false) async {
        let res = ProcessMonitorCollector.terminateProcess(
            pid: process.pid,
            name: process.name,
            path: process.executablePath,
            force: force
        )
        switch res {
        case .success:
            logStore.append(
                module: "resources",
                action: force ? "Force Quit" : "Quit",
                target: "\(process.name) (PID \(process.pid))",
                succeeded: true,
                note: process.executablePath
            )
            showToast("Terminated \(process.name) (PID \(process.pid))")
            try? await Task.sleep(nanoseconds: 350_000_000)
            await sampleTelemetryOnce(includeProcesses: true)
            await scanPorts()
        case .failure(let err):
            logStore.append(
                module: "resources",
                action: "Quit Failed",
                target: "\(process.name) (PID \(process.pid))",
                succeeded: false,
                note: err.localizedDescription
            )
            showToast(err.localizedDescription, isError: true)
        }
    }

    // MARK: - Ports Actions

    func analyzeTopProcessesWithAI(visibleProcesses: [ProcessItem]) async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isAnalyzingProcessesAI else { return }
        if processes.isEmpty {
            await sampleTelemetryOnce(includeProcesses: true)
        }
        guard !processes.isEmpty else { return }
        isAnalyzingProcessesAI = true

        // Always prioritize EVERY currently visible row first (whether sorted by CPU, RAM, PID, or Search),
        // then pad with top CPU/RAM processes so switching views also stays richly annotated.
        let topCPU = processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(30)
        let topRAM = processes.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(30)
        let ordered = visibleProcesses + Array(topCPU) + Array(topRAM)

        let outcome = await aiService.analyzeProcessesBatch(ordered, config: effectiveAIConfig)
        for (key, ann) in outcome.annotations {
            processAIAnnotations[key] = ann
        }
        processAIUsedLLM = outcome.usedLLM
        isAnalyzingProcessesAI = false
        markSectionCompleted(.resources)
        if outcome.usedLLM {
            showToast(L10n.fmt("ai.batchDoneToast", outcome.annotations.count))
        } else {
            showToast(L10n.fmt("ai.batchDoneLocalToast", outcome.annotations.count))
        }
    }

    private var isSilentPortScanning: Bool = false

    func scanPorts(silent: Bool = false) async {
        if silent {
            guard !isScanningPorts && !isSilentPortScanning && !isAnalyzingPortsAI else { return }
            isSilentPortScanning = true
            let list = await portService.scanPorts()
            ports = list
            isSilentPortScanning = false
            return
        }
        guard !isScanningPorts else { return }
        isScanningPorts = true
        let list = await portService.scanPorts()
        ports = list
        isScanningPorts = false
    }

    func analyzeAllPortsWithAI() async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isAnalyzingPortsAI else { return }
        if ports.isEmpty {
            await scanPorts()
        }
        guard !ports.isEmpty else { return }
        isAnalyzingPortsAI = true
        let outcome = await aiService.analyzePortsBatch(ports, config: effectiveAIConfig)
        portAIAnnotations = outcome.annotations
        portAIUsedLLM = outcome.usedLLM
        isAnalyzingPortsAI = false
        markSectionCompleted(.risk)
        if outcome.usedLLM {
            showToast(L10n.fmt("ai.batchDoneToast", outcome.annotations.count))
        } else {
            showToast(L10n.fmt("ai.batchDoneLocalToast", outcome.annotations.count))
        }
    }

    func analyzeAllStartupItemsWithAI() async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isAnalyzingStartupAI else { return }
        if startupItems.isEmpty {
            await scanStartupItems()
        }
        guard !startupItems.isEmpty else { return }
        isAnalyzingStartupAI = true
        let outcome = await aiService.analyzeStartupItemsBatch(startupItems, config: effectiveAIConfig)
        startupAIAnnotations = outcome.annotations
        startupAIUsedLLM = outcome.usedLLM
        isAnalyzingStartupAI = false
        markSectionCompleted(.risk)
        if outcome.usedLLM {
            showToast(L10n.fmt("ai.batchDoneToast", outcome.annotations.count))
        } else {
            showToast(L10n.fmt("ai.batchDoneLocalToast", outcome.annotations.count))
        }
    }

    func analyzeAllJunkWithAI() async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isAnalyzingJunkDetailAI else { return }
        let nonEmptyCats = junkCategories.filter { !$0.items.isEmpty }
        let mergedItems = nonEmptyCats.flatMap(\.items).sorted { $0.size > $1.size }
        guard !mergedItems.isEmpty else { return }

        let combinedCategory = JunkCategory(
            id: "all_junk",
            title: L10n.t("cleaner.listTitle"),
            subtitle: nonEmptyCats.map(\.localizedTitle).joined(separator: ", "),
            group: .system,
            icon: "sparkles",
            iconColor: PulseTheme.primary,
            iconBg: PulseTheme.primaryTint,
            safety: .safe,
            requiresFDA: false,
            isSelected: false,
            items: mergedItems,
            totalSize: mergedItems.reduce(0) { $0 + $1.size },
            accessDenied: false
        )

        isAnalyzingJunkDetailAI = true
        let outcome = await aiService.analyzeJunkItemsBatch(category: combinedCategory, config: effectiveAIConfig)
        for (path, ann) in outcome.annotations {
            junkItemAIAnnotations[path] = ann
        }
        junkDetailAIUsedLLM = outcome.usedLLM
        isAnalyzingJunkDetailAI = false
        if outcome.usedLLM {
            showToast(L10n.fmt("ai.batchDoneToast", outcome.annotations.count))
        } else {
            showToast(L10n.fmt("ai.batchDoneLocalToast", outcome.annotations.count))
        }
    }

    func analyzeJunkGroupWithAI(_ group: JunkGroup) async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isAnalyzingJunkDetailAI else { return }
        let groupCats = junkCategories.filter { $0.group == group && !$0.items.isEmpty }
        let mergedItems = groupCats.flatMap(\.items).sorted { $0.size > $1.size }
        guard !mergedItems.isEmpty else { return }

        let combinedCategory = JunkCategory(
            id: "group_\(group.rawValue)",
            title: group.localizedTitle,
            subtitle: groupCats.map(\.localizedTitle).joined(separator: ", "),
            group: group,
            icon: "sparkles",
            iconColor: PulseTheme.primary,
            iconBg: PulseTheme.primaryTint,
            safety: .safe,
            requiresFDA: false,
            isSelected: false,
            items: mergedItems,
            totalSize: mergedItems.reduce(0) { $0 + $1.size },
            accessDenied: false
        )

        isAnalyzingJunkDetailAI = true
        analyzingJunkGroup = group
        let outcome = await aiService.analyzeJunkItemsBatch(category: combinedCategory, config: effectiveAIConfig)
        for (path, ann) in outcome.annotations {
            junkItemAIAnnotations[path] = ann
        }
        junkDetailAIUsedLLM = outcome.usedLLM
        isAnalyzingJunkDetailAI = false
        analyzingJunkGroup = nil
        if outcome.usedLLM {
            showToast(L10n.fmt("ai.batchDoneToast", outcome.annotations.count))
        } else {
            showToast(L10n.fmt("ai.batchDoneLocalToast", outcome.annotations.count))
        }
    }

    func analyzeJunkCategoryWithAI(_ category: JunkCategory) async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isAnalyzingJunkDetailAI, !category.items.isEmpty else { return }
        isAnalyzingJunkDetailAI = true
        let outcome = await aiService.analyzeJunkItemsBatch(category: category, config: effectiveAIConfig)
        for (path, ann) in outcome.annotations {
            junkItemAIAnnotations[path] = ann
        }
        junkDetailAIUsedLLM = outcome.usedLLM
        isAnalyzingJunkDetailAI = false
        if outcome.usedLLM {
            showToast(L10n.fmt("ai.batchDoneToast", outcome.annotations.count))
        } else {
            showToast(L10n.fmt("ai.batchDoneLocalToast", outcome.annotations.count))
        }
    }

    func releasePort(_ entry: PortEntry, force: Bool = false) async {
        let res = ProcessMonitorCollector.terminateProcess(
            pid: entry.pid,
            name: entry.processName,
            path: entry.executablePath,
            force: force
        )
        switch res {
        case .success:
            logStore.append(
                module: "ports",
                action: "Release :\(entry.port)",
                target: "\(entry.processName) (PID \(entry.pid))",
                succeeded: true,
                note: "\(entry.proto) \(entry.localAddress)"
            )
            showToast("Terminated \(entry.processName) & released port :\(entry.port)")
            try? await Task.sleep(nanoseconds: 400_000_000)
            await scanPorts()
        case .failure(let err):
            showToast(err.localizedDescription, isError: true)
        }
    }

    // MARK: - Startup Items Actions

    func scanStartupItems() async {
        guard !isScanningStartup else { return }
        isScanningStartup = true
        startupItems = await startupService.scanStartupItems()
        isScanningStartup = false
    }

    func toggleStartupItem(_ item: StartupItem) async {
        guard !isCleaningStartup else { return }
        let targetEnabled = !item.isEnabled
        isCleaningStartup = true
        let res = await startupService.setItemEnabled(item, enabled: targetEnabled)
        isCleaningStartup = false
        switch res {
        case .success:
            logStore.append(
                module: "startup",
                action: targetEnabled ? "Enable" : "Disable",
                target: item.label,
                succeeded: true,
                note: item.plistPath
            )
            showToast(L10n.fmt(targetEnabled ? "startup.toastEnabled" : "startup.toastDisabled", item.effectiveTitle))
            await scanStartupItems()
        case .failure(let err):
            showToast(err.localizedDescription, isError: true)
        }
    }

    func trashStartupItem(_ item: StartupItem) async {
        guard !isCleaningStartup else { return }
        isCleaningStartup = true
        let res = await startupService.removeStartupItems([item])
        isCleaningStartup = false

        if res.removed > 0 {
            logStore.append(
                module: "startup",
                action: "Trash Startup Plist",
                target: item.label,
                succeeded: true,
                note: item.plistPath
            )
            showToast(L10n.fmt("startup.trashOneDoneToast", item.effectiveTitle))
            await scanStartupItems()
        } else if let err = res.errorNote {
            showToast(err, isError: true)
        }
    }

    func cleanOrphanStartupItems(_ items: [StartupItem]) async {
        guard !isCleaningStartup, !items.isEmpty else { return }
        isCleaningStartup = true
        let res = await startupService.removeOrphanStartupItems(items)
        isCleaningStartup = false

        if res.removed > 0 {
            logStore.append(
                module: "startup",
                action: "Trash Orphan Plist",
                target: items.prefix(3).map(\.displayName).joined(separator: ", ") + (items.count > 3 ? " (+\(items.count - 3))" : ""),
                succeeded: true,
                note: "\(res.removed) moved to Trash"
            )
            showToast(L10n.fmt("startup.orphan.doneToast", res.removed))
            await scanStartupItems()
        } else if let err = res.errorNote {
            showToast(err, isError: true)
        }
    }

    func generateActivityLogAIReport() async {
        guard await ensureAIAccessOrPromptAsync() else { return }
        guard !isGeneratingLogReport else { return }
        let entries = logStore.entries
        guard !entries.isEmpty else { return }
        isGeneratingLogReport = true
        let report = await aiService.generateActivityLogReport(
            entries: entries,
            telemetry: telemetry,
            config: effectiveAIConfig
        )
        activityLogAIReport = report
        isGeneratingLogReport = false
        markSectionCompleted(.logs)
    }

    // MARK: - Risk Detection Actions

    func runRiskScan(forceRefresh: Bool = false, showFeedback: Bool = false) async {
        guard !isScanningRisk else { return }
        isScanningRisk = true
        riskScanProgress = 0.12
        riskScanStep = L10n.t("risk.step1")

        if forceRefresh || startupItems.isEmpty {
            startupItems = await startupService.scanStartupItems()
        }
        riskScanProgress = 0.40
        riskScanStep = L10n.t("risk.step2")

        if forceRefresh || ports.isEmpty {
            ports = await portService.scanPorts()
        }
        riskScanProgress = 0.68
        riskScanStep = L10n.t("risk.step3")

        if forceRefresh || processes.isEmpty {
            processes = await processCollector.sampleProcesses()
        }
        riskScanProgress = 0.88
        riskScanStep = L10n.t("risk.step4")

        let report = await riskService.runFullScan(
            startupItems: startupItems,
            ports: ports,
            processes: processes,
            threatIntel: threatIntelService,
            whitelist: riskWhitelist
        )
        riskReport = report
        threatDBStatus = report.dbStatus
        riskScanProgress = 1.0
        lastRiskScanAt = Date()
        isScanningRisk = false
        riskScanStep = ""
        saveWorkspaceScanCache()

        if showFeedback {
            markSectionCompleted(.risk)
            showToast(L10n.fmt("risk.doneToast", report.score, report.findings.count))
        }
    }

    func enableFirewallOneClick() async {
        guard !isEnablingFirewall else { return }
        isEnablingFirewall = true
        firewallEnableFailed = false
        let res = await riskService.enableApplicationFirewall()
        isEnablingFirewall = false

        logStore.append(
            module: "Security",
            action: "Enable Firewall",
            target: "macOS Application Firewall",
            succeeded: res.succeeded,
            note: res.message
        )

        if res.succeeded {
            showToast(res.message)
            await runRiskScan(forceRefresh: false, showFeedback: false)
        } else {
            firewallEnableFailed = true
            showToast(res.message, isError: true)
        }
    }

    func openFirewallSettings() {
        PermissionService.openFirewallSettings()
    }

    func updateThreatDatabases() async {
        guard !isUpdatingThreatDB else { return }
        isUpdatingThreatDB = true
        let summary = await threatIntelService.updateThreatDatabases(config: threatIntelConfig)
        threatDBStatus = summary.status
        isUpdatingThreatDB = false

        if let err = summary.errorNote {
            showToast(err, isError: true)
        } else {
            showToast(L10n.fmt("risk.intel.updateDone", summary.elasticDownloadedFiles, summary.elasticParsedRules, summary.bazaarAddedHashes))
        }
        // Re-run risk scan automatically with fresh rules if user is on Risk tab or report exists
        if riskReport != nil {
            await runRiskScan(forceRefresh: false, showFeedback: false)
        }
    }

    func lookupHashIntel(for finding: RiskFinding) async {
        guard let path = finding.targetPath, !path.isEmpty else { return }
        hashLookupFinding = finding
        hashLookupResult = nil
        hashLookupError = nil
        isLookingUpHash = true

        let res = await threatIntelService.inspectPathHashIntel(path: path, config: threatIntelConfig)
        isLookingUpHash = false
        switch res {
        case .success(let info):
            hashLookupResult = info
        case .failure(let err):
            hashLookupError = err.localizedDescription
        }
    }

    /// Unified Full Security Check: refreshes posture (baselines, startup, ports, hosts, proxy, SSH, TCC)
    /// AND immediately runs the cancellable Deep Malware Scan (Elastic YARA + Built-in IOC + SHA-256).
    func startUnifiedSecurityScan() {
        guard !isScanningRisk && !isDeepMalwareScanning else { return }
        deepMalwareScanTask?.cancel()
        deepMalwareScanTask = Task { [weak self] in
            guard let self else { return }
            await self.runRiskScan(forceRefresh: true, showFeedback: false)
            if Task.isCancelled { return }
            await self.runDeepMalwareScanCore()
        }
    }

    func startDeepMalwareScan() {
        guard !isDeepMalwareScanning else { return }
        deepMalwareScanTask?.cancel()
        deepMalwareScanTask = Task { [weak self] in
            guard let self else { return }
            await self.runDeepMalwareScanCore()
        }
    }

    private func runDeepMalwareScanCore(suppressToast: Bool = false) async {
        isDeepMalwareScanning = true
        deepMalwareResult = nil
        deepMalwareProgress = DeepMalwareScanProgress(
            phaseLabel: L10n.t("risk.deep.collecting"),
            scannedFiles: 0,
            totalFiles: 0,
            currentScope: nil,
            currentPath: "",
            hitsCount: 0,
            procCount: 0,
            startupCount: 0,
            appsCount: 0,
            downloadsCount: 0,
            elapsedSeconds: 0
        )

        let configSnapshot = threatIntelConfig

        // Auto-sync free Elastic macOS YARA rules once if not cached yet
        let currentStatus = await threatIntelService.currentStatus()
        if currentStatus.elasticRuleCount == 0 && !Task.isCancelled {
            deepMalwareProgress = DeepMalwareScanProgress(
                phaseLabel: L10n.t("risk.deep.syncingYara"),
                scannedFiles: 0,
                totalFiles: 0,
                currentScope: nil,
                currentPath: "",
                hitsCount: 0,
                procCount: 0,
                startupCount: 0,
                appsCount: 0,
                downloadsCount: 0,
                elapsedSeconds: 0
            )
            let updated = await threatIntelService.updateThreatDatabases(config: configSnapshot)
            threatDBStatus = updated.status
        }

        if Task.isCancelled {
            isDeepMalwareScanning = false
            deepMalwareProgress = nil
            return
        }

        deepMalwareProgress = DeepMalwareScanProgress(
            phaseLabel: L10n.t("risk.deep.collecting"),
            scannedFiles: 0,
            totalFiles: 0,
            currentScope: nil,
            currentPath: "",
            hitsCount: 0,
            procCount: 0,
            startupCount: 0,
            appsCount: 0,
            downloadsCount: 0,
            elapsedSeconds: 0
        )

        let procs: [ProcessItem]
        let startups: [StartupItem]
        if processes.isEmpty || startupItems.isEmpty {
            async let freshProcs = processCollector.sampleProcesses()
            async let freshStartup = startupService.scanStartupItems()
            procs = await freshProcs
            startups = await freshStartup
            processes = procs
            startupItems = startups
        } else {
            procs = processes
            startups = startupItems
        }

        if Task.isCancelled {
            isDeepMalwareScanning = false
            deepMalwareProgress = nil
            return
        }

        let rawResult = await threatIntelService.runDeepMalwareScan(
            processes: procs,
            startupItems: startups
        ) { [weak self] progress in
            Task { @MainActor [weak self] in
                self?.deepMalwareProgress = progress
            }
        }

        // Respect user's Risk Whitelist on deep scan hits too
        let filteredHits = rawResult.hits.filter { hit in
            !riskWhitelist.contains { $0.matchesPath(hit.path) || $0.findingID == "deep:\(hit.id)" }
        }
        let result = DeepMalwareScanResult(
            scannedFiles: rawResult.scannedFiles,
            totalFiles: rawResult.totalFiles,
            procCount: rawResult.procCount,
            startupCount: rawResult.startupCount,
            appsCount: rawResult.appsCount,
            downloadsCount: rawResult.downloadsCount,
            yaraRuleCount: rawResult.yaraRuleCount,
            hashDBCount: rawResult.hashDBCount,
            elapsedSeconds: rawResult.elapsedSeconds,
            wasCancelled: rawResult.wasCancelled,
            completedAt: rawResult.completedAt,
            hits: filteredHits
        )

        deepMalwareResult = result
        isDeepMalwareScanning = false
        deepMalwareProgress = nil
        lastRiskScanAt = Date()
        if !result.wasCancelled {
            quickCheckupRiskState = .done
        }
        saveWorkspaceScanCache()
        markSectionCompleted(.risk)
        logStore.append(
            module: L10n.t("nav.risk"),
            action: result.wasCancelled ? "Deep Malware Scan (Cancelled)" : "Full Security & Malware Scan",
            target: "\(result.scannedFiles) files · \(result.hits.count) hits (\(String(format: "%.1fs", result.elapsedSeconds)))",
            bytesFreed: 0,
            succeeded: true
        )
        if !suppressToast {
            if result.wasCancelled {
                showToast(L10n.t("risk.deep.cancelledTitle"))
            } else if result.hits.isEmpty {
                showToast(L10n.fmt("risk.deep.toastClean", result.scannedFiles, result.elapsedSeconds))
            } else {
                showToast(L10n.fmt("risk.deep.toastHits", result.hits.count, result.scannedFiles), isError: true)
            }
        }
    }

    func cancelDeepMalwareScan() {
        deepMalwareScanTask?.cancel()
    }

    // MARK: - Risk Whitelist Actions

    func addRiskWhitelist(for finding: RiskFinding, note: String) {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let entryKey: String
        if let p = finding.targetPath, !p.isEmpty {
            entryKey = "path:\(URL(fileURLWithPath: p).standardizedFileURL.path)"
        } else {
            entryKey = "id:\(finding.id)"
        }

        let entry = RiskWhitelistEntry(
            id: entryKey,
            findingID: finding.id,
            title: finding.title,
            category: finding.category,
            targetPath: finding.targetPath,
            note: trimmedNote,
            addedAt: Date()
        )
        riskWhitelist.removeAll { $0.id == entry.id || $0.findingID == finding.id }
        riskWhitelist.insert(entry, at: 0)

        // Immediately remove from current report & recalculate health score
        if let existing = riskReport {
            let remaining = existing.findings.filter { f in
                !riskWhitelist.contains { $0.matches(finding: f) }
            }
            riskReport = RiskScanReport(
                score: RiskDetectorService.computeScore(for: remaining),
                baselines: existing.baselines,
                findings: remaining,
                tccEntries: existing.tccEntries,
                dbStatus: existing.dbStatus,
                scannedAt: existing.scannedAt
            )
        }

        // Also filter out from current deep scan hits if present
        if let deep = deepMalwareResult {
            let remainingHits = deep.hits.filter { hit in
                !riskWhitelist.contains { $0.matchesPath(hit.path) || $0.findingID == "deep:\(hit.id)" }
            }
            deepMalwareResult = DeepMalwareScanResult(
                scannedFiles: deep.scannedFiles,
                totalFiles: deep.totalFiles,
                procCount: deep.procCount,
                startupCount: deep.startupCount,
                appsCount: deep.appsCount,
                downloadsCount: deep.downloadsCount,
                yaraRuleCount: deep.yaraRuleCount,
                hashDBCount: deep.hashDBCount,
                elapsedSeconds: deep.elapsedSeconds,
                wasCancelled: deep.wasCancelled,
                completedAt: deep.completedAt,
                hits: remainingHits
            )
        }

        logStore.append(
            module: L10n.t("nav.risk"),
            action: "Add Whitelist",
            target: finding.title,
            bytesFreed: 0,
            succeeded: true,
            note: trimmedNote
        )
        showToast(L10n.fmt("risk.wl.addedToast", finding.title))
        saveWorkspaceScanCache()
    }

    func updateRiskWhitelistNote(id: String, note: String) {
        guard let idx = riskWhitelist.firstIndex(where: { $0.id == id }) else { return }
        riskWhitelist[idx].note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        showToast(L10n.t("risk.wl.noteUpdatedToast"))
    }

    func removeRiskWhitelist(id: String) {
        guard let removed = riskWhitelist.first(where: { $0.id == id }) else { return }
        riskWhitelist.removeAll { $0.id == id }
        logStore.append(
            module: L10n.t("nav.risk"),
            action: "Remove Whitelist",
            target: removed.title,
            bytesFreed: 0,
            succeeded: true
        )
        showToast(L10n.fmt("risk.wl.removedToast", removed.title))
        Task { await runRiskScan(forceRefresh: false, showFeedback: false) }
    }

    func exportSecurityAuditReportMarkdown() {
        guard let report = riskReport else { return }
        let markdown = RiskDetectorService.buildMarkdownSecurityReport(
            report: report,
            ports: ports,
            deepScan: deepMalwareResult,
            whitelist: riskWhitelist
        )

        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd-HHmm"
        let panel = NSSavePanel()
        panel.title = L10n.t("risk.exportPanelTitle")
        panel.nameFieldStringValue = "PopMac-Security-Report-\(df.string(from: Date())).md"
        panel.allowedContentTypes = [.plainText]
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try markdown.write(to: url, atomically: true, encoding: .utf8)
                logStore.append(
                    module: L10n.t("nav.risk"),
                    action: "Export Security Report",
                    target: url.lastPathComponent,
                    bytesFreed: 0,
                    succeeded: true,
                    note: url.path
                )
                showToast(L10n.fmt("risk.exportDoneToast", url.lastPathComponent))
            } catch {
                showToast(error.localizedDescription, isError: true)
            }
        }
    }

    // MARK: - TCC Privacy Cleanup Actions

    func refreshTCCAuditOnly() async {
        guard let existing = riskReport else { return }
        let updatedEntries = await riskService.refreshTCCEntriesOnly()
        if updatedEntries != existing.tccEntries {
            riskReport = RiskScanReport(
                score: existing.score,
                baselines: existing.baselines,
                findings: existing.findings,
                tccEntries: updatedEntries,
                dbStatus: existing.dbStatus,
                scannedAt: existing.scannedAt
            )
        }
    }

    func revokeSelectedTCCPermissions(_ items: [(client: String, services: [String])]) async {
        guard !isModifyingTCC, !items.isEmpty else { return }
        isModifyingTCC = true
        let res = await riskService.revokeInstalledTCCPermissions(items: items)
        isModifyingTCC = false

        await refreshTCCAuditOnly()
        logStore.append(
            module: L10n.t("nav.risk"),
            action: "Revoke TCC Permissions",
            target: "\(items.count) app(s) · \(res.succeeded) revoked",
            bytesFreed: 0,
            succeeded: res.succeeded > 0
        )

        if let err = res.errorNote, res.succeeded == 0 {
            showToast(err, isError: true)
        } else {
            showToast(L10n.fmt("risk.tcc.revokeDoneToast", res.succeeded))
        }
    }

    func resetTCCCategory(service: String, displayTitle: String) async {
        guard !isModifyingTCC else { return }
        isModifyingTCC = true
        let res = await riskService.resetTCCCategory(service: service)
        isModifyingTCC = false

        await refreshTCCAuditOnly()
        logStore.append(
            module: L10n.t("nav.risk"),
            action: "Reset TCC Category",
            target: "\(displayTitle) (\(service))",
            bytesFreed: 0,
            succeeded: res.ok
        )

        if res.ok {
            showToast(L10n.fmt("risk.tcc.resetCategoryDone", displayTitle))
        } else {
            showToast(res.errorNote ?? "Reset failed", isError: true)
        }
    }

    // MARK: - Large Files Actions

    func startLargeFileScan(folder: URL? = nil, threshold: LargeFileThreshold? = nil) {
        if let folder { largeFileFolder = folder }
        if let threshold { largeFileThreshold = threshold }
        largeFileScanTask?.cancel()
        isScanningLargeFiles = true
        largeFileProgress = LargeFileProgress(scannedCount: 0, foundCount: 0, foundBytes: 0)

        let target = largeFileFolder
        let minBytes = largeFileThreshold.rawValue
        let exclusions = exclusionPaths

        largeFileScanTask = Task {
            let found = await largeFileService.scan(folder: target, minSizeBytes: minBytes, exclusions: exclusions) { prog in
                await MainActor.run {
                    self.largeFileProgress = prog
                }
            }
            if !Task.isCancelled {
                self.largeFiles = found
                self.isScanningLargeFiles = false
                self.largeFileProgress = nil
                self.saveWorkspaceScanCache()
                self.markSectionCompleted(.cleaner)
            }
        }
    }

    func stopLargeFileScan() {
        largeFileScanTask?.cancel()
        isScanningLargeFiles = false
        largeFileProgress = nil
    }

    func toggleLargeFileSelection(id: String) {
        guard let idx = largeFiles.firstIndex(where: { $0.id == id }) else { return }
        largeFiles[idx].isSelected.toggle()
    }

    func setLargeFilesSelection(ids: Set<String>, selected: Bool) {
        for idx in largeFiles.indices where ids.contains(largeFiles[idx].id) {
            largeFiles[idx].isSelected = selected
        }
    }

    func trashSelectedLargeFiles() async {
        guard ensureSignedInOrPrompt() else { return }
        guard !isCleaningLargeFiles else { return }
        let selected = largeFiles.filter(\.isSelected)
        guard !selected.isEmpty else { return }
        isCleaningLargeFiles = true

        let res = await largeFileService.trashSelected(items: selected, exclusions: exclusionPaths)
        for item in res.details.prefix(100) {
            logStore.append(
                module: "largeFiles",
                action: item.ok ? "Trash" : "Failed",
                target: item.path,
                bytesFreed: item.size,
                succeeded: item.ok,
                note: item.err ?? ""
            )
        }
        isCleaningLargeFiles = false
        if res.freedBytes > 0 {
            lastFreedBytesForShare = res.freedBytes
        }
        showToast("Moved \(res.trashed) large files to Trash · Freed \(ByteFormatter.string(res.freedBytes))" + (res.failed > 0 ? " (\(res.failed) failed)" : ""))
        let trashedSet = Set(res.details.filter(\.ok).map(\.path))
        largeFiles.removeAll { trashedSet.contains($0.id) }
        saveWorkspaceScanCache()
        await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
    }

    // MARK: - App Uninstaller Actions

    func scanInstalledApps() async {
        guard !isScanningApps else { return }
        isScanningApps = true
        let apps = await uninstallerService.fetchInstalledAppsFast()
        installedApps = apps
        isScanningApps = false

        if let current = selectedUninstallApp,
           let refreshed = apps.first(where: { $0.id == current.id }) {
            await selectAppForUninstall(refreshed)
        } else if let first = apps.first {
            await selectAppForUninstall(first)
        } else {
            selectedUninstallApp = nil
            appArtifacts = []
        }

        // Phase 2: Backfill any Spotlight-missing app sizes concurrently in the background
        if apps.contains(where: { $0.bundleSize < 0 }) {
            Task { [weak self] in
                guard let self else { return }
                let sizes = await self.uninstallerService.computeBundleSizes(for: apps)
                guard !sizes.isEmpty else { return }
                for idx in self.installedApps.indices {
                    if let sz = sizes[self.installedApps[idx].id] {
                        self.installedApps[idx].bundleSize = sz
                    }
                }
                if let sel = self.selectedUninstallApp, let sz = sizes[sel.id] {
                    self.selectedUninstallApp?.bundleSize = sz
                }
            }
        }
    }

    func selectAppForUninstall(_ app: InstalledAppInfo) async {
        selectedUninstallApp = app
        appArtifacts = []
        isScanningAppArtifacts = true
        let found = await uninstallerService.scanRelatedArtifacts(for: app, exclusions: exclusionPaths)
        if selectedUninstallApp?.id == app.id {
            appArtifacts = found
        }
        isScanningAppArtifacts = false
    }

    func toggleAppArtifact(id: String) {
        guard let idx = appArtifacts.firstIndex(where: { $0.id == id }) else { return }
        appArtifacts[idx].isSelected.toggle()
    }

    func setAllAppArtifactsSelected(_ selected: Bool) {
        for idx in appArtifacts.indices {
            appArtifacts[idx].isSelected = selected
        }
    }

    func uninstallSelectedAppArtifacts() async {
        guard ensureSignedInOrPrompt() else { return }
        guard let app = selectedUninstallApp, !isUninstallingApp else { return }
        let selected = appArtifacts.filter(\.isSelected)
        guard !selected.isEmpty else { return }
        isUninstallingApp = true

        let res = await uninstallerService.trashArtifacts(app: app, artifacts: selected, exclusions: exclusionPaths)
        for item in res.details {
            logStore.append(
                module: "uninstaller",
                action: item.ok ? "Uninstall" : "Failed",
                target: item.path,
                bytesFreed: item.size,
                succeeded: item.ok,
                note: item.err ?? app.name
            )
        }
        isUninstallingApp = false
        if res.trashed == 0 && res.failed > 0 {
            let firstErr = res.details.first(where: { !$0.ok })?.err ?? ""
            showToast(
                firstErr.isEmpty
                    ? "Failed to uninstall \(app.name) (\(res.failed) item(s) could not be moved to Trash)"
                    : "\(app.name): \(firstErr)",
                isError: true
            )
        } else {
            showToast(
                "Moved \(res.trashed) items of \(app.name) to Trash · Freed \(ByteFormatter.string(res.freedBytes))" + (res.failed > 0 ? " (\(res.failed) skipped)" : ""),
                isError: res.failed > 0
            )
        }
        await scanInstalledApps()
        await sampleTelemetryOnce(includeProcesses: false)
    }

    // MARK: - Duplicate Files Actions

    func startDuplicateScan(folder: URL? = nil) {
        if let folder { duplicateFolder = folder }
        duplicateScanTask?.cancel()
        isScanningDuplicates = true
        duplicateProgress = DuplicateProgressInfo(phase: L10n.t("dup.phasePrepare"), scannedFiles: 0, candidateFiles: 0, hashedFiles: 0)
        let target = duplicateFolder

        duplicateScanTask = Task {
            let groups = await duplicateService.scan(folder: target, minSizeBytes: 1024) { info in
                await MainActor.run {
                    self.duplicateProgress = info
                }
            }
            if !Task.isCancelled {
                self.duplicateGroups = groups
                self.isScanningDuplicates = false
                self.duplicateProgress = nil
                self.saveWorkspaceScanCache()
                self.markSectionCompleted(.cleaner)
            }
        }
    }

    func stopDuplicateScan() {
        duplicateScanTask?.cancel()
        isScanningDuplicates = false
        duplicateProgress = nil
    }

    func setDuplicateKeeper(groupID: String, fileID: String) {
        guard let gIdx = duplicateGroups.firstIndex(where: { $0.id == groupID }) else { return }
        for fIdx in duplicateGroups[gIdx].files.indices {
            let isKeeper = duplicateGroups[gIdx].files[fIdx].id == fileID
            duplicateGroups[gIdx].files[fIdx].isKeeper = isKeeper
            duplicateGroups[gIdx].files[fIdx].isSelectedForRemoval = !isKeeper
        }
    }

    func toggleDuplicateSelection(groupID: String, fileID: String) {
        guard let gIdx = duplicateGroups.firstIndex(where: { $0.id == groupID }),
              let fIdx = duplicateGroups[gIdx].files.firstIndex(where: { $0.id == fileID }) else { return }
        if duplicateGroups[gIdx].files[fIdx].isKeeper { return }
        duplicateGroups[gIdx].files[fIdx].isSelectedForRemoval.toggle()
    }

    func trashSelectedDuplicates() async {
        guard ensureSignedInOrPrompt() else { return }
        guard !isCleaningDuplicates else { return }
        isCleaningDuplicates = true
        let result = await duplicateService.trashSelected(groups: duplicateGroups, exclusions: exclusionPaths)
        for path in result.paths.prefix(100) {
            logStore.append(
                module: "duplicates",
                action: "Trash Copy",
                target: path,
                bytesFreed: 0,
                succeeded: true
            )
        }
        if result.trashed > 0 {
            logStore.append(
                module: "duplicates",
                action: "Dedup Summary",
                target: duplicateFolder.path,
                bytesFreed: result.freedBytes,
                succeeded: true,
                note: "\(result.trashed) copies moved to Trash"
            )
        }
        isCleaningDuplicates = false
        if result.freedBytes > 0 {
            lastFreedBytesForShare = result.freedBytes
        }
        let trashedDupPaths = Set(result.paths)
        if !trashedDupPaths.isEmpty {
            for idx in duplicateGroups.indices {
                duplicateGroups[idx].files.removeAll { trashedDupPaths.contains($0.url.path) }
            }
            duplicateGroups.removeAll { $0.files.count < 2 }
        }
        saveWorkspaceScanCache()
        showToast("Moved \(result.trashed) duplicate copies to Trash · Freed \(ByteFormatter.string(result.freedBytes))")
        await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
    }

    // MARK: - Similar Photos Actions

    func startSimilarPhotoScan(folder: URL? = nil, sensitivity: SimilarPhotoSensitivity? = nil) {
        if let folder { similarPhotoFolder = folder.standardizedFileURL }
        if let sensitivity { similarPhotoSensitivity = sensitivity }

        similarPhotoScanTask?.cancel()
        isScanningSimilarPhotos = true
        similarPhotoProgress = SimilarPhotoProgress(
            phase: L10n.t("sim.phaseDiscover"),
            scannedFiles: 0,
            analyzedPhotos: 0,
            totalPhotos: 0,
            groupsFound: 0
        )

        let target = similarPhotoFolder
        let level = similarPhotoSensitivity
        let exclusions = exclusionPaths

        similarPhotoScanTask = Task { [weak self] in
            guard let self else { return }
            let result = await self.similarPhotoService.scan(
                folder: target,
                sensitivity: level,
                exclusions: exclusions
            ) { prog in
                await MainActor.run { [weak self] in
                    self?.similarPhotoProgress = prog
                }
            }
            if !Task.isCancelled {
                self.similarPhotoGroups = result.groups
                self.similarPhotoScannedCount = result.scannedPhotoCount
                self.similarPhotoTruncated = result.truncatedAtLimit
                self.isScanningSimilarPhotos = false
                self.similarPhotoProgress = nil
                self.saveWorkspaceScanCache()
                self.markSectionCompleted(.cleaner)
            }
        }
    }

    func stopSimilarPhotoScan() {
        similarPhotoScanTask?.cancel()
        similarPhotoScanTask = nil
        isScanningSimilarPhotos = false
        similarPhotoProgress = nil
    }

    func setSimilarPhotoKeeper(groupID: String, photoID: String) {
        guard let gIdx = similarPhotoGroups.firstIndex(where: { $0.id == groupID }) else { return }
        for pIdx in similarPhotoGroups[gIdx].photos.indices {
            let isKeeper = similarPhotoGroups[gIdx].photos[pIdx].id == photoID
            similarPhotoGroups[gIdx].photos[pIdx].isBestKeeper = isKeeper
            similarPhotoGroups[gIdx].photos[pIdx].isSelectedForRemoval = !isKeeper
        }
    }

    func toggleSimilarPhotoSelection(groupID: String, photoID: String) {
        guard let gIdx = similarPhotoGroups.firstIndex(where: { $0.id == groupID }),
              let pIdx = similarPhotoGroups[gIdx].photos.firstIndex(where: { $0.id == photoID }) else { return }
        if similarPhotoGroups[gIdx].photos[pIdx].isBestKeeper { return }
        similarPhotoGroups[gIdx].photos[pIdx].isSelectedForRemoval.toggle()
    }

    func setSimilarPhotoGroupSelection(groupID: String, selected: Bool) {
        guard let gIdx = similarPhotoGroups.firstIndex(where: { $0.id == groupID }) else { return }
        for pIdx in similarPhotoGroups[gIdx].photos.indices {
            if similarPhotoGroups[gIdx].photos[pIdx].isBestKeeper { continue }
            similarPhotoGroups[gIdx].photos[pIdx].isSelectedForRemoval = selected
        }
    }

    func trashSelectedSimilarPhotos() async {
        guard ensureSignedInOrPrompt() else { return }
        guard !isCleaningSimilarPhotos else { return }
        let selectedCount = selectedSimilarPhotosCount
        guard selectedCount > 0 else { return }
        isCleaningSimilarPhotos = true

        let res = await similarPhotoService.trashSelected(groups: similarPhotoGroups, exclusions: exclusionPaths)
        for item in res.details.prefix(100) {
            logStore.append(
                module: "similarPhotos",
                action: item.ok ? "Trash Similar Photo" : "Failed",
                target: item.path,
                bytesFreed: item.ok ? item.size : 0,
                succeeded: item.ok,
                note: item.err ?? ""
            )
        }
        isCleaningSimilarPhotos = false
        if res.freedBytes > 0 {
            lastFreedBytesForShare = res.freedBytes
        }

        let trashedPaths = Set(res.details.filter(\.ok).map(\.path))
        if !trashedPaths.isEmpty {
            for idx in similarPhotoGroups.indices {
                similarPhotoGroups[idx].photos.removeAll { trashedPaths.contains($0.id) }
            }
            similarPhotoGroups.removeAll { $0.photos.count < 2 }
        }

        saveWorkspaceScanCache()
        showToast(L10n.fmt("sim.trashDoneToast", res.trashed, ByteFormatter.string(res.freedBytes)))
        await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: true)
    }

    // MARK: - AI Assistant & "能不能删" Actions

    func askAI(target: AIAskTarget) {
        Task {
            guard await ensureAIAccessOrPromptAsync() else { return }
            self.aiAskTarget = target
            self.aiAskAnswer = nil
            self.isAIAskLoading = true
            let cfg = self.effectiveAIConfig
            let answer = await self.aiService.askAboutTarget(target, config: cfg)
            self.aiAskAnswer = answer
            self.isAIAskLoading = false
        }
    }

    func continueAskInAssistant() {
        guard let target = aiAskTarget, let answer = aiAskAnswer else { return }
        let userQ = "\(target.title)" + (target.path.map { " (\($0))" } ?? "") + " — \(target.kind.questionPhrase)"
        aiMessages.append(AIChatMessage(isUser: true, content: userQ))
        aiMessages.append(AIChatMessage(isUser: false, content: answer.fullText))
        aiAskTarget = nil
        selectedSection = .aiAssistant
    }

    func sendAIChatMessage(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isAIChatLoading else { return }
        guard await ensureAIAccessOrPromptAsync() else { return }
        let historySnapshot = aiMessages
        aiMessages.append(AIChatMessage(isUser: true, content: trimmed))
        isAIChatLoading = true

        // Ensure headline RAM/CPU and top-10 process lists are fresh for this prompt
        await sampleTelemetryOnce(includeProcesses: true, forceDiskCapacity: false)
        let summary = buildSystemSummaryForAI()
        let result = await aiService.sendChatWithTools(
            history: historySnapshot,
            userText: trimmed,
            systemSummary: summary,
            config: effectiveAIConfig,
            allowDiskScan: allowAIDiskScanTools,
            executor: self
        )
        switch result {
        case .success(let reply):
            aiMessages.append(AIChatMessage(isUser: false, content: reply))
        case .failure(let err):
            let code = (err as NSError).code
            if code == 401 {
                signOutCloudAccount()
                showAIConfigSheet = true
            } else if code == 402 {
                cloudAccount?.trialRemaining = 0
                cloudAccount?.creditBalance = 0
                showAIConfigSheet = true
            }
            aiMessages.append(AIChatMessage(isUser: false, content: "⚠️ \(err.localizedDescription)"))
            showToast(err.localizedDescription, isError: true)
        }
        isAIChatLoading = false
    }

    func clearAIChat() {
        aiMessages.removeAll()
    }

    // MARK: - PopMac Cloud AI Membership & Redemption Actions

    var isLifetimeMember: Bool {
        cloudAccount?.isLifetimeMember == true
    }

    var canUseAIFeatures: Bool {
        guard let acc = cloudAccount else { return false }
        return acc.isLifetimeMember || acc.trialRemaining > 0
    }

    /// Unified async AI gate called before every AI action (single ask, batch analysis, log summary, chat).
    /// Always checks live server membership state first when the user is signed in and not yet marked as Lifetime Member,
    /// so upgrades completed in the browser take effect immediately without manual refresh.
    @discardableResult
    func ensureAIAccessOrPromptAsync() async -> Bool {
        if cloudAccount == nil, let token = PopMacCloudKeychain.loadToken(), !token.isEmpty {
            await refreshCloudAccount(notifyOnUpgrade: true)
        } else if let acc = cloudAccount, !acc.isLifetimeMember {
            await refreshCloudAccount(notifyOnUpgrade: true)
        }

        guard let acc = cloudAccount else {
            inspectingJunkCategory = nil
            showAIConfigSheet = true
            return false
        }
        if acc.isLifetimeMember || acc.trialRemaining > 0 {
            return true
        }
        inspectingJunkCategory = nil
        showAIConfigSheet = true
        return false
    }

    /// Synchronous fallback gate (prefers `ensureAIAccessOrPromptAsync()` for live membership sensing).
    @discardableResult
    func ensureAIAccessOrPrompt() -> Bool {
        guard let acc = cloudAccount else {
            inspectingJunkCategory = nil
            showAIConfigSheet = true
            return false
        }
        if acc.isLifetimeMember || acc.trialRemaining > 0 {
            return true
        }
        inspectingJunkCategory = nil
        showAIConfigSheet = true
        return false
    }

    /// Only Lifetime Members may use custom AI providers (DeepSeek / Qwen / OpenAI / GLM / Ollama / Custom).
    /// Non-members are always routed through PopMac Cloud (2 free trials).
    var effectiveAIConfig: AIConfig {
        if isLifetimeMember {
            return aiConfig
        }
        var cloud = aiConfig
        cloud.provider = .popmacCloud
        cloud.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
        cloud.model = AIProviderPreset.popmacCloud.defaultModel
        cloud.apiKey = PopMacCloudKeychain.loadToken() ?? ""
        return cloud
    }

    private func enforceMembershipProviderGuard() {
        if !isLifetimeMember && aiConfig.provider != .popmacCloud {
            aiConfig.provider = .popmacCloud
            aiConfig.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
            aiConfig.model = AIProviderPreset.popmacCloud.defaultModel
            aiConfig.apiKey = PopMacCloudKeychain.loadToken() ?? ""
        }
    }

    /// Standard desktop OAuth-style login: opens popmac.app/auth/desktop in default browser
    /// and completes login automatically via either `popmac://auth/callback` deep link or 2s polling.
    func startBrowserCloudLogin() async {
        guard !isCloudAuthBusy else { return }
        browserLoginTask?.cancel()
        isCloudAuthBusy = true
        cloudStatusMessage = L10n.t("cloud.openingBrowserMsg")

        let startRes = await cloudService.startDesktopAuth()
        isCloudAuthBusy = false

        switch startRes {
        case .failure(let err):
            isWaitingBrowserLogin = false
            cloudStatusMessage = err.localizedDescription
            showToast(err.localizedDescription, isError: true)
            return
        case .success(let info):
            pendingBrowserAuthState = info.state
            pendingBrowserAuthURL = info.authURL
            isWaitingBrowserLogin = true
            cloudStatusMessage = L10n.t("cloud.browserOpenedMsg")
            _ = NSWorkspace.shared.open(info.authURL)

            browserLoginTask = Task { [weak self] in
                guard let self else { return }
                let deadline = Date().addingTimeInterval(300) // 5 minutes
                while !Task.isCancelled && Date() < deadline {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    if Task.isCancelled { return }
                    guard self.pendingBrowserAuthState == info.state else { return }
                    let finished = await self.pollDesktopAuthOnce(state: info.state)
                    if finished { return }
                }
                if !Task.isCancelled && self.pendingBrowserAuthState == info.state {
                    self.isWaitingBrowserLogin = false
                    self.pendingBrowserAuthState = nil
                    self.cloudStatusMessage = L10n.t("cloud.authTimeoutMsg")
                }
            }
        }
    }

    func reopenBrowserAuthPage() {
        if let url = pendingBrowserAuthURL {
            _ = NSWorkspace.shared.open(url)
        }
    }

    func cancelBrowserCloudLogin() {
        browserLoginTask?.cancel()
        browserLoginTask = nil
        pendingBrowserAuthState = nil
        pendingBrowserAuthURL = nil
        isWaitingBrowserLogin = false
        cloudStatusMessage = nil
    }

    func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "popmac" else { return }
        NSApp.activate(ignoringOtherApps: true)

        let host = url.host?.lowercased() ?? ""
        if host == "auth",
           let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let state = comps.queryItems?.first(where: { $0.name == "state" })?.value,
           !state.isEmpty {
            Task {
                _ = await self.pollDesktopAuthOnce(state: state)
            }
        }
    }

    @discardableResult
    private func pollDesktopAuthOnce(state: String) async -> Bool {
        let res = await cloudService.pollDesktopAuth(state: state)
        switch res {
        case .success(.approved(let token, let account)):
            browserLoginTask?.cancel()
            browserLoginTask = nil
            pendingBrowserAuthState = nil
            pendingBrowserAuthURL = nil
            isWaitingBrowserLogin = false

            PopMacCloudKeychain.saveToken(token)
            cloudAccount = account
            aiConfig.provider = .popmacCloud
            aiConfig.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
            aiConfig.model = AIProviderPreset.popmacCloud.defaultModel
            aiConfig.apiKey = token

            let msg = account.isLifetimeMember
                ? L10n.fmt("cloud.signedInMemberFmt", account.email)
                : L10n.fmt("cloud.signedInTrialFmt", account.email, account.trialRemaining)
            cloudStatusMessage = msg
            showToast(msg)
            NSApp.activate(ignoringOtherApps: true)
            return true
        case .success(.expired):
            browserLoginTask?.cancel()
            pendingBrowserAuthState = nil
            isWaitingBrowserLogin = false
            cloudStatusMessage = L10n.t("cloud.authExpiredMsg")
            return true
        case .success(.consumed):
            if cloudAccount != nil {
                browserLoginTask?.cancel()
                isWaitingBrowserLogin = false
                return true
            }
            return false
        case .success(.pending), .failure:
            return false
        }
    }

    func sendCloudOTP(email: String) async -> Bool {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else {
            cloudStatusMessage = L10n.t("cloud.enterEmailMsg")
            return false
        }
        isCloudAuthBusy = true
        cloudStatusMessage = nil
        let res = await cloudService.sendOTPCode(email: clean)
        isCloudAuthBusy = false
        switch res {
        case .success(let msg):
            cloudStatusMessage = msg
            showToast(msg)
            return true
        case .failure(let err):
            cloudStatusMessage = err.localizedDescription
            showToast(err.localizedDescription, isError: true)
            return false
        }
    }

    func verifyCloudOTP(email: String, code: String) async -> Bool {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        isCloudAuthBusy = true
        cloudStatusMessage = nil
        let res = await cloudService.verifyOTPCode(email: cleanEmail, code: cleanCode)
        isCloudAuthBusy = false
        switch res {
        case .success(let data):
            PopMacCloudKeychain.saveToken(data.token)
            cloudAccount = data.account
            aiConfig.provider = .popmacCloud
            aiConfig.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
            aiConfig.model = AIProviderPreset.popmacCloud.defaultModel
            aiConfig.apiKey = data.token
            let msg: String
            if data.account.isLifetimeMember {
                msg = L10n.t("cloud.loginMemberOk")
            } else if data.bonusGranted > 0 {
                msg = L10n.fmt("cloud.loginTrialGrantedFmt", data.bonusGranted)
            } else {
                msg = L10n.fmt("cloud.loginTrialLeftFmt", data.account.trialRemaining)
            }
            cloudStatusMessage = msg
            showToast(msg)
            return true
        case .failure(let err):
            cloudStatusMessage = err.localizedDescription
            showToast(err.localizedDescription, isError: true)
            return false
        }
    }

    func refreshCloudAccount(notifyOnUpgrade: Bool = false) async {
        guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else {
            cloudAccount = nil
            return
        }
        if aiConfig.provider == .popmacCloud {
            aiConfig.apiKey = token
        }
        let wasMember = cloudAccount?.isLifetimeMember == true
        isSyncingMembership = true
        defer { isSyncingMembership = false }

        let res = await cloudService.fetchAccount(token: token)
        switch res {
        case .success(let account):
            cloudAccount = account
            if account.deviceWarning {
                if account.deviceCount > 0 && account.deviceLimit > 0 {
                    deviceWarningMessage = L10n.fmt("cloud.deviceWarningFmt", account.deviceCount, account.deviceLimit)
                } else {
                    deviceWarningMessage = account.deviceWarningMessage
                }
                deviceWarningCount = account.deviceCount
                deviceWarningLimit = account.deviceLimit
            } else {
                deviceWarningMessage = nil
            }
            enforceMembershipProviderGuard()
            if !wasMember && account.isLifetimeMember {
                membershipWatchTask?.cancel()
                membershipWatchTask = nil
                if notifyOnUpgrade {
                    showToast(L10n.t("cloud.memberActivatedToast"))
                }
            }
        case .failure(let err):
            if (err as NSError).code == 401 {
                PopMacCloudKeychain.clearToken()
                cloudAccount = nil
                enforceMembershipProviderGuard()
            }
        }
    }

    /// Starts a lightweight background watcher (4s interval, up to 5 min) right after opening checkout
    /// so PopMac automatically senses Lifetime Pro activation even if the user keeps working.
    func startMembershipUpgradeWatcher() {
        guard !isLifetimeMember, let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else { return }
        membershipWatchTask?.cancel()
        membershipWatchTask = Task { [weak self] in
            for _ in 0..<75 {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if Task.isCancelled { return }
                guard let self else { return }
                if self.isLifetimeMember || PopMacCloudKeychain.loadToken() == nil { return }
                await self.refreshCloudAccount(notifyOnUpgrade: true)
                if self.isLifetimeMember { return }
            }
        }
    }

    func redeemCloudCode(_ rawCode: String) async -> Bool {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else {
            showToast(L10n.t("cloud.enterCodeMsg"), isError: true)
            return false
        }
        guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else {
            showToast(L10n.t("cloud.signInFirstMsg"), isError: true)
            return false
        }
        isRedeemingCode = true
        let res = await cloudService.redeemCode(code, token: token)
        isRedeemingCode = false
        switch res {
        case .success(let info):
            cloudAccount?.isLifetimeMember = true
            cloudAccount?.trialRemaining = 0
            cloudAccount?.creditBalance = info.balanceAfter
            cloudStatusMessage = info.message
            logStore.append(
                module: "Cloud AI",
                action: "Redeem Code",
                target: "\(code) (Lifetime Member Unlocked)",
                succeeded: true
            )
            showToast(info.message)
            Task { await refreshCloudAccount() }
            return true
        case .failure(let err):
            cloudStatusMessage = err.localizedDescription
            showToast(err.localizedDescription, isError: true)
            return false
        }
    }

    func signOutCloudAccount() {
        PopMacCloudKeychain.clearToken()
        cloudAccount = nil
        cloudStatusMessage = nil
        deviceWarningMessage = nil
        showDeviceWarningAlert = false
        aiConfig.provider = .popmacCloud
        aiConfig.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
        aiConfig.model = AIProviderPreset.popmacCloud.defaultModel
        aiConfig.apiKey = ""
        showToast(L10n.t("cloud.signedOutMsg"))
    }

    func openCloudPricingPage() {
        _ = NSWorkspace.shared.open(PopMacCloudService.pricingURL)
        startMembershipUpgradeWatcher()
    }

    func openMemberCenterWeb() {
        _ = NSWorkspace.shared.open(PopMacCloudService.memberCenterURL)
    }

    /// Requires a signed-in PopMac account before running cleanup, uninstall, or share-poster actions.
    /// Scanning and monitoring remain completely free without login.
    @discardableResult
    func ensureSignedInOrPrompt(reasonKey: String = "cloud.loginRequiredClean") -> Bool {
        guard cloudAccount != nil else {
            inspectingJunkCategory = nil
            showToast(L10n.t(reasonKey), isError: false)
            showAIConfigSheet = true
            return false
        }
        return true
    }

    func openShareCenter(freedBytes: Int64? = nil) {
        guard ensureSignedInOrPrompt(reasonKey: "cloud.loginRequiredShare") else { return }
        if let freedBytes, freedBytes > 0 {
            lastFreedBytesForShare = freedBytes
        } else if lastFreedBytesForShare == 0 && logStore.totalBytesFreed > 0 {
            lastFreedBytesForShare = logStore.totalBytesFreed
        }
        showMemberShareSheet = true
        Task { await refreshReferralSummary() }
    }

    func refreshReferralSummary() async {
        guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else {
            referralSummary = nil
            return
        }
        isLoadingReferral = true
        let res = await cloudService.fetchReferralSummary(token: token)
        isLoadingReferral = false
        if case .success(let summary) = res {
            referralSummary = summary
        }
    }

    func saveCustomReferralCode(_ rawCode: String) async {
        guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else { return }
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        isSavingReferral = true
        let res = await cloudService.updateReferralCode(code, token: token)
        isSavingReferral = false
        switch res {
        case .success(let updated):
            if var cur = referralSummary {
                cur.referralCode = updated.referralCode
                cur.shareUrl = updated.shareUrl
                referralSummary = cur
            }
            showToast(L10n.fmt("share.codeSavedToast", updated.referralCode))
        case .failure(let err):
            showToast(err.localizedDescription, isError: true)
        }
    }

    func submitReferralWithdrawal(method: PopMacPayoutMethod, account: String, accountName: String) async -> Bool {
        guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else { return false }
        let acc = account.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !acc.isEmpty else {
            showToast(L10n.t("share.payout.enterAccountErr"), isError: true)
            return false
        }
        if method == .alipay && name.isEmpty {
            showToast(L10n.t("share.payout.enterNameErr"), isError: true)
            return false
        }
        isSavingReferral = true
        let res = await cloudService.requestReferralWithdrawal(
            method: method,
            account: acc,
            accountName: name,
            token: token
        )
        isSavingReferral = false
        switch res {
        case .success(let amountCents):
            let usd = String(format: "$%.2f", Double(amountCents) / 100.0)
            showToast(L10n.fmt("share.payout.submittedToast", usd))
            await refreshReferralSummary()
            return true
        case .failure(let err):
            showToast(err.localizedDescription, isError: true)
            return false
        }
    }

    @discardableResult
    func bindFriendReferralCode(_ rawCode: String) async -> Bool {
        guard let token = PopMacCloudKeychain.loadToken(), !token.isEmpty else { return false }
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else { return false }
        isSavingReferral = true
        let res = await cloudService.bindReferralCode(code, token: token)
        isSavingReferral = false
        switch res {
        case .success(let trialRemaining):
            if cloudAccount?.isLifetimeMember == false {
                cloudAccount?.trialRemaining = trialRemaining
                cloudAccount?.creditBalance = trialRemaining
            }
            cloudAccount?.hasBoundReferrer = true
            cloudAccount?.canBindReferrer = false
            showToast(L10n.t("share.bindOkToast"))
            await refreshReferralSummary()
            return true
        case .failure(let err):
            showToast(err.localizedDescription, isError: true)
            return false
        }
    }

    func testAIConnection() async {
        isTestingAI = true
        aiTestResultText = nil
        let result = await aiService.testConnection(config: effectiveAIConfig)
        switch result {
        case .success(let msg):
            aiTestSucceeded = true
            aiTestResultText = msg
            showToast("AI connection verified")
        case .failure(let err):
            aiTestSucceeded = false
            aiTestResultText = err.localizedDescription
            showToast("AI connection failed", isError: true)
        }
        isTestingAI = false
    }

    func detectLocalOllamaModels() async {
        let models = await aiService.detectOllamaModels(baseURL: aiConfig.baseURL)
        detectedOllamaModels = models
        if let first = models.first {
            aiConfig.model = first
            showToast("Detected \(models.count) Ollama models · Selected \(first)")
        } else {
            showToast("No running local Ollama found on port 11434", isError: true)
        }
    }

    nonisolated static func formatTopProcessesSummary(
        from processes: [ProcessItem],
        limit: Int = 10
    ) -> (memory: String, cpu: String) {
        guard !processes.isEmpty else { return ("None", "None") }
        let topMem = processes
            .sorted { $0.memoryBytes > $1.memoryBytes }
            .prefix(limit)
            .map { "\($0.name) (PID \($0.pid), \(ByteFormatter.memoryString($0.memoryBytes)), CPU \(String(format: "%.1f", $0.cpuPercent))%)" }
            .joined(separator: "; ")
        let topCPU = processes
            .sorted { $0.cpuPercent > $1.cpuPercent }
            .prefix(limit)
            .map { "\($0.name) (PID \($0.pid), CPU \(String(format: "%.1f", $0.cpuPercent))%, \(ByteFormatter.memoryString($0.memoryBytes)))" }
            .joined(separator: "; ")
        return (topMem, topCPU)
    }

    private func buildSystemSummaryForAI() -> String {
        let t = telemetry
        let topJunk = junkCategories
            .filter { $0.totalSize > 0 }
            .sorted { $0.totalSize > $1.totalSize }
            .prefix(5)
            .map { "\($0.localizedTitle): \(ByteFormatter.string($0.totalSize)) (\($0.safety.localizedTitle))" }
            .joined(separator: "; ")
        let riskSummary = riskReport?.findings.prefix(5).map { "[\($0.severity.label)] \($0.title)" }.joined(separator: "; ") ?? "None"
        let procSummary = Self.formatTopProcessesSummary(from: processes, limit: 10)
        return """
        - Disk: Used \(ByteFormatter.string(t.diskUsedBytes)) / Total \(ByteFormatter.string(t.diskTotalBytes)), Available \(ByteFormatter.string(t.diskAvailableBytes))
        - Telemetry: CPU \(String(format: "%.1f", t.cpuTotalPercent))%, GPU(\(t.gpuModel)) \(String(format: "%.0f", t.gpuDevicePercent))%, RAM \(String(format: "%.1f", t.memoryPercent))% (\(ByteFormatter.memoryString(t.memoryUsedBytes))/\(ByteFormatter.memoryString(t.memoryTotalBytes)))
        - Top Memory Processes (10): \(procSummary.memory)
        - Top CPU Processes (10): \(procSummary.cpu)
        - Reclaimable Junk: \(ByteFormatter.string(totalJunkFoundBytes)) (Top: \(topJunk))
        - Listening Ports: \(listeningPortCount)
        - Startup Items: \(startupItems.count)
        - Security Audit (Score \(riskReport?.score ?? 100)): \(riskSummary)
        """
    }

    // MARK: - Toast Helper

    func showToast(_ message: String, isError: Bool = false) {
        toastMessage = message
        toastIsError = isError
        Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            if self.toastMessage == message {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.toastMessage = nil
                }
            }
        }
    }
}

// MARK: - Read-Only AI Tool Executor (NO read_file, NO shell, NO write tools)

extension AppViewModel: PopMacReadOnlyToolExecutor {
    func executeReadOnlyTool(_ call: AIToolCallRequest, allowDiskScan: Bool) async -> AIToolCallResult {
        guard let tool = PopMacReadOnlyTool(rawValue: call.name) else {
            return .error(
                call: call,
                code: "tool_not_allowed",
                message: "Tool '\(call.name)' is not in PopMac's read-only allowlist."
            )
        }
        if tool.requiresDiskScan && !allowDiskScan {
            return .error(
                call: call,
                code: "disk_scan_disabled",
                message: "Local metadata scan tools are disabled in Settings."
            )
        }

        let args = call.parsedArguments
        let rescan = (args["rescan"] as? Bool) ?? false

        switch tool {
        case .getSystemHealth:
            await sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: false)
            let t = telemetry
            let payload: [String: Any] = [
                "cpuPercent": round(t.cpuTotalPercent * 10) / 10,
                "gpuPercent": round(t.gpuDevicePercent * 10) / 10,
                "gpuModel": t.gpuModel,
                "memoryPercent": round(t.memoryPercent * 10) / 10,
                "memoryUsedMB": t.memoryUsedBytes / (1024 * 1024),
                "memoryTotalMB": t.memoryTotalBytes / (1024 * 1024),
                "diskUsedGB": round(Double(t.diskUsedBytes) / 1_000_000_000.0 * 10) / 10,
                "diskAvailableGB": round(Double(t.diskAvailableBytes) / 1_000_000_000.0 * 10) / 10,
                "diskTotalGB": round(Double(t.diskTotalBytes) / 1_000_000_000.0 * 10) / 10
            ]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .getTopProcesses:
            let sortBy = (args["sortBy"] as? String)?.lowercased() == "cpu" ? "cpu" : "memory"
            let rawLimit = (args["limit"] as? Int) ?? 10
            let limit = min(15, max(1, rawLimit))
            await sampleTelemetryOnce(includeProcesses: true, forceDiskCapacity: false)
            let sorted = sortBy == "cpu"
                ? processes.sorted { $0.cpuPercent > $1.cpuPercent }
                : processes.sorted { $0.memoryBytes > $1.memoryBytes }
            let rows: [[String: Any]] = sorted.prefix(limit).map { proc in
                var entry: [String: Any] = [
                    "pid": proc.pid,
                    "name": proc.name,
                    "cpuPercent": round(proc.cpuPercent * 10) / 10,
                    "memoryMB": proc.memoryBytes / (1024 * 1024),
                    "isSystemProtected": proc.isSystemProtected
                ]
                if let bundle = proc.appBundlePath {
                    entry["appName"] = (bundle as NSString).lastPathComponent
                }
                return entry
            }
            let payload: [String: Any] = ["sortBy": sortBy, "count": rows.count, "processes": rows]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .listListeningPorts:
            let rawLimit = (args["limit"] as? Int) ?? 15
            let limit = min(20, max(1, rawLimit))
            if ports.isEmpty {
                await scanPorts(silent: true)
            }
            let listening = ports.filter(\.isListening)
            let rows: [[String: Any]] = listening.prefix(limit).map { p in
                [
                    "port": p.port,
                    "protocol": p.proto,
                    "processName": p.effectiveName,
                    "pid": p.pid,
                    "bindScope": p.isExposedAllInterfaces ? "all" : "local"
                ]
            }
            let payload: [String: Any] = ["totalListening": listening.count, "ports": rows]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .listStartupItems:
            let rawLimit = (args["limit"] as? Int) ?? 15
            let limit = min(20, max(1, rawLimit))
            if startupItems.isEmpty {
                await scanStartupItems()
            }
            let rows: [[String: Any]] = startupItems.prefix(limit).map { item in
                [
                    "label": item.label,
                    "title": item.effectiveTitle,
                    "scope": item.domain.rawValue,
                    "enabled": item.isEnabled,
                    "signatureStatus": item.codeSign.rawValue
                ]
            }
            let payload: [String: Any] = ["total": startupItems.count, "items": rows]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .getSecurityAudit:
            if rescan || riskReport == nil {
                await runRiskScan(forceRefresh: rescan, showFeedback: false)
            }
            let findings: [[String: Any]] = (riskReport?.findings ?? []).prefix(10).map { f in
                var entry: [String: Any] = [
                    "severity": f.severity.label,
                    "category": f.category,
                    "title": f.title
                ]
                if let target = f.targetPath, !target.isEmpty {
                    entry["redactedTarget"] = PopMacPrivacyRedactor.redactPath(target)
                }
                return entry
            }
            let payload: [String: Any] = [
                "score": riskReport?.score ?? 100,
                "findingCount": riskReport?.findings.count ?? 0,
                "findings": findings
            ]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .getJunkSummary:
            if rescan || junkCategories.isEmpty {
                await scanJunk()
            }
            let cats: [[String: Any]] = junkCategories
                .filter { $0.totalSize > 0 }
                .sorted { $0.totalSize > $1.totalSize }
                .prefix(10)
                .map { cat in
                    [
                        "title": cat.localizedTitle,
                        "sizeMB": cat.totalSize / (1024 * 1024),
                        "safety": cat.safety.rawValue,
                        "itemCount": cat.fileCount
                    ]
                }
            let payload: [String: Any] = [
                "totalReclaimableMB": totalJunkFoundBytes / (1024 * 1024),
                "categories": cats
            ]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .getLargeFilesSummary:
            let rawLimit = (args["limit"] as? Int) ?? 10
            let limit = min(10, max(1, rawLimit))
            if rescan || largeFiles.isEmpty {
                startLargeFileScan()
                await largeFileScanTask?.value
            }
            let iso = ISO8601DateFormatter()
            let sorted = largeFiles.sorted { $0.size > $1.size }
            let rows: [[String: Any]] = sorted.prefix(limit).map { file in
                let rawFolder = file.folderPath.isEmpty ? file.url.deletingLastPathComponent().path : file.folderPath
                let safeFolder = PopMacPrivacyRedactor.isSensitivePath(file.url.path)
                    ? PopMacPrivacyRedactor.redactedSensitivePath
                    : PopMacPrivacyRedactor.redactPath(rawFolder)
                let safeName = PopMacPrivacyRedactor.isSensitivePath(file.url.path)
                    ? PopMacPrivacyRedactor.redactedSensitivePath
                    : file.name
                var entry: [String: Any] = [
                    "name": safeName,
                    "folder": safeFolder,
                    "sizeMB": file.size / (1024 * 1024),
                    "category": file.category.rawValue
                ]
                if let modified = file.modifiedAt {
                    entry["modifiedDate"] = String(iso.string(from: modified).prefix(10))
                }
                return entry
            }
            let payload: [String: Any] = [
                "count": largeFiles.count,
                "totalMB": totalLargeFilesBytes / (1024 * 1024),
                "items": rows
            ]
            return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))

        case .getDuplicateOrPhotoSummary:
            let kind = (args["kind"] as? String)?.lowercased() == "similar_photos" ? "similar_photos" : "duplicates"
            if kind == "similar_photos" {
                if rescan || similarPhotoGroups.isEmpty {
                    startSimilarPhotoScan()
                    await similarPhotoScanTask?.value
                }
                let topGroups: [[String: Any]] = similarPhotoGroups
                    .sorted { $0.reclaimableBytes > $1.reclaimableBytes }
                    .prefix(5)
                    .map { group in
                        let ext = group.photos.first.map { $0.url.pathExtension.lowercased() } ?? ""
                        return [
                            "fileCount": group.photos.count,
                            "reclaimableMB": group.reclaimableBytes / (1024 * 1024),
                            "avgSimilarityPercent": group.averageSimilarityPercent,
                            "sampleExt": ext
                        ]
                    }
                let payload: [String: Any] = [
                    "kind": "similar_photos",
                    "groupCount": similarPhotoGroups.count,
                    "scannedPhotoCount": similarPhotoScannedCount,
                    "reclaimableMB": totalSimilarPhotoReclaimBytes / (1024 * 1024),
                    "topGroups": topGroups
                ]
                return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))
            } else {
                if rescan || duplicateGroups.isEmpty {
                    startDuplicateScan()
                    await duplicateScanTask?.value
                }
                let topGroups: [[String: Any]] = duplicateGroups
                    .sorted { $0.reclaimableBytes > $1.reclaimableBytes }
                    .prefix(5)
                    .map { group in
                        let ext = group.files.first.map { $0.url.pathExtension.lowercased() } ?? ""
                        return [
                            "fileCount": group.files.count,
                            "reclaimableMB": group.reclaimableBytes / (1024 * 1024),
                            "sampleExt": ext
                        ]
                    }
                let payload: [String: Any] = [
                    "kind": "duplicates",
                    "groupCount": duplicateGroups.count,
                    "reclaimableMB": totalDuplicateReclaimBytes / (1024 * 1024),
                    "topGroups": topGroups
                ]
                return AIToolCallResult(toolCallId: call.id, name: tool.rawValue, sanitizedJSON: PopMacPrivacyRedactor.encodeSanitized(payload))
            }
        }
    }
}
