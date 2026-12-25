import SwiftUI

struct ResourceMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var showAppQuitConfirm = false

    private var optReport: ResourceOptimizationScanReport? {
        viewModel.resourceOptReport
    }

    private var hasNonSafeSelectedItems: Bool {
        optReport?.selectedItems.contains(where: { !$0.isSafeAuto }) ?? false
    }

    private var nonSafeSelectedNames: String {
        (optReport?.selectedItems.filter { !$0.isSafeAuto } ?? [])
            .map(\.title)
            .joined(separator: "、")
    }

    var body: some View {
        VStack(spacing: 0) {
            // Clean Top Bar (Title + CPU Temperature Pill)
            HStack(spacing: 10) {
                Text(L10n.t("res.title"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                Spacer()

                if let temp = viewModel.telemetry.cpuTemperature {
                    BadgePill(
                        text: String(format: "%.1f°C", temp),
                        fg: temp > 80 ? PulseTheme.coral : PulseTheme.amber,
                        bg: temp > 80 ? PulseTheme.coralTint : PulseTheme.amberTint
                    )
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Disk Storage Bar with 1-click "Smart Junk Scan" shortcut
                    DiskUsageBarCard(
                        usedBytes: viewModel.telemetry.diskUsedBytes,
                        totalBytes: viewModel.telemetry.diskTotalBytes,
                        availableBytes: viewModel.telemetry.diskAvailableBytes,
                        actionTitle: L10n.t("disk.smartScanJunk"),
                        actionIcon: "sparkles"
                    ) {
                        viewModel.activeCleanupTab = .junk
                        viewModel.selectedSection = .cleaner
                        if !viewModel.isScanningJunk {
                            viewModel.startJunkScan()
                        }
                    }

                    // System Resource One-Click Optimizer Card
                    resourceOptimizerCard

                    // 2x2 Real-Time Hardware Waveform Cards (CPU + Memory / Disk I/O + Network)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        cpuCard
                        memoryCard
                        diskCard
                        networkCard
                    }
                }
                .padding(22)
            }
        }
        .onAppear {
            if viewModel.resourceOptReport == nil && !viewModel.isScanningResourceOpt {
                Task { await viewModel.scanResourceOptimization(silent: true) }
            }
        }
        .alert(L10n.t("opt.confirmQuitTitle"), isPresented: $showAppQuitConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.t("opt.confirmQuitAction"), role: .destructive) {
                Task { await viewModel.runSelectedResourceOptimization() }
            }
        } message: {
            Text(L10n.fmt("opt.confirmQuitMsg", nonSafeSelectedNames))
        }
    }

    // MARK: - 0. One-Click System Resource Optimizer Card

    private var resourceOptimizerCard: some View {
        let report = optReport
        let t = viewModel.telemetry
        let score = report?.fluencyScore ?? (t.memoryPercent >= 85 ? 68 : 95)
        let isCritical = (report?.advisories.contains { $0.severity == .critical } == true) || score < 65
        let isWarn = (report?.hasStutterRisk == true) || score < 85

        let statusColor: Color = isCritical ? PulseTheme.coral : (isWarn ? PulseTheme.amber : PulseTheme.primary)
        let statusTint: Color = isCritical ? PulseTheme.coralTint : (isWarn ? PulseTheme.amberTint : PulseTheme.primaryTint)
        let statusLabel: String = isCritical
            ? L10n.fmt("opt.statusCritical", score)
            : (isWarn ? L10n.fmt("opt.statusWarn", score) : L10n.fmt("opt.statusSmooth", score))

        let selectedCount = report?.selectedItems.count ?? 0
        let selectedBytes = report?.selectedReclaimableBytes ?? 0
        let totalItems = report?.items.count ?? 0
        let showList = viewModel.isResourceOptExpanded

        return VStack(alignment: .leading, spacing: 12) {
            // Header Row
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(statusTint)
                        .frame(width: 40, height: 40)
                    Image(systemName: isCritical ? "bolt.trianglebadge.exclamationmark.fill" : "bolt.heart.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(statusColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(L10n.t("opt.title"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)

                        BadgePill(text: statusLabel, fg: statusColor, bg: statusTint)

                        if let days = report?.uptimeDays, days >= 3 {
                            BadgePill(
                                text: L10n.fmt("opt.uptimeBadge", days),
                                fg: days >= 7 ? PulseTheme.amber : PulseTheme.textSecondary,
                                bg: days >= 7 ? PulseTheme.amberTint : PulseTheme.canvasBg
                            )
                        }
                    }

                    Text(optimizerSummarySubtitle(report: report, telemetry: t))
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer(minLength: 8)

                HStack(spacing: 8) {
                    if totalItems > 0 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                viewModel.isResourceOptExpanded.toggle()
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(showList ? L10n.t("opt.collapseList") : L10n.fmt("opt.expandList", totalItems))
                                    .font(.system(size: 11.5, weight: .medium))
                                Image(systemName: showList ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundColor(PulseTheme.textSecondary)
                            .padding(.horizontal, 10)
                            .frame(height: 30)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.canvasBg))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        Task { await viewModel.scanResourceOptimization(silent: false) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(PulseTheme.textSecondary)
                            .frame(width: 30, height: 30)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isScanningResourceOpt || viewModel.isOptimizingResources)
                    .help(L10n.t("opt.rescanHint"))

                    PrimaryGreenButton(
                        title: viewModel.isOptimizingResources
                            ? L10n.t("opt.optimizing")
                            : (selectedCount > 0 && selectedBytes > 0
                                ? L10n.fmt("opt.optimizeSelectedBtn", ByteFormatter.memoryString(selectedBytes))
                                : L10n.t("opt.quickBoostBtn")),
                        icon: viewModel.isOptimizingResources ? "hourglass" : "bolt.fill",
                        disabled: viewModel.isOptimizingResources || viewModel.isScanningResourceOpt
                    ) {
                        if hasNonSafeSelectedItems {
                            showAppQuitConfirm = true
                        } else {
                            Task { await viewModel.runSelectedResourceOptimization() }
                        }
                    }
                }
            }

            // Post-Optimization Result Banner
            if let outcome = viewModel.lastResourceOptOutcome {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 15))
                        .foregroundColor(PulseTheme.primary)

                    Text(
                        L10n.fmt(
                            "opt.outcomeBanner",
                            ByteFormatter.memoryString(outcome.effectiveReclaimedBytes),
                            String(format: "%.0f%%", outcome.beforeMemoryPercent),
                            String(format: "%.0f%%", outcome.afterMemoryPercent),
                            ByteFormatter.memoryString(outcome.beforeSwapBytes),
                            ByteFormatter.memoryString(outcome.afterSwapBytes)
                        )
                    )
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(PulseTheme.primaryDark)
                    .lineLimit(2)

                    Spacer(minLength: 4)

                    Button {
                        viewModel.dismissResourceOptOutcome()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundColor(PulseTheme.primaryDark.opacity(0.75))
                            .padding(4)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PulseTheme.primaryTint))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.primaryBorder, lineWidth: 1))
            }

            // System-Level Read-Only Advisories (High Swap / Long Uptime WindowServer Bloat)
            if let advisories = report?.advisories, !advisories.isEmpty {
                VStack(spacing: 7) {
                    ForEach(advisories) { adv in
                        let isCrit = adv.severity == .critical
                        HStack(alignment: .top, spacing: 9) {
                            Image(systemName: isCrit ? "exclamationmark.octagon.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 13.5))
                                .foregroundColor(isCrit ? PulseTheme.coral : PulseTheme.amber)
                                .padding(.top, 1)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(adv.title)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(isCrit ? PulseTheme.coral : PulseTheme.amber)
                                Text(adv.detail)
                                    .font(.system(size: 11.5))
                                    .foregroundColor(PulseTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isCrit ? PulseTheme.coralTint : PulseTheme.amberTint)
                        )
                    }
                }
            }

            // Expandable Tiered Optimization Items List
            if showList, let items = report?.items, !items.isEmpty {
                Divider()

                HStack(spacing: 8) {
                    Text(L10n.t("opt.safetyNote"))
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textMuted)
                    Spacer()
                    Button(L10n.t("opt.selectSafeOnly")) {
                        viewModel.selectSafeResourceOptItemsOnly()
                    }
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(PulseTheme.primaryDark)
                    .buttonStyle(.plain)
                }

                VStack(spacing: 6) {
                    ForEach(items) { item in
                        optimizerItemRow(item)
                    }
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isCritical ? PulseTheme.coral.opacity(0.42) : (isWarn ? PulseTheme.amber.opacity(0.42) : PulseTheme.cardBorder), lineWidth: 1)
        )
    }

    private func optimizerSummarySubtitle(report: ResourceOptimizationScanReport?, telemetry: TelemetrySnapshot) -> String {
        guard let report else {
            return L10n.t("opt.scanningHint")
        }
        if report.items.isEmpty {
            return L10n.fmt(
                "opt.summarySmoothSub",
                String(format: "%.0f%%", telemetry.memoryPercent),
                ByteFormatter.memoryString(telemetry.swapUsedBytes)
            )
        }
        return L10n.fmt(
            "opt.summaryFoundSub",
            report.items.count,
            ByteFormatter.memoryString(report.totalReclaimableBytes),
            ByteFormatter.memoryString(telemetry.swapUsedBytes)
        )
    }

    private func optimizerItemRow(_ item: ResourceOptimizationItem) -> some View {
        HStack(spacing: 10) {
            Button {
                viewModel.toggleResourceOptItem(item.id)
            } label: {
                Image(systemName: item.isSelected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 15))
                    .foregroundColor(item.isSelected ? PulseTheme.primary : PulseTheme.textMuted)
            }
            .buttonStyle(.plain)

            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(item.category.tintColor)
                    .frame(width: 28, height: 28)
                Image(systemName: item.category.systemImage)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(item.category.accentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)

                    BadgePill(
                        text: item.category.localizedTitle,
                        fg: item.category.accentColor,
                        bg: item.category.tintColor
                    )

                    if item.isSafeAuto {
                        BadgePill(
                            text: L10n.t("opt.badgeSafe"),
                            fg: PulseTheme.primaryDark,
                            bg: PulseTheme.primaryTint
                        )
                    } else {
                        BadgePill(
                            text: L10n.t("opt.badgeManual"),
                            fg: PulseTheme.textSecondary,
                            bg: PulseTheme.canvasBg
                        )
                    }
                }

                Text(item.subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            Text(item.memoryBytes > 0 ? ByteFormatter.memoryString(item.memoryBytes) : L10n.t("opt.cacheAuto"))
                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                .foregroundColor(item.memoryBytes >= 1_000_000_000 ? PulseTheme.coral : PulseTheme.textPrimary)
                .monospacedDigit()
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(item.isSelected ? PulseTheme.primaryTint.opacity(0.45) : PulseTheme.canvasBg.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(item.isSelected ? PulseTheme.primaryBorder.opacity(0.75) : PulseTheme.cardBorder.opacity(0.7), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onTapGesture {
            viewModel.toggleResourceOptItem(item.id)
        }
    }

    // MARK: - 1. CPU Live Card (with Per-Core Bars)

    private var cpuCard: some View {
        let t = viewModel.telemetry
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(L10n.t("res.cpu"), systemImage: "cpu.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)
                Text(String(format: "%.1f%%", t.cpuTotalPercent))
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(t.cpuTotalPercent > 80 ? PulseTheme.coral : PulseTheme.primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 8) {
                if t.cpuEfficiencyCoreCount > 0 && t.cpuPerformanceCoreCount > 0 {
                    Text(L10n.fmt("res.userSysEP", t.cpuUserPercent, t.cpuSystemPercent, t.cpuEfficiencyCoreCount, t.cpuPerformanceCoreCount))
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                } else {
                    Text(L10n.fmt("res.userSysCores", t.cpuUserPercent, t.cpuSystemPercent, max(1, t.cpuPerCore.count)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 4)
                if let temp = t.cpuTemperature {
                    Text(String(format: "%.0f°C", temp))
                        .foregroundColor(PulseTheme.amber)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .font(.system(size: 11.5))
            .foregroundColor(PulseTheme.textSecondary)

            LiveWaveformChart(
                values: viewModel.telemetryHistory.map(\.cpuPercent),
                maxValue: 100,
                strokeColor: PulseTheme.primary,
                height: 70
            )

            Spacer(minLength: 0)

            // Taller Per-Core live bars with exact % value above every single core
            if !t.cpuPerCore.isEmpty {
                let eCount = (t.cpuEfficiencyCoreCount > 0 && t.cpuEfficiencyCoreCount < t.cpuPerCore.count) ? t.cpuEfficiencyCoreCount : 0
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(Array(t.cpuPerCore.enumerated()), id: \.offset) { idx, pct in
                        let isEfficiency = eCount > 0 && idx < eCount
                        let pctInt = Int(pct.rounded())
                        let barColor: Color = pct > 80
                            ? PulseTheme.coral
                            : (isEfficiency ? PulseTheme.blue.opacity(0.82) : PulseTheme.primary.opacity(0.86))
                        if eCount > 0 && idx == eCount {
                            Rectangle()
                                .fill(PulseTheme.cardBorder)
                                .frame(width: 1, height: 48)
                                .padding(.horizontal, 1.5)
                                .padding(.bottom, 10)
                        }
                        VStack(spacing: 2) {
                            Text(verbatim: "\(pctInt)%")
                                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(pct > 80 ? PulseTheme.coral : PulseTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                            GeometryReader { g in
                                VStack {
                                    Spacer(minLength: 0)
                                    RoundedRectangle(cornerRadius: 2.5)
                                        .fill(barColor)
                                        .frame(height: max(2.5, g.size.height * min(1, pct / 100)))
                                }
                            }
                            .frame(height: 36)
                            .background(RoundedRectangle(cornerRadius: 2.5).fill(PulseTheme.canvasBg))
                            Text(eCount > 0 ? (isEfficiency ? "E\(idx + 1)" : "P\(idx - eCount + 1)") : "\(idx + 1)")
                                .font(.system(size: 8, weight: .medium, design: .monospaced))
                                .foregroundColor(isEfficiency ? PulseTheme.blue.opacity(0.85) : PulseTheme.textMuted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .help(eCount > 0
                            ? (isEfficiency ? "E\(idx + 1): \(pctInt)%" : "P\(idx - eCount + 1): \(pctInt)%")
                            : "Core \(idx + 1): \(pctInt)%")
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(count: 2) {
            HardwareDetailWindowController.shared.show(.cpu, viewModel: viewModel)
        }
        .help(L10n.t("res.cpuDetailHint"))
    }

    // MARK: - 2. Memory Live Card

    private var memoryCard: some View {
        let t = viewModel.telemetry
        let total = max(1, Double(t.memoryTotalBytes))
        let activeFrac = min(1, max(0, Double(t.memoryActiveBytes) / total))
        let wiredFrac = min(1, max(0, Double(t.memoryWiredBytes) / total))
        let compFrac = min(1, max(0, Double(t.memoryCompressedBytes) / total))
        let freeBytes = max(0, t.memoryTotalBytes - t.memoryUsedBytes)
        let freeFrac = min(1, max(0, Double(freeBytes) / total))

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(L10n.t("res.memory"), systemImage: "memorychip.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)
                Text(String(format: "%.1f%%", t.memoryPercent))
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(t.memoryPercent > 85 ? PulseTheme.coral : PulseTheme.blue)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 6) {
                Text("\(ByteFormatter.memoryString(t.memoryUsedBytes)) / \(ByteFormatter.memoryString(t.memoryTotalBytes))")
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                BadgePill(
                    text: L10n.fmt("res.pressure", t.memoryPressureLabel),
                    fg: t.memoryPressureLevel >= 2 ? PulseTheme.coral : PulseTheme.primaryDark,
                    bg: t.memoryPressureLevel >= 2 ? PulseTheme.coralTint : PulseTheme.primaryTint
                )
                .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 2)
                Text("Swap \(ByteFormatter.memoryString(t.swapUsedBytes))")
                    .foregroundColor(t.swapUsedBytes > 2 * 1024 * 1024 * 1024 ? PulseTheme.coral : PulseTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .font(.system(size: 11.5))
            .foregroundColor(PulseTheme.textSecondary)

            LiveWaveformChart(
                values: viewModel.telemetryHistory.map(\.memoryPercent),
                maxValue: 100,
                strokeColor: t.memoryPercent > 85 ? PulseTheme.coral : PulseTheme.blue,
                height: 60
            )

            // 4-Segment Colored Composition Bar (Active / Wired / Compressed / Available)
            GeometryReader { g in
                HStack(spacing: 2) {
                    Rectangle().fill(PulseTheme.blue).frame(width: max(3, g.size.width * activeFrac))
                    Rectangle().fill(PulseTheme.amber).frame(width: max(3, g.size.width * wiredFrac))
                    Rectangle().fill(PulseTheme.purple).frame(width: max(3, g.size.width * compFrac))
                    Rectangle().fill(PulseTheme.primaryTint)
                }
                .clipShape(Capsule())
            }
            .frame(height: 8)

            Spacer(minLength: 0)

            // 4 Compact Color-Coded Memory Breakdown Mini-Tiles
            HStack(spacing: 6) {
                memoryMiniTile(
                    title: L10n.t("res.memActive"),
                    value: ByteFormatter.memoryString(t.memoryActiveBytes),
                    fraction: activeFrac,
                    accent: PulseTheme.blue
                )
                memoryMiniTile(
                    title: L10n.t("res.memWired"),
                    value: ByteFormatter.memoryString(t.memoryWiredBytes),
                    fraction: wiredFrac,
                    accent: PulseTheme.amber
                )
                memoryMiniTile(
                    title: L10n.t("res.memCompressed"),
                    value: ByteFormatter.memoryString(t.memoryCompressedBytes),
                    fraction: compFrac,
                    accent: PulseTheme.purple
                )
                memoryMiniTile(
                    title: L10n.t("res.memAvailable"),
                    value: ByteFormatter.memoryString(freeBytes),
                    fraction: freeFrac,
                    accent: PulseTheme.primary
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(count: 2) {
            HardwareDetailWindowController.shared.show(.memory, viewModel: viewModel)
        }
        .help(L10n.t("res.cardDetailHint"))
    }

    private func memoryMiniTile(title: String, value: String, fraction: Double, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Circle()
                    .fill(accent)
                    .frame(width: 5.5, height: 5.5)
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: value)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(accent)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Spacer(minLength: 0)
                Text(String(format: "%.0f%%", fraction * 100))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white)
                    Capsule().fill(accent).frame(width: max(3, g.size.width * min(1, max(0, fraction))))
                }
            }
            .frame(height: 3)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.canvasBg))
    }

    // MARK: - 3. Dedicated Disk I/O Live Card (Double-click for per-app Disk Read/Write detail)

    private var diskCard: some View {
        let t = viewModel.telemetry
        let readSeries = viewModel.telemetryHistory.map(\.diskReadMBps)
        let writeSeries = viewModel.telemetryHistory.map(\.diskWriteMBps)
        let peakRead = readSeries.max() ?? t.diskReadMBps
        let peakWrite = writeSeries.max() ?? t.diskWriteMBps
        let maxDisk = max(10.0, max(peakRead, peakWrite))

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(L10n.t("res.diskCardTitle"), systemImage: "internaldrive.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                BadgePill(
                    text: "SSD \(String(format: "%.1f%%", t.diskPercent))",
                    fg: t.diskPercent > 88 ? PulseTheme.coral : PulseTheme.amber,
                    bg: t.diskPercent > 88 ? PulseTheme.coralTint : PulseTheme.amberTint
                )
                .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    Capsule().fill(PulseTheme.amber).frame(width: 10, height: 2.5)
                    Text(verbatim: "\(L10n.t("res.diskRead")) \(String(format: "%.1f MB/s", t.diskReadMBps))")
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(PulseTheme.amber)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                HStack(spacing: 5) {
                    HStack(spacing: 2) {
                        Capsule().fill(PulseTheme.purple).frame(width: 4, height: 2.5)
                        Capsule().fill(PulseTheme.purple).frame(width: 4, height: 2.5)
                    }
                    Text(verbatim: "\(L10n.t("res.diskWrite")) \(String(format: "%.1f MB/s", t.diskWriteMBps))")
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(PulseTheme.purple)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }

            LiveWaveformChart(
                values: readSeries,
                maxValue: maxDisk,
                strokeColor: PulseTheme.amber,
                secondaryValues: writeSeries,
                secondaryColor: PulseTheme.purple,
                height: 102
            )

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Text(verbatim: "\(L10n.t("res.diskRead")) \(L10n.t("res.detailPeak")) \(String(format: "%.1f MB/s", peakRead))")
                    .foregroundColor(PulseTheme.textSecondary)
                Text(verbatim: "\(L10n.t("res.diskWrite")) \(L10n.t("res.detailPeak")) \(String(format: "%.1f MB/s", peakWrite))")
                    .foregroundColor(PulseTheme.textSecondary)
                Spacer(minLength: 4)
                Text(L10n.t("res.diskCardDoubleClickHint"))
                    .foregroundColor(PulseTheme.primaryDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(.system(size: 11))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(count: 2) {
            HardwareDetailWindowController.shared.show(.disk, viewModel: viewModel)
        }
        .help(L10n.t("res.diskCardDoubleClickHint"))
    }

    // MARK: - 4. Dedicated Network Traffic Live Card (Double-click for per-app Upload/Download detail)

    private var networkCard: some View {
        let t = viewModel.telemetry
        let downSeries = viewModel.telemetryHistory.map(\.netDownBps)
        let upSeries = viewModel.telemetryHistory.map(\.netUpBps)
        let peakDown = downSeries.max() ?? t.netDownBps
        let peakUp = upSeries.max() ?? t.netUpBps
        let maxNet = max(1024 * 128, max(peakDown, peakUp))

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(L10n.t("res.netCardTitle"), systemImage: "network")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                BadgePill(text: t.activeInterface, fg: PulseTheme.teal, bg: PulseTheme.tealTint)
                    .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    Capsule().fill(PulseTheme.primary).frame(width: 10, height: 2.5)
                    Text("↓ \(ByteFormatter.speedString(t.netDownBps))")
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(PulseTheme.primary)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                HStack(spacing: 5) {
                    HStack(spacing: 2) {
                        Capsule().fill(PulseTheme.blue).frame(width: 4, height: 2.5)
                        Capsule().fill(PulseTheme.blue).frame(width: 4, height: 2.5)
                    }
                    Text("↑ \(ByteFormatter.speedString(t.netUpBps))")
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(PulseTheme.blue)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }

            LiveWaveformChart(
                values: downSeries,
                maxValue: maxNet,
                strokeColor: PulseTheme.primary,
                secondaryValues: upSeries,
                secondaryColor: PulseTheme.blue,
                height: 102
            )

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Text("↓ \(L10n.t("res.detailPeak")) \(ByteFormatter.speedString(peakDown))")
                    .foregroundColor(PulseTheme.textSecondary)
                Text("↑ \(L10n.t("res.detailPeak")) \(ByteFormatter.speedString(peakUp))")
                    .foregroundColor(PulseTheme.textSecondary)
                Spacer(minLength: 4)
                Text(L10n.t("res.netCardDoubleClickHint"))
                    .foregroundColor(PulseTheme.primaryDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(.system(size: 11))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(count: 2) {
            HardwareDetailWindowController.shared.show(.network, viewModel: viewModel)
        }
        .help(L10n.t("res.netCardDoubleClickHint"))
    }
}
