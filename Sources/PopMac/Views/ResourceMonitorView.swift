import SwiftUI

struct ResourceMonitorView: View {
    @ObservedObject var viewModel: AppViewModel
    enum ProcessSortMode: String, CaseIterable, Identifiable {
        case cpu
        case memory
        case pid
        var id: String { rawValue }
    }

    @State private var searchText = ""
    @State private var sortMode: ProcessSortMode = .cpu
    @State private var selectedAICategory: AIItemCategory? = nil
    @State private var pendingKill: ProcessItem? = nil
    @State private var inspectingProcess: ProcessItem? = nil
    @State private var hoveredProcessID: Int32? = nil

    private var baseFilteredProcesses: [ProcessItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let list = viewModel.processes.filter { proc in
            if q.isEmpty { return true }
            let aiSummary = viewModel.processAIAnnotations[proc.aiAnnotationKey]?.summary ?? ""
            return proc.name.localizedCaseInsensitiveContains(q)
                || String(proc.pid).contains(q)
                || proc.executablePath.localizedCaseInsensitiveContains(q)
                || aiSummary.localizedCaseInsensitiveContains(q)
        }
        return list.sorted { a, b in
            switch sortMode {
            case .cpu:
                if abs(a.cpuPercent - b.cpuPercent) > 0.05 { return a.cpuPercent > b.cpuPercent }
                if a.memoryBytes != b.memoryBytes { return a.memoryBytes > b.memoryBytes }
                return a.pid > b.pid
            case .memory:
                if a.memoryBytes != b.memoryBytes { return a.memoryBytes > b.memoryBytes }
                if abs(a.cpuPercent - b.cpuPercent) > 0.05 { return a.cpuPercent > b.cpuPercent }
                return a.pid > b.pid
            case .pid:
                // Descending PID puts newest processes at top and keeps row order rock-steady
                return a.pid > b.pid
            }
        }
    }

    private var filteredProcesses: [ProcessItem] {
        guard let cat = selectedAICategory else { return baseFilteredProcesses }
        return baseFilteredProcesses.filter { viewModel.processAIAnnotations[$0.aiAnnotationKey]?.category == cat }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 10) {
                Text(L10n.t("res.title"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                HStack(spacing: 5) {
                    Circle()
                        .fill(PulseTheme.primary)
                        .frame(width: 7, height: 7)
                    Text(String(format: "%.1fs", viewModel.refreshInterval))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(PulseTheme.primaryDark)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(PulseTheme.primaryTint))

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

                    // 2x2 Real-Time Hardware Waveform Cards (CPU / GPU / Memory / Disk & Network)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        cpuCard
                        gpuCard
                        memoryCard
                        diskNetworkCard
                    }

                    // Live Process Table
                    processSection
                }
                .padding(22)
            }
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
        .sheet(item: $inspectingProcess) { proc in
            ProcessInspectorSheet(viewModel: viewModel, initialProcess: proc) {
                inspectingProcess = nil
            }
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

    // MARK: - 2. GPU Live Card (IOAccelerator Real-time)

    private var gpuCard: some View {
        let t = viewModel.telemetry
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Label(L10n.t("res.gpu"), systemImage: "display")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)
                Text(String(format: "%.0f%%", t.gpuDevicePercent))
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(t.gpuDevicePercent > 80 ? PulseTheme.coral : PulseTheme.purple)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            HStack(spacing: 6) {
                Text(t.gpuModel)
                    .fontWeight(.semibold)
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if t.gpuCoreCount > 0 {
                    BadgePill(
                        text: L10n.fmt("res.gpuCores", t.gpuCoreCount),
                        fg: PulseTheme.purple,
                        bg: PulseTheme.purpleTint
                    )
                }
                Text(L10n.fmt("res.gpuRenderTiler", t.gpuRendererPercent, t.gpuTilerPercent))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Spacer(minLength: 0)
            }
            .font(.system(size: 11.5))
            .foregroundColor(PulseTheme.textSecondary)

            LiveWaveformChart(
                values: viewModel.telemetryHistory.map(\.gpuPercent),
                maxValue: 100,
                strokeColor: PulseTheme.purple,
                height: 100
            )

            Spacer(minLength: 0)

            HStack {
                Text(L10n.fmt("res.gpuMem", ByteFormatter.memoryString(t.gpuInUseMemoryBytes), ByteFormatter.memoryString(t.gpuAllocMemoryBytes)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .font(.system(size: 11.5))
            .foregroundColor(PulseTheme.textSecondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(count: 2) {
            HardwareDetailWindowController.shared.show(.gpu, viewModel: viewModel)
        }
        .help(L10n.t("res.cardDetailHint"))
    }

    // MARK: - 3. Memory Live Card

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

    // MARK: - 4. Disk I/O & Network Live Card (Dual Stacked Live Waveforms)

    private var diskNetworkCard: some View {
        let t = viewModel.telemetry
        let maxNet = max(
            1024 * 128,
            viewModel.telemetryHistory.map { max($0.netDownBps, $0.netUpBps) }.max() ?? 1024 * 128
        )
        let maxDisk = max(
            10.0,
            viewModel.telemetryHistory.map { max($0.diskReadMBps, $0.diskWriteMBps) }.max() ?? 10.0
        )

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Label(L10n.t("res.netDisk"), systemImage: "arrow.up.arrow.down.circle.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 6)

                BadgePill(text: t.activeInterface, fg: PulseTheme.teal, bg: PulseTheme.tealTint)
                    .fixedSize(horizontal: true, vertical: false)

                Text("\(viewModel.telemetryHistory.count)/60s")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .frame(minHeight: 22)

            // Upper Half: Real-Time Network Throughput (Solid Down / Dashed Up)
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Capsule()
                        .fill(PulseTheme.primary)
                        .frame(width: 10, height: 2)
                    Text("↓ \(ByteFormatter.speedString(t.netDownBps))")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.primary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                HStack(spacing: 4) {
                    HStack(spacing: 2) {
                        Capsule().fill(PulseTheme.blue).frame(width: 4, height: 2)
                        Capsule().fill(PulseTheme.blue).frame(width: 4, height: 2)
                    }
                    Text("↑ \(ByteFormatter.speedString(t.netUpBps))")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.blue)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 4)
            }

            LiveWaveformChart(
                values: viewModel.telemetryHistory.map(\.netDownBps),
                maxValue: maxNet,
                strokeColor: PulseTheme.primary,
                secondaryValues: viewModel.telemetryHistory.map(\.netUpBps),
                secondaryColor: PulseTheme.blue,
                height: 54
            )

            Divider()
                .opacity(0.65)

            // Lower Half: Real-Time Disk Read / Write Throughput (Solid Read / Dashed Write)
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Capsule()
                        .fill(PulseTheme.amber)
                        .frame(width: 10, height: 2)
                    Text(verbatim: "\(L10n.t("res.diskRead")) \(String(format: "%.1f MB/s", t.diskReadMBps))")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.amber)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                HStack(spacing: 4) {
                    HStack(spacing: 2) {
                        Capsule().fill(PulseTheme.purple).frame(width: 4, height: 2)
                        Capsule().fill(PulseTheme.purple).frame(width: 4, height: 2)
                    }
                    Text(verbatim: "\(L10n.t("res.diskWrite")) \(String(format: "%.1f MB/s", t.diskWriteMBps))")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.purple)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 4)

                Label("SSD \(String(format: "%.1f%%", t.diskPercent))", systemImage: "internaldrive")
                    .font(.system(size: 10.5))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            LiveWaveformChart(
                values: viewModel.telemetryHistory.map(\.diskReadMBps),
                maxValue: maxDisk,
                strokeColor: PulseTheme.amber,
                secondaryValues: viewModel.telemetryHistory.map(\.diskWriteMBps),
                secondaryColor: PulseTheme.purple,
                height: 54
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .frame(height: 240)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture(count: 2) {
            HardwareDetailWindowController.shared.show(.netDisk, viewModel: viewModel)
        }
        .help(L10n.t("res.cardDetailHint"))
    }

    // MARK: - Process Ranking Section

    private var processSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Row 1: Section title + Pause/Resume pill + prominent 1-click AI Batch Analysis button
            HStack(spacing: 10) {
                Text("\(L10n.t("res.processes")) (\(filteredProcesses.count))")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                // Lightweight Pause / Resume toggle pill for freezing the process table while reading or clicking
                HStack(spacing: 5) {
                    Image(systemName: viewModel.isProcessListPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text(viewModel.isProcessListPaused ? L10n.t("res.resumeList") : L10n.t("res.pauseList"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .foregroundColor(viewModel.isProcessListPaused ? PulseTheme.amber : PulseTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(viewModel.isProcessListPaused ? PulseTheme.amberTint : PulseTheme.canvasBg)
                )
                .overlay(
                    Capsule().stroke(viewModel.isProcessListPaused ? PulseTheme.amber.opacity(0.45) : PulseTheme.cardBorder, lineWidth: 1)
                )
                .contentShape(Capsule())
                .onTapGesture {
                    viewModel.isProcessListPaused.toggle()
                }

                Spacer(minLength: 8)

                AIBatchAnalyzeButton(
                    isAnalyzing: viewModel.isAnalyzingProcessesAI,
                    hasResult: !viewModel.processAIAnnotations.isEmpty,
                    disabled: viewModel.processes.isEmpty
                ) {
                    let visible = Array(baseFilteredProcesses.prefix(50))
                    Task { await viewModel.analyzeTopProcessesWithAI(visibleProcesses: visible) }
                }
            }

            // Row 2: Unified Sort Pill Control (CPU / RAM / PID) + Aligned Search Bar
            HStack(spacing: 10) {
                PopSegmentedControl(
                    options: [
                        PopSegmentedOption(value: ProcessSortMode.cpu, label: L10n.t("res.sortCPU")),
                        PopSegmentedOption(value: ProcessSortMode.memory, label: L10n.t("res.sortMem")),
                        PopSegmentedOption(value: ProcessSortMode.pid, label: L10n.t("res.sortPID")),
                    ],
                    selection: $sortMode
                )

                PopSearchField(placeholder: L10n.t("res.searchProc"), text: $searchText)
                    .frame(maxWidth: .infinity)
            }

            // Row 3: AI Smart Category Filter Bar (auto-appears once analyzed)
            AICategoryFilterBar(
                annotations: viewModel.processAIAnnotations,
                itemIDs: Array(baseFilteredProcesses.prefix(80)).map(\.aiAnnotationKey),
                usedLLM: viewModel.processAIUsedLLM,
                selectedCategory: $selectedAICategory
            )

            // Table header
            HStack(spacing: 8) {
                Text(L10n.t("res.colProcess")).frame(maxWidth: .infinity, alignment: .leading)
                Text("PID").frame(width: 62, alignment: .trailing)
                Text("CPU").frame(width: 68, alignment: .trailing)
                Text(L10n.t("res.colMemory")).frame(width: 84, alignment: .trailing)
                Text(L10n.t("res.colAction")).frame(width: 126, alignment: .trailing)
            }
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundColor(PulseTheme.textMuted)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg))

            LazyVStack(spacing: 4) {
                ForEach(filteredProcesses.prefix(50)) { proc in
                    HStack(alignment: .center, spacing: 8) {
                        HStack(alignment: .center, spacing: 9) {
                            ProcessIconView(executablePath: proc.executablePath, processName: proc.name, size: 28)

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(verbatim: proc.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(PulseTheme.textPrimary)
                                        .lineLimit(1)
                                    if proc.isSystemProtected {
                                        BadgePill(text: L10n.t("common.protected"), fg: PulseTheme.textMuted, bg: PulseTheme.canvasBg)
                                    }
                                }
                                if !proc.executablePath.isEmpty {
                                    Text(verbatim: proc.executablePath)
                                        .font(.system(size: 10.5))
                                        .foregroundColor(PulseTheme.textMuted)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                        .help(proc.executablePath)
                                }
                                if let ann = viewModel.processAIAnnotations[proc.aiAnnotationKey] {
                                    AIInlineAnnotationBadge(annotation: ann)
                                        .padding(.top, 2)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Text(verbatim: "\(proc.pid)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(PulseTheme.textSecondary)
                            .frame(width: 62, alignment: .trailing)

                        Text(String(format: "%.1f%%", proc.cpuPercent))
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .foregroundColor(proc.cpuPercent > 50 ? PulseTheme.coral : PulseTheme.primaryDark)
                            .frame(width: 68, alignment: .trailing)

                        Text(ByteFormatter.memoryString(proc.memoryBytes))
                            .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                            .foregroundColor(PulseTheme.textPrimary)
                            .frame(width: 84, alignment: .trailing)

                        HStack(spacing: 6) {
                            AskAIPillButton(title: "", tooltip: L10n.t("ai.canDisable")) {
                                viewModel.askAI(target: AIAskTarget(
                                    title: "\(proc.name) (PID \(proc.pid))",
                                    path: proc.executablePath.isEmpty ? nil : proc.executablePath,
                                    sizeBytes: proc.memoryBytes,
                                    category: proc.isSystemProtected ? "Protected Process" : "Active Process",
                                    extraContext: "PID=\(proc.pid), CPU=\(String(format: "%.1f%%", proc.cpuPercent)), RAM=\(ByteFormatter.memoryString(proc.memoryBytes))" + (proc.appBundlePath.map { ", App=\($0)" } ?? ""),
                                    kind: .stopProcessOrPort
                                ))
                            }

                            Group {
                                if !proc.executablePath.isEmpty {
                                    Image(systemName: "folder")
                                        .font(.system(size: 12))
                                        .foregroundColor(PulseTheme.textSecondary)
                                        .frame(width: 22, height: 22)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            PermissionService.revealInFinder(proc.executablePath)
                                        }
                                        .help(L10n.t("common.revealFinder"))
                                } else {
                                    Color.clear.frame(width: 22, height: 22)
                                }
                            }

                            Text(proc.isSystemProtected ? L10n.t("common.protected") : L10n.t("common.kill"))
                                .font(.system(size: 11.5, weight: .medium))
                                .lineLimit(1)
                                .foregroundColor(proc.isSystemProtected ? PulseTheme.textMuted : PulseTheme.coral)
                                .frame(width: 58, height: 25)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(proc.isSystemProtected ? PulseTheme.canvasBg : PulseTheme.coralTint)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .onTapGesture {
                                    if !proc.isSystemProtected {
                                        pendingKill = proc
                                    }
                                }
                        }
                        .frame(width: 126, alignment: .trailing)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(hoveredProcessID == proc.id ? PulseTheme.canvasBg : Color.white)
                    )
                    .overlay(Divider().opacity(0.5), alignment: .bottom)
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .onHover { hovering in
                        hoveredProcessID = hovering ? proc.id : (hoveredProcessID == proc.id ? nil : hoveredProcessID)
                    }
                    .onTapGesture(count: 2) {
                        inspectingProcess = proc
                    }
                    .help(L10n.t("proc.insp.doubleClickHint"))
                }
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }
}
