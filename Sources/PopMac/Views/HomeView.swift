import AppKit
import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: AppViewModel

    @State private var isBigBtnHovered = false
    @State private var pulseRing = false
    @State private var orbitalSpin = false
    @State private var showCleanAllConfirm = false
    @State private var showCleanSystemConfirm = false
    @State private var showCleanAppConfirm = false

    private var systemCategories: [JunkCategory] {
        viewModel.junkCategories(for: .system)
    }

    private var appCategories: [JunkCategory] {
        viewModel.junkCategories(for: .software)
    }

    private var systemTotalBytes: Int64 {
        viewModel.totalJunkBytes(for: .system)
    }

    private var systemSelectedBytes: Int64 {
        viewModel.selectedJunkBytes(for: .system)
    }

    private var appTotalBytes: Int64 {
        viewModel.totalJunkBytes(for: .software)
    }

    private var appSelectedBytes: Int64 {
        viewModel.selectedJunkBytes(for: .software)
    }

    private var totalSelectedJunkBytes: Int64 {
        viewModel.selectedJunkBytes
    }

    private var totalSelectedJunkFiles: Int {
        viewModel.selectedJunkFileCount
    }

    private var totalFoundJunkBytes: Int64 {
        systemTotalBytes + appTotalBytes
    }

    private var securityScore: Int {
        viewModel.riskReport?.score ?? 100
    }

    private var riskFindings: [RiskFinding] {
        viewModel.riskReport?.findings ?? []
    }

    private var malwareHitsCount: Int {
        viewModel.deepMalwareResult?.hits.count ?? 0
    }

    private var malwareScannedFiles: Int {
        viewModel.deepMalwareResult?.scannedFiles ?? 0
    }

    private var showCompletedHero: Bool {
        !viewModel.isRunningQuickCheckup && viewModel.hasCompletedQuickCheckup
    }

    private var scoreColor: Color {
        if malwareHitsCount > 0 || securityScore < 60 {
            return PulseTheme.coral
        } else if securityScore < 85 {
            return PulseTheme.amber
        }
        return PulseTheme.primary
    }

    private var scoreTint: Color {
        if malwareHitsCount > 0 || securityScore < 60 {
            return PulseTheme.coralTint
        } else if securityScore < 85 {
            return PulseTheme.amberTint
        }
        return PulseTheme.primaryTint
    }

    var body: some View {
        VStack(spacing: 0) {
            topHeaderBar

            ScrollView {
                VStack(spacing: 18) {
                    heroStageCard
                    threePillarResultsGrid

                    if let optReport = viewModel.resourceOptReport, optReport.hasStutterRisk {
                        homeStutterAdvisoryBanner(optReport)
                    }

                    DiskUsageBarCard(
                        usedBytes: viewModel.telemetry.diskUsedBytes,
                        totalBytes: viewModel.telemetry.diskTotalBytes,
                        availableBytes: viewModel.telemetry.diskAvailableBytes
                    )
                }
                .padding(24)
            }
            .background(PulseTheme.canvasBg)
        }
        .alert(L10n.t("home.confirmCleanAllTitle"), isPresented: $showCleanAllConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.t("home.card.cleanNow"), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk(group: nil) }
            }
        } message: {
            Text(L10n.fmt("home.confirmCleanAllMsg", totalSelectedJunkFiles, ByteFormatter.string(totalSelectedJunkBytes)))
        }
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showCleanSystemConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.t("home.card.cleanNow"), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk(group: .system) }
            }
        } message: {
            Text(L10n.fmt("home.confirmCleanAllMsg", viewModel.selectedJunkFileCount(for: .system), ByteFormatter.string(systemSelectedBytes)))
        }
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showCleanAppConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.t("home.card.cleanNow"), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk(group: .software) }
            }
        } message: {
            Text(L10n.fmt("home.confirmCleanAllMsg", viewModel.selectedJunkFileCount(for: .software), ByteFormatter.string(appSelectedBytes)))
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                pulseRing = true
            }
        }
    }

    // MARK: - Home Stutter / Memory Pressure Advisory Banner

    private func homeStutterAdvisoryBanner(_ report: ResourceOptimizationScanReport) -> some View {
        let isCritical = report.advisories.contains { $0.severity == .critical } || report.fluencyScore < 65
        let accent: Color = isCritical ? PulseTheme.coral : PulseTheme.amber
        let tint: Color = isCritical ? PulseTheme.coralTint : PulseTheme.amberTint

        var highlights: [String] = []
        highlights.append(L10n.fmt("opt.homeMemChip", String(format: "%.0f%%", report.memoryPercent)))
        if report.swapUsedBytes >= 1_500_000_000 {
            highlights.append("Swap \(ByteFormatter.memoryString(report.swapUsedBytes))")
        }
        if report.leakedTabCount > 0 {
            highlights.append(L10n.fmt("opt.homeLeakedTabsChip", report.leakedTabCount))
        }
        if report.heavyAppCount > 0 {
            highlights.append(L10n.fmt("opt.homeHeavyAppsChip", report.heavyAppCount))
        }
        if report.uptimeDays >= 7 {
            highlights.append(L10n.fmt("opt.uptimeBadge", report.uptimeDays))
        }

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint)
                    .frame(width: 38, height: 38)
                Image(systemName: isCritical ? "bolt.trianglebadge.exclamationmark.fill" : "gauge.with.dots.needle.67percent")
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundColor(accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(L10n.t("opt.homeAlertTitle"))
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    BadgePill(
                        text: L10n.fmt(isCritical ? "opt.statusCritical" : "opt.statusWarn", report.fluencyScore),
                        fg: accent,
                        bg: tint
                    )
                }

                Text(highlights.joined(separator: " · "))
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                Button {
                    Task { await viewModel.runQuickSafeResourceBoost(fromMenuBar: false) }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.isOptimizingResources ? "hourglass" : "bolt.fill")
                            .font(.system(size: 11.5, weight: .bold))
                        Text(viewModel.isOptimizingResources ? L10n.t("opt.optimizing") : L10n.t("opt.quickBoostBtn"))
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Capsule().fill(PulseTheme.primary))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isOptimizingResources)

                Button {
                    viewModel.openResourceOptimizer()
                } label: {
                    HStack(spacing: 4) {
                        Text(L10n.t("opt.homeInspectBtn"))
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundColor(PulseTheme.textPrimary)
                    .padding(.horizontal, 11)
                    .frame(height: 30)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(PulseTheme.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(accent.opacity(0.42), lineWidth: 1)
        )
    }

    // MARK: - Top Bar

    private var topHeaderBar: some View {
        HStack(spacing: 12) {
            Text(L10n.t("nav.home"))
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(PulseTheme.textPrimary)

            Button {
                viewModel.openFullDiskAccessGuide()
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(viewModel.hasFullDiskAccess ? PulseTheme.primary : PulseTheme.amber)
                        .frame(width: 6, height: 6)
                    Text(viewModel.hasFullDiskAccess ? L10n.t("perm.fdaGranted") : L10n.t("perm.standard"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(viewModel.hasFullDiskAccess ? PulseTheme.primaryDark : PulseTheme.amber)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(viewModel.hasFullDiskAccess ? PulseTheme.primaryTint : PulseTheme.amberTint)
                )
            }
            .buttonStyle(.plain)

            Spacer(minLength: 8)

            if let completedAt = viewModel.quickCheckupCompletedAt, !viewModel.isRunningQuickCheckup {
                Text(L10n.fmt("home.lastCheckupFmt", Self.timeFormatter.string(from: completedAt)))
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textMuted)
            }

            if viewModel.lastFreedBytesForShare > 0 {
                Button {
                    viewModel.openShareCenter(freedBytes: viewModel.lastFreedBytesForShare)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 11.5, weight: .bold))
                        Text(L10n.t("share.postCleanBtn"))
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundColor(PulseTheme.primaryDark)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Capsule().fill(PulseTheme.primaryTint))
                    .overlay(Capsule().stroke(PulseTheme.primaryBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 13)
        .background(Color.white)
        .overlay(Divider(), alignment: .bottom)
    }

    // MARK: - Centerpiece Hero Stage

    private var heroStageCard: some View {
        Group {
            if viewModel.isRunningQuickCheckup {
                scanningHeroContent
            } else if showCompletedHero {
                completedHeroContent
            } else {
                idleHeroContent
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(PulseTheme.heroGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(PulseTheme.primaryBorder.opacity(0.45), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 10, y: 4)
    }

    private var idleHeroContent: some View {
        VStack(spacing: 12) {
            VStack(spacing: 4) {
                Text(L10n.t("home.title"))
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.t("home.subtitle"))
                    .font(.system(size: 12.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 560)
            }

            // Compact Big Circular Emerald One-Click Scan Button (fixed 146x146 container so pulse never shifts layout)
            Button {
                viewModel.startQuickCheckup()
            } label: {
                ZStack {
                    Circle()
                        .fill(PulseTheme.primary.opacity(pulseRing ? 0.10 : 0.18))
                        .frame(width: 146, height: 146)
                        .scaleEffect(pulseRing ? 1.0 : 0.90)

                    Circle()
                        .stroke(PulseTheme.primaryBorder.opacity(0.45), lineWidth: 1.4)
                        .frame(width: 130, height: 130)

                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.04, green: 0.78, blue: 0.49),
                                    Color(red: 0.00, green: 0.59, blue: 0.36)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 116, height: 116)
                        .shadow(
                            color: PulseTheme.primary.opacity(isBigBtnHovered ? 0.45 : 0.28),
                            radius: isBigBtnHovered ? 16 : 11,
                            y: isBigBtnHovered ? 6 : 4
                        )

                    VStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.white)
                        Text(L10n.t("home.bigScanBtn"))
                            .font(.system(size: 16.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(L10n.t("home.bigScanSub"))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.88))
                    }
                }
                .frame(width: 146, height: 146)
            }
            .buttonStyle(.plain)
            .scaleEffect(isBigBtnHovered ? 1.045 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isBigBtnHovered)
            .contentShape(Circle())
            .onHover { hovering in
                isBigBtnHovered = hovering
            }
        }
    }

    private var scanningHeroContent: some View {
        let pct = Int((viewModel.quickCheckupProgress * 100).rounded())
        return HStack(alignment: .center, spacing: 22) {
            ZStack {
                Circle()
                    .stroke(PulseTheme.primary.opacity(0.14), lineWidth: 6.5)
                    .frame(width: 82, height: 82)

                Circle()
                    .trim(from: 0, to: max(0.06, viewModel.quickCheckupProgress))
                    .stroke(
                        LinearGradient(
                            colors: [PulseTheme.sidebarTop, PulseTheme.primaryDark],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 82, height: 82)
                    .animation(.easeOut(duration: 0.25), value: viewModel.quickCheckupProgress)

                Circle()
                    .trim(from: 0, to: 0.24)
                    .stroke(PulseTheme.primaryBorder.opacity(0.8), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .frame(width: 94, height: 94)
                    .rotationEffect(.degrees(orbitalSpin ? 360 : 0))
                    .animation(.linear(duration: 1.4).repeatForever(autoreverses: false), value: orbitalSpin)

                Text("\(pct)%")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(PulseTheme.primaryDark)
                    .monospacedDigit()
            }
            .frame(width: 96, height: 96)
            .onAppear { orbitalSpin = true }
            .onDisappear { orbitalSpin = false }

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.t("home.scanningTitle"))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)

                Text(liveScanningSubtitle)
                    .font(.system(size: 12.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, minHeight: 17, maxHeight: 17, alignment: .leading)

                FlowingHorizontalProgressBar(progress: max(0.06, viewModel.quickCheckupProgress))
                    .frame(maxWidth: 460)
                    .frame(height: 8)
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            SecondaryOutlineButton(title: L10n.t("home.stopBtn"), icon: "stop.fill") {
                viewModel.stopQuickCheckup()
            }
        }
        .frame(height: 98)
    }

    private var completedHeroContent: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 18) {
                completedHeroSummaryBlock
                Spacer(minLength: 10)
                completedHeroActionButtons
            }

            VStack(alignment: .leading, spacing: 12) {
                completedHeroSummaryBlock
                HStack {
                    Spacer(minLength: 0)
                    completedHeroActionButtons
                }
            }
        }
    }

    private var completedHeroSummaryBlock: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle()
                    .fill(totalFoundJunkBytes > 0 ? PulseTheme.primaryTint : scoreTint)
                    .frame(width: 60, height: 60)
                Circle()
                    .stroke(
                        (totalFoundJunkBytes > 0 ? PulseTheme.primaryBorder : scoreColor.opacity(0.4)),
                        lineWidth: 1.5
                    )
                    .frame(width: 60, height: 60)
                Image(systemName: malwareHitsCount > 0 ? "exclamationmark.shield.fill" : "checkmark.seal.fill")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundColor(malwareHitsCount > 0 ? PulseTheme.coral : PulseTheme.primary)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(
                    totalFoundJunkBytes > 0
                        ? L10n.fmt("home.summaryReadyTitle", ByteFormatter.string(totalFoundJunkBytes))
                        : L10n.t("home.summaryHealthyTitle")
                )
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundColor(PulseTheme.textPrimary)
                .fixedSize(horizontal: true, vertical: false)

                Text(
                    L10n.fmt(
                        "home.summarySubFmt",
                        ByteFormatter.string(systemTotalBytes),
                        ByteFormatter.string(appTotalBytes),
                        securityScore
                    )
                )
                .font(.system(size: 12.5))
                .foregroundColor(PulseTheme.textSecondary)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private var completedHeroActionButtons: some View {
        HStack(spacing: 10) {
            if totalSelectedJunkBytes > 0 {
                PrimaryGreenButton(
                    title: L10n.fmt("home.cleanAllBtn", ByteFormatter.string(totalSelectedJunkBytes)),
                    icon: "trash.fill",
                    disabled: viewModel.isCleaningJunk
                ) {
                    showCleanAllConfirm = true
                }

                SecondaryOutlineButton(
                    title: L10n.t("home.rescanBtn"),
                    icon: "arrow.clockwise",
                    disabled: viewModel.isCleaningJunk
                ) {
                    viewModel.startQuickCheckup()
                }
            } else {
                PrimaryGreenButton(
                    title: L10n.t("home.rescanBtn"),
                    icon: "arrow.clockwise"
                ) {
                    viewModel.startQuickCheckup()
                }
            }
        }
    }

    private var liveScanningSubtitle: String {
        if let p = viewModel.systemJunkScanProgress, viewModel.isScanningSystemJunk {
            return "\(L10n.t("home.card.system.title")): \(p.currentCategoryTitle)"
        }
        if let p = viewModel.appJunkScanProgress, viewModel.isScanningAppJunk {
            return "\(L10n.t("home.card.app.title")): \(p.currentCategoryTitle)"
        }
        if let dp = viewModel.deepMalwareProgress, viewModel.isDeepMalwareScanning {
            if dp.totalFiles > 0 {
                return "\(dp.phaseLabel) (\(dp.scannedFiles)/\(dp.totalFiles))"
            }
            return dp.phaseLabel
        }
        if !viewModel.riskScanStep.isEmpty {
            return viewModel.riskScanStep
        }
        return L10n.t("home.subtitle")
    }

    // MARK: - Three-Pillar Results Grid

    private var threePillarResultsGrid: some View {
        let columns = [
            GridItem(.flexible(minimum: 220), spacing: 14, alignment: .top),
            GridItem(.flexible(minimum: 220), spacing: 14, alignment: .top),
            GridItem(.flexible(minimum: 220), spacing: 14, alignment: .top)
        ]

        return LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
            junkResultCard(
                title: L10n.t("home.card.system.title"),
                desc: L10n.t("home.card.system.desc"),
                icon: "sparkles",
                accent: PulseTheme.primary,
                accentTint: PulseTheme.primaryTint,
                state: viewModel.quickCheckupSystemState,
                progress: viewModel.systemJunkScanProgress,
                categories: systemCategories,
                totalBytes: systemTotalBytes,
                selectedBytes: systemSelectedBytes,
                onClean: { showCleanSystemConfirm = true },
                onDetails: { viewModel.openStorageTab(.junk) }
            )

            junkResultCard(
                title: L10n.t("home.card.app.title"),
                desc: L10n.t("home.card.app.desc"),
                icon: "square.grid.2x2.fill",
                accent: PulseTheme.blue,
                accentTint: PulseTheme.blueTint,
                state: viewModel.quickCheckupAppState,
                progress: viewModel.appJunkScanProgress,
                categories: appCategories,
                totalBytes: appTotalBytes,
                selectedBytes: appSelectedBytes,
                onClean: { showCleanAppConfirm = true },
                onDetails: { viewModel.openStorageTab(.appJunk) }
            )

            riskResultCard
        }
    }

    private func junkResultCard(
        title: String,
        desc: String,
        icon: String,
        accent: Color,
        accentTint: Color,
        state: QuickCheckupStepState,
        progress: JunkScanProgress?,
        categories: [JunkCategory],
        totalBytes: Int64,
        selectedBytes: Int64,
        onClean: @escaping () -> Void,
        onDetails: @escaping () -> Void
    ) -> some View {
        let nonEmpty = categories
            .filter { $0.totalSize > 0 }
            .sorted { $0.totalSize > $1.totalSize }
        let totalItems = nonEmpty.reduce(0) { $0 + $1.items.count }

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(accentTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(accent)
                }

                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                stepStatusBadge(state)
            }

            Divider()

            Group {
                switch state {
                case .idle:
                    VStack(alignment: .leading, spacing: 8) {
                        Text(desc)
                            .font(.system(size: 12.5))
                            .foregroundColor(PulseTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                case .scanning:
                    let catTitle: String = {
                        if let t = progress?.currentCategoryTitle, !t.isEmpty { return t }
                        return L10n.t("home.status.scanning")
                    }()
                    let rawPath = progress?.currentPath ?? ""

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(catTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(PulseTheme.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 6)
                            if let found = progress?.foundBytes, found > 0 {
                                Text(ByteFormatter.string(found))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(accent)
                                    .monospacedDigit()
                            }
                        }
                        .frame(height: 18)

                        FlowingHorizontalProgressBar(
                            progress: max(0.08, progress?.fraction ?? 0.12),
                            colors: [accent.opacity(0.82), accent],
                            trackColor: accentTint
                        )
                        .frame(height: 8)

                        Text(rawPath.isEmpty ? " " : rawPath)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(PulseTheme.textMuted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: .infinity, minHeight: 16, maxHeight: 16, alignment: .leading)
                    }
                    .padding(.top, 4)

                case .done, .cancelled:
                    VStack(alignment: .leading, spacing: 8) {
                        if totalBytes > 0 {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(ByteFormatter.string(totalBytes))
                                    .font(.system(size: 26, weight: .bold, design: .rounded))
                                    .foregroundColor(accent)
                                    .monospacedDigit()
                            }

                            Text(
                                selectedBytes > 0
                                    ? L10n.fmt("home.card.categoriesSelectedFmt", nonEmpty.count, ByteFormatter.string(selectedBytes))
                                    : L10n.fmt("home.card.categoriesFoundFmt", nonEmpty.count, totalItems)
                            )
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(1)

                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(nonEmpty.prefix(3)) { cat in
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(accent.opacity(0.65))
                                            .frame(width: 5, height: 5)
                                        Text(cat.localizedTitle)
                                            .font(.system(size: 12))
                                            .foregroundColor(PulseTheme.textPrimary)
                                            .lineLimit(1)
                                        Spacer(minLength: 6)
                                        Text(ByteFormatter.string(cat.totalSize))
                                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                            .foregroundColor(PulseTheme.textSecondary)
                                            .monospacedDigit()
                                    }
                                }
                            }
                            .padding(.top, 1)
                        } else {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(PulseTheme.primary)
                                Text(L10n.t("home.card.nothingToClean"))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(PulseTheme.primaryDark)
                            }
                            .padding(.top, 8)
                        }
                    }
                }
            }
            .frame(height: 142, alignment: .topLeading)
            .clipped()

            HStack(spacing: 8) {
                if (state == .done || state == .cancelled) && selectedBytes > 0 {
                    PrimaryGreenButton(
                        title: L10n.t("home.card.cleanNow"),
                        icon: "trash",
                        tint: accent,
                        disabled: viewModel.isCleaningJunk,
                        action: onClean
                    )
                }

                Spacer(minLength: 4)

                SecondaryOutlineButton(
                    title: L10n.t("home.card.viewDetails"),
                    icon: "arrow.right",
                    action: onDetails
                )
            }
            .frame(height: 34)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(PulseTheme.cardBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(
                    state == .scanning ? accent.opacity(0.55) : PulseTheme.cardBorder,
                    lineWidth: state == .scanning ? 1.4 : 1
                )
        )
        .shadow(color: Color.black.opacity(0.025), radius: 6, y: 2)
    }

    private var riskResultCard: some View {
        let state = viewModel.quickCheckupRiskState
        let riskFrac: Double = {
            if viewModel.isDeepMalwareScanning {
                return 0.35 + 0.65 * max(0.05, viewModel.deepMalwareProgress?.fraction ?? 0.08)
            }
            return max(0.10, viewModel.riskScanProgress * 0.35)
        }()

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(state == .done ? scoreTint : PulseTheme.purpleTint)
                        .frame(width: 38, height: 38)
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(state == .done ? scoreColor : PulseTheme.purple)
                }

                Text(L10n.t("home.card.risk.title"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                stepStatusBadge(state)
            }

            Divider()

            Group {
                switch state {
                case .idle:
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.t("home.card.risk.desc"))
                            .font(.system(size: 12.5))
                            .foregroundColor(PulseTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                case .scanning:
                    let phaseTitle: String = {
                        if viewModel.isDeepMalwareScanning {
                            let lbl = viewModel.deepMalwareProgress?.phaseLabel ?? ""
                            return lbl.isEmpty ? L10n.t("home.status.scanning") : lbl
                        }
                        return viewModel.riskScanStep.isEmpty ? L10n.t("home.status.scanning") : viewModel.riskScanStep
                    }()
                    let rawPath = viewModel.deepMalwareProgress?.currentPath ?? ""

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(phaseTitle)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(PulseTheme.textPrimary)
                                .lineLimit(1)

                            Spacer(minLength: 6)

                            if let dp = viewModel.deepMalwareProgress, dp.totalFiles > 0 {
                                Text("\(dp.scannedFiles)/\(dp.totalFiles)")
                                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                    .foregroundColor(PulseTheme.purple)
                                    .monospacedDigit()
                            }
                        }
                        .frame(height: 18)

                        FlowingHorizontalProgressBar(
                            progress: riskFrac,
                            colors: [PulseTheme.purple.opacity(0.80), PulseTheme.purple],
                            trackColor: PulseTheme.purpleTint
                        )
                        .frame(height: 8)

                        Text(rawPath.isEmpty ? " " : rawPath)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(PulseTheme.textMuted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: .infinity, minHeight: 16, maxHeight: 16, alignment: .leading)
                    }
                    .padding(.top, 4)

                case .done, .cancelled:
                    let ghostCount = viewModel.tccGhostAppCount
                    let startupCount = viewModel.startupItems.count

                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(securityScore)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(scoreColor)
                                .monospacedDigit()
                            Text(L10n.t("home.card.scoreSuffix"))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(scoreColor)

                            Spacer(minLength: 4)

                            if malwareHitsCount > 0 {
                                Text(L10n.fmt("home.card.malwareHitsBadge", malwareHitsCount))
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(PulseTheme.coral))
                            }
                        }

                        // Quick interactive badges for Ghost TCC Residuals & Startup Items
                        HStack(spacing: 6) {
                            if ghostCount > 0 {
                                Button {
                                    viewModel.openPrivacyGhostResiduals()
                                } label: {
                                    Text(L10n.fmt("home.risk.ghostPillFmt", ghostCount))
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 7.5)
                                        .padding(.vertical, 2.5)
                                        .background(Capsule().fill(Color(red: 0.36, green: 0.42, blue: 0.50)))
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                viewModel.openSecurityTab(.startup)
                            } label: {
                                Text(L10n.fmt("home.risk.startupPillFmt", startupCount))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundColor(PulseTheme.blue)
                                    .padding(.horizontal, 7.5)
                                    .padding(.vertical, 2.5)
                                    .background(Capsule().fill(PulseTheme.blueTint))
                            }
                            .buttonStyle(.plain)
                        }

                        if riskFindings.isEmpty && malwareHitsCount == 0 {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.shield.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(PulseTheme.primary)
                                Text(L10n.t("home.card.riskCleanLine"))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(PulseTheme.primaryDark)
                                    .lineLimit(2)
                            }
                            .padding(.top, 1)
                        } else {
                            let malwareHits = Array((viewModel.deepMalwareResult?.hits ?? []).prefix(2))
                            let remainingFindingSlots = max(0, 3 - malwareHits.count)
                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(malwareHits) { hit in
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(PulseTheme.coral)
                                            .frame(width: 6, height: 6)
                                        Text("\(hit.threatName) · \(hit.displayName)")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(PulseTheme.coral)
                                            .lineLimit(1)
                                    }
                                }
                                ForEach(riskFindings.prefix(remainingFindingSlots)) { finding in
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(severityColor(finding.severity))
                                            .frame(width: 6, height: 6)
                                        Text(finding.title)
                                            .font(.system(size: 12))
                                            .foregroundColor(PulseTheme.textPrimary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .padding(.top, 1)
                        }
                    }
                }
            }
            .frame(height: 142, alignment: .topLeading)
            .clipped()

            HStack {
                Spacer(minLength: 4)
                SecondaryOutlineButton(
                    title: L10n.t("home.card.handleRisk"),
                    icon: "arrow.right"
                ) {
                    viewModel.openSecurityTab(.risk)
                }
            }
            .frame(height: 34)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(PulseTheme.cardBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(
                    state == .scanning ? PulseTheme.purple.opacity(0.55) : PulseTheme.cardBorder,
                    lineWidth: state == .scanning ? 1.4 : 1
                )
        )
        .shadow(color: Color.black.opacity(0.025), radius: 6, y: 2)
    }

    // MARK: - Helpers

    private func stepStatusBadge(_ state: QuickCheckupStepState) -> some View {
        let (text, fg, bg): (String, Color, Color) = {
            switch state {
            case .idle:
                return (L10n.t("home.status.ready"), PulseTheme.textSecondary, PulseTheme.canvasBg)
            case .scanning:
                return (L10n.t("home.status.scanning"), PulseTheme.primaryDark, PulseTheme.primaryTint)
            case .done:
                return (L10n.t("home.status.done"), PulseTheme.primaryDark, PulseTheme.primaryTint)
            case .cancelled:
                return (L10n.t("home.status.cancelled"), PulseTheme.amber, PulseTheme.amberTint)
            }
        }()

        return HStack(spacing: 4) {
            if state == .scanning {
                ProgressView()
                    .controlSize(.mini)
                    .scaleEffect(0.75)
            } else if state == .done {
                Image(systemName: "checkmark")
                    .font(.system(size: 9.5, weight: .bold))
            }
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundColor(fg)
        .padding(.horizontal, 8)
        .frame(height: 23)
        .background(Capsule().fill(bg))
    }

    private func severityColor(_ severity: RiskSeverity) -> Color {
        switch severity {
        case .high: return PulseTheme.coral
        case .medium: return PulseTheme.amber
        case .low: return PulseTheme.blue
        case .safe: return PulseTheme.primary
        }
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()
}
