import AppKit
import SwiftUI

struct MenuBarMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.openWindow) private var openWindow
    @State private var hoveredAction: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 7) {
                    PopMacAppBadgeView(size: 20, frostedOnGreen: false)
                    Text("PopMac")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                }
                Spacer()
                if let temp = viewModel.telemetry.cpuTemperature {
                    BadgePill(text: String(format: "%.0f°C", temp), fg: PulseTheme.amber, bg: PulseTheme.amberTint)
                }
            }

            // 4 live metric tiles
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                miniTile(
                    title: "CPU",
                    value: String(format: "%.1f%%", viewModel.telemetry.cpuTotalPercent),
                    sub: "U \(Int(viewModel.telemetry.cpuUserPercent))% · S \(Int(viewModel.telemetry.cpuSystemPercent))%",
                    color: PulseTheme.primary
                )
                miniTile(
                    title: "GPU",
                    value: String(format: "%.0f%%", viewModel.telemetry.gpuDevicePercent),
                    sub: ByteFormatter.memoryString(viewModel.telemetry.gpuInUseMemoryBytes),
                    color: PulseTheme.purple
                )
                miniTile(
                    title: L10n.t("sidebar.mem"),
                    value: String(format: "%.0f%%", viewModel.telemetry.memoryPercent),
                    sub: "\(ByteFormatter.memoryString(viewModel.telemetry.memoryUsedBytes)) / \(ByteFormatter.memoryString(viewModel.telemetry.memoryTotalBytes))",
                    color: PulseTheme.blue
                )
                miniTile(
                    title: "SSD",
                    value: String(format: "%.0f%%", viewModel.telemetry.diskPercent),
                    sub: "\(L10n.t("disk.available")) \(ByteFormatter.string(viewModel.telemetry.diskAvailableBytes))",
                    color: PulseTheme.amber
                )
            }

            // Clean network + disk speed strip (single icon, no duplicate arrow)
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.blue)
                    Text(ByteFormatter.speedString(viewModel.telemetry.netUpBps))
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundColor(PulseTheme.textPrimary)
                }
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.primary)
                    Text(ByteFormatter.speedString(viewModel.telemetry.netDownBps))
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundColor(PulseTheme.textPrimary)
                }
                Spacer()
                Text("R \(String(format: "%.1f", viewModel.telemetry.diskReadMBps))M/s")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textSecondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

            // Quick Safe System Boost Bar (in-place memory & leaked tab relief + jump to full optimizer)
            menuBarQuickBoostBar

            // Quick Menu Bar Multi-Select Metrics Switcher (3x2 symmetric)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.t("menubar.mode.title"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(PulseTheme.textMuted)
                    Spacer()
                    if !viewModel.menuBarMetrics.isEmpty {
                        Text(L10n.t("menubar.mode.iconOnly"))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(PulseTheme.primaryDark)
                            .contentShape(Rectangle())
                            .onTapGesture { viewModel.clearMenuBarMetrics() }
                    }
                }
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3),
                    spacing: 5
                ) {
                    ForEach(MenuBarMetricItem.allCases) { metric in
                        let active = viewModel.menuBarMetrics.contains(metric)
                        HStack(spacing: 4) {
                            Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 10))
                                .foregroundColor(active ? PulseTheme.primary : PulseTheme.cardBorder)
                            Text(metric.localizedTitle)
                                .font(.system(size: 10.5, weight: active ? .bold : .medium))
                                .foregroundColor(active ? PulseTheme.primaryDark : PulseTheme.textSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 5)
                        .padding(.horizontal, 6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(active ? PulseTheme.primaryTint : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? PulseTheme.primaryBorder : PulseTheme.cardBorder, lineWidth: 1))
                        .contentShape(RoundedRectangle(cornerRadius: 6))
                        .onTapGesture {
                            viewModel.toggleMenuBarMetric(metric)
                        }
                    }
                }
            }

            Divider().opacity(0.6)

            // Crisp custom action pills (zero system blue/purple focus ring)
            HStack(spacing: 7) {
                actionPill(
                    id: "open",
                    title: L10n.t("menubar.open"),
                    isPrimary: true
                ) {
                    openMainWindow(section: nil)
                }

                actionPill(
                    id: "clean",
                    title: L10n.t("nav.cleaner"),
                    isPrimary: false
                ) {
                    openMainWindow(section: .cleaner)
                }

                actionPill(
                    id: "ports",
                    title: L10n.t("nav.ports"),
                    isPrimary: false
                ) {
                    viewModel.activeSecurityTab = .ports
                    openMainWindow(section: .risk)
                }

                Spacer(minLength: 4)

                Text(L10n.t("menubar.quit"))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(hoveredAction == "quit" ? PulseTheme.coral : PulseTheme.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .onHover { hoveredAction = $0 ? "quit" : (hoveredAction == "quit" ? nil : hoveredAction) }
                    .onTapGesture { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 326)
        .background(PulseTheme.canvasBg)
        .preferredColorScheme(.light)
        .onAppear {
            PopMacWindowRouter.openMainWindowCallback = { [openWindow] in
                NSApp.setActivationPolicy(.regular)
                openWindow(id: PopMacWindowRouter.mainWindowID)
                DispatchQueue.main.async {
                    PopMacWindowRouter.bringMainWindowToFront()
                }
            }
            Task {
                await viewModel.sampleTelemetryOnce(includeProcesses: false, forceDiskCapacity: false)
            }
        }
    }

    private var menuBarQuickBoostBar: some View {
        let t = viewModel.telemetry
        let isBusy = viewModel.isMenuBarQuickBoosting || viewModel.isOptimizingResources
        let isHighPressure = t.memoryPercent >= 82 || t.swapUsedBytes >= 3 * 1_073_741_824 || t.memoryPressureLevel >= 2
        let recentOutcome: ResourceOptimizationOutcome? = {
            guard let o = viewModel.lastResourceOptOutcome,
                  Date().timeIntervalSince(o.completedAt) < 120 else { return nil }
            return o
        }()

        return HStack(spacing: 8) {
            Image(systemName: isBusy ? "hourglass" : (isHighPressure ? "bolt.trianglebadge.exclamationmark.fill" : "bolt.heart.fill"))
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(isHighPressure ? PulseTheme.amber : PulseTheme.primary)

            VStack(alignment: .leading, spacing: 1) {
                if isBusy {
                    Text(L10n.t("opt.optimizing"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                } else if let outcome = recentOutcome {
                    Text(L10n.fmt("opt.menubarBoosted", ByteFormatter.memoryString(outcome.effectiveReclaimedBytes)))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(PulseTheme.primaryDark)
                        .lineLimit(1)
                } else {
                    Text(isHighPressure ? L10n.t("opt.menubarStutterHint") : L10n.t("opt.menubarReadyTitle"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)
                }

                Text("Swap \(ByteFormatter.memoryString(t.swapUsedBytes)) · \(L10n.fmt("res.pressure", t.memoryPressureLabel))")
                    .font(.system(size: 9.5))
                    .foregroundColor(t.swapUsedBytes >= 3 * 1_073_741_824 ? PulseTheme.coral : PulseTheme.textMuted)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                Task { await viewModel.runQuickSafeResourceBoost(fromMenuBar: true) }
            } label: {
                Text(isBusy ? L10n.t("opt.optimizingShort") : L10n.t("opt.menubarBoostBtn"))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isBusy ? PulseTheme.primary.opacity(0.55) : PulseTheme.primary)
                    )
            }
            .buttonStyle(.plain)
            .disabled(isBusy)

            Button {
                viewModel.isResourceOptExpanded = true
                openMainWindow(section: .resources)
                Task { await viewModel.scanResourceOptimization(silent: true) }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 22, height: 22)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(PulseTheme.canvasBg))
            }
            .buttonStyle(.plain)
            .help(L10n.t("opt.homeInspectBtn"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isHighPressure ? PulseTheme.amberTint.opacity(0.65) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(isHighPressure ? PulseTheme.amber.opacity(0.45) : PulseTheme.cardBorder, lineWidth: 1)
        )
    }

    private func actionPill(id: String, title: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        let hovered = hoveredAction == id
        return Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: isPrimary ? .semibold : .medium))
                .foregroundColor(isPrimary ? .white : PulseTheme.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(
                            isPrimary
                                ? (hovered ? PulseTheme.primaryDark : PulseTheme.primary)
                                : (hovered ? PulseTheme.primaryTint : Color.white)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(isPrimary ? Color.clear : (hovered ? PulseTheme.primaryBorder : PulseTheme.cardBorder), lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hoveredAction = $0 ? id : (hoveredAction == id ? nil : hoveredAction) }
    }

    private func miniTile(title: String, value: String, sub: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(PulseTheme.textSecondary)
                Spacer()
                Text(value)
                    .font(.system(size: 14.5, weight: .bold, design: .rounded))
                    .foregroundColor(color)
            }
            Text(sub)
                .font(.system(size: 10))
                .foregroundColor(PulseTheme.textMuted)
                .lineLimit(1)
        }
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func openMainWindow(section: NavSection?) {
        if let section {
            viewModel.selectedSection = section
        }
        let popoverWin = NSApp.keyWindow
        NSApp.setActivationPolicy(.regular)
        openWindow(id: PopMacWindowRouter.mainWindowID)

        DispatchQueue.main.async {
            PopMacWindowRouter.bringMainWindowToFront()
            if let popoverWin,
               !popoverWin.canBecomeMain,
               NSStringFromClass(type(of: popoverWin)).contains("MenuBarExtra") {
                popoverWin.orderOut(nil)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            PopMacWindowRouter.bringMainWindowToFront()
        }
    }
}
