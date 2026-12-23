import AppKit
import SwiftUI

enum HardwareDetailKind: String, CaseIterable, Hashable {
    case cpu
    case gpu
    case memory
    case netDisk

    var windowTitle: String {
        switch self {
        case .cpu: return L10n.t("res.cpuDetailTitle")
        case .gpu: return L10n.t("res.gpuDetailTitle")
        case .memory: return L10n.t("res.memDetailTitle")
        case .netDisk: return L10n.t("res.netDetailTitle")
        }
    }

    var defaultSize: NSSize {
        switch self {
        case .cpu: return NSSize(width: 820, height: 640)
        case .gpu: return NSSize(width: 720, height: 480)
        case .memory: return NSSize(width: 760, height: 600)
        case .netDisk: return NSSize(width: 780, height: 560)
        }
    }
}

/// Manages dedicated resizable, pinnable live windows for CPU, GPU, Memory & Network/Disk.
/// Opened by double-clicking any of the 4 hardware cards in Resource Monitor.
@MainActor
final class HardwareDetailWindowController: NSObject, NSWindowDelegate {
    static let shared = HardwareDetailWindowController()

    private var windows: [HardwareDetailKind: NSWindow] = [:]

    private override init() {
        super.init()
    }

    func show(_ kind: HardwareDetailKind, viewModel: AppViewModel) {
        if let existing = windows[kind] {
            existing.title = kind.windowTitle
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let rootView: AnyView
        switch kind {
        case .cpu:
            rootView = AnyView(CPUDetailMonitorView(viewModel: viewModel))
        case .gpu:
            rootView = AnyView(GPUDetailMonitorView(viewModel: viewModel))
        case .memory:
            rootView = AnyView(MemoryDetailMonitorView(viewModel: viewModel))
        case .netDisk:
            rootView = AnyView(NetDiskDetailMonitorView(viewModel: viewModel))
        }

        let hosting = NSHostingView(rootView: rootView)
        let size = kind.defaultSize
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: size.width, height: size.height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = kind.windowTitle
        win.minSize = NSSize(width: 580, height: 420)
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.contentView = hosting
        win.center()
        // Slight cascade offset if other hardware windows are already open
        let offset = CGFloat(windows.count) * 26
        if offset > 0 {
            var frame = win.frame
            frame.origin.x += offset
            frame.origin.y -= offset
            win.setFrame(frame, display: false)
        }

        windows[kind] = win
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        guard let closedWin = notification.object as? NSWindow else { return }
        for (k, w) in windows where w === closedWin {
            windows.removeValue(forKey: k)
            break
        }
    }
}

// MARK: - Shared Metric Tile & Top-5 Process Helpers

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

                        TopProcessLocateButton(path: p.executablePath)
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

    private let coreGridCols = [
        GridItem(.adaptive(minimum: 175, maximum: 260), spacing: 12)
    ]

    var body: some View {
        let t = viewModel.telemetry
        let cores = t.cpuPerCore
        let eCount = (t.cpuEfficiencyCoreCount > 0 && t.cpuEfficiencyCoreCount < cores.count) ? t.cpuEfficiencyCoreCount : 0
        let eAvg: Double = eCount > 0 ? cores.prefix(eCount).reduce(0, +) / Double(eCount) : 0
        let pCount = max(0, cores.count - eCount)
        let pAvg: Double = (eCount > 0 && pCount > 0) ? cores.dropFirst(eCount).reduce(0, +) / Double(pCount) : 0
        let idlePct = max(0, 100.0 - t.cpuTotalPercent)
        let topCPUProcs = Array(viewModel.processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5))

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

                if let temp = t.cpuTemperature {
                    BadgePill(
                        text: String(format: "%.0f°C", temp),
                        fg: temp > 80 ? PulseTheme.coral : PulseTheme.amber,
                        bg: temp > 80 ? PulseTheme.coralTint : PulseTheme.amberTint
                    )
                }

                Text(String(format: "%.1f%%", t.cpuTotalPercent))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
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
                                Circle().fill(PulseTheme.primary).frame(width: 7, height: 7)
                                Text(String(format: "%.1fs", viewModel.refreshInterval))
                                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                        }

                        LiveWaveformChart(
                            values: viewModel.telemetryHistory.map(\.cpuPercent),
                            maxValue: 100,
                            strokeColor: t.cpuTotalPercent > 80 ? PulseTheme.coral : PulseTheme.primary,
                            height: 110,
                            interactive: true,
                            timestamps: viewModel.telemetryHistory.map(\.timestamp),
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
                            let series: [Double] = viewModel.telemetryHistory.map { pt in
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
                                    timestamps: viewModel.telemetryHistory.map(\.timestamp),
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
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(pct > 80 ? PulseTheme.coral.opacity(0.45) : PulseTheme.cardBorder, lineWidth: 1)
                            )
                        }
                    }

                    // Top 5 CPU-Consuming Processes (matched with Memory Detail Window)
                    if !topCPUProcs.isEmpty {
                        TopProcessesRankCard(
                            viewModel: viewModel,
                            title: L10n.t("res.cpuTopProcs"),
                            icon: "cpu.fill",
                            iconColor: PulseTheme.primary,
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
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
            Text(verbatim: String(format: "%.1f%%", percent))
                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                .foregroundColor(percent > 80 ? PulseTheme.coral : color)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(tint.opacity(0.7)))
    }
}

// MARK: - 2. GPU Real-Time Detail Window

private struct GPUDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        let t = viewModel.telemetry
        let gpuSeries = viewModel.telemetryHistory.map(\.gpuPercent)
        let peakGpu = gpuSeries.max() ?? t.gpuDevicePercent
        let avgGpu = gpuSeries.isEmpty ? t.gpuDevicePercent : (gpuSeries.reduce(0, +) / Double(gpuSeries.count))
        let vramRatio: Double = t.gpuAllocMemoryBytes > 0
            ? min(1.0, Double(t.gpuInUseMemoryBytes) / Double(t.gpuAllocMemoryBytes))
            : 0

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.purpleTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "display")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.purple)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(L10n.t("res.gpuDetailTitle"))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                        if t.gpuCoreCount > 0 {
                            BadgePill(text: L10n.fmt("res.gpuCores", t.gpuCoreCount), fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                        }
                    }
                    Text("\(t.gpuModel) · \(L10n.fmt("res.gpuRenderTiler", t.gpuRendererPercent, t.gpuTilerPercent))")
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                Text(String(format: "%.0f%%", t.gpuDevicePercent))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundColor(t.gpuDevicePercent > 80 ? PulseTheme.coral : PulseTheme.purple)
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
                            BadgePill(
                                text: "\(L10n.t("res.detailPeak")) \(String(format: "%.0f%%", peakGpu))",
                                fg: PulseTheme.purple,
                                bg: PulseTheme.purpleTint
                            )
                            BadgePill(
                                text: "\(L10n.t("res.detailAvg")) \(String(format: "%.1f%%", avgGpu))",
                                fg: PulseTheme.textSecondary,
                                bg: PulseTheme.canvasBg
                            )
                            Spacer()
                            HStack(spacing: 5) {
                                Circle().fill(PulseTheme.purple).frame(width: 7, height: 7)
                                Text(String(format: "%.1fs", viewModel.refreshInterval))
                                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                        }

                        LiveWaveformChart(
                            values: gpuSeries,
                            maxValue: 100,
                            strokeColor: t.gpuDevicePercent > 80 ? PulseTheme.coral : PulseTheme.purple,
                            height: 145,
                            interactive: true,
                            timestamps: viewModel.telemetryHistory.map(\.timestamp),
                            primaryLabel: "GPU",
                            valueFormatter: { String(format: "%.0f%%", $0) }
                        )
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        HardwareMetricKPIBox(
                            title: L10n.t("res.gpuRendererLabel"),
                            value: String(format: "%.0f%%", t.gpuRendererPercent),
                            subtitle: "IOAccelerator Renderer Utilization",
                            accent: t.gpuRendererPercent > 80 ? PulseTheme.coral : PulseTheme.purple,
                            progress: t.gpuRendererPercent / 100.0
                        )
                        HardwareMetricKPIBox(
                            title: L10n.t("res.gpuTilerLabel"),
                            value: String(format: "%.0f%%", t.gpuTilerPercent),
                            subtitle: "IOAccelerator Tiler Utilization",
                            accent: t.gpuTilerPercent > 80 ? PulseTheme.coral : PulseTheme.blue,
                            progress: t.gpuTilerPercent / 100.0
                        )
                        HardwareMetricKPIBox(
                            title: L10n.t("res.gpuInUseVRAM"),
                            value: ByteFormatter.memoryString(t.gpuInUseMemoryBytes),
                            subtitle: "\(L10n.t("res.gpuAllocVRAM")): \(ByteFormatter.memoryString(t.gpuAllocMemoryBytes))",
                            accent: PulseTheme.primary,
                            progress: vramRatio
                        )
                        HardwareMetricKPIBox(
                            title: L10n.t("res.gpuAllocVRAM"),
                            value: ByteFormatter.memoryString(t.gpuAllocMemoryBytes),
                            subtitle: t.gpuModel,
                            accent: PulseTheme.teal,
                            progress: nil
                        )
                    }
                }
                .padding(18)
            }
            .background(PulseTheme.canvasBg)
        }
        .preferredColorScheme(.light)
    }
}

// MARK: - 3. Memory Real-Time Detail Window

private struct MemoryDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        let t = viewModel.telemetry
        let total = max(1, Double(t.memoryTotalBytes))
        let activeFrac = Double(t.memoryActiveBytes) / total
        let wiredFrac = Double(t.memoryWiredBytes) / total
        let compFrac = Double(t.memoryCompressedBytes) / total
        let freeBytes = max(0, t.memoryTotalBytes - t.memoryUsedBytes)
        let topMemProcs = Array(viewModel.processes.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(5))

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

                Text(String(format: "%.1f%%", t.memoryPercent))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundColor(t.memoryPercent > 85 ? PulseTheme.coral : PulseTheme.blue)
                    .monospacedDigit()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Waveform + Segmented Memory Composition Bar
                    VStack(alignment: .leading, spacing: 12) {
                        LiveWaveformChart(
                            values: viewModel.telemetryHistory.map(\.memoryPercent),
                            maxValue: 100,
                            strokeColor: t.memoryPercent > 85 ? PulseTheme.coral : PulseTheme.blue,
                            height: 125,
                            interactive: true,
                            timestamps: viewModel.telemetryHistory.map(\.timestamp),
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

                    // Top 5 Memory-Consuming Processes (shared card with icons + 1-click locate)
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

// MARK: - 4. Network & Disk I/O Real-Time Detail Window

private struct NetDiskDetailMonitorView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        let t = viewModel.telemetry
        let downSeries = viewModel.telemetryHistory.map(\.netDownBps)
        let upSeries = viewModel.telemetryHistory.map(\.netUpBps)
        let peakDown = downSeries.max() ?? t.netDownBps
        let peakUp = upSeries.max() ?? t.netUpBps
        let maxNet = max(1024 * 128, max(peakDown, peakUp))

        let readSeries = viewModel.telemetryHistory.map(\.diskReadMBps)
        let writeSeries = viewModel.telemetryHistory.map(\.diskWriteMBps)
        let peakRead = readSeries.max() ?? t.diskReadMBps
        let peakWrite = writeSeries.max() ?? t.diskWriteMBps
        let maxDisk = max(10.0, max(peakRead, peakWrite))

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.tealTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "arrow.up.arrow.down.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.teal)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(L10n.t("res.netDetailTitle"))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                        BadgePill(text: t.activeInterface, fg: PulseTheme.teal, bg: PulseTheme.tealTint)
                    }
                    Text("\(L10n.t("res.netLegend")) · SSD \(String(format: "%.1f%%", t.diskPercent))")
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Network Throughput Card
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
                            height: 120,
                            interactive: true,
                            timestamps: viewModel.telemetryHistory.map(\.timestamp),
                            primaryLabel: "↓",
                            secondaryLabel: "↑",
                            valueFormatter: { ByteFormatter.speedString($0) }
                        )

                        HStack(spacing: 12) {
                            BadgePill(text: "↓ \(L10n.t("res.detailPeak")) \(ByteFormatter.speedString(peakDown))", fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                            BadgePill(text: "↑ \(L10n.t("res.detailPeak")) \(ByteFormatter.speedString(peakUp))", fg: PulseTheme.blue, bg: PulseTheme.blueTint)
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    // Disk Read/Write I/O Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 14) {
                            Label(L10n.t("res.diskLiveIO"), systemImage: "internaldrive.fill")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Spacer()
                            Text(L10n.fmt("res.diskIO", t.diskReadMBps, t.diskWriteMBps))
                                .font(.system(size: 14, weight: .heavy, design: .monospaced))
                                .foregroundColor(PulseTheme.amber)
                        }

                        LiveWaveformChart(
                            values: readSeries,
                            maxValue: maxDisk,
                            strokeColor: PulseTheme.amber,
                            secondaryValues: writeSeries,
                            secondaryColor: PulseTheme.purple,
                            height: 110,
                            interactive: true,
                            timestamps: viewModel.telemetryHistory.map(\.timestamp),
                            primaryLabel: L10n.t("res.diskRead"),
                            secondaryLabel: L10n.t("res.diskWrite"),
                            valueFormatter: { String(format: "%.1f MB/s", $0) }
                        )

                        HStack(spacing: 12) {
                            BadgePill(text: "R \(L10n.t("res.detailPeak")) \(String(format: "%.1f MB/s", peakRead))", fg: PulseTheme.amber, bg: PulseTheme.amberTint)
                            BadgePill(text: "W \(L10n.t("res.detailPeak")) \(String(format: "%.1f MB/s", peakWrite))", fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    // SSD Capacity Bar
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
    }
}
