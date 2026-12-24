import AppKit
import SwiftUI

/// Unified "Space Cleaner" hub combining System Junk, Large Files, and Duplicate Files
/// under one top 3-tab bar with live size badges and a shared disk capacity strip.
struct StorageCleanerHubView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var showSystemCleanConfirm = false
    @State private var showAppCleanConfirm = false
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

                // 6 Sub-Tabs with live inline size badge / non-blocking spinning arc (scrollable on narrow windows)
                ScrollView(.horizontal, showsIndicators: false) {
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
                }

                Spacer(minLength: 4)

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
                        .frame(height: 31)
                        .background(Capsule().fill(PulseTheme.primaryTint))
                        .overlay(Capsule().stroke(PulseTheme.primaryBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                }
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
                        CleanerView(viewModel: viewModel, group: .system, embedded: true)
                    case .appJunk:
                        CleanerView(viewModel: viewModel, group: .software, embedded: true)
                    case .largeFiles:
                        LargeFilesView(viewModel: viewModel, embedded: true)
                    case .duplicates:
                        DuplicateFilesView(viewModel: viewModel, embedded: true)
                    case .similarPhotos:
                        SimilarPhotosView(viewModel: viewModel, embedded: true)
                    }
                }
                .padding(22)
            }
        }
        // Confirm alert: System Junk
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showSystemCleanConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(viewModel.selectedJunkBytes(for: .system))), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk(group: .system) }
            }
        } message: {
            Text(L10n.fmt("cleaner.confirmMsg", viewModel.selectedJunkFileCount(for: .system), ByteFormatter.string(viewModel.selectedJunkBytes(for: .system))))
        }
        // Confirm alert: App Junk
        .alert(L10n.t("cleaner.confirmTitle"), isPresented: $showAppCleanConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.fmt("cleaner.confirmBtn", ByteFormatter.string(viewModel.selectedJunkBytes(for: .software))), role: .destructive) {
                Task { await viewModel.cleanSelectedJunk(group: .software) }
            }
        } message: {
            Text(L10n.fmt("cleaner.confirmMsg", viewModel.selectedJunkFileCount(for: .software), ByteFormatter.string(viewModel.selectedJunkBytes(for: .software))))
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
        case .junk: return viewModel.isScanningSystemJunk || viewModel.isCleaningJunk
        case .appJunk: return viewModel.isScanningAppJunk || viewModel.isCleaningJunk
        case .largeFiles: return viewModel.isScanningLargeFiles || viewModel.isCleaningLargeFiles
        case .duplicates: return viewModel.isScanningDuplicates || viewModel.isCleaningDuplicates
        case .similarPhotos: return viewModel.isScanningSimilarPhotos || viewModel.isCleaningSimilarPhotos
        }
    }

    private func tabBadgeText(_ tab: StorageCleanupTab) -> String? {
        switch tab {
        case .junk:
            let bytes = viewModel.selectedJunkBytes(for: .system) > 0 ? viewModel.selectedJunkBytes(for: .system) : viewModel.totalJunkBytes(for: .system)
            return bytes > 0 ? compactSize(bytes) : nil
        case .appJunk:
            let bytes = viewModel.selectedJunkBytes(for: .software) > 0 ? viewModel.selectedJunkBytes(for: .software) : viewModel.totalJunkBytes(for: .software)
            return bytes > 0 ? compactSize(bytes) : nil
        case .largeFiles:
            let bytes = viewModel.selectedLargeFilesBytes > 0 ? viewModel.selectedLargeFilesBytes : viewModel.totalLargeFilesBytes
            return bytes > 0 ? compactSize(bytes) : nil
        case .duplicates:
            if viewModel.totalDuplicateReclaimBytes > 0 {
                return compactSize(viewModel.totalDuplicateReclaimBytes)
            }
            return viewModel.duplicateGroups.isEmpty ? nil : "\(viewModel.duplicateGroups.count)"
        case .similarPhotos:
            if viewModel.totalSimilarPhotoReclaimBytes > 0 {
                return compactSize(viewModel.totalSimilarPhotoReclaimBytes)
            }
            return viewModel.similarPhotoGroups.isEmpty ? nil : "\(viewModel.similarPhotoGroups.count)"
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

    // MARK: - Context-Aware Right Toolbar Actions (kept clean inside each tab's Hero Banner)

    @ViewBuilder
    private var rightActionsForCurrentTab: some View {
        EmptyView()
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
