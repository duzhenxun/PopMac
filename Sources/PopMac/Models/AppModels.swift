import Foundation
import SwiftUI

// MARK: - Navigation

enum NavSection: String, CaseIterable, Identifiable {
    case home
    case cleaner
    case risk
    case uninstaller
    case resources
    case logs
    case aiAssistant
    case settings

    var id: String { rawValue }

    var title: String {
        L10n.t("nav.\(rawValue)")
    }

    var systemImage: String {
        switch self {
        case .home: return "checkmark.seal.fill"
        case .cleaner: return "sparkles"
        case .uninstaller: return "shippingbox.fill"
        case .resources: return "waveform.path.ecg"
        case .risk: return "shield.lefthalf.filled"
        case .logs: return "list.clipboard.fill"
        case .aiAssistant: return "brain.head.profile"
        case .settings: return "gearshape.fill"
        }
    }
}

enum QuickCheckupStepState: Equatable {
    case idle
    case scanning
    case done
    case cancelled
}

enum StorageCleanupTab: String, CaseIterable, Identifiable {
    case junk
    case appJunk
    case largeFiles
    case duplicates
    case similarPhotos

    var id: String { rawValue }

    var title: String {
        L10n.t("cleaner.tab.\(rawValue)")
    }

    var systemImage: String {
        switch self {
        case .junk: return "sparkles"
        case .appJunk: return "square.grid.2x2.fill"
        case .largeFiles: return "tray.full.fill"
        case .duplicates: return "doc.on.doc.fill"
        case .similarPhotos: return "photo.stack.fill"
        }
    }
}

enum SecurityCenterTab: String, CaseIterable, Identifiable {
    case risk
    case privacy
    case ports
    case startup

    var id: String { rawValue }

    var title: String {
        L10n.t("security.tab.\(rawValue)")
    }

    var systemImage: String {
        switch self {
        case .risk: return "shield.lefthalf.filled"
        case .privacy: return "hand.raised.fill"
        case .ports: return "network"
        case .startup: return "bolt.fill"
        }
    }
}

// MARK: - Junk Cleaner

enum JunkGroup: String, CaseIterable, Identifiable {
    case system = "system"
    case software = "software"

    var id: String { rawValue }

    var localizedTitle: String {
        L10n.t("cleaner.group.\(rawValue)")
    }
}

enum SafetyTag: String, Sendable {
    case safe = "safe"
    case caution = "caution"
    case userData = "userData"

    var localizedTitle: String {
        L10n.t("safety.\(rawValue)")
    }

    var color: Color {
        switch self {
        case .safe: return PulseTheme.primaryDark
        case .caution: return PulseTheme.amber
        case .userData: return PulseTheme.coral
        }
    }

    var background: Color {
        switch self {
        case .safe: return PulseTheme.primaryTint
        case .caution: return PulseTheme.amberTint
        case .userData: return PulseTheme.coralTint
        }
    }
}

struct JunkItem: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let path: String
    let name: String
    let size: Int64
    let isDirectory: Bool
    var isSelected: Bool = true
}

struct JunkCategory: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let group: JunkGroup
    let icon: String
    let iconColor: Color
    let iconBg: Color
    let safety: SafetyTag
    let requiresFDA: Bool
    var isSelected: Bool
    var items: [JunkItem]
    var totalSize: Int64
    var accessDenied: Bool

    var fileCount: Int { items.count }
    var selectedItems: [JunkItem] { items.filter(\.isSelected) }
    var selectedSize: Int64 { selectedItems.reduce(0) { $0 + $1.size } }
    var selectedFileCount: Int { selectedItems.count }
    var isAllSelected: Bool { !items.isEmpty && selectedFileCount == items.count }
    var isPartiallySelected: Bool { !items.isEmpty && selectedFileCount > 0 && selectedFileCount < items.count }
    var localizedTitle: String {
        let key = "cat.\(id)"
        let val = L10n.t(key)
        return val == key ? title : val
    }
    var localizedSubtitle: String {
        let key = "cat.sub.\(id)"
        let val = L10n.t(key)
        return val == key ? subtitle : val
    }
}

struct PersistedJunkCategoryRecord: Codable, Sendable {
    let id: String
    let isSelected: Bool
    let items: [JunkItem]
    let accessDenied: Bool
}

// MARK: - Live Telemetry (CPU / GPU / Memory / Disk / Network)

struct TelemetryPoint: Identifiable, Sendable {
    let id = UUID()
    let timestamp: Date
    let cpuPercent: Double
    let gpuPercent: Double
    let memoryPercent: Double
    let diskReadMBps: Double
    let diskWriteMBps: Double
    let netDownBps: Double
    let netUpBps: Double
    var cpuPerCore: [Double] = []
}

struct TelemetrySnapshot: Sendable {
    var cpuTotalPercent: Double = 0
    var cpuUserPercent: Double = 0
    var cpuSystemPercent: Double = 0
    var cpuPerCore: [Double] = []
    var cpuEfficiencyCoreCount: Int = 0
    var cpuPerformanceCoreCount: Int = 0
    var cpuTemperature: Double? = nil

    var gpuModel: String = "Apple GPU"
    var gpuCoreCount: Int = 0
    var gpuDevicePercent: Double = 0
    var gpuRendererPercent: Double = 0
    var gpuTilerPercent: Double = 0
    var gpuInUseMemoryBytes: Int64 = 0
    var gpuAllocMemoryBytes: Int64 = 0
    var gpuAvailable: Bool = false

    var memoryUsedBytes: Int64 = 0
    var memoryTotalBytes: Int64 = 0
    var memoryActiveBytes: Int64 = 0
    var memoryWiredBytes: Int64 = 0
    var memoryCompressedBytes: Int64 = 0
    var memoryFreeBytes: Int64 = 0
    var swapUsedBytes: Int64 = 0
    var swapTotalBytes: Int64 = 0
    var memoryPressureLevel: Int = 1 // 1 normal, 2 warn, 4 critical

    var diskUsedBytes: Int64 = 0
    var diskTotalBytes: Int64 = 0
    var diskAvailableBytes: Int64 = 0
    var diskReadMBps: Double = 0
    var diskWriteMBps: Double = 0

    var netDownBps: Double = 0
    var netUpBps: Double = 0
    var activeInterface: String = "en0"

    var memoryPercent: Double {
        guard memoryTotalBytes > 0 else { return 0 }
        return min(100, max(0, Double(memoryUsedBytes) / Double(memoryTotalBytes) * 100))
    }

    var diskPercent: Double {
        guard diskTotalBytes > 0 else { return 0 }
        return min(100, max(0, Double(diskUsedBytes) / Double(diskTotalBytes) * 100))
    }

    var memoryPressureLabel: String {
        switch memoryPressureLevel {
        case 4...: return L10n.t("res.pressureHigh")
        case 2...3: return L10n.t("res.pressureWarn")
        default: return L10n.t("res.pressureNormal")
        }
    }
}

struct ProcessItem: Identifiable, Hashable, Sendable {
    let pid: Int32
    let name: String
    let executablePath: String
    let appBundlePath: String?
    let cpuPercent: Double
    let memoryBytes: Int64
    let isSystemProtected: Bool

    var id: Int32 { pid }
    var aiAnnotationKey: String { "\(name)|\(executablePath)" }
}

struct ProcessDiskIOItem: Identifiable, Hashable, Sendable {
    let pid: Int32
    let name: String
    let executablePath: String
    let appBundlePath: String?
    let readBps: Double
    let writeBps: Double
    let totalReadBytes: Int64
    let totalWriteBytes: Int64
    let isSystemProtected: Bool

    var id: Int32 { pid }
    var totalBps: Double { readBps + writeBps }
    var totalBytes: Int64 { totalReadBytes + totalWriteBytes }

    func asProcessItem() -> ProcessItem {
        ProcessItem(
            pid: pid,
            name: name,
            executablePath: executablePath,
            appBundlePath: appBundlePath,
            cpuPercent: 0,
            memoryBytes: 0,
            isSystemProtected: isSystemProtected
        )
    }
}

struct ProcessNetworkIOItem: Identifiable, Hashable, Sendable {
    let pid: Int32
    let name: String
    let executablePath: String
    let appBundlePath: String?
    let downBps: Double
    let upBps: Double
    let totalInBytes: Int64
    let totalOutBytes: Int64
    let isSystemProtected: Bool

    var id: Int32 { pid }
    var totalBps: Double { downBps + upBps }
    var totalBytes: Int64 { totalInBytes + totalOutBytes }

    func asProcessItem() -> ProcessItem {
        ProcessItem(
            pid: pid,
            name: name,
            executablePath: executablePath,
            appBundlePath: appBundlePath,
            cpuPercent: 0,
            memoryBytes: 0,
            isSystemProtected: isSystemProtected
        )
    }
}

struct ProcessSocketInfo: Identifiable, Hashable, Sendable {
    let id: String
    let proto: String
    let address: String
    let state: String
    let isExposedAllInterfaces: Bool
}

struct ProcessInspectionDetail: Sendable {
    let pid: Int32
    let ppid: Int32
    let parentName: String
    let user: String
    let elapsedTime: String
    let cpuTime: String
    let threadCount: Int
    let workingDirectory: String
    let commandLine: String
    let codeSignSummary: String
    let isSigned: Bool
    let isAppleSigned: Bool
    let totalOpenFDCount: Int
    let sockets: [ProcessSocketInfo]
    let openFiles: [String]
}

// MARK: - Port Occupancy

struct PortEntry: Identifiable, Hashable, Sendable {
    let id: String
    let port: Int
    let proto: String        // TCP / UDP
    let state: String        // LISTEN / ESTABLISHED / UDP
    let localAddress: String
    let remoteAddress: String
    let pid: Int32
    let processName: String
    var user: String
    let executablePath: String
    let isExposedAllInterfaces: Bool
    let devTag: String?
    var displayAppName: String = ""
    var iconPath: String? = nil
    var commandLine: String = ""
    var workingDirectory: String? = nil
    var runtimeTarget: String? = nil
    var callerAppName: String? = nil

    var effectiveName: String {
        displayAppName.isEmpty ? processName : displayAppName
    }

    var isListening: Bool { state == "LISTEN" || (proto == "UDP" && remoteAddress.isEmpty) }
}

// MARK: - Startup Items

enum StartupDomain: String, CaseIterable, Identifiable, Sendable {
    case userAgent = "user"
    case systemAgent = "sysAgent"
    case systemDaemon = "sysDaemon"

    var id: String { rawValue }
    var isUserEditable: Bool { self == .userAgent }
    var localizedTitle: String { L10n.t("startup.dom.\(rawValue)") }
}

enum CodeSignState: String, Sendable {
    case apple = "apple"
    case validThirdParty = "valid"
    case adhoc = "adhoc"
    case unsigned = "unsigned"
    case invalid = "invalid"
    case missingBinary = "missing"
    case unknown = "unknown"

    var localizedTitle: String { L10n.t("startup.sign.\(rawValue)") }

    var isRisky: Bool {
        self == .unsigned || self == .invalid || self == .missingBinary
    }

    var color: Color {
        switch self {
        case .apple, .validThirdParty: return PulseTheme.primaryDark
        case .adhoc, .unknown: return PulseTheme.amber
        case .unsigned, .invalid, .missingBinary: return PulseTheme.coral
        }
    }

    var bg: Color {
        switch self {
        case .apple, .validThirdParty: return PulseTheme.primaryTint
        case .adhoc, .unknown: return PulseTheme.amberTint
        case .unsigned, .invalid, .missingBinary: return PulseTheme.coralTint
        }
    }
}

struct StartupItem: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
    let displayName: String
    let programPath: String
    let arguments: [String]
    let plistPath: String
    let domain: StartupDomain
    var isEnabled: Bool
    var isRunning: Bool
    let runAtLoad: Bool
    let keepAlive: Bool
    let codeSign: CodeSignState
    let signerAuthority: String?
    var appName: String? = nil
    var appPath: String? = nil

    var effectiveTitle: String {
        if let app = appName, !app.isEmpty { return app }
        return displayName
    }
}

// MARK: - Risk Detection

enum RiskSeverity: Int, Codable, CaseIterable, Comparable, Sendable {
    case high = 3
    case medium = 2
    case low = 1
    case safe = 0

    static func < (lhs: RiskSeverity, rhs: RiskSeverity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var label: String {
        switch self {
        case .high: return L10n.t("risk.sev.high")
        case .medium: return L10n.t("risk.sev.medium")
        case .low: return L10n.t("risk.sev.low")
        case .safe: return L10n.t("risk.sev.safe")
        }
    }

    var color: Color {
        switch self {
        case .high: return PulseTheme.coral
        case .medium: return PulseTheme.amber
        case .low: return PulseTheme.blue
        case .safe: return PulseTheme.primaryDark
        }
    }

    var bg: Color {
        switch self {
        case .high: return PulseTheme.coralTint
        case .medium: return PulseTheme.amberTint
        case .low: return PulseTheme.blueTint
        case .safe: return PulseTheme.primaryTint
        }
    }
}

struct SecurityBaselineItem: Identifiable, Codable, Sendable {
    let id: String
    let title: String
    let statusLabel: String
    let detail: String
    let isProtected: Bool
    let icon: String
}

struct RiskFinding: Identifiable, Codable, Sendable {
    let id: String
    let category: String
    let title: String
    let detail: String
    let targetPath: String?
    let relatedPID: Int32?
    let severity: RiskSeverity
    let suggestion: String
}

// MARK: - Large Files Cleaner

enum LargeFileThreshold: Int64, Codable, CaseIterable, Identifiable, Sendable {
    case mb50 = 52_428_800       // 50 MB
    case mb100 = 104_857_600     // 100 MB
    case mb500 = 524_288_000     // 500 MB
    case gb1 = 1_073_741_824     // 1 GB

    var id: Int64 { rawValue }

    var label: String {
        switch self {
        case .mb50: return "≥ 50 MB"
        case .mb100: return "≥ 100 MB"
        case .mb500: return "≥ 500 MB"
        case .gb1: return "≥ 1 GB"
        }
    }
}

enum LargeFileCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case video = "video"
    case diskImage = "diskImage"
    case archive = "archive"
    case modelData = "modelData"
    case document = "document"
    case audio = "audio"
    case other = "other"

    var id: String { rawValue }

    var localizedTitle: String {
        L10n.t("lf.\(rawValue)")
    }

    var icon: String {
        switch self {
        case .video: return "film.fill"
        case .diskImage: return "opticaldiscdrive.fill"
        case .archive: return "doc.zipper"
        case .modelData: return "cpu.fill"
        case .document: return "doc.richtext.fill"
        case .audio: return "waveform"
        case .other: return "doc.fill"
        }
    }

    var color: Color {
        switch self {
        case .video: return PulseTheme.purple
        case .diskImage: return PulseTheme.coral
        case .archive: return PulseTheme.amber
        case .modelData: return PulseTheme.teal
        case .document: return PulseTheme.blue
        case .audio: return PulseTheme.primary
        case .other: return PulseTheme.textSecondary
        }
    }

    var bg: Color {
        switch self {
        case .video: return PulseTheme.purpleTint
        case .diskImage: return PulseTheme.coralTint
        case .archive: return PulseTheme.amberTint
        case .modelData: return PulseTheme.tealTint
        case .document: return PulseTheme.blueTint
        case .audio: return PulseTheme.primaryTint
        case .other: return PulseTheme.canvasBg
        }
    }

    static func classify(extension ext: String) -> LargeFileCategory {
        switch ext.lowercased() {
        case "mp4", "mov", "mkv", "avi", "flv", "webm", "m4v", "ts", "wmv":
            return .video
        case "dmg", "iso", "pkg", "ipsw", "img", "ova", "vmdk", "qcow2", "raw":
            return .diskImage
        case "zip", "tar", "gz", "tgz", "bz2", "xz", "7z", "rar", "zst":
            return .archive
        case "gguf", "safetensors", "pt", "pth", "onnx", "bin", "ckpt", "mlmodel", "parquet", "sqlite", "db", "sql", "csv":
            return .modelData
        case "pdf", "psd", "ai", "sketch", "fig", "pptx", "key", "docx", "xlsx", "pages", "epub":
            return .document
        case "mp3", "wav", "flac", "aac", "m4a", "ogg", "aiff":
            return .audio
        default:
            return .other
        }
    }
}

struct LargeFileItem: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let url: URL
    let name: String
    let folderPath: String
    let size: Int64
    let modifiedAt: Date?
    let category: LargeFileCategory
    var isSelected: Bool
}

// MARK: - App Uninstaller

enum AppArtifactKind: String, CaseIterable, Identifiable, Sendable {
    case appBundle
    case applicationSupport
    case caches
    case preferences
    case containers
    case logs
    case savedState
    case launchItems
    case other

    var id: String { rawValue }

    var localizedTitle: String {
        L10n.t("uninst.kind.\(rawValue)")
    }

    var color: Color {
        switch self {
        case .appBundle: return PulseTheme.primaryDark
        case .applicationSupport: return PulseTheme.blue
        case .caches: return PulseTheme.teal
        case .preferences: return PulseTheme.purple
        case .containers: return PulseTheme.amber
        case .logs: return PulseTheme.textSecondary
        case .savedState: return PulseTheme.textSecondary
        case .launchItems: return PulseTheme.coral
        case .other: return PulseTheme.textSecondary
        }
    }

    var bg: Color {
        switch self {
        case .appBundle: return PulseTheme.primaryTint
        case .applicationSupport: return PulseTheme.blueTint
        case .caches: return PulseTheme.tealTint
        case .preferences: return PulseTheme.purpleTint
        case .containers: return PulseTheme.amberTint
        case .logs: return PulseTheme.canvasBg
        case .savedState: return PulseTheme.canvasBg
        case .launchItems: return PulseTheme.coralTint
        case .other: return PulseTheme.canvasBg
        }
    }
}

struct AppArtifactItem: Identifiable, Hashable, Sendable {
    let id: String
    let url: URL
    let name: String
    let path: String
    let size: Int64
    let kind: AppArtifactKind
    var isSelected: Bool
    var requiresAdminAuth: Bool = false
}

struct InstalledAppInfo: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let bundleID: String
    let version: String
    let appURL: URL
    var bundleSize: Int64
    let isRunning: Bool
    var requiresAdminAuth: Bool = false
}

// MARK: - Duplicate Files

struct DuplicateFileEntry: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let url: URL
    let name: String
    let folderPath: String
    let size: Int64
    let modifiedAt: Date?
    var isKeeper: Bool
    var isSelectedForRemoval: Bool
}

struct DuplicateGroupModel: Identifiable, Codable, Sendable {
    let id: String
    let digest: String
    let fileSize: Int64
    var files: [DuplicateFileEntry]

    var reclaimableBytes: Int64 {
        fileSize * Int64(files.filter { $0.isSelectedForRemoval && !$0.isKeeper }.count)
    }
}

// MARK: - Menu Bar Multi-Select Metrics

enum MenuBarMetricItem: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case cpu
    case gpu
    case memory
    case network
    case disk
    case temperature

    var id: String { rawValue }

    var localizedTitle: String {
        L10n.t("menubar.mode.\(rawValue)")
    }

    var systemImage: String {
        switch self {
        case .cpu: return "cpu"
        case .gpu: return "display"
        case .memory: return "memorychip"
        case .network: return "arrow.up.arrow.down"
        case .disk: return "internaldrive"
        case .temperature: return "thermometer.medium"
        }
    }

    func formattedSegment(for telemetry: TelemetrySnapshot, compact: Bool = false) -> String {
        switch self {
        case .cpu:
            return compact ? "CPU \(Int(telemetry.cpuTotalPercent.rounded()))%" : "\(Int(telemetry.cpuTotalPercent.rounded()))%"
        case .gpu:
            return "GPU \(Int(telemetry.gpuDevicePercent.rounded()))%"
        case .memory:
            return compact ? "RAM \(Int(telemetry.memoryPercent.rounded()))%" : "\(Int(telemetry.memoryPercent.rounded()))%"
        case .network:
            return "↓\(ByteFormatter.speedString(telemetry.netDownBps)) ↑\(ByteFormatter.speedString(telemetry.netUpBps))"
        case .disk:
            return "SSD \(Int(telemetry.diskPercent.rounded()))%"
        case .temperature:
            if let t = telemetry.cpuTemperature {
                return "\(Int(t.rounded()))°C"
            }
            return "--°C"
        }
    }

    static func formatMenuBarText(selected: Set<MenuBarMetricItem>, telemetry: TelemetrySnapshot) -> String? {
        guard !selected.isEmpty else { return nil }
        let ordered = Self.allCases.filter { selected.contains($0) }
        let useLabels = ordered.count > 1
        let parts = ordered.map { $0.formattedSegment(for: telemetry, compact: useLabels) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - AI Batch Classification & Annotations (Ports, Startup Items & Junk Detail)

enum AIBatchDisplayContext: Sendable {
    case service   // Ports & Startup Items
    case junkFile  // Junk Cleaner detail items
}

enum AIItemCategory: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case dangerous
    case system
    case devTool
    case commonApp
    case closable

    var id: String { rawValue }

    var localizedTitle: String { localizedTitle(for: .service) }
    var systemImage: String { systemImage(for: .service) }
    var color: Color { color(for: .service) }
    var bg: Color { bg(for: .service) }

    func localizedTitle(for context: AIBatchDisplayContext) -> String {
        switch context {
        case .service: return L10n.t("ai.cat.\(rawValue)")
        case .junkFile: return L10n.t("ai.jcat.\(rawValue)")
        }
    }

    func systemImage(for context: AIBatchDisplayContext) -> String {
        switch (context, self) {
        case (.junkFile, .closable): return "checkmark.circle.fill"
        case (.junkFile, .devTool): return "hammer.fill"
        case (_, .dangerous): return "exclamationmark.triangle.fill"
        case (_, .system): return "lock.shield.fill"
        case (_, .devTool): return "wrench.and.screwdriver.fill"
        case (_, .commonApp): return "app.badge.checkmark.fill"
        case (_, .closable): return "moon.zzz.fill"
        }
    }

    func color(for context: AIBatchDisplayContext) -> Color {
        switch (context, self) {
        case (.junkFile, .closable): return PulseTheme.primaryDark
        case (.junkFile, .commonApp): return PulseTheme.teal
        case (_, .dangerous): return PulseTheme.coral
        case (_, .system): return Color(red: 0.36, green: 0.42, blue: 0.52)
        case (_, .devTool): return PulseTheme.blue
        case (_, .commonApp): return PulseTheme.primaryDark
        case (_, .closable): return PulseTheme.amber
        }
    }

    func bg(for context: AIBatchDisplayContext) -> Color {
        switch (context, self) {
        case (.junkFile, .closable): return PulseTheme.primaryTint
        case (.junkFile, .commonApp): return PulseTheme.tealTint
        case (_, .dangerous): return PulseTheme.coralTint
        case (_, .system): return Color(red: 0.93, green: 0.95, blue: 0.97)
        case (_, .devTool): return PulseTheme.blueTint
        case (_, .commonApp): return PulseTheme.primaryTint
        case (_, .closable): return PulseTheme.amberTint
        }
    }

    static func orderedCases(for context: AIBatchDisplayContext) -> [AIItemCategory] {
        switch context {
        case .service:
            return [.dangerous, .system, .devTool, .commonApp, .closable]
        case .junkFile:
            return [.closable, .devTool, .commonApp, .dangerous, .system]
        }
    }

    static func parse(_ raw: String) -> AIItemCategory {
        let lower = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower.contains("safe") || lower.contains("clean") || lower.contains("clos") || lower.contains("opt") || lower.contains("idle") || lower.contains("放心") || lower.contains("可删") || lower.contains("可关") {
            return .closable
        }
        if lower.contains("danger") || lower.contains("caution") || lower.contains("risk") || lower.contains("suspicious") || lower.contains("危") || lower.contains("谨慎") {
            return .dangerous
        }
        if lower.contains("keep") || lower.contains("sys") || lower.contains("core") || lower.contains("保留") || lower.contains("系统") {
            return .system
        }
        if lower.contains("dev") || lower.contains("debug") || lower.contains("tool") || lower.contains("开发") {
            return .devTool
        }
        return .commonApp
    }
}

struct AIBatchAnnotation: Hashable, Sendable {
    let itemID: String
    let category: AIItemCategory
    let summary: String
    let advice: String
    let isFromLLM: Bool
}

// MARK: - Activity / Cleanup Log

struct ActivityLogEntry: Identifiable, Codable, Sendable {
    let id: UUID
    let timestamp: Date
    let module: String
    let action: String
    let target: String
    let bytesFreed: Int64
    let succeeded: Bool
    let note: String

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        module: String,
        action: String,
        target: String,
        bytesFreed: Int64 = 0,
        succeeded: Bool = true,
        note: String = ""
    ) {
        self.id = id
        self.timestamp = timestamp
        self.module = module
        self.action = action
        self.target = target
        self.bytesFreed = bytesFreed
        self.succeeded = succeeded
        self.note = note
    }
}

// MARK: - System Resource One-Click Optimizer

enum ResourceOptimizationCategory: String, CaseIterable, Identifiable, Sendable {
    case memoryCache
    case leakedBrowserTab
    case heavyBackgroundApp
    case staleDevProcess
    case runawayCPU

    var id: String { rawValue }

    var localizedTitle: String {
        L10n.t("opt.cat.\(rawValue)")
    }

    var systemImage: String {
        switch self {
        case .memoryCache: return "memorychip.fill"
        case .leakedBrowserTab: return "globe.badge.chevron.backward"
        case .heavyBackgroundApp: return "square.stack.3d.up.fill"
        case .staleDevProcess: return "terminal.fill"
        case .runawayCPU: return "flame.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .memoryCache: return PulseTheme.primary
        case .leakedBrowserTab: return PulseTheme.coral
        case .heavyBackgroundApp: return PulseTheme.blue
        case .staleDevProcess: return PulseTheme.amber
        case .runawayCPU: return PulseTheme.coral
        }
    }

    var tintColor: Color {
        switch self {
        case .memoryCache: return PulseTheme.primaryTint
        case .leakedBrowserTab: return PulseTheme.coralTint
        case .heavyBackgroundApp: return PulseTheme.blueTint
        case .staleDevProcess: return PulseTheme.amberTint
        case .runawayCPU: return PulseTheme.coralTint
        }
    }

    var sortOrder: Int {
        switch self {
        case .leakedBrowserTab: return 0
        case .memoryCache: return 1
        case .runawayCPU: return 2
        case .staleDevProcess: return 3
        case .heavyBackgroundApp: return 4
        }
    }
}

struct ResourceOptimizationItem: Identifiable, Hashable, Sendable {
    let id: String
    let category: ResourceOptimizationCategory
    let title: String
    let subtitle: String
    let memoryBytes: Int64
    let cpuPercent: Double
    let pids: [Int32]
    let processCount: Int
    let appBundlePath: String?
    let bundleIdentifier: String?
    let elapsedSeconds: TimeInterval
    let isSafeAuto: Bool
    var isSelected: Bool
}

enum SystemAdvisorySeverity: String, Sendable {
    case warning
    case critical
}

struct SystemHealthAdvisory: Identifiable, Hashable, Sendable {
    let id: String
    let severity: SystemAdvisorySeverity
    let title: String
    let detail: String
}

struct ResourceOptimizationScanReport: Sendable {
    let scannedAt: Date
    let memoryUsedBytes: Int64
    let memoryTotalBytes: Int64
    let memoryPercent: Double
    let reclaimableCacheBytes: Int64
    let swapUsedBytes: Int64
    let swapTotalBytes: Int64
    let memoryPressureLevel: Int
    let uptimeSeconds: TimeInterval
    let windowServerBytes: Int64
    let loginWindowBytes: Int64
    var items: [ResourceOptimizationItem]
    let advisories: [SystemHealthAdvisory]

    var uptimeDays: Int {
        max(0, Int(uptimeSeconds / 86_400))
    }

    var selectedItems: [ResourceOptimizationItem] {
        items.filter(\.isSelected)
    }

    var selectedReclaimableBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.memoryBytes }
    }

    var totalReclaimableBytes: Int64 {
        items.reduce(0) { $0 + $1.memoryBytes }
    }

    var safeAutoItems: [ResourceOptimizationItem] {
        items.filter(\.isSafeAuto)
    }

    var safeAutoReclaimableBytes: Int64 {
        safeAutoItems.reduce(0) { $0 + $1.memoryBytes }
    }

    var leakedTabCount: Int {
        items.filter { $0.category == .leakedBrowserTab }.count
    }

    var staleDevCount: Int {
        items.filter { $0.category == .staleDevProcess }.count
    }

    var heavyAppCount: Int {
        items.filter { $0.category == .heavyBackgroundApp }.count
    }

    var hasStutterRisk: Bool {
        memoryPercent >= 82
            || swapUsedBytes >= 3 * 1_073_741_824
            || memoryPressureLevel >= 2
            || leakedTabCount > 0
            || !advisories.isEmpty
    }

    var fluencyScore: Int {
        var score = 100
        if memoryPercent >= 90 { score -= 28 }
        else if memoryPercent >= 82 { score -= 18 }
        else if memoryPercent >= 74 { score -= 8 }

        if swapUsedBytes >= 6 * 1_073_741_824 { score -= 26 }
        else if swapUsedBytes >= 3 * 1_073_741_824 { score -= 16 }
        else if swapUsedBytes >= 1_500_000_000 { score -= 6 }

        if memoryPressureLevel >= 4 { score -= 22 }
        else if memoryPressureLevel >= 2 { score -= 12 }

        score -= min(18, leakedTabCount * 9)
        score -= min(10, staleDevCount * 4)
        score -= min(12, advisories.filter { $0.severity == .critical }.count * 8)
        return max(15, min(100, score))
    }
}

struct ResourceOptimizationOutcome: Sendable {
    let completedAt: Date
    let beforeMemoryPercent: Double
    let afterMemoryPercent: Double
    let beforeMemoryUsedBytes: Int64
    let afterMemoryUsedBytes: Int64
    let beforeSwapBytes: Int64
    let afterSwapBytes: Int64
    let estimatedTargetBytes: Int64
    let executedCount: Int
    let failedCount: Int
    let summaryLines: [String]

    /// Prefer real observed delta when memory dropped; otherwise surface conservative estimated reclaimed target bytes.
    var effectiveReclaimedBytes: Int64 {
        let observed = max(0, beforeMemoryUsedBytes - afterMemoryUsedBytes)
        if observed >= 32 * 1_048_576 {
            return observed
        }
        return max(observed, estimatedTargetBytes)
    }

    var swapDroppedBytes: Int64 {
        max(0, beforeSwapBytes - afterSwapBytes)
    }
}
