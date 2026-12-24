import AppKit
import SwiftUI

struct LargeFilesView: View {
    @ObservedObject var viewModel: AppViewModel
    var embedded: Bool = false
    @State private var selectedCategory: LargeFileCategory? = nil
    @State private var searchText: String = ""
    @State private var sortBySize: Bool = true
    @State private var showTrashConfirm: Bool = false

    private static let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    private var filteredItems: [LargeFileItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let list = viewModel.largeFiles.filter { item in
            if let cat = selectedCategory, item.category != cat { return false }
            if q.isEmpty { return true }
            return item.name.localizedCaseInsensitiveContains(q)
                || item.folderPath.localizedCaseInsensitiveContains(q)
                || item.category.rawValue.localizedCaseInsensitiveContains(q)
        }
        return list.sorted { a, b in
            if sortBySize {
                return a.size > b.size
            } else {
                return (a.modifiedAt ?? .distantPast) > (b.modifiedAt ?? .distantPast)
            }
        }
    }

    private var categorySummaries: [(category: LargeFileCategory, count: Int, bytes: Int64)] {
        LargeFileCategory.allCases.compactMap { cat in
            let matching = viewModel.largeFiles.filter { $0.category == cat }
            guard !matching.isEmpty else { return nil }
            return (cat, matching.count, matching.reduce(0) { $0 + $1.size })
        }
        .sorted { $0.bytes > $1.bytes }
    }

    var body: some View {
        Group {
            if embedded {
                largeFilesSectionsContent
            } else {
                VStack(spacing: 0) {
                    // Top Action Bar
                    HStack(spacing: 10) {
                        Text(L10n.t("nav.largeFiles"))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)

                        thresholdSegmentedControl

                        Spacer()

                        SecondaryOutlineButton(title: L10n.t("common.chooseFolder"), icon: "folder.badge.plus", disabled: viewModel.isScanningLargeFiles) {
                            pickFolder()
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
                            largeFilesSectionsContent
                        }
                        .padding(22)
                    }
                }
            }
        }
        .alert(L10n.t("lf.confirmTitle"), isPresented: $showTrashConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button("\(L10n.t("common.moveToTrash")) (\(viewModel.selectedLargeFilesCount))", role: .destructive) {
                Task { await viewModel.trashSelectedLargeFiles() }
            }
        } message: {
            Text(L10n.fmt("lf.confirmMsg", viewModel.selectedLargeFilesCount, ByteFormatter.string(viewModel.selectedLargeFilesBytes)))
        }
    }

    private var thresholdSegmentedControl: some View {
        PopSegmentedControl(
            options: LargeFileThreshold.allCases.map { PopSegmentedOption(value: $0, label: $0.label) },
            selection: Binding(
                get: { viewModel.largeFileThreshold },
                set: { newThreshold in
                    viewModel.largeFileThreshold = newThreshold
                    if !viewModel.largeFiles.isEmpty || viewModel.isScanningLargeFiles {
                        viewModel.startLargeFileScan(threshold: newThreshold)
                    }
                }
            )
        )
    }

    @ViewBuilder
    private var largeFilesSectionsContent: some View {
                    // Hero Summary Banner
                    HeroBannerCard(
                        icon: "tray.full.fill",
                        iconColor: PulseTheme.amber,
                        iconBg: PulseTheme.amberTint,
                        subtitle: L10n.t("lf.heroSub")
                    ) {
                        Text(L10n.fmt("lf.heroFound", viewModel.largeFiles.count, ByteFormatter.string(viewModel.totalLargeFilesBytes), ByteFormatter.string(viewModel.selectedLargeFilesBytes)))
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                    } trailing: {
                        if embedded {
                            HStack(spacing: 8) {
                                SecondaryOutlineButton(title: L10n.t("common.chooseFolder"), icon: "folder.badge.plus", disabled: viewModel.isScanningLargeFiles) {
                                    pickFolder()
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
                                    if viewModel.ensureSignedInOrPrompt() {
                                        showTrashConfirm = true
                                    }
                                }
                            }
                        } else {
                            HStack(spacing: 6) {
                                quickFolderPill(L10n.t("common.home"), subpath: nil)
                                quickFolderPill(L10n.t("common.downloads"), subpath: "Downloads")
                                quickFolderPill(L10n.t("common.desktop"), subpath: "Desktop")
                                quickFolderPill(L10n.t("common.documents"), subpath: "Documents")
                            }
                        }
                    }

                    // Active Folder, Quick Folder Pills, Threshold Picker & Live Progress Strip
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Label(L10n.fmt("lf.scanFolder", viewModel.largeFileFolder.path, viewModel.largeFileThreshold.label), systemImage: "folder.fill")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer(minLength: 8)
                            if embedded {
                                HStack(spacing: 6) {
                                    quickFolderPill(L10n.t("common.home"), subpath: nil)
                                    quickFolderPill(L10n.t("common.downloads"), subpath: "Downloads")
                                    quickFolderPill(L10n.t("common.desktop"), subpath: "Desktop")
                                    quickFolderPill(L10n.t("common.documents"), subpath: "Documents")
                                }
                            }
                            if let prog = viewModel.largeFileProgress {
                                Text(L10n.fmt("lf.progress", prog.scannedCount, prog.foundCount, ByteFormatter.string(prog.foundBytes)))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.primaryDark)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            if embedded {
                                thresholdSegmentedControl
                            }
                        }
                        if viewModel.isScanningLargeFiles {
                            ProgressView()
                                .progressViewStyle(.linear)
                                .tint(PulseTheme.primary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    // Category Breakdown Strip (按类型分组筛选)
                    if !categorySummaries.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                categoryFilterCard(
                                    title: L10n.t("common.all"),
                                    icon: "square.grid.2x2.fill",
                                    color: PulseTheme.primary,
                                    bg: PulseTheme.primaryTint,
                                    count: viewModel.largeFiles.count,
                                    bytes: viewModel.totalLargeFilesBytes,
                                    isActive: selectedCategory == nil
                                ) {
                                    selectedCategory = nil
                                }

                                ForEach(categorySummaries, id: \.category.id) { entry in
                                    categoryFilterCard(
                                        title: entry.category.localizedTitle,
                                        icon: entry.category.icon,
                                        color: entry.category.color,
                                        bg: entry.category.bg,
                                        count: entry.count,
                                        bytes: entry.bytes,
                                        isActive: selectedCategory == entry.category
                                    ) {
                                        selectedCategory = (selectedCategory == entry.category) ? nil : entry.category
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    // File List Card
                    if viewModel.largeFiles.isEmpty && !viewModel.isScanningLargeFiles {
                        EmptyStateCard(
                            icon: "magnifyingglass.circle.fill",
                            title: L10n.t("lf.emptyTitle"),
                            subtitle: L10n.t("lf.emptySub")
                        )
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Text(L10n.fmt("lf.listHeader", filteredItems.count))
                                    .font(.system(size: 14.5, weight: .bold))
                                    .foregroundColor(PulseTheme.textPrimary)

                                Spacer()

                                Button(L10n.t("common.selectAll")) {
                                    viewModel.setLargeFilesSelection(ids: Set(filteredItems.map(\.id)), selected: true)
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(PulseTheme.primaryDark)

                                Button(L10n.t("common.clearSel")) {
                                    viewModel.setLargeFilesSelection(ids: Set(filteredItems.map(\.id)), selected: false)
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)

                                PopSegmentedControl(
                                    options: [
                                        PopSegmentedOption(value: true, label: L10n.t("lf.sortSize")),
                                        PopSegmentedOption(value: false, label: L10n.t("lf.sortDate")),
                                    ],
                                    selection: $sortBySize
                                )

                                PopSearchField(placeholder: L10n.t("lf.searchPlaceholder"), text: $searchText)
                                    .frame(width: 200)
                            }

                            LazyVStack(spacing: 6) {
                                ForEach(filteredItems.prefix(200)) { item in
                                    largeFileRow(item)
                                }
                            }
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    }
    }

    private func quickFolderPill(_ label: String, subpath: String?) -> some View {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let target = subpath.map { home.appendingPathComponent($0) } ?? home
        let active = viewModel.largeFileFolder.standardizedFileURL == target.standardizedFileURL
        return Button(label) {
            viewModel.startLargeFileScan(folder: target)
        }
        .buttonStyle(.plain)
        .font(.system(size: 12, weight: active ? .semibold : .medium))
        .foregroundColor(active ? .white : PulseTheme.textPrimary)
        .padding(.horizontal, 11)
        .padding(.vertical, 5.5)
        .background(Capsule().fill(active ? PulseTheme.primary : Color.white))
        .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
    }

    private func categoryFilterCard(
        title: String,
        icon: String,
        color: Color,
        bg: Color,
        count: Int,
        bytes: Int64,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(bg)
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.fmt("lf.catCount", count, ByteFormatter.string(bytes)))
                    .font(.system(size: 11, design: .rounded))
                    .foregroundColor(PulseTheme.textSecondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isActive ? PulseTheme.primaryTint : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(isActive ? PulseTheme.primaryBorder : PulseTheme.cardBorder, lineWidth: isActive ? 1.5 : 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onTapGesture(perform: action)
    }

    private func largeFileRow(_ item: LargeFileItem) -> some View {
        HStack(spacing: 10) {
            Image(systemName: item.isSelected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 17))
                .foregroundColor(item.isSelected ? PulseTheme.primary : PulseTheme.textMuted)
                .onTapGesture {
                    viewModel.toggleLargeFileSelection(id: item.id)
                }

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(item.category.bg)
                    .frame(width: 32, height: 32)
                Image(systemName: item.category.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(item.category.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)
                    BadgePill(text: item.category.localizedTitle, fg: item.category.color, bg: item.category.bg)
                }
                Text(item.folderPath)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.toggleLargeFileSelection(id: item.id)
            }

            if let date = item.modifiedAt {
                Text(Self.dateFormatter.string(from: date))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .frame(width: 78, alignment: .trailing)
            }

            Text(ByteFormatter.string(item.size))
                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                .foregroundColor(PulseTheme.coral)
                .frame(width: 82, alignment: .trailing)

            AskAIPillButton(title: L10n.t("ai.canDelete")) {
                let dateStr = item.modifiedAt.map { Self.dateFormatter.string(from: $0) } ?? "Unknown"
                viewModel.askAI(target: AIAskTarget(
                    title: item.name,
                    path: item.url.path,
                    sizeBytes: item.size,
                    category: "\(L10n.t("nav.largeFiles")) · \(item.category.localizedTitle)",
                    extraContext: "Size=\(ByteFormatter.string(item.size)), Modified=\(dateStr), Folder=\(item.folderPath)",
                    kind: .deleteFile
                ))
            }

            Button {
                PermissionService.revealInFinder(item.url.path)
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 12.5))
                    .foregroundColor(PulseTheme.textSecondary)
            }
            .buttonStyle(.plain)
            .help(L10n.t("common.revealFinder"))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(item.isSelected ? PulseTheme.primaryTint.opacity(0.55) : PulseTheme.canvasBg.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(item.isSelected ? PulseTheme.primaryBorder : PulseTheme.cardBorder, lineWidth: 1)
        )
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L10n.t("common.startScan")
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.startLargeFileScan(folder: url)
        }
    }
}
