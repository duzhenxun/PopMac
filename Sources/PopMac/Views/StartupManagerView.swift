import SwiftUI

struct StartupManagerView: View {
    @ObservedObject var viewModel: AppViewModel
    var embedded: Bool = false
    @State private var searchText = ""
    @State private var selectedDomain: StartupDomain? = nil
    @State private var showMissingOnly: Bool = false
    @State private var selectedOrphanIDs: Set<String> = []
    @State private var pendingTrashOrphans: [StartupItem] = []
    @State private var pendingTrashSingleItem: StartupItem? = nil
    @State private var selectedAICategory: AIItemCategory? = nil
    @State private var inspectingItem: StartupItem? = nil
    @State private var hoveredItemID: String? = nil

    private var orphanItems: [StartupItem] {
        viewModel.startupItems.filter { StartupManagerService.isSafeOrphanPlist($0) }
    }

    private var baseFilteredItems: [StartupItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return viewModel.startupItems.filter { item in
            if showMissingOnly && !StartupManagerService.isSafeOrphanPlist(item) { return false }
            if let dom = selectedDomain, item.domain != dom { return false }
            if q.isEmpty { return true }
            let aiSummary = viewModel.startupAIAnnotations[item.id]?.summary ?? ""
            return item.effectiveTitle.localizedCaseInsensitiveContains(q)
                || item.displayName.localizedCaseInsensitiveContains(q)
                || (item.appName?.localizedCaseInsensitiveContains(q) ?? false)
                || item.label.localizedCaseInsensitiveContains(q)
                || item.programPath.localizedCaseInsensitiveContains(q)
                || aiSummary.localizedCaseInsensitiveContains(q)
        }
    }

    private var filteredItems: [StartupItem] {
        guard let cat = selectedAICategory else { return baseFilteredItems }
        return baseFilteredItems.filter { viewModel.startupAIAnnotations[$0.id]?.category == cat }
    }

    private var enabledCount: Int { viewModel.startupItems.filter(\.isEnabled).count }
    private var riskyCount: Int { viewModel.startupItems.filter { $0.codeSign.isRisky }.count }

    var body: some View {
        VStack(spacing: 0) {
            if !embedded {
                HStack(spacing: 10) {
                    Text(L10n.t("startup.title"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)

                    if viewModel.isScanningStartup {
                        ProgressView().controlSize(.small)
                    }

                    Spacer(minLength: 8)

                    PopSearchField(placeholder: L10n.t("startup.search"), text: $searchText)
                        .frame(minWidth: 160, idealWidth: 210, maxWidth: 240)

                    SecondaryOutlineButton(title: L10n.t("startup.loginSettings"), icon: "gearshape") {
                        PermissionService.openLoginItemsSettings()
                    }

                    PrimaryGreenButton(title: L10n.t("common.rescan"), icon: "arrow.clockwise", disabled: viewModel.isScanningStartup) {
                        Task { await viewModel.scanStartupItems() }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color.white)
                .overlay(Divider(), alignment: .bottom)
            }

            ScrollView {
                VStack(spacing: 14) {
                    // Hero Banner with prominent 1-click AI Batch Analysis button
                    HeroBannerCard(
                        icon: "bolt.circle.fill",
                        iconColor: PulseTheme.amber,
                        iconBg: PulseTheme.amberTint,
                        subtitle: L10n.t("startup.heroSub")
                    ) {
                        Text(L10n.fmt("startup.heroSummary", viewModel.startupItems.count, enabledCount, riskyCount))
                            .font(.system(size: 17.5, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    } trailing: {
                        AIBatchAnalyzeButton(
                            isAnalyzing: viewModel.isAnalyzingStartupAI,
                            hasResult: !viewModel.startupAIAnnotations.isEmpty,
                            disabled: viewModel.startupItems.isEmpty || viewModel.isScanningStartup
                        ) {
                            Task { await viewModel.analyzeAllStartupItemsWithAI() }
                        }
                    }

                    // Domain & Orphan Filter Row (inline live counts right after each tab label)
                    HStack(spacing: 7) {
                        domainPill(title: L10n.t("common.all"), domain: nil, count: countForDomain(nil))
                        domainPill(title: L10n.t("startup.pill.user"), domain: .userAgent, count: countForDomain(.userAgent))
                        domainPill(title: L10n.t("startup.pill.sysAgent"), domain: .systemAgent, count: countForDomain(.systemAgent))
                        domainPill(title: L10n.t("startup.pill.sysDaemon"), domain: .systemDaemon, count: countForDomain(.systemDaemon))

                        if !orphanItems.isEmpty || showMissingOnly {
                            orphanFilterPill(count: orphanItems.count)
                        }

                        Spacer(minLength: 8)

                        if embedded {
                            PopSearchField(placeholder: L10n.t("startup.search"), text: $searchText)
                                .frame(minWidth: 170, idealWidth: 220, maxWidth: 250)
                        }
                    }

                    // Orphan Cleanup Callout OR Multi-Select Trash Bar
                    if showMissingOnly && !orphanItems.isEmpty {
                        orphanBatchToolbar
                    } else if !showMissingOnly && !orphanItems.isEmpty {
                        orphanQuickCalloutBanner
                    }

                    // AI Smart Category Filter Bar (auto-appears once analyzed)
                    AICategoryFilterBar(
                        annotations: viewModel.startupAIAnnotations,
                        itemIDs: baseFilteredItems.map(\.id),
                        usedLLM: viewModel.startupAIUsedLLM,
                        selectedCategory: $selectedAICategory
                    )

                    if filteredItems.isEmpty {
                        EmptyStateCard(
                            icon: "bolt.slash.fill",
                            title: L10n.t("ports.emptyTitle"),
                            subtitle: L10n.t("ports.emptySub")
                        )
                    } else {
                        ForEach(StartupDomain.allCases) { domain in
                            let groupItems = filteredItems.filter { $0.domain == domain }
                            if !groupItems.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text(domain.localizedTitle)
                                            .font(.system(size: 14.5, weight: .bold))
                                            .foregroundColor(PulseTheme.textPrimary)
                                        BadgePill(text: "\(groupItems.count)", fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                                        if !domain.isUserEditable {
                                            HStack(spacing: 3.5) {
                                                Image(systemName: "lock.shield.fill")
                                                    .font(.system(size: 9.5, weight: .semibold))
                                                Text(L10n.t("startup.adminRequiredBadge"))
                                                    .font(.system(size: 10.5, weight: .semibold))
                                            }
                                            .foregroundColor(PulseTheme.amber)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Capsule().fill(PulseTheme.amberTint))
                                            .help(L10n.t("startup.adminRequiredHelp"))
                                        }
                                        Spacer()
                                    }

                                    LazyVStack(spacing: 8) {
                                        ForEach(groupItems) { item in
                                            startupRow(item)
                                        }
                                    }
                                }
                                .padding(18)
                                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .alert(
            L10n.t("startup.orphan.confirmTitle"),
            isPresented: Binding(
                get: { !pendingTrashOrphans.isEmpty },
                set: { if !$0 { pendingTrashOrphans = [] } }
            )
        ) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingTrashOrphans = [] }
            Button(L10n.t("cleaner.detailDeleteOne"), role: .destructive) {
                let targets = pendingTrashOrphans
                pendingTrashOrphans = []
                selectedOrphanIDs.subtract(targets.map(\.id))
                Task { await viewModel.cleanOrphanStartupItems(targets) }
            }
        } message: {
            let hasSystem = pendingTrashOrphans.contains { !$0.domain.isUserEditable }
            Text(hasSystem
                 ? L10n.fmt("startup.orphan.confirmMsgAdmin", pendingTrashOrphans.count)
                 : L10n.fmt("startup.orphan.confirmMsg", pendingTrashOrphans.count))
        }
        .alert(
            L10n.t("startup.trashOneConfirmTitle"),
            isPresented: Binding(
                get: { pendingTrashSingleItem != nil },
                set: { if !$0 { pendingTrashSingleItem = nil } }
            )
        ) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingTrashSingleItem = nil }
            Button(L10n.t("cleaner.detailDeleteOne"), role: .destructive) {
                if let target = pendingTrashSingleItem {
                    pendingTrashSingleItem = nil
                    Task { await viewModel.trashStartupItem(target) }
                }
            }
        } message: {
            if let target = pendingTrashSingleItem {
                Text(target.domain.isUserEditable
                     ? L10n.fmt("startup.trashOneConfirmMsg", target.effectiveTitle, target.plistPath)
                     : L10n.fmt("startup.trashOneConfirmMsgAdmin", target.effectiveTitle, target.plistPath))
            }
        }
        .sheet(item: $inspectingItem) { item in
            StartupInspectorSheet(
                viewModel: viewModel,
                initialItem: item,
                onRequestTrash: { target in
                    if StartupManagerService.isSafeOrphanPlist(target) {
                        pendingTrashOrphans = [target]
                    } else {
                        pendingTrashSingleItem = target
                    }
                },
                onClose: {
                    inspectingItem = nil
                }
            )
            .disableMacFocusRing()
        }
    }

    private func countForDomain(_ domain: StartupDomain?) -> Int {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return viewModel.startupItems.filter { item in
            if let domain, item.domain != domain { return false }
            if q.isEmpty { return true }
            let aiSummary = viewModel.startupAIAnnotations[item.id]?.summary ?? ""
            return item.effectiveTitle.localizedCaseInsensitiveContains(q)
                || item.displayName.localizedCaseInsensitiveContains(q)
                || (item.appName?.localizedCaseInsensitiveContains(q) ?? false)
                || item.label.localizedCaseInsensitiveContains(q)
                || item.programPath.localizedCaseInsensitiveContains(q)
                || aiSummary.localizedCaseInsensitiveContains(q)
        }.count
    }

    private func domainPill(title: String, domain: StartupDomain?, count: Int) -> some View {
        let active = !showMissingOnly && selectedDomain == domain
        return Button {
            showMissingOnly = false
            selectedDomain = domain
        } label: {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 12, weight: active ? .semibold : .medium))
                    .lineLimit(1)
                Text(verbatim: "\(count)")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .padding(.horizontal, 5.5)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(active ? Color.white.opacity(0.24) : PulseTheme.canvasBg))
            }
            .foregroundColor(active ? .white : PulseTheme.textSecondary)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Capsule().fill(active ? PulseTheme.primary : Color.white))
            .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func orphanFilterPill(count: Int) -> some View {
        let active = showMissingOnly
        return HStack(spacing: 5) {
            Image(systemName: "trash.slash.circle.fill")
                .font(.system(size: 11))
            Text(L10n.t("startup.orphan.filterPill"))
                .font(.system(size: 12, weight: active ? .semibold : .medium))
                .lineLimit(1)
            Text(verbatim: "\(count)")
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Capsule().fill(active ? Color.white.opacity(0.24) : PulseTheme.coral.opacity(0.14)))
        }
        .foregroundColor(active ? .white : PulseTheme.coral)
        .padding(.horizontal, 11)
        .padding(.vertical, 5.5)
        .background(Capsule().fill(active ? PulseTheme.coral : PulseTheme.coralTint.opacity(0.65)))
        .overlay(Capsule().stroke(active ? PulseTheme.coral : PulseTheme.coral.opacity(0.32), lineWidth: 1))
        .contentShape(Capsule())
        .onTapGesture {
            showMissingOnly.toggle()
            if showMissingOnly {
                selectedDomain = nil
                selectedOrphanIDs = Set(orphanItems.map(\.id))
            }
        }
    }

    private var orphanQuickCalloutBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14))
                .foregroundColor(PulseTheme.amber)
            Text(L10n.fmt("startup.orphan.banner", orphanItems.count))
                .font(.system(size: 12.5, weight: .medium))
                .foregroundColor(PulseTheme.textPrimary)
            Spacer()
            Button {
                showMissingOnly = true
                selectedDomain = nil
                selectedOrphanIDs = Set(orphanItems.map(\.id))
            } label: {
                Text(L10n.t("startup.orphan.reviewBtn"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(PulseTheme.coral)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(PulseTheme.coral.opacity(0.35), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PulseTheme.amberTint.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.amber.opacity(0.3), lineWidth: 1))
    }

    private var orphanBatchToolbar: some View {
        let visibleOrphans = filteredItems.filter { StartupManagerService.isSafeOrphanPlist($0) }
        let selectedVisible = visibleOrphans.filter { selectedOrphanIDs.contains($0.id) }
        let allSelected = !visibleOrphans.isEmpty && selectedVisible.count == visibleOrphans.count

        return HStack(spacing: 10) {
            Button {
                if allSelected {
                    selectedOrphanIDs.subtract(visibleOrphans.map(\.id))
                } else {
                    selectedOrphanIDs.formUnion(visibleOrphans.map(\.id))
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: allSelected ? "checkmark.square.fill" : "square")
                        .font(.system(size: 13))
                        .foregroundColor(allSelected ? PulseTheme.coral : PulseTheme.textSecondary)
                    Text(L10n.fmt("startup.orphan.selectAll", visibleOrphans.count))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(PulseTheme.textPrimary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().stroke(PulseTheme.cardBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Text(L10n.t("startup.orphan.safeTip"))
                .font(.system(size: 11.5))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(1)

            Spacer()

            Button {
                pendingTrashOrphans = selectedVisible
            } label: {
                HStack(spacing: 5) {
                    if viewModel.isCleaningStartup {
                        ProgressView().controlSize(.mini)
                    } else {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 11.5))
                    }
                    Text(L10n.fmt("startup.orphan.trashBtn", selectedVisible.count))
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 6.5)
                .background(Capsule().fill(selectedVisible.isEmpty ? Color.gray.opacity(0.45) : PulseTheme.coral))
            }
            .buttonStyle(.plain)
            .disabled(selectedVisible.isEmpty || viewModel.isCleaningStartup)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PulseTheme.coralTint.opacity(0.45)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.coral.opacity(0.28), lineWidth: 1))
    }

    private func startupRow(_ item: StartupItem) -> some View {
        let ann = viewModel.startupAIAnnotations[item.id]
        let isOrphan = StartupManagerService.isSafeOrphanPlist(item)
        let isChecked = selectedOrphanIDs.contains(item.id)
        let isHovered = hoveredItemID == item.id
        return HStack(spacing: 12) {
            if showMissingOnly && isOrphan {
                Button {
                    if isChecked {
                        selectedOrphanIDs.remove(item.id)
                    } else {
                        selectedOrphanIDs.insert(item.id)
                    }
                } label: {
                    Image(systemName: isChecked ? "checkmark.square.fill" : "square")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(isChecked ? PulseTheme.coral : PulseTheme.textMuted)
                }
                .buttonStyle(.plain)
            }

            let hasMatchedApp = (item.appName?.isEmpty == false)
            if let appPath = item.appPath, !appPath.isEmpty {
                ProcessIconView(
                    executablePath: appPath,
                    processName: item.effectiveTitle,
                    size: 32
                )
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(PulseTheme.canvasBg)
                        .frame(width: 32, height: 32)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(PulseTheme.cardBorder, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                        )
                    Image(systemName: "questionmark.app.dashed")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(PulseTheme.textMuted)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(verbatim: hasMatchedApp ? item.effectiveTitle : L10n.t("startup.unknownApp"))
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(hasMatchedApp ? PulseTheme.textPrimary : PulseTheme.textSecondary)
                        .lineLimit(1)
                    if !hasMatchedApp || (item.appName != nil && item.displayName.caseInsensitiveCompare(item.appName!) != .orderedSame) {
                        Text(verbatim: item.displayName)
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundColor(PulseTheme.textSecondary)
                            .lineLimit(1)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(PulseTheme.canvasBg))
                    }
                    BadgePill(text: item.codeSign.localizedTitle, fg: item.codeSign.color, bg: item.codeSign.bg)
                    if item.isRunning {
                        BadgePill(text: L10n.t("startup.running"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                    }
                    if item.keepAlive {
                        BadgePill(text: L10n.t("startup.keepAlive"), fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                    }
                }
                Text(verbatim: "Label: \(item.label)" + (item.signerAuthority != nil ? " · \(item.signerAuthority!)" : ""))
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                Text(verbatim: item.programPath.isEmpty ? item.plistPath : item.programPath)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let ann {
                    AIInlineAnnotationBadge(annotation: ann)
                        .padding(.top, 2)
                }
            }

            Spacer(minLength: 8)

            AskAIPillButton(title: "", tooltip: L10n.t("ai.canDisable")) {
                viewModel.askAI(target: AIAskTarget(
                    title: item.displayName,
                    path: item.programPath.isEmpty ? item.plistPath : item.programPath,
                    sizeBytes: nil,
                    category: "Startup Item (\(item.domain.localizedTitle))",
                    extraContext: "Label=\(item.label), Signature=\(item.codeSign.localizedTitle), Authority=\(item.signerAuthority ?? "None"), plist=\(item.plistPath)",
                    kind: .disableStartup
                ))
            }

            Text(L10n.t("startup.revealPlist"))
                .font(.system(size: 11.5, weight: .medium))
                .lineLimit(1)
                .foregroundColor(PulseTheme.textSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 7).fill(PulseTheme.canvasBg))
                .contentShape(RoundedRectangle(cornerRadius: 7))
                .onTapGesture {
                    PermissionService.revealInFinder(item.plistPath)
                }

            if isOrphan {
                Button {
                    pendingTrashOrphans = [item]
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L10n.t("cleaner.detailDeleteOne"))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundColor(PulseTheme.coral)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(PulseTheme.coralTint))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(PulseTheme.coral.opacity(0.3), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isCleaningStartup)
            } else if StartupManagerService.isManageableThirdPartyPlist(item) {
                Button {
                    pendingTrashSingleItem = item
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(isHovered ? PulseTheme.coral : PulseTheme.textSecondary)
                        .frame(width: 26, height: 26)
                        .background(RoundedRectangle(cornerRadius: 7).fill(isHovered ? PulseTheme.coralTint : PulseTheme.canvasBg))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isCleaningStartup)
                .help(L10n.t("startup.trashOneTooltip"))
            }

            if StartupManagerService.isManageableThirdPartyPlist(item) {
                Toggle("", isOn: Binding(
                    get: { item.isEnabled },
                    set: { _ in
                        Task { await viewModel.toggleStartupItem(item) }
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(viewModel.isCleaningStartup)
                .help(item.domain.isUserEditable ? "" : L10n.t("startup.adminRequiredHelp"))
            } else {
                BadgePill(
                    text: item.isEnabled ? L10n.t("risk.base.enabled") : L10n.t("risk.base.disabled"),
                    fg: item.isEnabled ? PulseTheme.textSecondary : PulseTheme.textMuted,
                    bg: PulseTheme.canvasBg
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isHovered ? PulseTheme.primaryTint.opacity(0.35) : PulseTheme.canvasBg.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(
                    (ann?.category == .dangerous || item.codeSign.isRisky)
                        ? PulseTheme.coral.opacity(0.35)
                        : (isHovered ? PulseTheme.primaryBorder.opacity(0.65) : PulseTheme.cardBorder),
                    lineWidth: 1
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onHover { hovering in
            hoveredItemID = hovering ? item.id : (hoveredItemID == item.id ? nil : hoveredItemID)
        }
        .onTapGesture(count: 2) {
            inspectingItem = item
        }
        .help(L10n.t("startup.insp.doubleClickHint"))
    }
}
