import AppKit
import SwiftUI

/// Unified "Space Cleaner" hub combining System Junk, Large Files, and Duplicate Files
/// under one top 3-tab bar with live size badges and a shared disk capacity strip.
struct StorageCleanerHubView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var showJunkCleanConfirm = false
    @State private var showLargeTrashConfirm = false
    @State private var showDupTrashConfirm = false

    private var selectedDuplicateCopyCount: Int {
        viewModel.duplicateGroups.reduce(0) { sum, g in
            sum + g.files.filter { $0.isSelectedForRemoval && !$0.isKeeper }.count
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Unified Top Bar: Title + 3 Live Pill Tabs + Context-Aware Right Actions
            HStack(spacing: 12) {
                Text(L10n.t("nav.cleaner"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                // 3 Sub-Tabs with live inline size badge / non-blocking spinning arc
                HStack(spacing: 4) {
                    ForEach(StorageCleanupTab.allCases) { tab in
                        PopHubTabPill(
                            icon: tab.systemImage,
                            title: tab.title,
                            isSelected: viewModel.activeCleanupTab == tab,
                            isBusy: isTabBusy(tab),
                            badgeText: tabBadgeText(tab)
                        ) {
                            viewModel.activeCleanupTab = tab
                        }
                    }
                }
                .padding(3.5)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color(red: 0.94, green: 0.96, blue: 0.97))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(PulseTheme.cardBorder, lineWidth: 1)
                )

                Spacer(minLength: 8)

                // Context-aware right action buttons per active tab
                rightActionsForCurrentTab
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 13)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Shared Disk Capacity Bar across all 3 cleanup tabs
                    DiskUsageBarCard(
                        usedBytes: viewModel.telemetry.diskUsedBytes,
                        totalBytes: viewModel.telemetry.diskTotalBytes,
                        availableBytes: viewModel.telemetry.diskAvailableBytes
                    )

                    switch viewModel.activeCleanupTab {
                    case .junk:
                        CleanerView(viewModel: viewModel, embedded: true)
                    case .largeFiles:
                        LargeFilesView(viewModel: viewModel, embedded: true)
                    case .duplicates:
                        DuplicateFilesView(viewModel: viewModel, embedded: true)
                    }
                }
                .padding(22)
            }
        }
        // Confirm alert: Junk Cleaner
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showJunkCleanConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(viewModel.selectedJunkBytes)), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk() }
            }
        } message: {
            Text(L10n.fmt("cleaner.confirmMsg", viewModel.selectedJunkFileCount, ByteFormatter.string(viewModel.selectedJunkBytes)))
        }
        // Confirm alert: Large Files
        .alert(L10n.t("lf.confirmTitle"), isPresented: $showLargeTrashConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button("\(L10n.t("common.moveToTrash")) (\(viewModel.selectedLargeFilesCount))", role: .destructive) {
                Task { await viewModel.trashSelectedLargeFiles() }
            }
        } message: {
            Text(L10n.fmt("lf.confirmMsg", viewModel.selectedLargeFilesCount, ByteFormatter.string(viewModel.selectedLargeFilesBytes)))
        }
        // Confirm alert: Duplicates
        .alert(L10n.t("dup.confirmTitle"), isPresented: $showDupTrashConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button("\(L10n.t("common.moveToTrash")) (\(selectedDuplicateCopyCount))", role: .destructive) {
                Task { await viewModel.trashSelectedDuplicates() }
            }
        } message: {
            Text(L10n.fmt("dup.confirmMsg", selectedDuplicateCopyCount, ByteFormatter.string(viewModel.totalDuplicateReclaimBytes)))
        }
    }

    // MARK: - Sub-Tab Live State Helpers

    private func isTabBusy(_ tab: StorageCleanupTab) -> Bool {
        switch tab {
        case .junk: return viewModel.isScanningJunk || viewModel.isCleaningJunk
        case .largeFiles: return viewModel.isScanningLargeFiles || viewModel.isCleaningLargeFiles
        case .duplicates: return viewModel.isScanningDuplicates || viewModel.isCleaningDuplicates
        }
    }

    private func tabBadgeText(_ tab: StorageCleanupTab) -> String? {
        switch tab {
        case .junk:
            let bytes = viewModel.selectedJunkBytes > 0 ? viewModel.selectedJunkBytes : viewModel.totalJunkFoundBytes
            return bytes > 0 ? compactSize(bytes) : nil
        case .largeFiles:
            let bytes = viewModel.selectedLargeFilesBytes > 0 ? viewModel.selectedLargeFilesBytes : viewModel.totalLargeFilesBytes
            return bytes > 0 ? compactSize(bytes) : nil
        case .duplicates:
            if viewModel.totalDuplicateReclaimBytes > 0 {
                return compactSize(viewModel.totalDuplicateReclaimBytes)
            }
            return viewModel.duplicateGroups.isEmpty ? nil : "\(viewModel.duplicateGroups.count)"
        }
    }

    private func compactSize(_ bytes: Int64) -> String {
        let b = Double(max(0, bytes))
        if b >= 1_000_000_000_000 {
            return String(format: "%.1fT", b / 1_000_000_000_000)
        } else if b >= 1_000_000_000 {
            let gb = b / 1_000_000_000
            return gb >= 100 ? String(format: "%.0fG", gb) : String(format: "%.1fG", gb)
        } else if b >= 1_000_000 {
            return String(format: "%.0fM", b / 1_000_000)
        } else if b >= 1_000 {
            return String(format: "%.0fK", b / 1_000)
        }
        return "\(bytes)B"
    }

    // MARK: - Context-Aware Right Toolbar Actions

    @ViewBuilder
    private var rightActionsForCurrentTab: some View {
        switch viewModel.activeCleanupTab {
        case .junk:
            HStack(spacing: 8) {
                // Permission status pill (uses onTapGesture to avoid macOS focus ring)
                HStack(spacing: 5) {
                    Circle()
                        .fill(viewModel.hasFullDiskAccess ? PulseTheme.primary : PulseTheme.amber)
                        .frame(width: 6, height: 6)
                    Text(viewModel.hasFullDiskAccess ? L10n.t("perm.fdaGranted") : L10n.t("perm.standard"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(viewModel.hasFullDiskAccess ? PulseTheme.primaryDark : PulseTheme.amber)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(viewModel.hasFullDiskAccess ? PulseTheme.primaryTint : PulseTheme.amberTint)
                )
                .contentShape(Capsule())
                .onTapGesture {
                    viewModel.openFullDiskAccessGuide()
                }

                if viewModel.isScanningJunk {
                    SecondaryOutlineButton(title: L10n.t("common.stopScan"), icon: "stop.fill") {
                        viewModel.stopJunkScan()
                    }
                } else if viewModel.lastJunkScanAt != nil {
                    SecondaryOutlineButton(title: L10n.t("common.rescan"), icon: "arrow.clockwise") {
                        viewModel.startJunkScan()
                    }
                }

                if viewModel.lastJunkScanAt != nil {
                    PrimaryGreenButton(
                        title: viewModel.isCleaningJunk ? L10n.t("common.cleaning") : L10n.t("common.cleanNow"),
                        icon: "sparkles",
                        disabled: viewModel.isCleaningJunk || viewModel.selectedJunkBytes == 0
                    ) {
                        showJunkCleanConfirm = true
                    }
                }
            }

        case .largeFiles:
            HStack(spacing: 8) {
                SecondaryOutlineButton(title: L10n.t("common.chooseFolder"), icon: "folder.badge.plus", disabled: viewModel.isScanningLargeFiles) {
                    pickFolder(initial: viewModel.largeFileFolder) { url in
                        viewModel.largeFileFolder = url
                        viewModel.startLargeFileScan(folder: url)
                    }
                }

                if viewModel.isScanningLargeFiles {
                    SecondaryOutlineButton(title: L10n.t("common.stopScan"), icon: "stop.fill") {
                        viewModel.stopLargeFileScan()
                    }
                } else {
                    SecondaryOutlineButton(title: L10n.t("common.startScan"), icon: "magnifyingglass") {
                        viewModel.startLargeFileScan()
                    }
                }

                PrimaryGreenButton(
                    title: viewModel.isCleaningLargeFiles ? L10n.t("common.cleaning") : L10n.t("common.moveToTrash"),
                    icon: "trash",
                    disabled: viewModel.selectedLargeFilesCount == 0 || viewModel.isCleaningLargeFiles
                ) {
                    showLargeTrashConfirm = true
                }
            }

        case .duplicates:
            HStack(spacing: 8) {
                SecondaryOutlineButton(title: L10n.t("common.chooseFolder"), icon: "folder.badge.plus", disabled: viewModel.isScanningDuplicates) {
                    pickFolder(initial: viewModel.duplicateFolder) { url in
                        viewModel.duplicateFolder = url
                        viewModel.startDuplicateScan(folder: url)
                    }
                }

                if viewModel.isScanningDuplicates {
                    SecondaryOutlineButton(title: L10n.t("common.stopScan"), icon: "stop.fill") {
                        viewModel.stopDuplicateScan()
                    }
                } else {
                    SecondaryOutlineButton(title: L10n.t("common.startScan"), icon: "magnifyingglass") {
                        viewModel.startDuplicateScan()
                    }
                }

                PrimaryGreenButton(
                    title: viewModel.isCleaningDuplicates ? L10n.t("common.cleaning") : L10n.t("common.moveToTrash"),
                    icon: "trash",
                    disabled: selectedDuplicateCopyCount == 0 || viewModel.isCleaningDuplicates
                ) {
                    showDupTrashConfirm = true
                }
            }
        }
    }

    private func pickFolder(initial: URL, onSelect: (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = initial
        if panel.runModal() == .OK, let url = panel.url {
            onSelect(url)
        }
    }
}
