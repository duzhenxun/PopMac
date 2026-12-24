import AppKit
import SwiftUI

struct PortManagerView: View {
    @ObservedObject var viewModel: AppViewModel
    var embedded: Bool = false
    @State private var searchText = ""
    @State private var filterMode: PortFilterMode = .listening
    @State private var selectedAICategory: AIItemCategory? = nil
    @State private var pendingRelease: PortEntry? = nil
    @State private var inspectingProcess: ProcessItem? = nil
    @State private var hoveredPortID: String? = nil

    enum PortFilterMode: String, CaseIterable, Identifiable {
        case listening
        case devOnly
        case exposed
        case all
        var id: String { rawValue }
        var label: String {
            switch self {
            case .listening: return L10n.t("ports.filter.listening")
            case .devOnly: return L10n.t("ports.filter.dev")
            case .exposed: return L10n.t("ports.filter.exposed")
            case .all: return L10n.t("common.all")
            }
        }
    }

    private var baseFilteredPorts: [PortEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return viewModel.ports.filter { entry in
            switch filterMode {
            case .listening:
                guard entry.isListening else { return false }
            case .devOnly:
                guard entry.devTag != nil else { return false }
            case .exposed:
                guard entry.isExposedAllInterfaces else { return false }
            case .all:
                break
            }
            if q.isEmpty { return true }
            let aiSummary = viewModel.portAIAnnotations[entry.id]?.summary ?? ""
            return String(entry.port).contains(q)
                || entry.effectiveName.localizedCaseInsensitiveContains(q)
                || entry.processName.localizedCaseInsensitiveContains(q)
                || String(entry.pid).contains(q)
                || entry.localAddress.localizedCaseInsensitiveContains(q)
                || (entry.devTag?.localizedCaseInsensitiveContains(q) ?? false)
                || entry.executablePath.localizedCaseInsensitiveContains(q)
                || entry.commandLine.localizedCaseInsensitiveContains(q)
                || (entry.runtimeTarget?.localizedCaseInsensitiveContains(q) ?? false)
                || (entry.callerAppName?.localizedCaseInsensitiveContains(q) ?? false)
                || (entry.workingDirectory?.localizedCaseInsensitiveContains(q) ?? false)
                || aiSummary.localizedCaseInsensitiveContains(q)
        }
    }

    private var filteredPorts: [PortEntry] {
        guard let cat = selectedAICategory else { return baseFilteredPorts }
        return baseFilteredPorts.filter { viewModel.portAIAnnotations[$0.id]?.category == cat }
    }

    private func countForMode(_ mode: PortFilterMode) -> Int {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return viewModel.ports.filter { entry in
            switch mode {
            case .listening: guard entry.isListening else { return false }
            case .devOnly: guard entry.devTag != nil else { return false }
            case .exposed: guard entry.isExposedAllInterfaces else { return false }
            case .all: break
            }
            if q.isEmpty { return true }
            let aiSummary = viewModel.portAIAnnotations[entry.id]?.summary ?? ""
            return String(entry.port).contains(q)
                || entry.effectiveName.localizedCaseInsensitiveContains(q)
                || entry.processName.localizedCaseInsensitiveContains(q)
                || String(entry.pid).contains(q)
                || entry.localAddress.localizedCaseInsensitiveContains(q)
                || (entry.devTag?.localizedCaseInsensitiveContains(q) ?? false)
                || entry.executablePath.localizedCaseInsensitiveContains(q)
                || entry.commandLine.localizedCaseInsensitiveContains(q)
                || (entry.runtimeTarget?.localizedCaseInsensitiveContains(q) ?? false)
                || (entry.callerAppName?.localizedCaseInsensitiveContains(q) ?? false)
                || (entry.workingDirectory?.localizedCaseInsensitiveContains(q) ?? false)
                || aiSummary.localizedCaseInsensitiveContains(q)
        }.count
    }

    private var exposedCount: Int {
        viewModel.ports.filter(\.isExposedAllInterfaces).count
    }

    var body: some View {
        VStack(spacing: 0) {
            if !embedded {
                // Top bar
                HStack(spacing: 10) {
                    Text(L10n.t("ports.title"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)

                    if viewModel.isScanningPorts {
                        ProgressView().controlSize(.small)
                    }

                    Spacer(minLength: 8)

                    PopSearchField(placeholder: L10n.t("ports.search"), text: $searchText)
                        .frame(minWidth: 180, idealWidth: 230, maxWidth: 260)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color.white)
                .overlay(Divider(), alignment: .bottom)
            }

            ScrollView {
                VStack(spacing: 14) {
                    // Full-width Hero Banner with prominent 1-click AI Batch Analysis button
                    HeroBannerCard(
                        icon: "network",
                        iconColor: PulseTheme.blue,
                        iconBg: PulseTheme.blueTint,
                        subtitle: L10n.t("ports.heroSub")
                    ) {
                        Text(L10n.fmt("ports.heroSummary", viewModel.listeningPortCount, exposedCount))
                            .font(.system(size: 17.5, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    } trailing: {
                        AIBatchAnalyzeButton(
                            isAnalyzing: viewModel.isAnalyzingPortsAI,
                            hasResult: !viewModel.portAIAnnotations.isEmpty,
                            disabled: viewModel.ports.isEmpty || viewModel.isScanningPorts
                        ) {
                            Task { await viewModel.analyzeAllPortsWithAI() }
                        }
                    }

                    // Filter Tabs with inline live counts right after each tab label
                    HStack(spacing: 7) {
                        ForEach(PortFilterMode.allCases) { mode in
                            let count = countForMode(mode)
                            let active = filterMode == mode
                            Button {
                                filterMode = mode
                            } label: {
                                HStack(spacing: 5) {
                                    Text(mode.label)
                                        .font(.system(size: 12, weight: active ? .semibold : .medium))
                                        .lineLimit(1)
                                    Text(verbatim: "\(count)")
                                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                        .padding(.horizontal, 5.5)
                                        .padding(.vertical, 1)
                                        .background(
                                            Capsule().fill(active ? Color.white.opacity(0.24) : PulseTheme.canvasBg)
                                        )
                                }
                                .foregroundColor(active ? .white : PulseTheme.textSecondary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(active ? PulseTheme.primary : Color.white))
                                .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer(minLength: 8)

                        if embedded {
                            PopSearchField(placeholder: L10n.t("ports.search"), text: $searchText)
                                .frame(minWidth: 180, idealWidth: 230, maxWidth: 260)
                        }
                    }

                    // AI Smart Category Filter Bar (auto-appears once analyzed)
                    AICategoryFilterBar(
                        annotations: viewModel.portAIAnnotations,
                        itemIDs: baseFilteredPorts.map(\.id),
                        usedLLM: viewModel.portAIUsedLLM,
                        selectedCategory: $selectedAICategory
                    )

                    if filteredPorts.isEmpty {
                        EmptyStateCard(
                            icon: "checkmark.circle.fill",
                            title: L10n.t("ports.emptyTitle"),
                            subtitle: L10n.t("ports.emptySub")
                        )
                    } else {
                        VStack(spacing: 0) {
                            // Single-line balanced Table Header (4 clean columns)
                            HStack(spacing: 10) {
                                Text(L10n.t("ports.colPort"))
                                    .lineLimit(1)
                                    .frame(width: 118, alignment: .leading)
                                Text(L10n.t("ports.colProto"))
                                    .lineLimit(1)
                                    .frame(width: 78, alignment: .leading)
                                Text(L10n.t("res.colProcess"))
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(L10n.t("res.colAction"))
                                    .lineLimit(1)
                                    .frame(width: 136, alignment: .trailing)
                            }
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(PulseTheme.textMuted)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(PulseTheme.canvasBg)

                            LazyVStack(spacing: 0) {
                                ForEach(filteredPorts) { entry in
                                    portRow(entry)
                                    Divider().opacity(0.55)
                                }
                            }
                        }
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    }
                }
                .padding(20)
            }
        }
        .alert(L10n.t("ports.confirmTitle"), isPresented: Binding(
            get: { pendingRelease != nil },
            set: { if !$0 { pendingRelease = nil } }
        )) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingRelease = nil }
            if let entry = pendingRelease {
                Button(L10n.fmt("ports.confirmBtn", entry.port), role: .destructive) {
                    Task { await viewModel.releasePort(entry, force: false) }
                    pendingRelease = nil
                }
                Button(L10n.t("res.killForce"), role: .destructive) {
                    Task { await viewModel.releasePort(entry, force: true) }
                    pendingRelease = nil
                }
            }
        } message: {
            if let entry = pendingRelease {
                Text(L10n.fmt("ports.confirmMsg", entry.processName, entry.pid, entry.port))
            }
        }
        .task {
            if viewModel.ports.isEmpty {
                await viewModel.scanPorts()
            }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard !Task.isCancelled else { break }
                await viewModel.scanPorts(silent: true)
            }
        }
        .sheet(item: $inspectingProcess) { proc in
            ProcessInspectorSheet(viewModel: viewModel, initialProcess: proc) {
                inspectingProcess = nil
            }
            .disableMacFocusRing()
        }
    }

    private func portRow(_ entry: PortEntry) -> some View {
        let protected = PathSafetyGuard.isProtectedProcess(pid: entry.pid, name: entry.processName, path: entry.executablePath)
        return HStack(alignment: .center, spacing: 10) {
            // 1. Port number + All-Interfaces badge (if exposed) + optional dev tag; raw address on hover
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(verbatim: "\(entry.port)")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(entry.isExposedAllInterfaces ? PulseTheme.coral : PulseTheme.primaryDark)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    if entry.isExposedAllInterfaces {
                        BadgePill(text: L10n.t("ports.exposedTag"), fg: PulseTheme.amber, bg: PulseTheme.amberTint)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                if let tag = entry.devTag {
                    Text(tag)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(PulseTheme.blue)
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(PulseTheme.blueTint))
                }
            }
            .frame(width: 118, alignment: .leading)
            .help(entry.remoteAddress.isEmpty ? entry.localAddress : "\(entry.localAddress) → \(entry.remoteAddress)")

            // 2. Protocol + State stacked compactly
            VStack(alignment: .leading, spacing: 3) {
                BadgePill(
                    text: entry.proto,
                    fg: entry.proto == "TCP" ? PulseTheme.primaryDark : PulseTheme.purple,
                    bg: entry.proto == "TCP" ? PulseTheme.primaryTint : PulseTheme.purpleTint
                )
                Text(verbatim: entry.state)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 78, alignment: .leading)

            // 3. Real App Icon + Full App Name + Runtime Project/Caller Attribution + Command Line + AI Note
            HStack(alignment: .center, spacing: 10) {
                PortProcessIconView(
                    iconPath: entry.iconPath,
                    processName: entry.effectiveName
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(verbatim: entry.effectiveName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(1)

                        if let rt = entry.runtimeTarget, !rt.isEmpty {
                            BadgePill(text: rt, fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                        }

                        if let caller = entry.callerAppName, !caller.isEmpty,
                           caller.caseInsensitiveCompare(entry.effectiveName) != .orderedSame {
                            BadgePill(
                                text: L10n.fmt("ports.spawnedBy", caller),
                                fg: PulseTheme.purple,
                                bg: PulseTheme.purpleTint
                            )
                        }
                    }

                    HStack(spacing: 5) {
                        Text(verbatim: "PID \(entry.pid) · \(entry.user)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(PulseTheme.textMuted)
                            .lineLimit(1)
                        if let cwd = entry.workingDirectory, !cwd.isEmpty {
                            Text(verbatim: "· \(Self.shortenHomePath(cwd))")
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(cwd)
                        }
                    }

                    let detailLine = (entry.runtimeTarget != nil && !entry.commandLine.isEmpty)
                        ? entry.commandLine
                        : entry.executablePath
                    if !detailLine.isEmpty {
                        Text(verbatim: detailLine)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(PulseTheme.textMuted.opacity(0.88))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .help(detailLine)
                    }

                    if let ann = viewModel.portAIAnnotations[entry.id] {
                        AIInlineAnnotationBadge(annotation: ann)
                            .padding(.top, 2)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 4. Actions (compact AI pill + reveal + fixed-width release/protected button)
            HStack(spacing: 6) {
                AskAIPillButton(title: "", tooltip: L10n.t("ai.canDisable")) {
                    var extraParts = [
                        "PID=\(entry.pid)",
                        "User=\(entry.user)",
                        "Local=\(entry.localAddress)",
                        "Remote=\(entry.remoteAddress)",
                        "Exposed=\(entry.isExposedAllInterfaces)"
                    ]
                    if let rt = entry.runtimeTarget { extraParts.append("Project/Script=\(rt)") }
                    if let caller = entry.callerAppName { extraParts.append("SpawnedBy=\(caller)") }
                    if let cwd = entry.workingDirectory { extraParts.append("CWD=\(cwd)") }
                    if !entry.commandLine.isEmpty { extraParts.append("Command=\(entry.commandLine)") }
                    viewModel.askAI(target: AIAskTarget(
                        title: "\(entry.effectiveName) (:\(entry.port))",
                        path: entry.executablePath.isEmpty ? nil : entry.executablePath,
                        sizeBytes: nil,
                        category: "Port (\(entry.proto) \(entry.state))",
                        extraContext: extraParts.joined(separator: ", "),
                        kind: .stopProcessOrPort
                    ))
                }

                Group {
                    if !entry.executablePath.isEmpty {
                        Image(systemName: "folder")
                            .font(.system(size: 12))
                            .foregroundColor(PulseTheme.textSecondary)
                            .frame(width: 22, height: 22)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                PermissionService.revealInFinder(entry.executablePath)
                            }
                            .help(L10n.t("common.revealFinder"))
                    } else {
                        Color.clear.frame(width: 22, height: 22)
                    }
                }

                Text(protected ? L10n.t("common.protected") : L10n.t("ports.release"))
                    .font(.system(size: 11.5, weight: .medium))
                    .lineLimit(1)
                    .foregroundColor(protected ? PulseTheme.textMuted : PulseTheme.coral)
                    .frame(width: 68, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(protected ? PulseTheme.canvasBg : PulseTheme.coralTint)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .onTapGesture {
                        if !protected {
                            pendingRelease = entry
                        }
                    }
            }
            .frame(width: 136, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(hoveredPortID == entry.id ? PulseTheme.canvasBg : Color.white)
        .contentShape(Rectangle())
        .onHover { hovering in
            hoveredPortID = hovering ? entry.id : (hoveredPortID == entry.id ? nil : hoveredPortID)
        }
        .onTapGesture(count: 2) {
            inspectPortProcess(entry)
        }
        .help(L10n.t("proc.insp.doubleClickHint"))
    }

    private func inspectPortProcess(_ entry: PortEntry) {
        if let live = viewModel.processes.first(where: { $0.pid == entry.pid }) {
            inspectingProcess = live
        } else {
            let protected = PathSafetyGuard.isProtectedProcess(pid: entry.pid, name: entry.processName, path: entry.executablePath)
            inspectingProcess = ProcessItem(
                pid: entry.pid,
                name: entry.effectiveName,
                executablePath: entry.executablePath,
                appBundlePath: entry.iconPath,
                cpuPercent: 0,
                memoryBytes: 0,
                isSystemProtected: protected
            )
        }
    }

    private static func shortenHomePath(_ path: String) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}

private enum PortIconCache {
    @MainActor static var cache: [String: NSImage] = [:]

    @MainActor static func icon(for path: String) -> NSImage {
        if let img = cache[path] { return img }
        let img = NSWorkspace.shared.icon(forFile: path)
        img.size = NSSize(width: 30, height: 30)
        cache[path] = img
        return img
    }
}

private struct PortProcessIconView: View {
    let iconPath: String?
    let processName: String

    var body: some View {
        if let path = iconPath, path.hasSuffix(".app") {
            Image(nsImage: PortIconCache.icon(for: path))
                .resizable()
                .interpolation(.high)
                .frame(width: 30, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        } else {
            let low = processName.lowercased()
            let style: (label: String, fg: Color, bg: Color) = {
                if low == "node" || low == "nodejs" || low == "bun" || low == "deno" || low == "tsx" {
                    return ("JS", Color(red: 0.13, green: 0.56, blue: 0.25), Color(red: 0.89, green: 0.97, blue: 0.91))
                } else if low.hasPrefix("python") || low == "uvicorn" || low == "uv" {
                    return ("PY", PulseTheme.blue, PulseTheme.blueTint)
                } else if low == "java" {
                    return ("JV", PulseTheme.amber, PulseTheme.amberTint)
                } else if low == "go" {
                    return ("GO", PulseTheme.teal, PulseTheme.tealTint)
                } else if low == "ruby" || low == "php" {
                    return (String(low.prefix(2)).uppercased(), PulseTheme.coral, PulseTheme.coralTint)
                }
                return ("", PulseTheme.textSecondary, PulseTheme.canvasBg)
            }()

            if !style.label.isEmpty {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(style.bg)
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(style.fg.opacity(0.28), lineWidth: 1))
                    Text(verbatim: style.label)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundColor(style.fg)
                }
                .frame(width: 30, height: 30)
            } else if let path = iconPath, !path.isEmpty {
                Image(nsImage: PortIconCache.icon(for: path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 30, height: 30)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(PulseTheme.canvasBg)
                    Image(systemName: "terminal.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(PulseTheme.textSecondary)
                }
                .frame(width: 30, height: 30)
            }
        }
    }
}
