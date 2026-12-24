import AppKit
import SwiftUI

struct DuplicateFilesView: View {
    @ObservedObject var viewModel: AppViewModel
    var embedded: Bool = false
    @State private var showTrashConfirm = false

    private var selectedCopyCount: Int {
        viewModel.duplicateGroups.reduce(0) { sum, g in
            sum + g.files.filter { $0.isSelectedForRemoval && !$0.isKeeper }.count
        }
    }

    var body: some View {
        Group {
            if embedded {
                duplicatesSectionsContent
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Text(L10n.t("dup.title"))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)

                        Spacer()

                        SecondaryOutlineButton(title: L10n.t("common.chooseFolder"), icon: "folder.badge.plus", disabled: viewModel.isScanningDuplicates) {
                            pickFolder()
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
                            disabled: selectedCopyCount == 0 || viewModel.isCleaningDuplicates
                        ) {
                            if viewModel.ensureSignedInOrPrompt() {
                                showTrashConfirm = true
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .overlay(Divider(), alignment: .bottom)

                    ScrollView {
                        VStack(spacing: 16) {
                            duplicatesSectionsContent
                        }
                        .padding(22)
                    }
                }
            }
        }
        .alert(L10n.t("dup.confirmTitle"), isPresented: $showTrashConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button("\(L10n.t("common.moveToTrash")) (\(selectedCopyCount))", role: .destructive) {
                Task { await viewModel.trashSelectedDuplicates() }
            }
        } message: {
            Text(L10n.fmt("dup.confirmMsg", selectedCopyCount, ByteFormatter.string(viewModel.totalDuplicateReclaimBytes)))
        }
    }

    @ViewBuilder
    private var duplicatesSectionsContent: some View {
                    HeroBannerCard(
                        icon: "doc.on.doc.fill",
                        iconColor: PulseTheme.purple,
                        iconBg: PulseTheme.purpleTint,
                        subtitle: L10n.t("dup.heroSub")
                    ) {
                        Text(L10n.fmt("dup.heroFound", viewModel.duplicateGroups.count, ByteFormatter.string(viewModel.totalDuplicateReclaimBytes)))
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                    } trailing: {
                        if embedded {
                            HStack(spacing: 8) {
                                SecondaryOutlineButton(title: L10n.t("common.chooseFolder"), icon: "folder.badge.plus", disabled: viewModel.isScanningDuplicates) {
                                    pickFolder()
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
                                    disabled: selectedCopyCount == 0 || viewModel.isCleaningDuplicates
                                ) {
                                    if viewModel.ensureSignedInOrPrompt() {
                                        showTrashConfirm = true
                                    }
                                }
                            }
                        } else {
                            HStack(spacing: 6) {
                                quickFolderPill(L10n.t("common.downloads"), subpath: "Downloads")
                                quickFolderPill(L10n.t("common.desktop"), subpath: "Desktop")
                                quickFolderPill(L10n.t("common.documents"), subpath: "Documents")
                            }
                        }
                    }

                    // Active target path, quick folder pills & scan progress
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label(L10n.fmt("dup.folderLabel", viewModel.duplicateFolder.path), systemImage: "folder.fill")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            if embedded {
                                HStack(spacing: 6) {
                                    quickFolderPill(L10n.t("common.downloads"), subpath: "Downloads")
                                    quickFolderPill(L10n.t("common.desktop"), subpath: "Desktop")
                                    quickFolderPill(L10n.t("common.documents"), subpath: "Documents")
                                }
                            }
                            if let prog = viewModel.duplicateProgress {
                                Text("\(prog.phase) · \(prog.scannedFiles)" + (prog.candidateFiles > 0 ? " (\(prog.hashedFiles)/\(prog.candidateFiles))" : ""))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.primaryDark)
                            }
                        }
                        if viewModel.isScanningDuplicates {
                            ProgressView()
                                .progressViewStyle(.linear)
                                .tint(PulseTheme.primary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    if viewModel.duplicateGroups.isEmpty && !viewModel.isScanningDuplicates {
                        EmptyStateCard(
                            icon: "sparkles",
                            title: L10n.t("dup.emptyTitle"),
                            subtitle: L10n.t("dup.emptySub")
                        )
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.duplicateGroups) { group in
                                duplicateGroupCard(group)
                            }
                        }
                    }
    }

    private func quickFolderPill(_ label: String, subpath: String) -> some View {
        let target = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(subpath)
        let active = viewModel.duplicateFolder.standardizedFileURL == target.standardizedFileURL
        return Button(label) {
            viewModel.startDuplicateScan(folder: target)
        }
        .buttonStyle(.plain)
        .font(.system(size: 12, weight: active ? .semibold : .medium))
        .foregroundColor(active ? .white : PulseTheme.textPrimary)
        .padding(.horizontal, 11)
        .padding(.vertical, 5.5)
        .background(Capsule().fill(active ? PulseTheme.primary : Color.white))
        .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
    }

    private func duplicateGroupCard(_ group: DuplicateGroupModel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(group.files.first?.name ?? "Duplicate Group")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                BadgePill(text: L10n.fmt("dup.copiesCount", group.files.count), fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                BadgePill(text: L10n.fmt("dup.eachSize", ByteFormatter.string(group.fileSize)), fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                Spacer()
                AskAIPillButton(title: L10n.t("ai.canDelete")) {
                    let first = group.files.first
                    viewModel.askAI(target: AIAskTarget(
                        title: first?.name ?? "Duplicate File",
                        path: first?.url.path,
                        sizeBytes: group.fileSize,
                        category: L10n.t("nav.duplicates"),
                        extraContext: "\(group.files.count) identical SHA-256 copies in: \(group.files.map(\.folderPath).joined(separator: "; "))"
                    ))
                }
                Text(L10n.fmt("dup.reclaimable", ByteFormatter.string(group.reclaimableBytes)))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(PulseTheme.coral)
            }

            VStack(spacing: 6) {
                ForEach(group.files) { file in
                    HStack(spacing: 10) {
                        Button {
                            viewModel.toggleDuplicateSelection(groupID: group.id, fileID: file.id)
                        } label: {
                            Image(systemName: file.isKeeper ? "lock.fill" : (file.isSelectedForRemoval ? "checkmark.circle.fill" : "circle"))
                                .font(.system(size: 15))
                                .foregroundColor(file.isKeeper ? PulseTheme.primary : (file.isSelectedForRemoval ? PulseTheme.coral : PulseTheme.textMuted))
                        }
                        .buttonStyle(.plain)
                        .disabled(file.isKeeper)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Text(file.folderPath)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(PulseTheme.textMuted)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        Spacer()

                        if file.isKeeper {
                            BadgePill(text: L10n.t("dup.keepBadge"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                        } else {
                            Button(L10n.t("dup.setKeeper")) {
                                viewModel.setDuplicateKeeper(groupID: group.id, fileID: file.id)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11.5))
                            .foregroundColor(PulseTheme.blue)
                        }

                        Button {
                            PermissionService.revealInFinder(file.url.path)
                        } label: {
                            Image(systemName: "folder")
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(file.isKeeper ? PulseTheme.primaryTint.opacity(0.4) : PulseTheme.canvasBg.opacity(0.6))
                    )
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L10n.t("common.startScan")
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.startDuplicateScan(folder: url)
        }
    }
}
