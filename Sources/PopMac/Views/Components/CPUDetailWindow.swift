import AppKit
import SwiftUI

enum HardwareDetailKind: String, CaseIterable, Hashable {
    case cpu
    case memory
    case disk
    case network

    var windowTitle: String {
        switch self {
        case .cpu: return L10n.t("res.cpuDetailTitle")
        case .memory: return L10n.t("res.memDetailTitle")
        case .disk: return L10n.t("res.diskDetailTitle")
        case .network: return L10n.t("res.networkDetailTitle")
        }
    }

    var defaultSize: NSSize {
        switch self {
        case .cpu: return NSSize(width: 820, height: 640)
        case .memory: return NSSize(width: 760, height: 600)
        case .disk: return NSSize(width: 840, height: 640)
        case .network: return NSSize(width: 840, height: 640)
        }
    }
}

/// Manages dedicated resizable, pinnable live windows for CPU, Memory, Disk I/O & Network.
/// Opened by double-clicking any of the 4 hardware cards in Resource Monitor.
@MainActor
final class HardwareDetailWindowController: NSObject, NSWindowDelegate {
    static let shared = HardwareDetailWindowController()

    private var windows: [HardwareDetailKind: NSWindow] = [:]
    private weak var lastViewModel: AppViewModel?

    var hasOpenWindows: Bool {
        windows.values.contains { $0.isVisible && !$0.isMiniaturized }
    }

    func isOpen(_ kind: HardwareDetailKind) -> Bool {
        guard let w = windows[kind] else { return false }
        return w.isVisible && !w.isMiniaturized
    }

    func owns(_ window: NSWindow) -> Bool {
        windows.values.contains { $0 === window }
    }

    func bringMainWindowForward() {
        if let mainWin = NSApp.windows.first(where: { $0.level == .normal && !owns($0) }) {
            mainWin.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private override init() {
        super.init()
    }

    func show(_ kind: HardwareDetailKind, viewModel: AppViewModel) {
        self.lastViewModel = viewModel
        if let existing = windows[kind] {
            existing.title = kind.windowTitle
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            viewModel.syncTelemetryTimerState()
            triggerImmediateDetailSample(kind, viewModel: viewModel)
            return
        }

        let rootView: AnyView
        switch kind {
        case .cpu:
            rootView = AnyView(CPUDetailMonitorView(viewModel: viewModel))
        case .memory:
            rootView = AnyView(MemoryDetailMonitorView(viewModel: viewModel))
        case .disk:
            rootView = AnyView(DiskDetailMonitorView(viewModel: viewModel))
        case .network:
            rootView = AnyView(NetworkDetailMonitorView(viewModel: viewModel))
        }

        let hosting = NSHostingView(rootView: rootView.disableMacFocusRing())
        let size = kind.defaultSize
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: size.width, height: size.height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = kind.windowTitle
        win.minSize = NSSize(width: 620, height: 460)
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.contentView = hosting
        win.center()
        let offset = CGFloat(windows.count) * 26
        if offset > 0 {
            var frame = win.frame
            frame.origin.x += offset
            frame.origin.y -= offset
            win.setFrame(frame, display: false)
        }

        windows[kind] = win
        win.makeKeyAndOrderFront(nil)
        win.makeFirstResponder(nil)
        NSApp.activate(ignoringOtherApps: true)
        viewModel.syncTelemetryTimerState()
        triggerImmediateDetailSample(kind, viewModel: viewModel)
    }

    private func triggerImmediateDetailSample(_ kind: HardwareDetailKind, viewModel: AppViewModel) {
        switch kind {
        case .disk:
            Task { await viewModel.sampleDiskIOProcessesOnce() }
        case .network:
            Task { await viewModel.sampleNetworkIOProcessesOnce() }
        case .cpu, .memory:
            if viewModel.processes.isEmpty {
                Task { await viewModel.sampleTelemetryOnce(includeProcesses: true) }
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        guard let closedWin = notification.object as? NSWindow else { return }
        for (k, w) in windows where w === closedWin {
            windows.removeValue(forKey: k)
            break
        }
        lastViewModel?.syncTelemetryTimerState()
    }
}

// MARK: - Shared Pause Snapshot Button & Helpers

private struct DetailPauseToggleButton: View {
    let isPaused: Bool
    let frozenAt: Date?
    let onToggle: () -> Void

    private static let tf: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()

    var body: some View {
        HStack(spacing: 8) {
            if isPaused, let frozenAt {
                HStack(spacing: 4) {
                    Circle().fill(PulseTheme.amber).frame(width: 6.5, height: 6.5)
                    Text(L10n.fmt("res.pausedSnapshotAt", Self.tf.string(from: frozenAt)))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(PulseTheme.amber)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(PulseTheme.amberTint))
            }

            Button(action: onToggle) {
                HStack(spacing: 5) {
                    Image(systemName: isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 10.5, weight: .bold))
                    Text(isPaused ? L10n.t("res.resumeMonitor") : L10n.t("res.pauseMonitor"))
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(isPaused ? .white : PulseTheme.textPrimary)
                .padding(.horizontal, 11)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isPaused ? PulseTheme.primary : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isPaused ? Color.clear : PulseTheme.cardBorder, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }
}

private struct TopProcessLocateButton: View {
    let path: String
    @State private var isHovered = false

    var body: some View {
        let canLocate = !path.isEmpty && FileManager.default.fileExists(atPath: path)
        if canLocate {
            HStack(spacing: 4) {
                Image(systemName: "folder")
                    .font(.system(size: 10.5, weight: .semibold))
                Text(L10n.t("common.reveal"))
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundColor(isHovered ? PulseTheme.primaryDark : PulseTheme.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovered ? PulseTheme.primaryTint : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(isHovered ? PulseTheme.primary.opacity(0.35) : PulseTheme.cardBorder, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .onHover { isHovered = $0 }
            .onTapGesture {
                let targetPath = ProcessIconCache.enclosingAppPath(for: path) ?? path
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: targetPath)])
            }
            .help(path)
        }
    }
}

private struct DetailKillProcessButton: View {
    let isProtected: Bool
    let action: () -> Void

    var body: some View {
        Text(isProtected ? L10n.t("common.protected") : L10n.t("common.kill"))
            .font(.system(size: 11, weight: .medium))
            .lineLimit(1)
            .foregroundColor(isProtected ? PulseTheme.textMuted : PulseTheme.coral)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isProtected ? Color.white : PulseTheme.coralTint)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(isProtected ? PulseTheme.cardBorder : PulseTheme.coral.opacity(0.28), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .onTapGesture {
                if !isProtected {
                    action()
                }
            }
    }
}

private enum TopProcessMetricMode {
    case cpu
    case memory
}

private struct TopProcessesRankCard: View {
    @ObservedObject var viewModel: AppViewModel
    let title: String
    let icon: String
    let iconColor: Color
    let processes: [ProcessItem]
    let mode: TopProcessMetricMode

    @State private var inspectingProcess: ProcessItem? = nil
    @State private var pendingKill: ProcessItem? = nil
    @State private var hoveredPID: Int32? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(iconColor)
                Text(title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
            }

            VStack(spacing: 6) {
                ForEach(Array(processes.enumerated()), id: \.element.id) { idx, p in
                    let isHovered = hoveredPID == p.pid
                    HStack(spacing: 10) {
                        Text(verbatim: "\(idx + 1)")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(idx == 0 ? iconColor : PulseTheme.textMuted)
                            .frame(width: 18, height: 18)
                            .background(
                                Circle().fill(idx == 0 ? iconColor.opacity(0.14) : Color.white)
                            )

                        ProcessIconView(executablePath: p.executablePath, processName: p.name, size: 24)

                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 6) {
                                Text(verbatim: p.name)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .lineLimit(1)
                                Text(verbatim: "PID \(p.pid)")
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundColor(PulseTheme.textMuted)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            if !p.executablePath.isEmpty {
                                Text(verbatim: p.executablePath)
                                    .font(.system(size: 10))
                                    .foregroundColor(PulseTheme.textMuted)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                        }

                        Spacer(minLength: 8)

                        switch mode {
                        case .cpu:
                            Text(verbatim: String(format: "%.1f%%", p.cpuPercent))
                                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                .foregroundColor(p.cpuPercent > 80 ? PulseTheme.coral : PulseTheme.primary)
                                .monospacedDigit()
                                .frame(minWidth: 54, alignment: .trailing)
                        case .memory:
                            Text(verbatim: ByteFormatter.memoryString(p.memoryBytes))
                                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                .foregroundColor(PulseTheme.blue)
                                .monospacedDigit()
                                .frame(minWidth: 66, alignment: .trailing)
                        }

                        AskAIPillButton(title: "", tooltip: L10n.t("ai.canDisable")) {
                            viewModel.askAI(target: AIAskTarget(
                                title: "\(p.name) (PID \(p.pid))",
                                path: p.executablePath.isEmpty ? nil : p.executablePath,
                                sizeBytes: p.memoryBytes,
                                category: p.isSystemProtected ? "Protected Process" : "Active Process",
                                extraContext: "PID=\(p.pid), CPU=\(String(format: "%.1f%%", p.cpuPercent)), RAM=\(ByteFormatter.memoryString(p.memoryBytes))" + (p.appBundlePath.map { ", App=\($0)" } ?? ""),
                                kind: .stopProcessOrPort
                            ))
                            HardwareDetailWindowController.shared.bringMainWindowForward()
                        }

                        TopProcessLocateButton(path: p.executablePath)

                        DetailKillProcessButton(isProtected: p.isSystemProtected) {
                            pendingKill = p
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(isHovered ? PulseTheme.primaryTint.opacity(0.45) : PulseTheme.canvasBg)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(isHovered ? PulseTheme.primaryBorder.opacity(0.6) : Color.clear, lineWidth: 1)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .onHover { hovering in
                        hoveredPID = hovering ? p.pid : (hoveredPID == p.pid ? nil : hoveredPID)
                    }
                    .onTapGesture(count: 2) {
                        inspectingProcess = p
                    }
                    .help(L10n.t("proc.insp.doubleClickHint"))
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .sheet(item: $inspectingProcess) { proc in
            ProcessInspectorSheet(viewModel: viewModel, initialProcess: proc) {
                inspectingProcess = nil
            }
            .disableMacFocusRing()
        }
        .alert(L10n.t("res.killTitle"), isPresented: Binding(
            get: { pendingKill != nil },
            set: { if !$0 { pendingKill = nil } }
        )) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingKill = nil }
            if let proc = pendingKill {
                Button(L10n.t("res.killNormal"), role: .destructive) {
                    Task { await viewModel.terminateProcess(proc, force: false) }
                    pendingKill = nil
                }
                Button(L10n.t("res.killForce"), role: .destructive) {
                    Task { await viewModel.terminateProcess(proc, force: true) }
                    pendingKill = nil
                }
            }
        } message: {
            if let proc = pendingKill {
                Text(L10n.fmt("res.killMsg", proc.name, proc.pid))
            }
        }
    }
}

private struct HardwareMetricKPIBox: View {
    let title: String
    let value: String
    let subtitle: String
    let accent: Color
    var progress: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(1)
            Text(verbatim: value)
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundColor(accent)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let progress {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(PulseTheme.canvasBg)
                        Capsule()
                            .fill(accent)
                            .frame(width: max(3, g.size.width * min(1, max(0, progress))))
                    }
                }
                .frame(height: 5)
            }
            Text(subtitle)
                .font(.system(size: 10.5))
                .foregroundColor(PulseTheme.textMuted)
                .lineLimit(1)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }
}

// MARK: - 1. CPU Live Per-Core Monitor View

private struct CPUDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isPaused = false
    @State private var frozenTelemetry: TelemetrySnapshot? = nil
    @State private var frozenHistory: [TelemetryPoint]? = nil
    @State private var frozenProcesses: [ProcessItem]? = nil
    @State private var frozenAt: Date? = nil

    private let coreGridCols = [
        GridItem(.adaptive(minimum: 175, maximum: 260), spacing: 12)
    ]

    private func togglePause() {
        if isPaused {
            isPaused = false
            frozenTelemetry = nil
            frozenHistory = nil
            frozenProcesses = nil
            frozenAt = nil
        } else {
            frozenTelemetry = viewModel.telemetry
            frozenHistory = viewModel.telemetryHistory
            frozenProcesses = viewModel.processes
            frozenAt = Date()
            isPaused = true
        }
    }

    var body: some View {
        let t = isPaused ? (frozenTelemetry ?? viewModel.telemetry) : viewModel.telemetry
        let hist = isPaused ? (frozenHistory ?? viewModel.telemetryHistory) : viewModel.telemetryHistory
        let procs = isPaused ? (frozenProcesses ?? viewModel.processes) : viewModel.processes

        let cores = t.cpuPerCore
        let eCount = (t.cpuEfficiencyCoreCount > 0 && t.cpuEfficiencyCoreCount < cores.count) ? t.cpuEfficiencyCoreCount : 0
        let eAvg: Double = eCount > 0 ? cores.prefix(eCount).reduce(0, +) / Double(eCount) : 0
        let pCount = max(0, cores.count - eCount)
        let pAvg: Double = (eCount > 0 && pCount > 0) ? cores.dropFirst(eCount).reduce(0, +) / Double(pCount) : 0
        let idlePct = max(0, 100.0 - t.cpuTotalPercent)
        let topCPUProcs = Array(procs.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(8))

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.primaryTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "cpu.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.primary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("res.cpuDetailTitle"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    HStack(spacing: 10) {
                        if eCount > 0 && pCount > 0 {
                            Text(L10n.fmt("res.userSysEP", t.cpuUserPercent, t.cpuSystemPercent, eCount, pCount))
                        } else {
                            Text(L10n.fmt("res.userSysCores", t.cpuUserPercent, t.cpuSystemPercent, max(1, cores.count)))
                        }
                        Text("· \(L10n.t("res.cpuIdle")) \(String(format: "%.1f%%", idlePct))")
                    }
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                DetailPauseToggleButton(isPaused: isPaused, frozenAt: frozenAt, onToggle: togglePause)

                if let temp = t.cpuTemperature {
                    BadgePill(
                        text: String(format: "%.0f°C", temp),
                        fg: temp > 80 ? PulseTheme.coral : PulseTheme.amber,
                        bg: temp > 80 ? PulseTheme.coralTint : PulseTheme.amberTint
                    )
                }

                Text(String(format: "%.1f%%", t.cpuTotalPercent))
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(t.cpuTotalPercent > 80 ? PulseTheme.coral : PulseTheme.primary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            if eCount > 0 {
                                clusterPill(
                                    title: "\(L10n.t("res.cpuEffCore")) (\(eCount))",
                                    percent: eAvg,
                                    color: PulseTheme.blue,
                                    tint: PulseTheme.blueTint
                                )
                                clusterPill(
                                    title: "\(L10n.t("res.cpuPerfCore")) (\(pCount))",
                                    percent: pAvg,
                                    color: PulseTheme.primary,
                                    tint: PulseTheme.primaryTint
                                )
                            }
                            Spacer()
                            HStack(spacing: 5) {
                                Circle().fill(isPaused ? PulseTheme.amber : PulseTheme.primary).frame(width: 7, height: 7)
                                Text(String(format: "%.1fs", viewModel.refreshInterval))
                                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                        }

                        LiveWaveformChart(
                            values: hist.map(\.cpuPercent),
                            maxValue: 100,
                            strokeColor: t.cpuTotalPercent > 80 ? PulseTheme.coral : PulseTheme.primary,
                            height: 110,
                            interactive: true,
                            timestamps: hist.map(\.timestamp),
                            primaryLabel: "CPU",
                            valueFormatter: { String(format: "%.1f%%", $0) }
                        )
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    LazyVGrid(columns: coreGridCols, spacing: 12) {
                        ForEach(Array(cores.enumerated()), id: \.offset) { idx, pct in
                            let isEff = eCount > 0 && idx < eCount
                            let coreTitle = eCount > 0
                                ? (isEff ? "E\(idx + 1) · \(L10n.t("res.cpuEffCore"))" : "P\(idx - eCount + 1) · \(L10n.t("res.cpuPerfCore"))")
                                : "Core \(idx + 1)"
                            let accent: Color = pct > 80 ? PulseTheme.coral : (isEff ? PulseTheme.blue : PulseTheme.primary)
                            let series: [Double] = hist.map { pt in
                                idx < pt.cpuPerCore.count ? pt.cpuPerCore[idx] : 0
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(verbatim: coreTitle)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(isEff ? PulseTheme.blue : PulseTheme.textPrimary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(verbatim: String(format: "%.0f%%", pct))
                                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                                        .foregroundColor(accent)
                                        .monospacedDigit()
                                }

                                LiveWaveformChart(
                                    values: series,
                                    maxValue: 100,
                                    strokeColor: accent,
                                    height: 54,
                                    interactive: true,
                                    timestamps: hist.map(\.timestamp),
                                    valueFormatter: { String(format: "%.0f%%", $0) }
                                )

                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(PulseTheme.canvasBg)
                                        Capsule()
                                            .fill(accent)
                                            .frame(width: max(3, g.size.width * min(1, max(0, pct / 100))))
                                    }
                                }
                                .frame(height: 5)
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                        }
                    }

                    if !topCPUProcs.isEmpty {
                        TopProcessesRankCard(
                            viewModel: viewModel,
                            title: L10n.t("res.cpuTopProcs"),
                            icon: "flame.fill",
                            iconColor: PulseTheme.coral,
                            processes: topCPUProcs,
                            mode: .cpu
                        )
                    }
                }
                .padding(18)
            }
            .background(PulseTheme.canvasBg)
        }
        .preferredColorScheme(.light)
    }

    private func clusterPill(title: String, percent: Double, color: Color, tint: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
            Text(String(format: "%.0f%%", percent))
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(tint))
    }
}

// MARK: - 2. Memory Real-Time Detail Window

private struct MemoryDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isPaused = false
    @State private var frozenTelemetry: TelemetrySnapshot? = nil
    @State private var frozenHistory: [TelemetryPoint]? = nil
    @State private var frozenProcesses: [ProcessItem]? = nil
    @State private var frozenAt: Date? = nil

    private func togglePause() {
        if isPaused {
            isPaused = false
            frozenTelemetry = nil
            frozenHistory = nil
            frozenProcesses = nil
            frozenAt = nil
        } else {
            frozenTelemetry = viewModel.telemetry
            frozenHistory = viewModel.telemetryHistory
            frozenProcesses = viewModel.processes
            frozenAt = Date()
            isPaused = true
        }
    }

    var body: some View {
        let t = isPaused ? (frozenTelemetry ?? viewModel.telemetry) : viewModel.telemetry
        let hist = isPaused ? (frozenHistory ?? viewModel.telemetryHistory) : viewModel.telemetryHistory
        let procs = isPaused ? (frozenProcesses ?? viewModel.processes) : viewModel.processes

        let total = max(1, Double(t.memoryTotalBytes))
        let activeFrac = Double(t.memoryActiveBytes) / total
        let wiredFrac = Double(t.memoryWiredBytes) / total
        let compFrac = Double(t.memoryCompressedBytes) / total
        let freeBytes = max(0, t.memoryTotalBytes - t.memoryUsedBytes)
        let topMemProcs = Array(procs.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(8))

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.blueTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "memorychip.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.blue)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(L10n.t("res.memDetailTitle"))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                        BadgePill(
                            text: L10n.fmt("res.pressure", t.memoryPressureLabel),
                            fg: t.memoryPressureLevel >= 2 ? PulseTheme.coral : PulseTheme.primaryDark,
                            bg: t.memoryPressureLevel >= 2 ? PulseTheme.coralTint : PulseTheme.primaryTint
                        )
                    }
                    Text("\(ByteFormatter.memoryString(t.memoryUsedBytes)) / \(ByteFormatter.memoryString(t.memoryTotalBytes)) · Swap \(ByteFormatter.memoryString(t.swapUsedBytes))")
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                DetailPauseToggleButton(isPaused: isPaused, frozenAt: frozenAt, onToggle: togglePause)

                Text(String(format: "%.1f%%", t.memoryPercent))
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(t.memoryPercent > 85 ? PulseTheme.coral : PulseTheme.blue)
                    .monospacedDigit()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        LiveWaveformChart(
                            values: hist.map(\.memoryPercent),
                            maxValue: 100,
                            strokeColor: t.memoryPercent > 85 ? PulseTheme.coral : PulseTheme.blue,
                            height: 125,
                            interactive: true,
                            timestamps: hist.map(\.timestamp),
                            primaryLabel: L10n.t("res.memory"),
                            valueFormatter: { pct in
                                let approxBytes = Int64((pct / 100.0) * Double(t.memoryTotalBytes))
                                return "\(String(format: "%.1f%%", pct)) (\(ByteFormatter.memoryString(approxBytes)))"
                            }
                        )

                        GeometryReader { g in
                            HStack(spacing: 2) {
                                Rectangle().fill(PulseTheme.blue).frame(width: max(4, g.size.width * activeFrac))
                                Rectangle().fill(PulseTheme.amber).frame(width: max(4, g.size.width * wiredFrac))
                                Rectangle().fill(PulseTheme.purple).frame(width: max(4, g.size.width * compFrac))
                                Rectangle().fill(PulseTheme.primaryTint)
                            }
                            .clipShape(Capsule())
                        }
                        .frame(height: 10)

                        HStack(spacing: 14) {
                            legendDot(color: PulseTheme.blue, text: "\(L10n.t("res.memActive")) \(ByteFormatter.memoryString(t.memoryActiveBytes))")
                            legendDot(color: PulseTheme.amber, text: "\(L10n.t("res.memWired")) \(ByteFormatter.memoryString(t.memoryWiredBytes))")
                            legendDot(color: PulseTheme.purple, text: "\(L10n.t("res.memCompressed")) \(ByteFormatter.memoryString(t.memoryCompressedBytes))")
                            legendDot(color: PulseTheme.primary, text: "\(L10n.t("res.memAvailable")) \(ByteFormatter.memoryString(freeBytes))")
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        HardwareMetricKPIBox(
                            title: L10n.t("res.memActive"),
                            value: ByteFormatter.memoryString(t.memoryActiveBytes),
                            subtitle: String(format: "%.0f%%", activeFrac * 100),
                            accent: PulseTheme.blue,
                            progress: activeFrac
                        )
                        HardwareMetricKPIBox(
                            title: L10n.t("res.memWired"),
                            value: ByteFormatter.memoryString(t.memoryWiredBytes),
                            subtitle: String(format: "%.0f%%", wiredFrac * 100),
                            accent: PulseTheme.amber,
                            progress: wiredFrac
                        )
                        HardwareMetricKPIBox(
                            title: L10n.t("res.memCompressed"),
                            value: ByteFormatter.memoryString(t.memoryCompressedBytes),
                            subtitle: String(format: "%.0f%%", compFrac * 100),
                            accent: PulseTheme.purple,
                            progress: compFrac
                        )
                        HardwareMetricKPIBox(
                            title: "Swap",
                            value: ByteFormatter.memoryString(t.swapUsedBytes),
                            subtitle: L10n.fmt("res.pressure", t.memoryPressureLabel),
                            accent: t.swapUsedBytes > 2 * 1024 * 1024 * 1024 ? PulseTheme.coral : PulseTheme.primaryDark,
                            progress: nil
                        )
                    }

                    if !topMemProcs.isEmpty {
                        TopProcessesRankCard(
                            viewModel: viewModel,
                            title: L10n.t("res.memTopProcs"),
                            icon: "memorychip.fill",
                            iconColor: PulseTheme.blue,
                            processes: topMemProcs,
                            mode: .memory
                        )
                    }
                }
                .padding(18)
            }
            .background(PulseTheme.canvasBg)
        }
        .preferredColorScheme(.light)
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(1)
        }
    }
}

// MARK: - 3. Dedicated Disk Read/Write Real-Time Detail Window (with Per-App Disk I/O Ranking + Pause Snapshot)

private struct DiskDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    enum DiskSortMode: String, CaseIterable, Identifiable {
        case liveSpeed
        case cumulative
        var id: String { rawValue }
    }

    @State private var isPaused = false
    @State private var frozenTelemetry: TelemetrySnapshot? = nil
    @State private var frozenHistory: [TelemetryPoint]? = nil
    @State private var frozenDiskProcs: [ProcessDiskIOItem]? = nil
    @State private var frozenAt: Date? = nil
    @State private var sortMode: DiskSortMode = .liveSpeed
    @State private var searchText: String = ""
    @State private var inspectingProcess: ProcessItem? = nil
    @State private var pendingKill: ProcessItem? = nil
    @State private var hoveredPID: Int32? = nil

    private func togglePause() {
        if isPaused {
            isPaused = false
            frozenTelemetry = nil
            frozenHistory = nil
            frozenDiskProcs = nil
            frozenAt = nil
        } else {
            frozenTelemetry = viewModel.telemetry
            frozenHistory = viewModel.telemetryHistory
            frozenDiskProcs = viewModel.diskIOProcesses
            frozenAt = Date()
            isPaused = true
        }
    }

    var body: some View {
        let t = isPaused ? (frozenTelemetry ?? viewModel.telemetry) : viewModel.telemetry
        let hist = isPaused ? (frozenHistory ?? viewModel.telemetryHistory) : viewModel.telemetryHistory
        let rawProcs = isPaused ? (frozenDiskProcs ?? viewModel.diskIOProcesses) : viewModel.diskIOProcesses

        let readSeries = hist.map(\.diskReadMBps)
        let writeSeries = hist.map(\.diskWriteMBps)
        let peakRead = readSeries.max() ?? t.diskReadMBps
        let peakWrite = writeSeries.max() ?? t.diskWriteMBps
        let maxDisk = max(10.0, max(peakRead, peakWrite))

        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayedProcs = rawProcs
            .filter { item in
                guard !q.isEmpty else { return true }
                return item.name.localizedCaseInsensitiveContains(q)
                    || String(item.pid).contains(q)
                    || item.executablePath.localizedCaseInsensitiveContains(q)
            }
            .sorted { a, b in
                switch sortMode {
                case .liveSpeed:
                    if a.totalBps != b.totalBps { return a.totalBps > b.totalBps }
                    return a.totalBytes > b.totalBytes
                case .cumulative:
                    if a.totalBytes != b.totalBytes { return a.totalBytes > b.totalBytes }
                    return a.totalBps > b.totalBps
                }
            }

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.amberTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "internaldrive.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.amber)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(L10n.t("res.diskDetailTitle"))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                        BadgePill(
                            text: "SSD \(String(format: "%.1f%%", t.diskPercent))",
                            fg: t.diskPercent > 88 ? PulseTheme.coral : PulseTheme.amber,
                            bg: t.diskPercent > 88 ? PulseTheme.coralTint : PulseTheme.amberTint
                        )
                    }
                    Text(L10n.fmt("res.diskIO", t.diskReadMBps, t.diskWriteMBps))
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                DetailPauseToggleButton(isPaused: isPaused, frozenAt: frozenAt, onToggle: togglePause)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Disk Read/Write Waveform Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 14) {
                            Label(L10n.t("res.diskLiveIO"), systemImage: "internaldrive.fill")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Spacer()
                            Text("\(L10n.t("res.diskRead")) \(String(format: "%.1f MB/s", t.diskReadMBps))")
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .foregroundColor(PulseTheme.amber)
                            Text("\(L10n.t("res.diskWrite")) \(String(format: "%.1f MB/s", t.diskWriteMBps))")
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .foregroundColor(PulseTheme.purple)
                        }

                        LiveWaveformChart(
                            values: readSeries,
                            maxValue: maxDisk,
                            strokeColor: PulseTheme.amber,
                            secondaryValues: writeSeries,
                            secondaryColor: PulseTheme.purple,
                            height: 115,
                            interactive: true,
                            timestamps: hist.map(\.timestamp),
                            primaryLabel: L10n.t("res.diskRead"),
                            secondaryLabel: L10n.t("res.diskWrite"),
                            valueFormatter: { String(format: "%.1f MB/s", $0) }
                        )

                        HStack(spacing: 10) {
                            BadgePill(text: "\(L10n.t("res.diskRead")) \(L10n.t("res.detailPeak")) \(String(format: "%.1f MB/s", peakRead))", fg: PulseTheme.amber, bg: PulseTheme.amberTint)
                            BadgePill(text: "\(L10n.t("res.diskWrite")) \(L10n.t("res.detailPeak")) \(String(format: "%.1f MB/s", peakWrite))", fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    // Per-App Real-Time Disk Read/Write Table
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "externaldrive.badge.timemachine")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(PulseTheme.amber)
                            Text(L10n.t("res.diskTopProcs"))
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)

                            Spacer()

                            PopSegmentedControl(
                                options: [
                                    PopSegmentedOption(value: DiskSortMode.liveSpeed, label: L10n.t("res.sortLiveRate")),
                                    PopSegmentedOption(value: DiskSortMode.cumulative, label: L10n.t("res.sortCumulative"))
                                ],
                                selection: $sortMode
                            )

                            PopSearchField(placeholder: L10n.t("res.searchProcess"), text: $searchText)
                                .frame(width: 170)
                        }

                        if displayedProcs.isEmpty {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small)
                                Text(L10n.t("res.samplingIO"))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        } else {
                            VStack(spacing: 6) {
                                ForEach(Array(displayedProcs.prefix(20).enumerated()), id: \.element.id) { idx, p in
                                    let isHovered = hoveredPID == p.pid
                                    HStack(spacing: 10) {
                                        Text(verbatim: "\(idx + 1)")
                                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                            .foregroundColor(idx < 3 ? PulseTheme.amber : PulseTheme.textMuted)
                                            .frame(width: 20, height: 20)
                                            .background(Circle().fill(idx < 3 ? PulseTheme.amberTint : Color.white))

                                        ProcessIconView(executablePath: p.executablePath, processName: p.name, size: 24)

                                        VStack(alignment: .leading, spacing: 1) {
                                            HStack(spacing: 6) {
                                                Text(verbatim: p.name)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundColor(PulseTheme.textPrimary)
                                                    .lineLimit(1)
                                                Text(verbatim: "PID \(p.pid)")
                                                    .font(.system(size: 10.5, design: .monospaced))
                                                    .foregroundColor(PulseTheme.textMuted)
                                            }
                                            if !p.executablePath.isEmpty {
                                                Text(verbatim: p.executablePath)
                                                    .font(.system(size: 10))
                                                    .foregroundColor(PulseTheme.textMuted)
                                                    .lineLimit(1)
                                                    .truncationMode(.middle)
                                            }
                                        }

                                        Spacer(minLength: 6)

                                        // Live Read / Write Rates
                                        VStack(alignment: .trailing, spacing: 2) {
                                            HStack(spacing: 8) {
                                                Text("\(L10n.t("res.diskRead")) \(ByteFormatter.speedString(p.readBps))")
                                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                                    .foregroundColor(p.readBps > 0 ? PulseTheme.amber : PulseTheme.textMuted)
                                                Text("\(L10n.t("res.diskWrite")) \(ByteFormatter.speedString(p.writeBps))")
                                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                                    .foregroundColor(p.writeBps > 0 ? PulseTheme.purple : PulseTheme.textMuted)
                                            }
                                            Text(L10n.fmt("res.diskCumTotal", ByteFormatter.string(p.totalReadBytes), ByteFormatter.string(p.totalWriteBytes)))
                                                .font(.system(size: 10, design: .monospaced))
                                                .foregroundColor(PulseTheme.textMuted)
                                        }
                                        .monospacedDigit()

                                        AskAIPillButton(title: "", tooltip: L10n.t("ai.canDisable")) {
                                            viewModel.askAI(target: AIAskTarget(
                                                title: "\(p.name) (PID \(p.pid))",
                                                path: p.executablePath.isEmpty ? nil : p.executablePath,
                                                sizeBytes: p.totalBytes,
                                                category: p.isSystemProtected ? "Protected Disk Process" : "Active Disk I/O Process",
                                                extraContext: "PID=\(p.pid), Live Disk Read=\(ByteFormatter.speedString(p.readBps)), Live Disk Write=\(ByteFormatter.speedString(p.writeBps)), Total Read=\(ByteFormatter.string(p.totalReadBytes)), Total Write=\(ByteFormatter.string(p.totalWriteBytes))" + (p.appBundlePath.map { ", App=\($0)" } ?? ""),
                                                kind: .stopProcessOrPort
                                            ))
                                            HardwareDetailWindowController.shared.bringMainWindowForward()
                                        }

                                        TopProcessLocateButton(path: p.executablePath)

                                        DetailKillProcessButton(isProtected: p.isSystemProtected) {
                                            pendingKill = p.asProcessItem()
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(isHovered ? PulseTheme.amberTint.opacity(0.42) : PulseTheme.canvasBg)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .stroke(isHovered ? PulseTheme.amber.opacity(0.45) : Color.clear, lineWidth: 1)
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .onHover { hovering in
                                        hoveredPID = hovering ? p.pid : (hoveredPID == p.pid ? nil : hoveredPID)
                                    }
                                    .onTapGesture(count: 2) {
                                        inspectingProcess = p.asProcessItem()
                                    }
                                    .help(L10n.t("proc.insp.doubleClickHint"))
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    DiskUsageBarCard(
                        usedBytes: t.diskUsedBytes,
                        totalBytes: t.diskTotalBytes,
                        availableBytes: t.diskAvailableBytes
                    )
                }
                .padding(18)
            }
            .background(PulseTheme.canvasBg)
        }
        .preferredColorScheme(.light)
        .sheet(item: $inspectingProcess) { proc in
            ProcessInspectorSheet(viewModel: viewModel, initialProcess: proc) {
                inspectingProcess = nil
            }
            .disableMacFocusRing()
        }
        .alert(L10n.t("res.killTitle"), isPresented: Binding(
            get: { pendingKill != nil },
            set: { if !$0 { pendingKill = nil } }
        )) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingKill = nil }
            if let proc = pendingKill {
                Button(L10n.t("res.killNormal"), role: .destructive) {
                    Task {
                        await viewModel.terminateProcess(proc, force: false)
                        await viewModel.sampleDiskIOProcessesOnce()
                    }
                    pendingKill = nil
                }
                Button(L10n.t("res.killForce"), role: .destructive) {
                    Task {
                        await viewModel.terminateProcess(proc, force: true)
                        await viewModel.sampleDiskIOProcessesOnce()
                    }
                    pendingKill = nil
                }
            }
        } message: {
            if let proc = pendingKill {
                Text(L10n.fmt("res.killMsg", proc.name, proc.pid))
            }
        }
    }
}

// MARK: - 4. Dedicated Network Traffic Real-Time Detail Window (with Per-App Up/Down Ranking + Pause Snapshot)

private struct NetworkDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    enum NetSortMode: String, CaseIterable, Identifiable {
        case liveSpeed
        case cumulative
        var id: String { rawValue }
    }

    @State private var isPaused = false
    @State private var frozenTelemetry: TelemetrySnapshot? = nil
    @State private var frozenHistory: [TelemetryPoint]? = nil
    @State private var frozenNetProcs: [ProcessNetworkIOItem]? = nil
    @State private var frozenAt: Date? = nil
    @State private var sortMode: NetSortMode = .liveSpeed
    @State private var searchText: String = ""
    @State private var inspectingProcess: ProcessItem? = nil
    @State private var pendingKill: ProcessItem? = nil
    @State private var hoveredPID: Int32? = nil

    private func togglePause() {
        if isPaused {
            isPaused = false
            frozenTelemetry = nil
            frozenHistory = nil
            frozenNetProcs = nil
            frozenAt = nil
        } else {
            frozenTelemetry = viewModel.telemetry
            frozenHistory = viewModel.telemetryHistory
            frozenNetProcs = viewModel.networkIOProcesses
            frozenAt = Date()
            isPaused = true
        }
    }

    var body: some View {
        let t = isPaused ? (frozenTelemetry ?? viewModel.telemetry) : viewModel.telemetry
        let hist = isPaused ? (frozenHistory ?? viewModel.telemetryHistory) : viewModel.telemetryHistory
        let rawProcs = isPaused ? (frozenNetProcs ?? viewModel.networkIOProcesses) : viewModel.networkIOProcesses

        let downSeries = hist.map(\.netDownBps)
        let upSeries = hist.map(\.netUpBps)
        let peakDown = downSeries.max() ?? t.netDownBps
        let peakUp = upSeries.max() ?? t.netUpBps
        let maxNet = max(1024 * 128, max(peakDown, peakUp))

        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayedProcs = rawProcs
            .filter { item in
                guard !q.isEmpty else { return true }
                return item.name.localizedCaseInsensitiveContains(q)
                    || String(item.pid).contains(q)
                    || item.executablePath.localizedCaseInsensitiveContains(q)
            }
            .sorted { a, b in
                switch sortMode {
                case .liveSpeed:
                    if a.totalBps != b.totalBps { return a.totalBps > b.totalBps }
                    return a.totalBytes > b.totalBytes
                case .cumulative:
                    if a.totalBytes != b.totalBytes { return a.totalBytes > b.totalBytes }
                    return a.totalBps > b.totalBps
                }
            }

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.tealTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "network")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.teal)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(L10n.t("res.networkDetailTitle"))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                        BadgePill(text: t.activeInterface, fg: PulseTheme.teal, bg: PulseTheme.tealTint)
                    }
                    Text("↓ \(ByteFormatter.speedString(t.netDownBps))  ·  ↑ \(ByteFormatter.speedString(t.netUpBps))")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                DetailPauseToggleButton(isPaused: isPaused, frozenAt: frozenAt, onToggle: togglePause)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Network Throughput Waveform Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 14) {
                            Label(L10n.t("res.netLiveThroughput"), systemImage: "network")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Spacer()
                            Text("↓ \(ByteFormatter.speedString(t.netDownBps))")
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .foregroundColor(PulseTheme.primary)
                            Text("↑ \(ByteFormatter.speedString(t.netUpBps))")
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .foregroundColor(PulseTheme.blue)
                        }

                        LiveWaveformChart(
                            values: downSeries,
                            maxValue: maxNet,
                            strokeColor: PulseTheme.primary,
                            secondaryValues: upSeries,
                            secondaryColor: PulseTheme.blue,
                            height: 115,
                            interactive: true,
                            timestamps: hist.map(\.timestamp),
                            primaryLabel: "↓",
                            secondaryLabel: "↑",
                            valueFormatter: { ByteFormatter.speedString($0) }
                        )

                        HStack(spacing: 10) {
                            BadgePill(text: "↓ \(L10n.t("res.detailPeak")) \(ByteFormatter.speedString(peakDown))", fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                            BadgePill(text: "↑ \(L10n.t("res.detailPeak")) \(ByteFormatter.speedString(peakUp))", fg: PulseTheme.blue, bg: PulseTheme.blueTint)
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    // Per-App Real-Time Upload / Download Table
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.arrow.down.circle.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(PulseTheme.teal)
                            Text(L10n.t("res.netTopProcs"))
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)

                            Spacer()

                            PopSegmentedControl(
                                options: [
                                    PopSegmentedOption(value: NetSortMode.liveSpeed, label: L10n.t("res.sortLiveRate")),
                                    PopSegmentedOption(value: NetSortMode.cumulative, label: L10n.t("res.sortCumulative"))
                                ],
                                selection: $sortMode
                            )

                            PopSearchField(placeholder: L10n.t("res.searchProcess"), text: $searchText)
                                .frame(width: 170)
                        }

                        if displayedProcs.isEmpty {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small)
                                Text(L10n.t("res.samplingIO"))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        } else {
                            VStack(spacing: 6) {
                                ForEach(Array(displayedProcs.prefix(20).enumerated()), id: \.element.id) { idx, p in
                                    let isHovered = hoveredPID == p.pid
                                    HStack(spacing: 10) {
                                        Text(verbatim: "\(idx + 1)")
                                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                            .foregroundColor(idx < 3 ? PulseTheme.teal : PulseTheme.textMuted)
                                            .frame(width: 20, height: 20)
                                            .background(Circle().fill(idx < 3 ? PulseTheme.tealTint : Color.white))

                                        ProcessIconView(executablePath: p.executablePath, processName: p.name, size: 24)

                                        VStack(alignment: .leading, spacing: 1) {
                                            HStack(spacing: 6) {
                                                Text(verbatim: p.name)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundColor(PulseTheme.textPrimary)
                                                    .lineLimit(1)
                                                Text(verbatim: "PID \(p.pid)")
                                                    .font(.system(size: 10.5, design: .monospaced))
                                                    .foregroundColor(PulseTheme.textMuted)
                                            }
                                            if !p.executablePath.isEmpty {
                                                Text(verbatim: p.executablePath)
                                                    .font(.system(size: 10))
                                                    .foregroundColor(PulseTheme.textMuted)
                                                    .lineLimit(1)
                                                    .truncationMode(.middle)
                                            }
                                        }

                                        Spacer(minLength: 6)

                                        // Live Down / Up Rates
                                        VStack(alignment: .trailing, spacing: 2) {
                                            HStack(spacing: 8) {
                                                Text("↓ \(ByteFormatter.speedString(p.downBps))")
                                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                                    .foregroundColor(p.downBps > 0 ? PulseTheme.primary : PulseTheme.textMuted)
                                                Text("↑ \(ByteFormatter.speedString(p.upBps))")
                                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                                    .foregroundColor(p.upBps > 0 ? PulseTheme.blue : PulseTheme.textMuted)
                                            }
                                            Text(L10n.fmt("res.netCumTotal", ByteFormatter.string(p.totalInBytes), ByteFormatter.string(p.totalOutBytes)))
                                                .font(.system(size: 10, design: .monospaced))
                                                .foregroundColor(PulseTheme.textMuted)
                                        }
                                        .monospacedDigit()

                                        AskAIPillButton(title: "", tooltip: L10n.t("ai.canDisable")) {
                                            viewModel.askAI(target: AIAskTarget(
                                                title: "\(p.name) (PID \(p.pid))",
                                                path: p.executablePath.isEmpty ? nil : p.executablePath,
                                                sizeBytes: p.totalBytes,
                                                category: p.isSystemProtected ? "Protected Network Process" : "Active Network Process",
                                                extraContext: "PID=\(p.pid), Live Download=\(ByteFormatter.speedString(p.downBps)), Live Upload=\(ByteFormatter.speedString(p.upBps)), Total In=\(ByteFormatter.string(p.totalInBytes)), Total Out=\(ByteFormatter.string(p.totalOutBytes))" + (p.appBundlePath.map { ", App=\($0)" } ?? ""),
                                                kind: .stopProcessOrPort
                                            ))
                                            HardwareDetailWindowController.shared.bringMainWindowForward()
                                        }

                                        TopProcessLocateButton(path: p.executablePath)

                                        DetailKillProcessButton(isProtected: p.isSystemProtected) {
                                            pendingKill = p.asProcessItem()
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(isHovered ? PulseTheme.tealTint.opacity(0.45) : PulseTheme.canvasBg)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .stroke(isHovered ? PulseTheme.teal.opacity(0.45) : Color.clear, lineWidth: 1)
                                    )
                                    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .onHover { hovering in
                                        hoveredPID = hovering ? p.pid : (hoveredPID == p.pid ? nil : hoveredPID)
                                    }
                                    .onTapGesture(count: 2) {
                                        inspectingProcess = p.asProcessItem()
                                    }
                                    .help(L10n.t("proc.insp.doubleClickHint"))
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                }
                .padding(18)
            }
            .background(PulseTheme.canvasBg)
        }
        .preferredColorScheme(.light)
        .sheet(item: $inspectingProcess) { proc in
            ProcessInspectorSheet(viewModel: viewModel, initialProcess: proc) {
                inspectingProcess = nil
            }
            .disableMacFocusRing()
        }
        .alert(L10n.t("res.killTitle"), isPresented: Binding(
            get: { pendingKill != nil },
            set: { if !$0 { pendingKill = nil } }
        )) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingKill = nil }
            if let proc = pendingKill {
                Button(L10n.t("res.killNormal"), role: .destructive) {
                    Task {
                        await viewModel.terminateProcess(proc, force: false)
                        await viewModel.sampleNetworkIOProcessesOnce()
                    }
                    pendingKill = nil
                }
                Button(L10n.t("res.killForce"), role: .destructive) {
                    Task {
                        await viewModel.terminateProcess(proc, force: true)
                        await viewModel.sampleNetworkIOProcessesOnce()
                    }
                    pendingKill = nil
                }
            }
        } message: {
            if let proc = pendingKill {
                Text(L10n.fmt("res.killMsg", proc.name, proc.pid))
            }
        }
    }
}
