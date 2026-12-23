import AppKit
import SwiftUI

/// Double-click Process Inspector sheet showing live CPU/RAM, full command line,
/// working directory, parent process, code signature, open sockets/ports, open files,
/// AI deep explanation, and safe graceful/force termination.
struct ProcessInspectorSheet: View {
    @ObservedObject var viewModel: AppViewModel
    let initialProcess: ProcessItem
    let onClose: () -> Void

    enum InspectorTab: String, CaseIterable, Identifiable {
        case overview
        case network
        case files
        var id: String { rawValue }
    }

    @State private var activeTab: InspectorTab = .overview
    @State private var detail: ProcessInspectionDetail? = nil
    @State private var isLoading: Bool = true
    @State private var fileSearchText: String = ""
    @State private var showKillConfirm: Bool = false
    @State private var pendingForceKill: Bool = false

    private var liveProcess: ProcessItem? {
        viewModel.processes.first { $0.pid == initialProcess.pid }
    }

    private var currentProcess: ProcessItem {
        liveProcess ?? initialProcess
    }

    private var isAlive: Bool {
        liveProcess != nil
    }

    private var filteredOpenFiles: [String] {
        guard let files = detail?.openFiles else { return [] }
        let q = fileSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return files }
        return files.filter { $0.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        let proc = currentProcess

        VStack(spacing: 0) {
            // 1. Header with real app icon, live running status & close button
            HStack(spacing: 12) {
                ProcessIconView(
                    executablePath: proc.executablePath,
                    processName: proc.name,
                    size: 42
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Text(verbatim: proc.name)
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(1)

                        BadgePill(
                            text: isAlive ? L10n.t("proc.insp.running") : L10n.t("proc.insp.exited"),
                            fg: isAlive ? PulseTheme.primaryDark : PulseTheme.textMuted,
                            bg: isAlive ? PulseTheme.primaryTint : PulseTheme.canvasBg
                        )

                        if proc.isSystemProtected {
                            BadgePill(
                                text: L10n.t("common.protected"),
                                fg: PulseTheme.amber,
                                bg: PulseTheme.amberTint
                            )
                        }
                    }

                    HStack(spacing: 8) {
                        Text(verbatim: "PID \(proc.pid)")
                        if let d = detail, !d.user.isEmpty {
                            Text(verbatim: "· \(d.user)")
                        }
                        if let d = detail, d.ppid > 0 {
                            Text(verbatim: "· \(L10n.t("proc.insp.parent")) \(d.parentName.isEmpty ? "PID \(d.ppid)" : "\(d.parentName) (\(d.ppid))")")
                        }
                    }
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                }

                Spacer(minLength: 8)

                // Close icon (onTapGesture avoids macOS focus ring)
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(PulseTheme.canvasBg))
                    .contentShape(Circle())
                    .onTapGesture(perform: onClose)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            // 2. Live 4-KPI Strip (CPU / Memory / Threads / Uptime)
            HStack(spacing: 10) {
                kpiBox(
                    title: "CPU",
                    value: String(format: "%.1f%%", proc.cpuPercent),
                    accent: proc.cpuPercent > 50 ? PulseTheme.coral : PulseTheme.primary
                )
                kpiBox(
                    title: L10n.t("res.colMemory"),
                    value: ByteFormatter.memoryString(proc.memoryBytes),
                    accent: PulseTheme.blue
                )
                kpiBox(
                    title: L10n.t("proc.insp.threads"),
                    value: detail.map { "\($0.threadCount)" } ?? "—",
                    accent: PulseTheme.purple
                )
                kpiBox(
                    title: L10n.t("proc.insp.uptime"),
                    value: (detail?.elapsedTime.isEmpty == false) ? detail!.elapsedTime : "—",
                    accent: PulseTheme.teal
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 10)

            // 3. Sub-Tabs (Overview / Ports & Network / Open Files) + Refresh
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    PopHubTabPill(
                        icon: "terminal.fill",
                        title: L10n.t("proc.insp.tabOverview"),
                        isSelected: activeTab == .overview,
                        isBusy: isLoading && activeTab == .overview,
                        badgeText: nil
                    ) { activeTab = .overview }

                    PopHubTabPill(
                        icon: "network",
                        title: L10n.t("proc.insp.tabNetwork"),
                        isSelected: activeTab == .network,
                        isBusy: isLoading && activeTab == .network,
                        badgeText: detail.flatMap { $0.sockets.isEmpty ? nil : "\($0.sockets.count)" }
                    ) { activeTab = .network }

                    PopHubTabPill(
                        icon: "doc.text.fill",
                        title: L10n.t("proc.insp.tabFiles"),
                        isSelected: activeTab == .files,
                        isBusy: isLoading && activeTab == .files,
                        badgeText: detail.flatMap { $0.openFiles.isEmpty ? nil : "\($0.openFiles.count)" }
                    ) { activeTab = .files }
                }
                .padding(3.5)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color(red: 0.94, green: 0.96, blue: 0.97)))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                Spacer()

                SecondaryOutlineButton(title: L10n.t("common.refresh"), icon: "arrow.clockwise", disabled: isLoading) {
                    Task { await reloadDetail() }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)

            // 4. Tab Content Area
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if isLoading && detail == nil {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(L10n.t("common.scanning"))
                                .font(.system(size: 12.5))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 52)
                    } else {
                        switch activeTab {
                        case .overview:
                            overviewTabContent(proc: proc)
                        case .network:
                            networkTabContent
                        case .files:
                            filesTabContent
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 5. Bottom Action Bar (Ask AI / Reveal / Copy Command / Graceful & Force Kill)
            HStack(spacing: 8) {
                // Ask AI deep explanation with full collected command, CWD, signature & sockets
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11.5, weight: .bold))
                    Text(L10n.t("proc.insp.askAI"))
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7.5)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient(colors: [PulseTheme.purple, PulseTheme.blue], startPoint: .leading, endPoint: .trailing))
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .onTapGesture {
                    askAIWithFullContext(proc: proc)
                }

                if !proc.executablePath.isEmpty {
                    SecondaryOutlineButton(title: L10n.t("common.reveal"), icon: "folder") {
                        let target = proc.appBundlePath ?? proc.executablePath
                        PermissionService.revealInFinder(target)
                    }
                }

                if let cmd = detail?.commandLine, !cmd.isEmpty {
                    SecondaryOutlineButton(title: L10n.t("proc.insp.copyCmd"), icon: "doc.on.doc") {
                        copyToClipboard(cmd)
                    }
                }

                Spacer(minLength: 6)

                if !proc.isSystemProtected && isAlive {
                    // Graceful Quit (SIGTERM)
                    Text(L10n.t("res.killNormal"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(PulseTheme.coral)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.coralTint))
                        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .onTapGesture {
                            pendingForceKill = false
                            showKillConfirm = true
                        }

                    // Force Quit (SIGKILL)
                    Text(L10n.t("res.killForce"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.coral))
                        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .onTapGesture {
                            pendingForceKill = true
                            showKillConfirm = true
                        }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.white)
            .overlay(Divider(), alignment: .top)
        }
        .frame(width: 720, height: 590)
        .background(PulseTheme.canvasBg)
        .preferredColorScheme(.light)
        .task {
            await reloadDetail()
        }
        .alert(L10n.t("res.killTitle"), isPresented: $showKillConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(pendingForceKill ? L10n.t("res.killForce") : L10n.t("res.killNormal"), role: .destructive) {
                Task {
                    await viewModel.terminateProcess(currentProcess, force: pendingForceKill)
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    await reloadDetail()
                }
            }
        } message: {
            Text(L10n.fmt("res.killMsg", currentProcess.name, currentProcess.pid))
        }
    }

    // MARK: - Sub-Tab Views

    @ViewBuilder
    private func overviewTabContent(proc: ProcessItem) -> some View {
        // AI inline annotation if already analyzed
        if let ann = viewModel.processAIAnnotations[proc.aiAnnotationKey] {
            AIInlineAnnotationBadge(annotation: ann)
        }

        // Key metadata card
        VStack(alignment: .leading, spacing: 10) {
            if !proc.executablePath.isEmpty {
                detailCopyRow(
                    label: L10n.t("proc.insp.execPath"),
                    value: proc.executablePath,
                    canReveal: true
                )
            }

            if let cwd = detail?.workingDirectory, !cwd.isEmpty {
                Divider().opacity(0.6)
                detailCopyRow(
                    label: L10n.t("proc.insp.cwd"),
                    value: cwd,
                    canReveal: true
                )
            }

            if let cmd = detail?.commandLine, !cmd.isEmpty {
                Divider().opacity(0.6)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(L10n.t("proc.insp.cmdLine"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(PulseTheme.textSecondary)
                        Spacer()
                        Text(L10n.t("proc.insp.copyCmd"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(PulseTheme.primaryDark)
                            .contentShape(Rectangle())
                            .onTapGesture { copyToClipboard(cmd) }
                    }
                    Text(verbatim: cmd)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(PulseTheme.textPrimary)
                        .textSelection(.enabled)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.canvasBg))
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

        // Signature + Runtime Stats Card
        if let d = detail {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Text(L10n.t("proc.insp.codeSign"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(PulseTheme.textSecondary)
                        .frame(width: 112, alignment: .leading)
                    if !d.codeSignSummary.isEmpty {
                        BadgePill(
                            text: d.codeSignSummary,
                            fg: d.isAppleSigned ? PulseTheme.primaryDark : (d.isSigned ? PulseTheme.blue : PulseTheme.coral),
                            bg: d.isAppleSigned ? PulseTheme.primaryTint : (d.isSigned ? PulseTheme.blueTint : PulseTheme.coralTint)
                        )
                    } else {
                        Text("—").font(.system(size: 12)).foregroundColor(PulseTheme.textMuted)
                    }
                    Spacer()
                }

                Divider().opacity(0.55)

                HStack(spacing: 18) {
                    HStack(spacing: 6) {
                        Text(L10n.t("proc.insp.cpuTime"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(PulseTheme.textSecondary)
                        Text(verbatim: d.cpuTime.isEmpty ? "—" : d.cpuTime)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(PulseTheme.textPrimary)
                    }

                    HStack(spacing: 6) {
                        Text(L10n.t("proc.insp.openFDs"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(PulseTheme.textSecondary)
                        Text(verbatim: "\(d.totalOpenFDCount)")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(PulseTheme.textPrimary)
                    }
                    Spacer()
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        }
    }

    @ViewBuilder
    private var networkTabContent: some View {
        let sockets = detail?.sockets ?? []
        if sockets.isEmpty {
            EmptyStateCard(
                icon: "network.slash",
                title: L10n.t("proc.insp.tabNetwork"),
                subtitle: L10n.t("proc.insp.noSockets")
            )
        } else {
            VStack(spacing: 6) {
                ForEach(sockets) { sock in
                    HStack(spacing: 10) {
                        BadgePill(
                            text: sock.proto,
                            fg: sock.proto == "TCP" ? PulseTheme.primaryDark : PulseTheme.purple,
                            bg: sock.proto == "TCP" ? PulseTheme.primaryTint : PulseTheme.purpleTint
                        )
                        BadgePill(
                            text: sock.state,
                            fg: sock.state == "LISTEN" ? PulseTheme.blue : PulseTheme.textSecondary,
                            bg: sock.state == "LISTEN" ? PulseTheme.blueTint : PulseTheme.canvasBg
                        )
                        if sock.isExposedAllInterfaces {
                            BadgePill(text: L10n.t("ports.exposedTag"), fg: PulseTheme.amber, bg: PulseTheme.amberTint)
                        }
                        Text(verbatim: sock.address)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(PulseTheme.textPrimary)
                            .textSelection(.enabled)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                }
            }
        }
    }

    @ViewBuilder
    private var filesTabContent: some View {
        let allFiles = detail?.openFiles ?? []
        if allFiles.isEmpty {
            EmptyStateCard(
                icon: "doc.text.magnifyingglass",
                title: L10n.t("proc.insp.tabFiles"),
                subtitle: L10n.t("proc.insp.noFiles")
            )
        } else {
            PopSearchField(placeholder: L10n.t("proc.insp.searchFiles"), text: $fileSearchText)

            LazyVStack(spacing: 4) {
                ForEach(filteredOpenFiles, id: \.self) { filePath in
                    HStack(spacing: 8) {
                        Image(systemName: "doc")
                            .font(.system(size: 11))
                            .foregroundColor(PulseTheme.textMuted)
                        Text(verbatim: filePath)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .help(filePath)
                        Spacer(minLength: 6)
                        Image(systemName: "folder")
                            .font(.system(size: 11.5))
                            .foregroundColor(PulseTheme.textSecondary)
                            .frame(width: 22, height: 22)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                PermissionService.revealInFinder(filePath)
                            }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 0.8))
                }
            }
        }
    }

    // MARK: - Helpers

    private func kpiBox(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(1)
            Text(verbatim: value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor(accent)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func detailCopyRow(label: String, value: String, canReveal: Bool) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Text(label)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(PulseTheme.textSecondary)
                .frame(width: 112, alignment: .leading)
            Text(verbatim: value)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundColor(PulseTheme.textPrimary)
                .textSelection(.enabled)
                .lineLimit(2)
                .truncationMode(.middle)
            Spacer(minLength: 4)
            Image(systemName: "doc.on.doc")
                .font(.system(size: 11.5))
                .foregroundColor(PulseTheme.textSecondary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
                .onTapGesture { copyToClipboard(value) }
            if canReveal {
                Image(systemName: "folder")
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
                    .onTapGesture { PermissionService.revealInFinder(value) }
            }
        }
    }

    private func copyToClipboard(_ str: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(str, forType: .string)
        viewModel.showToast(L10n.t("proc.insp.copied"))
    }

    private func reloadDetail() async {
        isLoading = true
        let proc = currentProcess
        detail = await ProcessMonitorCollector.inspectProcess(
            pid: proc.pid,
            executablePath: proc.executablePath,
            appBundlePath: proc.appBundlePath
        )
        isLoading = false
    }

    private func askAIWithFullContext(proc: ProcessItem) {
        var ctx = [
            "PID=\(proc.pid)",
            "CPU=\(String(format: "%.1f%%", proc.cpuPercent))",
            "RAM=\(ByteFormatter.memoryString(proc.memoryBytes))"
        ]
        if let d = detail {
            if !d.user.isEmpty { ctx.append("User=\(d.user)") }
            if d.ppid > 0 { ctx.append("Parent=\(d.parentName)(PID \(d.ppid))") }
            if !d.workingDirectory.isEmpty { ctx.append("CWD=\(d.workingDirectory)") }
            if !d.codeSignSummary.isEmpty { ctx.append("CodeSign=\(d.codeSignSummary)") }
            if !d.commandLine.isEmpty { ctx.append("Command=\(d.commandLine)") }
            if !d.sockets.isEmpty {
                let s = d.sockets.prefix(5).map { "\($0.proto) \($0.address) (\($0.state))" }.joined(separator: "; ")
                ctx.append("Sockets=[\(s)]")
            }
        }
        onClose()
        viewModel.askAI(target: AIAskTarget(
            title: "\(proc.name) (PID \(proc.pid))",
            path: proc.executablePath.isEmpty ? nil : proc.executablePath,
            sizeBytes: proc.memoryBytes,
            category: proc.isSystemProtected ? "Protected Process" : "Active Process",
            extraContext: ctx.joined(separator: ", "),
            kind: .stopProcessOrPort
        ))
    }
}
