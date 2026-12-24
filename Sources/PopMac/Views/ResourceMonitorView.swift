import SwiftUI

struct ResourceMonitorView: View {
    @ObservedObject var viewModel: AppViewModel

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
