import AppKit
import SwiftUI

struct SimilarPhotosView: View {
    @ObservedObject var viewModel: AppViewModel
    var embedded: Bool = false
    @State private var showTrashConfirm = false

    private var selectedCount: Int { viewModel.selectedSimilarPhotosCount }
    private var reclaimBytes: Int64 { viewModel.totalSimilarPhotoReclaimBytes }

    var body: some View {
        similarSectionsContent
            .alert(L10n.t("sim.confirmTitle"), isPresented: $showTrashConfirm) {
                Button(L10n.t("common.cancel"), role: .cancel) {}
                Button("\(L10n.t("common.moveToTrash")) (\(selectedCount))", role: .destructive) {
                    Task { await viewModel.trashSelectedSimilarPhotos() }
                }
            } message: {
                Text(L10n.fmt("sim.confirmMsg", selectedCount, ByteFormatter.string(reclaimBytes)))
            }
    }

    @ViewBuilder
    private var similarSectionsContent: some View {
        // Hero Banner with inline scan & clean actions
        HeroBannerCard(
            icon: "photo.stack.fill",
            iconColor: PulseTheme.purple,
            iconBg: PulseTheme.purpleTint,
            subtitle: L10n.t("sim.heroSub")
        ) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(L10n.fmt("sim.heroFound", viewModel.similarPhotoGroups.count, ByteFormatter.string(reclaimBytes)))
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
            }
        } trailing: {
            HStack(spacing: 8) {
                SecondaryOutlineButton(
                    title: L10n.t("common.chooseFolder"),
                    icon: "folder.badge.plus",
                    disabled: viewModel.isScanningSimilarPhotos
                ) {
                    pickFolder()
                }

                if viewModel.isScanningSimilarPhotos {
                    SecondaryOutlineButton(title: L10n.t("common.stopScan"), icon: "stop.fill") {
                        viewModel.stopSimilarPhotoScan()
                    }
                } else {
                    SecondaryOutlineButton(title: L10n.t("common.startScan"), icon: "magnifyingglass") {
                        viewModel.startSimilarPhotoScan()
                    }
                }

                PrimaryGreenButton(
                    title: viewModel.isCleaningSimilarPhotos ? L10n.t("common.cleaning") : L10n.t("common.moveToTrash"),
                    icon: "trash",
                    disabled: selectedCount == 0 || viewModel.isCleaningSimilarPhotos
                ) {
                    if viewModel.ensureSignedInOrPrompt() {
                        showTrashConfirm = true
                    }
                }
            }
        }

        // Folder Path, Quick Pills, Sensitivity Control & Progress Bar
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Label(L10n.fmt("sim.folderLabel", viewModel.similarPhotoFolder.path), systemImage: "photo.on.rectangle.angled")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    quickFolderPill(L10n.t("sim.pictures"), subpath: "Pictures")
                    quickFolderPill(L10n.t("common.downloads"), subpath: "Downloads")
                    quickFolderPill(L10n.t("common.desktop"), subpath: "Desktop")
                    quickFolderPill(L10n.t("common.documents"), subpath: "Documents")
                }

                PopSegmentedControl(
                    options: SimilarPhotoSensitivity.allCases.map {
                        PopSegmentedOption(value: $0, label: $0.localizedLabel)
                    },
                    selection: Binding(
                        get: { viewModel.similarPhotoSensitivity },
                        set: { newVal in
                            viewModel.similarPhotoSensitivity = newVal
                            if !viewModel.similarPhotoGroups.isEmpty || viewModel.isScanningSimilarPhotos {
                                viewModel.startSimilarPhotoScan(sensitivity: newVal)
                            }
                        }
                    )
                )
            }

            if viewModel.isScanningSimilarPhotos, let prog = viewModel.similarPhotoProgress {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text(prog.phase)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(PulseTheme.primaryDark)
                        if prog.totalPhotos > 0 {
                            Text(L10n.fmt("sim.progressCount", prog.analyzedPhotos, prog.totalPhotos))
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                        Spacer()
                    }
                    if prog.totalPhotos > 0 {
                        ProgressView(value: Double(prog.analyzedPhotos), total: Double(max(1, prog.totalPhotos)))
                            .progressViewStyle(.linear)
                            .tint(PulseTheme.primary)
                    } else {
                        ProgressView()
                            .progressViewStyle(.linear)
                            .tint(PulseTheme.primary)
                    }
                }
            } else if viewModel.similarPhotoTruncated {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.amber)
                    Text(L10n.fmt("sim.limitNotice", viewModel.similarPhotoScannedCount))
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(PulseTheme.cardBorder, lineWidth: 1))

        // Results or Empty Landing State
        if viewModel.similarPhotoGroups.isEmpty && !viewModel.isScanningSimilarPhotos {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(PulseTheme.purpleTint)
                        .frame(width: 82, height: 82)
                    Image(systemName: "photo.stack.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundColor(PulseTheme.purple)
                }
                Text(viewModel.similarPhotoScannedCount > 0 ? L10n.t("sim.noneFoundTitle") : L10n.t("sim.emptyTitle"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(viewModel.similarPhotoScannedCount > 0 ? L10n.t("sim.noneFoundSub") : L10n.t("sim.emptySub"))
                    .font(.system(size: 13))
                    .foregroundColor(PulseTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 540)

                PrimaryGreenButton(title: L10n.t("common.startScan"), icon: "sparkles") {
                    viewModel.startSimilarPhotoScan()
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 44)
            .padding(.horizontal, 24)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        } else {
            LazyVStack(spacing: 14) {
                ForEach(Array(viewModel.similarPhotoGroups.enumerated()), id: \.element.id) { idx, group in
                    similarPhotoGroupCard(group, index: idx + 1)
                }
            }
        }
    }

    private func similarPhotoGroupCard(_ group: SimilarPhotoGroup, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(L10n.fmt("sim.groupTitle", index, group.photos.count))
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                BadgePill(
                    text: L10n.fmt("sim.similarityBadge", group.averageSimilarityPercent),
                    fg: PulseTheme.purple,
                    bg: PulseTheme.purpleTint
                )

                Spacer()

                Text(L10n.fmt("dup.reclaimable", ByteFormatter.string(group.reclaimableBytes)))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(group.reclaimableBytes > 0 ? PulseTheme.coral : PulseTheme.textMuted)

                Button(L10n.t("sim.selectExtras")) {
                    viewModel.setSimilarPhotoGroupSelection(groupID: group.id, selected: true)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(PulseTheme.primaryDark)

                Button(L10n.t("common.clearSel")) {
                    viewModel.setSimilarPhotoGroupSelection(groupID: group.id, selected: false)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
            }

            // Horizontal Scrollable Photo Cards
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(group.photos) { photo in
                        SimilarPhotoTile(
                            photo: photo,
                            onToggleSelect: {
                                viewModel.toggleSimilarPhotoSelection(groupID: group.id, photoID: photo.id)
                            },
                            onSetKeeper: {
                                viewModel.setSimilarPhotoKeeper(groupID: group.id, photoID: photo.id)
                            }
                        )
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func quickFolderPill(_ label: String, subpath: String) -> some View {
        let target = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(subpath)
        let active = viewModel.similarPhotoFolder.standardizedFileURL == target.standardizedFileURL
        return Button(label) {
            viewModel.startSimilarPhotoScan(folder: target)
        }
        .buttonStyle(.plain)
        .font(.system(size: 11.5, weight: active ? .semibold : .medium))
        .foregroundColor(active ? .white : PulseTheme.textPrimary)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(active ? PulseTheme.primary : Color.white))
        .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = viewModel.similarPhotoFolder
        panel.prompt = L10n.t("common.startScan")
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.startSimilarPhotoScan(folder: url)
        }
    }
}

private struct SimilarPhotoTile: View {
    let photo: SimilarPhotoItem
    let onToggleSelect: () -> Void
    let onSetKeeper: () -> Void

    @State private var thumbnail: NSImage? = nil

    var body: some View {
        let borderColor: Color = photo.isBestKeeper
            ? PulseTheme.primary
            : (photo.isSelectedForRemoval ? PulseTheme.coral : PulseTheme.cardBorder)

        VStack(alignment: .leading, spacing: 8) {
            // Thumbnail Preview (Click to open in Preview)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(PulseTheme.canvasBg)
                    .frame(width: 192, height: 136)

                if let img = thumbnail {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 192, height: 136)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 26))
                        .foregroundColor(PulseTheme.textMuted)
                        .frame(width: 192, height: 136)
                }

                // Top Overlay: Keeper / Removal Status
                HStack {
                    if photo.isBestKeeper {
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(L10n.t("sim.bestBadge"))
                                .font(.system(size: 10.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(PulseTheme.primary))
                    } else {
                        Button(action: onToggleSelect) {
                            HStack(spacing: 4) {
                                Image(systemName: photo.isSelectedForRemoval ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 12, weight: .bold))
                                Text(photo.isSelectedForRemoval ? L10n.t("sim.willTrash") : L10n.t("sim.keepPhoto"))
                                    .font(.system(size: 10.5, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(photo.isSelectedForRemoval ? PulseTheme.coral : Color.black.opacity(0.55)))
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    if !photo.isBestKeeper {
                        Text(verbatim: "\(photo.similarityPercent)%")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(Color.black.opacity(0.58)))
                    }
                }
                .padding(7)
            }
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .onTapGesture {
                NSWorkspace.shared.open(photo.url)
            }
            .help(L10n.t("sim.clickToPreview"))

            // Metadata
            VStack(alignment: .leading, spacing: 3) {
                Text(photo.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                HStack(spacing: 6) {
                    if !photo.resolutionLabel.isEmpty {
                        Text(verbatim: photo.resolutionLabel)
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundColor(PulseTheme.textSecondary)
                    }
                    Text(ByteFormatter.string(photo.size))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(PulseTheme.textPrimary)
                    Spacer()
                }
            }

            // Bottom Actions
            HStack(spacing: 6) {
                if !photo.isBestKeeper {
                    Button(L10n.t("dup.setKeeper"), action: onSetKeeper)
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(PulseTheme.blue)
                } else {
                    Text(L10n.t("dup.keepBadge"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(PulseTheme.primaryDark)
                }

                Spacer()

                Button {
                    PermissionService.revealInFinder(photo.url.path)
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                }
                .buttonStyle(.plain)
                .help(L10n.t("common.revealFinder"))
            }
        }
        .padding(10)
        .frame(width: 212)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(photo.isBestKeeper ? PulseTheme.primaryTint.opacity(0.32) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(borderColor, lineWidth: photo.isBestKeeper || photo.isSelectedForRemoval ? 1.5 : 1)
        )
        .task(id: photo.id) {
            if let cached = SimilarPhotoThumbnailCache.shared.cachedImage(for: photo.url.path) {
                thumbnail = cached
            } else {
                thumbnail = await SimilarPhotoThumbnailCache.shared.loadThumbnail(url: photo.url, maxPixelSize: 320)
            }
        }
    }
}
