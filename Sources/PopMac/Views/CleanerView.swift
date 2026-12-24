import SwiftUI

struct CleanerView: View {
    @ObservedObject var viewModel: AppViewModel
    var group: JunkGroup = .system
    var embedded: Bool = false
    @State private var showCleanConfirm = false

    private var groupCategories: [JunkCategory] { viewModel.junkCategories(for: group) }
    private var isScanningThisGroup: Bool { viewModel.isScanningJunk(for: group) }
    private var lastScanThisGroup: Date? { viewModel.lastJunkScanAt(for: group) }
    private var progressThisGroup: JunkScanProgress? { viewModel.junkScanProgress(for: group) }
    private var totalBytesThisGroup: Int64 { viewModel.totalJunkBytes(for: group) }
    private var selectedBytesThisGroup: Int64 { viewModel.selectedJunkBytes(for: group) }
    private var selectedFileCountThisGroup: Int { viewModel.selectedJunkFileCount(for: group) }

    var body: some View {
        Group {
            if embedded {
                cleanerSectionsContent
            } else {
                VStack(spacing: 0) {
                    // Top Action Bar
                    HStack(spacing: 10) {
                        Text(L10n.t("nav.cleaner"))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)

                        if viewModel.isScanningJunk {
                            ProgressView()
                                .controlSize(.small)
                            Text(L10n.t("common.scanning"))
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.textSecondary)
                        }

                        Spacer()

                        // Permission status pill
                        Button {
                            viewModel.openFullDiskAccessGuide()
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(viewModel.hasFullDiskAccess ? PulseTheme.primary : PulseTheme.amber)
                                    .frame(width: 6, height: 6)
                                Text(viewModel.hasFullDiskAccess ? L10n.t("perm.fdaGranted") : L10n.t("perm.standard"))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(viewModel.hasFullDiskAccess ? PulseTheme.primaryDark : PulseTheme.amber)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(viewModel.hasFullDiskAccess ? PulseTheme.primaryTint : PulseTheme.amberTint)
                            )
                        }
                        .buttonStyle(.plain)

                        if viewModel.isScanningJunk {
                            SecondaryOutlineButton(title: L10n.t("common.stopScan"), icon: "stop.fill") {
                                viewModel.stopJunkScan()
                            }
                        } else if viewModel.lastJunkScanAt != nil {
                            SecondaryOutlineButton(title: L10n.t("disk.smartScanJunk"), icon: "sparkles") {
                                viewModel.startSmartJunkScan()
                            }
                        }

                        if viewModel.lastJunkScanAt != nil {
                            PrimaryGreenButton(
                                title: viewModel.isCleaningJunk ? L10n.t("common.cleaning") : L10n.t("common.cleanNow"),
                                icon: "sparkles",
                                disabled: viewModel.isCleaningJunk || viewModel.selectedJunkBytes == 0
                            ) {
                                if viewModel.ensureSignedInOrPrompt() {
                                    showCleanConfirm = true
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)

                    ScrollView {
                        VStack(spacing: 16) {
                            DiskUsageBarCard(
                                usedBytes: viewModel.telemetry.diskUsedBytes,
                                totalBytes: viewModel.telemetry.diskTotalBytes,
                                availableBytes: viewModel.telemetry.diskAvailableBytes
                            )
                            cleanerSectionsContent
                        }
                        .padding(22)
                    }
                }
            }
        }
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showCleanConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(selectedBytesThisGroup)), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk(group: group) }
            }
        } message: {
            Text(L10n.fmt("cleaner.confirmMsg", selectedFileCountThisGroup, ByteFormatter.string(selectedBytesThisGroup)))
        }
        .sheet(item: $viewModel.inspectingJunkCategory) { cat in
            JunkDetailSheet(viewModel: viewModel, category: cat) { item in
                viewModel.inspectingJunkCategory = nil
                viewModel.askAI(target: AIAskTarget(
                    title: item.name,
                    path: item.path,
                    sizeBytes: item.size,
                    category: cat.localizedTitle,
                    extraContext: cat.localizedSubtitle
                ))
            }
            .disableMacFocusRing()
        }
    }

    @ViewBuilder
    private var cleanerSectionsContent: some View {
                    if lastScanThisGroup == nil && !isScanningThisGroup {
                        // Prominent Centered Scan Landing Card (does not auto-scan on open)
                        idleScanLandingCard
                    } else if isScanningThisGroup && groupCategories.isEmpty {
                        // Centered Live Scanning Card with Horizontal Flowing Progress Bar
                        scanningProgressCard
                    } else {
                        // Compact Live Re-scan Progress Banner when refreshing existing results
                        if isScanningThisGroup {
                            compactRescanProgressBanner
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }

                        // Hero Summary Banner (scoped to this tab's group)
                        HeroBannerCard(
                            icon: group == .system ? "internaldrive.fill" : "square.grid.2x2.fill",
                            iconColor: group == .system ? PulseTheme.purple : PulseTheme.blue,
                            iconBg: group == .system ? PulseTheme.purpleTint : PulseTheme.blueTint,
                            subtitle: group == .system ? L10n.t("cleaner.heroSub") : L10n.t("cleaner.app.idleSub")
                        ) {
                            HStack(alignment: .firstTextBaseline, spacing: 5) {
                                Text(L10n.t("cleaner.foundPrefix"))
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                Text(ByteFormatter.string(totalBytesThisGroup))
                                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                                    .foregroundColor(PulseTheme.coral)
                                Text(L10n.t("cleaner.reclaimableSelected"))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                Text(ByteFormatter.string(selectedBytesThisGroup))
                                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                                    .foregroundColor(PulseTheme.coral)
                            }
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                        } trailing: {
                            HStack(spacing: 10) {
                                if !viewModel.hasFullDiskAccess {
                                    Button {
                                        viewModel.openFullDiskAccessGuide()
                                    } label: {
                                        Text(L10n.t("perm.grantFDA"))
                                            .font(.system(size: 13, weight: .semibold))
                                            .lineLimit(1)
                                            .foregroundColor(PulseTheme.amber)
                                            .padding(.horizontal, 14)
                                            .frame(height: 40)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(PulseTheme.amberTint)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .stroke(PulseTheme.amber.opacity(0.45), lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }

                                if isScanningThisGroup {
                                    Button {
                                        viewModel.stopJunkScan()
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "stop.fill")
                                                .font(.system(size: 12.5, weight: .bold))
                                            Text(L10n.t("common.stopScan"))
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .lineLimit(1)
                                        }
                                        .foregroundColor(PulseTheme.textPrimary)
                                        .padding(.horizontal, 15)
                                        .frame(height: 40)
                                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    Button {
                                        viewModel.startSmartJunkScan()
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "sparkles")
                                                .font(.system(size: 13, weight: .semibold))
                                            Text(L10n.t("disk.smartScanJunk"))
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .lineLimit(1)
                                        }
                                        .foregroundColor(PulseTheme.textPrimary)
                                        .padding(.horizontal, 15)
                                        .frame(height: 40)
                                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }

                                if viewModel.lastFreedBytesForShare > 0 {
                                    Button {
                                        viewModel.openShareCenter(freedBytes: viewModel.lastFreedBytesForShare)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "square.and.arrow.up")
                                                .font(.system(size: 13, weight: .semibold))
                                            Text(L10n.t("share.postCleanBtn"))
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .lineLimit(1)
                                        }
                                        .foregroundColor(PulseTheme.primaryDark)
                                        .padding(.horizontal, 15)
                                        .frame(height: 40)
                                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PulseTheme.primaryTint))
                                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.primaryBorder, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }

                                let cleanDisabled = viewModel.isCleaningJunk || selectedBytesThisGroup == 0
                                Button {
                                    if viewModel.ensureSignedInOrPrompt() {
                                        showCleanConfirm = true
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "sparkles")
                                            .font(.system(size: 13.5, weight: .bold))
                                        Text(viewModel.isCleaningJunk ? L10n.t("common.cleaning") : L10n.t("common.cleanNow"))
                                            .font(.system(size: 14, weight: .bold))
                                            .lineLimit(1)
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 18)
                                    .frame(height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(
                                                cleanDisabled
                                                    ? LinearGradient(colors: [PulseTheme.primary.opacity(0.42), PulseTheme.primary.opacity(0.42)], startPoint: .leading, endPoint: .trailing)
                                                    : LinearGradient(colors: [PulseTheme.sidebarTop, PulseTheme.primary], startPoint: .leading, endPoint: .trailing)
                                            )
                                            .shadow(color: cleanDisabled ? .clear : PulseTheme.primary.opacity(0.32), radius: 8, y: 3)
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(cleanDisabled)
                            }
                            .fixedSize(horizontal: true, vertical: false)
                        }

                        // Scoped Cleanable Categories List for this Tab (empty "Clean" categories hidden)
                        let visibleCats = groupCategories.filter { $0.totalSize > 0 || $0.accessDenied }
                        let hiddenCleanCount = groupCategories.count - visibleCats.count
                        let groupItems = visibleCats.flatMap(\.items)
                        let anyAnnotation = groupItems.contains { viewModel.junkItemAIAnnotations[$0.path] != nil }

                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .center, spacing: 10) {
                                Text(group.localizedTitle)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(PulseTheme.textPrimary)

                                Text(L10n.fmt(
                                    "cleaner.groupStat",
                                    ByteFormatter.string(totalBytesThisGroup),
                                    ByteFormatter.string(selectedBytesThisGroup)
                                ))
                                .font(.system(size: 12.5))
                                .foregroundColor(PulseTheme.textSecondary)

                                Spacer()

                                if !groupItems.isEmpty {
                                    AIBatchAnalyzeButton(
                                        isAnalyzing: viewModel.analyzingJunkGroup == group,
                                        hasResult: anyAnnotation,
                                        disabled: viewModel.isAnalyzingJunkDetailAI
                                    ) {
                                        Task { await viewModel.analyzeJunkGroupWithAI(group) }
                                    }

                                    Button(L10n.t("common.selectAll")) {
                                        viewModel.setGroupSelection(group: group, selected: true)
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundColor(PulseTheme.primaryDark)

                                    Button(L10n.t("common.clearSel")) {
                                        viewModel.setGroupSelection(group: group, selected: false)
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundColor(PulseTheme.textSecondary)
                                }
                            }

                            if visibleCats.isEmpty {
                                EmptyStateCard(
                                    icon: "checkmark.seal.fill",
                                    title: L10n.t("cleaner.allCleanTitle"),
                                    subtitle: L10n.t("cleaner.allCleanSub")
                                )
                            } else {
                                VStack(spacing: 10) {
                                    ForEach(visibleCats) { category in
                                        JunkCategoryCard(
                                            viewModel: viewModel,
                                            category: category,
                                            onToggle: { viewModel.toggleJunkCategory(id: category.id) },
                                            onAskAIItem: { item in
                                                viewModel.askAI(target: AIAskTarget(
                                                    title: item.name,
                                                    path: item.path,
                                                    sizeBytes: item.size,
                                                    category: category.localizedTitle,
                                                    extraContext: category.localizedSubtitle
                                                ))
                                            }
                                        )
                                    }
                                }
                            }

                            if hiddenCleanCount > 0 && !visibleCats.isEmpty {
                                HStack(spacing: 5) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundColor(PulseTheme.primary.opacity(0.75))
                                    Text(L10n.fmt("cleaner.hiddenCleanNote", hiddenCleanCount))
                                        .font(.system(size: 11.5))
                                        .foregroundColor(PulseTheme.textMuted)
                                }
                                .padding(.top, 2)
                            }
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(PulseTheme.cardBorder, lineWidth: 1)
                        )
                    }
    }

    private var idleScanLandingCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(PulseTheme.primaryTint)
                    .frame(width: 96, height: 96)
                Circle()
                    .stroke(PulseTheme.primaryBorder.opacity(0.6), lineWidth: 1.5)
                    .frame(width: 96, height: 96)
                Image(systemName: "sparkles")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundColor(PulseTheme.primary)
            }

            VStack(spacing: 8) {
                Text(L10n.t("cleaner.idleTitle"))
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.t("cleaner.idleSub"))
                    .font(.system(size: 13))
                    .foregroundColor(PulseTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 560)
            }

            HStack(spacing: 8) {
                BadgePill(text: L10n.t("cat.user_caches"), fg: PulseTheme.blue, bg: PulseTheme.blueTint)
                BadgePill(text: L10n.t("cat.browser_caches"), fg: PulseTheme.teal, bg: PulseTheme.tealTint)
                BadgePill(text: L10n.t("cat.desktop_app_caches"), fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                BadgePill(text: L10n.t("cat.wechat_im_caches"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                BadgePill(text: L10n.t("cat.xcode_junk"), fg: PulseTheme.amber, bg: PulseTheme.amberTint)
            }

            // Large Prominent Centered Smart Scan Button (scans both System & App Junk in one pass)
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 15, weight: .bold))
                Text(L10n.t("disk.smartScanJunk"))
                    .font(.system(size: 15.5, weight: .bold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 38)
            .padding(.vertical, 13)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [PulseTheme.sidebarTop, PulseTheme.primary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: PulseTheme.primary.opacity(0.32), radius: 10, y: 4)
            )
            .contentShape(Capsule())
            .onTapGesture {
                viewModel.startSmartJunkScan()
            }
            .padding(.top, 4)

            if !viewModel.hasFullDiskAccess {
                Button {
                    viewModel.openFullDiskAccessGuide()
                } label: {
                    Text(L10n.t("perm.grantFDA") + " · " + L10n.t("perm.fdaHint"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(PulseTheme.amber)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 54)
        .padding(.horizontal, 28)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(PulseTheme.heroGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
    }

    private var scanningProgressCard: some View {
        let prog = progressThisGroup
        let fraction = max(0.04, min(1.0, prog?.fraction ?? 0.08))
        let pct = Int(fraction * 100)

        return VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(PulseTheme.primaryTint)
                    .frame(width: 68, height: 68)
                Image(systemName: "sparkles")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(PulseTheme.primary)
            }

            VStack(spacing: 6) {
                Text(L10n.t("cleaner.scanningTitle"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.t("cleaner.scanningSub"))
                    .font(.system(size: 12.5))
                    .foregroundColor(PulseTheme.textSecondary)
            }

            // Sleek Left-to-Right Horizontal Progress Bar with Flowing Shimmer
            VStack(spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    if let prog, !prog.currentCategoryTitle.isEmpty {
                        BadgePill(
                            text: "\(min(prog.completedCategories + 1, prog.totalCategories))/\(prog.totalCategories) · \(prog.currentCategoryTitle)",
                            fg: PulseTheme.primaryDark,
                            bg: PulseTheme.primaryTint
                        )
                    } else {
                        BadgePill(
                            text: L10n.t("common.scanning"),
                            fg: PulseTheme.primaryDark,
                            bg: PulseTheme.primaryTint
                        )
                    }

                    Spacer()

                    if let prog, prog.foundBytes > 0 {
                        Text(L10n.fmt("cleaner.scanningFoundSoFar", ByteFormatter.string(prog.foundBytes), prog.foundItems))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(PulseTheme.coral)
                    }

                    Text(verbatim: "\(pct)%")
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.primaryDark)
                        .frame(minWidth: 36, alignment: .trailing)
                }

                FlowingHorizontalProgressBar(progress: fraction)
                    .frame(height: 10)

                // Live Current Directory / Path Being Scanned
                HStack(spacing: 6) {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 10.5))
                        .foregroundColor(PulseTheme.textMuted)
                    Text(verbatim: (prog?.currentPath.isEmpty == false) ? prog!.currentPath : "~/Library/Caches")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.canvasBg))
            }
            .frame(maxWidth: 580)

            SecondaryOutlineButton(title: L10n.t("common.stopScan"), icon: "stop.fill") {
                viewModel.stopJunkScan()
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .padding(.horizontal, 28)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
    }

    private var compactRescanProgressBanner: some View {
        let prog = progressThisGroup
        let fraction = max(0.05, min(1.0, prog?.fraction ?? 0.1))
        let pct = Int(fraction * 100)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if let prog, !prog.currentCategoryTitle.isEmpty {
                    BadgePill(
                        text: "\(min(prog.completedCategories + 1, prog.totalCategories))/\(prog.totalCategories) · \(prog.currentCategoryTitle)",
                        fg: PulseTheme.primaryDark,
                        bg: PulseTheme.primaryTint
                    )
                }
                if let prog, !prog.currentPath.isEmpty {
                    Text(verbatim: prog.currentPath)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                if let prog, prog.foundBytes > 0 {
                    Text(L10n.fmt("cleaner.scanningFoundSoFar", ByteFormatter.string(prog.foundBytes), prog.foundItems))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(PulseTheme.coral)
                }
                Text(verbatim: "\(pct)%")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(PulseTheme.primaryDark)
            }

            FlowingHorizontalProgressBar(progress: fraction)
                .frame(height: 8)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.primaryBorder, lineWidth: 1))
    }
}

/// Reusable left-to-right horizontal progress bar with a smooth animated highlight sweep.
struct FlowingHorizontalProgressBar: View {
    let progress: Double
    var colors: [Color] = [PulseTheme.sidebarTop, PulseTheme.primary]
    var trackColor: Color = PulseTheme.primaryTint

    @State private var shimmerPhase: CGFloat = -0.35

    var body: some View {
        GeometryReader { geo in
            let clamped = min(1.0, max(0.04, progress))
            let fillWidth = max(16, geo.size.width * clamped)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(trackColor)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: colors,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    // Left-to-right flowing light sheen
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.0),
                            Color.white.opacity(0.42),
                            Color.white.opacity(0.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: max(48, fillWidth * 0.42))
                    .offset(x: shimmerPhase * fillWidth)
                }
                .frame(width: fillWidth)
                .clipShape(Capsule())
                .animation(.easeOut(duration: 0.22), value: progress)
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 1.25).repeatForever(autoreverses: false)) {
                shimmerPhase = 1.25
            }
        }
    }
}

private struct JunkCategoryCard: View {
    @ObservedObject var viewModel: AppViewModel
    let category: JunkCategory
    let onToggle: () -> Void
    let onAskAIItem: (JunkItem) -> Void

    @State private var isExpanded: Bool = false
    @State private var showAllItems: Bool = false
    @State private var selectedAICategory: AIItemCategory? = nil
    @State private var pendingDeleteItem: JunkItem? = nil
    @State private var showEmptyTrashConfirm: Bool = false

    private let previewLimit = 8

    private var isClean: Bool { category.totalSize == 0 && !category.accessDenied }

    private var hasAnyAnnotation: Bool {
        category.items.contains { viewModel.junkItemAIAnnotations[$0.path] != nil }
    }

    private var filteredItems: [JunkItem] {
        guard let cat = selectedAICategory else { return category.items }
        return category.items.filter { viewModel.junkItemAIAnnotations[$0.path]?.category == cat }
    }

    private var displayedItems: [JunkItem] {
        if showAllItems || selectedAICategory != nil || filteredItems.count <= previewLimit {
            return filteredItems
        }
        return Array(filteredItems.prefix(previewLimit))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Level 1: Category Header Row
            HStack(spacing: 12) {
                // Selection Checkbox (supports full / partial / unchecked states)
                Button(action: onToggle) {
                    ZStack {
                        if category.isAllSelected {
                            Circle()
                                .fill(PulseTheme.primary)
                                .frame(width: 21, height: 21)
                            Image(systemName: "checkmark")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(.white)
                        } else if category.isPartiallySelected {
                            Circle()
                                .fill(PulseTheme.primaryTint)
                                .frame(width: 21, height: 21)
                            Circle()
                                .stroke(PulseTheme.primary, lineWidth: 1.5)
                                .frame(width: 21, height: 21)
                            Image(systemName: "minus")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(PulseTheme.primaryDark)
                        } else {
                            Circle()
                                .stroke(PulseTheme.cardBorder, lineWidth: 1.5)
                                .frame(width: 21, height: 21)
                        }
                    }
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // Category Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(category.iconBg)
                        .frame(width: 40, height: 40)
                    Image(systemName: category.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(category.iconColor)
                }

                // Title + Safety pill + Description
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Text(category.localizedTitle)
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(1)

                        BadgePill(
                            text: category.safety.localizedTitle,
                            fg: category.safety.color,
                            bg: category.safety.background
                        )
                    }

                    Text(category.localizedSubtitle)
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Size or Clean / Permission status
                Group {
                    if category.accessDenied {
                        Text(L10n.t("cleaner.needsPerm"))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(PulseTheme.textMuted)
                    } else if isClean {
                        Text(L10n.t("cleaner.clean"))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(PulseTheme.textMuted)
                    } else {
                        Text(ByteFormatter.string(category.totalSize))
                            .font(.system(size: 15.5, weight: .heavy, design: .rounded))
                            .foregroundColor(PulseTheme.coral)
                    }
                }
                .lineLimit(1)
                .frame(minWidth: 82, alignment: .trailing)

                // Direct Empty Trash button on Trash Bin row for instant 1-click removal
                if category.id == "trash_bin" && category.fileCount > 0 {
                    Button {
                        if viewModel.ensureSignedInOrPrompt() {
                            showEmptyTrashConfirm = true
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if viewModel.isCleaningJunk {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(.white)
                            } else {
                                Image(systemName: "trash.fill")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            Text(L10n.t("cleaner.emptyTrashNow"))
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(PulseTheme.coral))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isCleaningJunk)
                }

                // Inline Expand / Collapse Toggle Pill
                if category.fileCount > 0 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(L10n.fmt("cleaner.itemsDetail", category.fileCount))
                                .font(.system(size: 12.5, weight: .bold))
                                .lineLimit(1)
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .foregroundColor(PulseTheme.blue)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(PulseTheme.blueTint))
                        .overlay(Capsule().stroke(PulseTheme.blue.opacity(0.32), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                if category.fileCount > 0 {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        isExpanded.toggle()
                    }
                } else {
                    onToggle()
                }
            }

            // Level 2: Visually distinct indented drawer with left tree-branch rail + crisp white sub-item cards
            if category.fileCount > 0 && isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    if hasAnyAnnotation && category.items.count > 1 {
                        AICategoryFilterBar(
                            annotations: viewModel.junkItemAIAnnotations,
                            itemIDs: category.items.map(\.path),
                            usedLLM: viewModel.junkDetailAIUsedLLM,
                            context: .junkFile,
                            selectedCategory: $selectedAICategory
                        )
                    }

                    // Level 2 Item Sub-Cards with left vertical tree guide bar
                    HStack(alignment: .top, spacing: 10) {
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(PulseTheme.blue.opacity(0.32))
                            .frame(width: 3)
                            .padding(.vertical, 6)

                        LazyVStack(spacing: 6) {
                            ForEach(displayedItems) { item in
                                inlineJunkItemRow(item)
                            }
                        }
                    }

                    // Expand All / Collapse Footer when more than previewLimit items exist
                    if filteredItems.count > previewLimit && selectedAICategory == nil {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                showAllItems.toggle()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(
                                    showAllItems
                                        ? L10n.t("cleaner.collapseList")
                                        : L10n.fmt("cleaner.showMoreItems", filteredItems.count - previewLimit, filteredItems.count)
                                )
                                .font(.system(size: 12.5, weight: .semibold))
                                Image(systemName: showAllItems ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10.5, weight: .bold))
                            }
                            .foregroundColor(PulseTheme.blue)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.85)))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.blue.opacity(0.22), lineWidth: 1))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.leading, 13)
                    }
                }
                .padding(.leading, 26)
                .padding(.trailing, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(red: 0.945, green: 0.962, blue: 0.976))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(PulseTheme.cardBorder.opacity(0.85), lineWidth: 1)
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(category.isSelected ? PulseTheme.primaryTint.opacity(0.42) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    category.isSelected
                        ? PulseTheme.primaryBorder
                        : (isExpanded && category.fileCount > 0 ? PulseTheme.blue.opacity(0.45) : PulseTheme.cardBorder),
                    lineWidth: (category.isSelected || (isExpanded && category.fileCount > 0)) ? 1.5 : 1
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .opacity(category.accessDenied ? 0.72 : 1)
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: Binding(
            get: { pendingDeleteItem != nil },
            set: { if !$0 { pendingDeleteItem = nil } }
        )) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingDeleteItem = nil }
            if let item = pendingDeleteItem {
                Button(
                    L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(item.size)),
                    role: .destructive
                ) {
                    pendingDeleteItem = nil
                    Task {
                        let res = await viewModel.cleanSpecificJunkItems(categoryID: category.id, itemPaths: [item.path])
                        if res.cleaned > 0 {
                            viewModel.showToast(L10n.fmt("cleaner.detailCleanedBanner", res.cleaned, ByteFormatter.string(res.freed)))
                        }
                    }
                }
            }
        } message: {
            if let item = pendingDeleteItem {
                Text(L10n.fmt("cleaner.confirmMsg", 1, ByteFormatter.string(item.size)) + "\n\n\(item.path)")
            }
        }
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showEmptyTrashConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(
                L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(category.totalSize)),
                role: .destructive
            ) {
                Task { await viewModel.emptyTrashBinImmediately() }
            }
        } message: {
            Text(L10n.fmt("cleaner.confirmMsg", category.fileCount, ByteFormatter.string(category.totalSize)))
        }
    }

    @ViewBuilder
    private func inlineJunkItemRow(_ item: JunkItem) -> some View {
        let appInfo = JunkAppResolver.resolve(name: item.name, path: item.path)
        HStack(alignment: .center, spacing: 10) {
            // Individual Level 2 Checkbox (syncs with parent category & total selected bytes)
            Button {
                viewModel.toggleJunkItemSelection(categoryID: category.id, itemPath: item.path)
            } label: {
                Image(systemName: item.isSelected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(item.isSelected ? PulseTheme.primary : PulseTheme.textMuted.opacity(0.75))
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let appInfo {
                Image(nsImage: ProcessIconCache.icon(for: appInfo.appPath))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 24, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            } else {
                Image(systemName: item.isDirectory ? "folder.fill" : "doc.fill")
                    .font(.system(size: 15))
                    .foregroundColor(item.isDirectory ? PulseTheme.blue : PulseTheme.textSecondary)
                    .frame(width: 24, height: 24)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let appInfo {
                        Text(verbatim: appInfo.displayName)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(item.isSelected ? PulseTheme.textPrimary : PulseTheme.textSecondary)
                            .lineLimit(1)
                        if appInfo.displayName.caseInsensitiveCompare(item.name) != .orderedSame {
                            Text(verbatim: item.name)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(PulseTheme.textSecondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(Color.white)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .stroke(PulseTheme.cardBorder.opacity(0.7), lineWidth: 0.7)
                                )
                                .lineLimit(1)
                        }
                    } else {
                        Text(verbatim: item.name)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(item.isSelected ? PulseTheme.textPrimary : PulseTheme.textSecondary)
                            .lineLimit(1)
                    }
                }

                Text(verbatim: item.path)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(item.path)

                if let ann = viewModel.junkItemAIAnnotations[item.path] {
                    AIInlineAnnotationBadge(annotation: ann, context: .junkFile)
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.toggleJunkItemSelection(categoryID: category.id, itemPath: item.path)
            }

            Text(ByteFormatter.string(item.size))
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(item.isSelected ? PulseTheme.coral : PulseTheme.textMuted)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            AskAIPillButton(title: "", tooltip: L10n.t("ai.canDelete")) {
                onAskAIItem(item)
            }

            Button {
                PermissionService.revealInFinder(item.path)
            } label: {
                Image(systemName: "magnifyingglass.circle")
                    .font(.system(size: 15))
                    .foregroundColor(PulseTheme.textSecondary)
            }
            .buttonStyle(.plain)
            .help(L10n.t("common.revealFinder"))

            Button {
                if viewModel.ensureSignedInOrPrompt() {
                    pendingDeleteItem = item
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13.5))
                    .foregroundColor(PulseTheme.coral.opacity(0.85))
            }
            .buttonStyle(.plain)
            .help(L10n.t("common.moveToTrash"))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(item.isSelected ? PulseTheme.primaryBorder.opacity(0.75) : PulseTheme.cardBorder.opacity(0.75), lineWidth: 1)
        )
    }
}

private struct JunkDetailSheet: View {
    @ObservedObject var viewModel: AppViewModel
    let category: JunkCategory
    let onAskAIItem: (JunkItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText: String = ""
    @State private var selectedAICategory: AIItemCategory? = nil
    @State private var selectedPaths: Set<String> = []
    @State private var pendingDeletePaths: Set<String>? = nil
    @State private var recentCleanedText: String? = nil

    private var liveCategory: JunkCategory {
        viewModel.junkCategories.first(where: { $0.id == category.id }) ?? category
    }

    private var hasAnyAnnotation: Bool {
        liveCategory.items.contains { viewModel.junkItemAIAnnotations[$0.path] != nil }
    }

    private var baseFilteredItems: [JunkItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return liveCategory.items }
        return liveCategory.items.filter { item in
            let aiSummary = viewModel.junkItemAIAnnotations[item.path]?.summary ?? ""
            let appName = JunkAppResolver.resolve(name: item.name, path: item.path)?.displayName ?? ""
            return item.name.localizedCaseInsensitiveContains(q)
                || appName.localizedCaseInsensitiveContains(q)
                || item.path.localizedCaseInsensitiveContains(q)
                || aiSummary.localizedCaseInsensitiveContains(q)
        }
    }

    private var filteredItems: [JunkItem] {
        guard let cat = selectedAICategory else { return baseFilteredItems }
        return baseFilteredItems.filter { viewModel.junkItemAIAnnotations[$0.path]?.category == cat }
    }

    private var selectedItems: [JunkItem] {
        liveCategory.items.filter { selectedPaths.contains($0.path) }
    }

    private var selectedBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.size }
    }

    private var pendingDeleteItems: [JunkItem] {
        guard let paths = pendingDeletePaths else { return [] }
        return liveCategory.items.filter { paths.contains($0.path) }
    }

    private var pendingDeleteBytes: Int64 {
        pendingDeleteItems.reduce(0) { $0 + $1.size }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header with 1-click AI Batch Analysis
            HStack(spacing: 10) {
                Image(systemName: liveCategory.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(liveCategory.iconColor)
                Text(L10n.fmt("cleaner.detailHeader", liveCategory.localizedTitle, liveCategory.items.count, ByteFormatter.string(liveCategory.totalSize)))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 8)

                AIBatchAnalyzeButton(
                    isAnalyzing: viewModel.isAnalyzingJunkDetailAI,
                    hasResult: hasAnyAnnotation,
                    disabled: liveCategory.items.isEmpty
                ) {
                    Task { await viewModel.analyzeJunkCategoryWithAI(liveCategory) }
                }

                SecondaryOutlineButton(title: L10n.t("common.close")) {
                    dismiss()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(Color.white)

            Divider()

            // Search + AI Smart Category Filter Bar
            if liveCategory.items.count > 10 || hasAnyAnnotation {
                VStack(alignment: .leading, spacing: 8) {
                    if liveCategory.items.count > 10 {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.textMuted)
                            TextField(L10n.t("cleaner.detailSearch"), text: $searchText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12.5))
                            if !searchText.isEmpty {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.textMuted)
                                    .onTapGesture { searchText = "" }
                            }
                            BadgePill(text: "\(filteredItems.count)", fg: PulseTheme.textSecondary, bg: Color.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    }

                    AICategoryFilterBar(
                        annotations: viewModel.junkItemAIAnnotations,
                        itemIDs: baseFilteredItems.map(\.path),
                        usedLLM: viewModel.junkDetailAIUsedLLM,
                        context: .junkFile,
                        selectedCategory: $selectedAICategory
                    )
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(PulseTheme.canvasBg)

                Divider()
            }

            List(filteredItems) { item in
                let checked = selectedPaths.contains(item.path)
                let appInfo = JunkAppResolver.resolve(name: item.name, path: item.path)
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16))
                        .foregroundColor(checked ? PulseTheme.primary : PulseTheme.textMuted.opacity(0.75))
                        .contentShape(Circle())
                        .onTapGesture {
                            toggleSelection(item.path)
                        }

                    if let appInfo {
                        Image(nsImage: ProcessIconCache.icon(for: appInfo.appPath))
                            .resizable()
                            .interpolation(.high)
                            .frame(width: 24, height: 24)
                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                    } else {
                        Image(systemName: item.isDirectory ? "folder.fill" : "doc.fill")
                            .font(.system(size: 15))
                            .foregroundColor(item.isDirectory ? PulseTheme.blue : PulseTheme.textSecondary)
                            .frame(width: 24, height: 24)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            if let appInfo {
                                Text(verbatim: appInfo.displayName)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .lineLimit(1)
                                if appInfo.displayName.caseInsensitiveCompare(item.name) != .orderedSame {
                                    Text(verbatim: item.name)
                                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        .foregroundColor(PulseTheme.textSecondary)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(
                                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                .fill(PulseTheme.canvasBg)
                                        )
                                        .lineLimit(1)
                                }
                            } else {
                                Text(verbatim: item.name)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .lineLimit(1)
                            }
                        }
                        Text(verbatim: item.path)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(PulseTheme.textMuted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .help(item.path)
                        if let ann = viewModel.junkItemAIAnnotations[item.path] {
                            AIInlineAnnotationBadge(annotation: ann, context: .junkFile)
                                .padding(.top, 2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        toggleSelection(item.path)
                    }

                    Text(ByteFormatter.string(item.size))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.coral)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    AskAIPillButton(title: "", tooltip: L10n.t("ai.canDelete")) {
                        onAskAIItem(item)
                    }

                    Image(systemName: "magnifyingglass.circle")
                        .font(.system(size: 14))
                        .foregroundColor(PulseTheme.textSecondary)
                        .contentShape(Circle())
                        .onTapGesture {
                            PermissionService.revealInFinder(item.path)
                        }
                        .help(L10n.t("common.revealFinder"))
                }
                .padding(.vertical, 4)
            }

            Divider()

            // Bottom Batch Delete Action Bar
            HStack(spacing: 10) {
                SecondaryOutlineButton(
                    title: L10n.fmt("cleaner.detailSelectFiltered", filteredItems.count),
                    icon: "checkmark.circle",
                    disabled: filteredItems.isEmpty
                ) {
                    for item in filteredItems {
                        selectedPaths.insert(item.path)
                    }
                }

                if !selectedItems.isEmpty {
                    Text(L10n.t("common.clearSel"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(PulseTheme.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedPaths.removeAll()
                        }
                }

                if let banner = recentCleanedText {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11.5))
                        Text(banner)
                            .font(.system(size: 11.5, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundColor(PulseTheme.primaryDark)
                }

                Spacer(minLength: 8)

                PrimaryGreenButton(
                    title: viewModel.isCleaningJunk
                        ? L10n.t("common.cleaning")
                        : (selectedItems.isEmpty
                            ? L10n.t("cleaner.detailDeleteOne")
                            : L10n.fmt("cleaner.detailDeleteBtn", selectedItems.count, ByteFormatter.string(selectedBytes))),
                    icon: "trash.fill",
                    tint: liveCategory.id == "trash_bin" ? PulseTheme.coral : PulseTheme.primary,
                    disabled: selectedItems.isEmpty || viewModel.isCleaningJunk
                ) {
                    if viewModel.ensureSignedInOrPrompt() {
                        pendingDeletePaths = Set(selectedItems.map(\.path))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.white)
        }
        .frame(width: 780, height: 570)
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: Binding(
            get: { pendingDeletePaths != nil && !pendingDeleteItems.isEmpty },
            set: { if !$0 { pendingDeletePaths = nil } }
        )) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingDeletePaths = nil }
            Button(
                L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(pendingDeleteBytes)),
                role: .destructive
            ) {
                guard let targets = pendingDeletePaths else { return }
                pendingDeletePaths = nil
                Task {
                    let res = await viewModel.cleanSpecificJunkItems(categoryID: liveCategory.id, itemPaths: targets)
                    selectedPaths.subtract(targets)
                    if res.cleaned > 0 {
                        recentCleanedText = L10n.fmt("cleaner.detailCleanedBanner", res.cleaned, ByteFormatter.string(res.freed))
                    }
                }
            }
        } message: {
            Text(L10n.fmt("cleaner.confirmMsg", pendingDeleteItems.count, ByteFormatter.string(pendingDeleteBytes)))
        }
    }

    private func toggleSelection(_ path: String) {
        if selectedPaths.contains(path) {
            selectedPaths.remove(path)
        } else {
            selectedPaths.insert(path)
        }
    }
}
