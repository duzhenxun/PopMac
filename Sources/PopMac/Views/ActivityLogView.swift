import AppKit
import SwiftUI

struct ActivityLogView: View {
    @ObservedObject var viewModel: AppViewModel
    @ObservedObject var logStore: ActivityLogStore
    @State private var filterModule = "all"
    @State private var searchText = ""

    init(viewModel: AppViewModel) {
        self.viewModel = viewModel
        self.logStore = viewModel.logStore
    }

    private let moduleKeys: [(key: String, labelKey: String)] = [
        ("all", "common.all"),
        ("cleaner", "nav.cleaner"),
        ("largeFiles", "nav.largeFiles"),
        ("uninstaller", "nav.uninstaller"),
        ("duplicates", "nav.duplicates"),
        ("similarPhotos", "cleaner.tab.similarPhotos"),
        ("ports", "nav.ports"),
        ("resources", "nav.resources"),
        ("startup", "nav.startup"),
        ("risk", "nav.risk")
    ]

    private func canonicalModuleKey(_ raw: String) -> String {
        switch raw {
        case "cleaner", "空间清理", "空間清理", "Space Cleaner": return "cleaner"
        case "largeFiles", "大文件", "大文件清理", "Large Files": return "largeFiles"
        case "uninstaller", "应用卸载", "應用解除安裝", "App Uninstaller": return "uninstaller"
        case "duplicates", "重复文件", "重複檔案", "Duplicate Files": return "duplicates"
        case "similarPhotos", "相似照片", "Similar Photos": return "similarPhotos"
        case "ports", "端口占用", "連接埠占用", "Port Manager": return "ports"
        case "resources", "资源监控", "資源監控", "Live Monitor": return "resources"
        case "startup", "开机启动", "開機啟動", "Startup": return "startup"
        case "risk", "security", "安全防护", "安全防護", "风险检测", "風險檢測", "Security": return "risk"
        default: return raw
        }
    }

    private func displayModule(_ raw: String) -> String {
        switch canonicalModuleKey(raw) {
        case "cleaner": return L10n.t("nav.cleaner")
        case "largeFiles": return L10n.t("nav.largeFiles")
        case "uninstaller": return L10n.t("nav.uninstaller")
        case "duplicates": return L10n.t("nav.duplicates")
        case "similarPhotos": return L10n.t("cleaner.tab.similarPhotos")
        case "ports": return L10n.t("nav.ports")
        case "resources": return L10n.t("nav.resources")
        case "startup": return L10n.t("nav.startup")
        case "risk": return L10n.t("nav.risk")
        default: return raw
        }
    }

    private var filteredLogs: [ActivityLogEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return logStore.entries.filter { e in
            if filterModule != "all" && canonicalModuleKey(e.module) != filterModule { return false }
            if q.isEmpty { return true }
            return e.target.localizedCaseInsensitiveContains(q)
                || e.action.localizedCaseInsensitiveContains(q)
                || e.note.localizedCaseInsensitiveContains(q)
        }
    }

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "MM-dd HH:mm:ss"
        return df
    }()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(L10n.t("logs.title"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)

                BadgePill(
                    text: L10n.fmt("logs.totalFreed", ByteFormatter.string(logStore.totalBytesFreed)),
                    fg: PulseTheme.primaryDark,
                    bg: PulseTheme.primaryTint
                )

                Spacer(minLength: 6)

                TextField(L10n.t("logs.search"), text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 140, idealWidth: 200, maxWidth: 240)

                SecondaryOutlineButton(title: L10n.t("logs.clear"), icon: "trash", disabled: logStore.entries.isEmpty) {
                    logStore.clearAll()
                    viewModel.activityLogAIReport = nil
                    viewModel.showToast("OK")
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 7) {
                                ForEach(moduleKeys, id: \.key) { item in
                                    let active = filterModule == item.key
                                    Text(L10n.t(item.labelKey))
                                        .font(.system(size: 12, weight: active ? .semibold : .medium))
                                        .lineLimit(1)
                                        .foregroundColor(active ? .white : PulseTheme.textSecondary)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 5.5)
                                        .background(Capsule().fill(active ? PulseTheme.primary : Color.white))
                                        .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
                                        .contentShape(Capsule())
                                        .onTapGesture { filterModule = item.key }
                                }
                            }
                        }
                        Spacer(minLength: 8)
                        Text(L10n.fmt("logs.count", filteredLogs.count))
                            .font(.system(size: 12))
                            .foregroundColor(PulseTheme.textMuted)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    if filteredLogs.isEmpty {
                        EmptyStateCard(
                            icon: "list.clipboard",
                            title: L10n.t("logs.emptyTitle"),
                            subtitle: L10n.t("logs.emptySub")
                        )
                    } else {
                        LazyVStack(spacing: 6) {
                            ForEach(filteredLogs) { entry in
                                HStack(spacing: 12) {
                                    Text(Self.dateFormatter.string(from: entry.timestamp))
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundColor(PulseTheme.textMuted)
                                        .frame(width: 102, alignment: .leading)

                                    BadgePill(text: displayModule(entry.module), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)

                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(verbatim: entry.action)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(entry.succeeded ? PulseTheme.textPrimary : PulseTheme.coral)
                                            if !entry.note.isEmpty {
                                                Text(verbatim: entry.note)
                                                    .font(.system(size: 11))
                                                    .foregroundColor(PulseTheme.textSecondary)
                                                    .lineLimit(1)
                                            }
                                        }
                                        Text(verbatim: entry.target)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(PulseTheme.textMuted)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    }

                                    Spacer()

                                    if entry.bytesFreed > 0 {
                                        Text("+\(ByteFormatter.string(entry.bytesFreed))")
                                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                            .foregroundColor(PulseTheme.primary)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(PulseTheme.cardBorder, lineWidth: 1))
                            }
                        }
                    }
                }
                .padding(22)
            }
        }
    }
}
