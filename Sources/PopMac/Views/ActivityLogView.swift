import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ActivityLogView: View {
    @ObservedObject var viewModel: AppViewModel
    @ObservedObject var logStore: ActivityLogStore
    @State private var filterModule = "all"
    @State private var searchText = ""
    @State private var showAIReportSheet = false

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
                    .frame(minWidth: 120, idealWidth: 180, maxWidth: 210)

                // Prominent AI Maintenance Summary Report CTA
                HStack(spacing: 5) {
                    if viewModel.isGeneratingLogReport {
                        ProgressView()
                            .controlSize(.small)
                            .scaleEffect(0.78)
                            .tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .bold))
                    }
                    Text(L10n.t("logs.aiReportBtn"))
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .foregroundColor(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 7.5)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: logStore.entries.isEmpty
                                    ? [PulseTheme.purple.opacity(0.4), PulseTheme.coral.opacity(0.4)]
                                    : [PulseTheme.purple, PulseTheme.coral],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: PulseTheme.purple.opacity(logStore.entries.isEmpty ? 0 : 0.2), radius: 5, y: 2)
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .onTapGesture {
                    guard !logStore.entries.isEmpty else { return }
                    Task {
                        guard await viewModel.ensureAIAccessOrPromptAsync() else { return }
                        showAIReportSheet = true
                        if viewModel.activityLogAIReport == nil || viewModel.activityLogAIReport?.entryCount != logStore.entries.count {
                            await viewModel.generateActivityLogAIReport()
                        }
                    }
                }

                SecondaryOutlineButton(title: L10n.t("logs.export"), icon: "square.and.arrow.up", disabled: logStore.entries.isEmpty) {
                    exportLogs()
                }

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
        .sheet(isPresented: $showAIReportSheet) {
            ActivityLogAIReportSheet(viewModel: viewModel)
        }
    }

    private func exportLogs() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PopMac-ActivityLog.txt"
        panel.allowedContentTypes = [.plainText]
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try logStore.exportPlainText().write(to: url, atomically: true, encoding: .utf8)
                viewModel.showToast("Exported \(url.lastPathComponent)")
            } catch {
                viewModel.showToast(error.localizedDescription, isError: true)
            }
        }
    }
}

// MARK: - AI Maintenance Summary Report Sheet

private struct ActivityLogAIReportSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    private var entriesCount: Int { viewModel.logStore.entries.count }
    private var totalFreed: Int64 { viewModel.logStore.totalBytesFreed }
    private var successRateText: String {
        let entries = viewModel.logStore.entries
        guard !entries.isEmpty else { return "100%" }
        let ok = entries.filter(\.succeeded).count
        return "\(Int((Double(ok) / Double(entries.count) * 100).rounded()))%"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [PulseTheme.purple, PulseTheme.coral],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 34, height: 34)
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("logs.aiReportTitle"))
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    if let report = viewModel.activityLogAIReport {
                        BadgePill(text: report.modelLabel, fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                    }
                }

                Spacer(minLength: 8)

                SecondaryOutlineButton(
                    title: L10n.t("logs.aiReportRegen"),
                    icon: "arrow.clockwise",
                    disabled: viewModel.isGeneratingLogReport || entriesCount == 0
                ) {
                    Task { await viewModel.generateActivityLogAIReport() }
                }

                SecondaryOutlineButton(title: L10n.t("common.close")) {
                    dismiss()
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color.white)

            Divider()

            // KPI Summary Strip
            HStack(spacing: 10) {
                kpiTile(
                    title: L10n.t("logs.kpiFreed"),
                    value: ByteFormatter.string(totalFreed),
                    color: PulseTheme.primaryDark,
                    bg: PulseTheme.primaryTint
                )
                kpiTile(
                    title: L10n.t("logs.kpiOps"),
                    value: "\(entriesCount)",
                    color: PulseTheme.blue,
                    bg: PulseTheme.blueTint
                )
                kpiTile(
                    title: L10n.t("logs.kpiSuccess"),
                    value: successRateText,
                    color: PulseTheme.teal,
                    bg: PulseTheme.tealTint
                )
                kpiTile(
                    title: L10n.t("logs.kpiDiskFree"),
                    value: ByteFormatter.string(viewModel.telemetry.diskAvailableBytes),
                    color: PulseTheme.amber,
                    bg: PulseTheme.amberTint
                )
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(PulseTheme.canvasBg)

            Divider()

            // Report Markdown Body
            if viewModel.isGeneratingLogReport {
                VStack(spacing: 14) {
                    ProgressView().controlSize(.regular)
                    Text(L10n.fmt("logs.aiReportGenerating", entriesCount))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(PulseTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(PulseTheme.canvasBg.opacity(0.5))
            } else if let report = viewModel.activityLogAIReport {
                ScrollView {
                    MarkdownMessageView(markdown: report.markdown)
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                        .padding(18)
                }
                .background(PulseTheme.canvasBg.opacity(0.5))
            } else {
                Spacer()
            }

            Divider()

            // Footer Copy & Export Bar
            HStack(spacing: 10) {
                Spacer()
                if let report = viewModel.activityLogAIReport {
                    SecondaryOutlineButton(title: L10n.t("logs.aiReportCopy"), icon: "doc.on.doc") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(report.markdown, forType: .string)
                        viewModel.showToast(L10n.t("logs.aiReportCopied"))
                    }

                    PrimaryGreenButton(title: L10n.t("logs.aiReportExportMd"), icon: "square.and.arrow.down") {
                        exportMarkdownReport(report.markdown)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.white)
        }
        .frame(width: 740, height: 580)
    }

    private func kpiTile(title: String, value: String, color: Color, bg: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(1)
            Text(verbatim: value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(bg.opacity(0.65)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(color.opacity(0.22), lineWidth: 1))
    }

    private func exportMarkdownReport(_ markdown: String) {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd-HHmm"
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PopMac-AI-Report-\(df.string(from: Date())).md"
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try markdown.write(to: url, atomically: true, encoding: .utf8)
                viewModel.showToast("Exported \(url.lastPathComponent)")
            } catch {
                viewModel.showToast(error.localizedDescription, isError: true)
            }
        }
    }
}
