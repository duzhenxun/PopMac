import AppKit
import SwiftUI

struct AppUninstallerView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var searchText: String = ""
    @State private var sortBySize: Bool = true
    @State private var showUninstallConfirm: Bool = false

    private var filteredApps: [InstalledAppInfo] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let list = viewModel.installedApps.filter { app in
            q.isEmpty
                || app.name.localizedCaseInsensitiveContains(q)
                || app.bundleID.localizedCaseInsensitiveContains(q)
        }
        return list.sorted { a, b in
            if sortBySize {
                if a.bundleSize != b.bundleSize { return a.bundleSize > b.bundleSize }
            }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Clean Single-Line Top Bar (Uninstall button moved into selected App header card)
            HStack(spacing: 10) {
                Text(L10n.t("nav.uninstaller"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)

                if viewModel.isScanningApps {
                    HStack(spacing: 5) {
                        ProgressView().controlSize(.small)
                        Text(L10n.t("common.scanning"))
                            .font(.system(size: 12))
                            .foregroundColor(PulseTheme.textSecondary)
                            .lineLimit(1)
                    }
                } else {
                    BadgePill(
                        text: L10n.fmt("uninst.appsCount", viewModel.installedApps.count),
                        fg: PulseTheme.primaryDark,
                        bg: PulseTheme.primaryTint
                    )
                }

                Spacer(minLength: 8)

                PopSegmentedControl(
                    options: [
                        PopSegmentedOption(value: true, label: L10n.t("uninst.sortSize")),
                        PopSegmentedOption(value: false, label: L10n.t("uninst.sortName")),
                    ],
                    selection: $sortBySize
                )

                SecondaryOutlineButton(title: L10n.t("common.rescan"), icon: "arrow.clockwise", disabled: viewModel.isScanningApps) {
                    Task { await viewModel.scanInstalledApps() }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            // Master-Detail Split Workspace (matched full-height panels)
            HStack(spacing: 14) {
                appListPane
                    .frame(width: 268)
                    .frame(maxHeight: .infinity)

                artifactDetailPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(18)
        }
        .task {
            if viewModel.installedApps.isEmpty && !viewModel.isScanningApps {
                await viewModel.scanInstalledApps()
            }
        }
        .alert(L10n.t("uninst.confirmTitle"), isPresented: $showUninstallConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button("\(L10n.t("common.moveToTrash")) (\(viewModel.selectedUninstallCount))", role: .destructive) {
                Task { await viewModel.uninstallSelectedAppArtifacts() }
            }
        } message: {
            if let app = viewModel.selectedUninstallApp {
                Text(L10n.fmt("uninst.confirmMsg", app.name, viewModel.selectedUninstallCount, ByteFormatter.string(viewModel.selectedUninstallBytes)))
            }
        }
    }

    // MARK: - Left App List Pane (with embedded search bar + skeleton loading state)

    private var appListPane: some View {
        VStack(spacing: 0) {
            // Embedded search bar inside left sidebar pane
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textMuted)
                TextField(L10n.t("uninst.search"), text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                if !searchText.isEmpty {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textMuted)
                        .onTapGesture { searchText = "" }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.canvasBg))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 8)

            Divider().opacity(0.6)

            if viewModel.isScanningApps && viewModel.installedApps.isEmpty {
                // Sleek skeleton placeholder rows instead of a blank box
                VStack(spacing: 8) {
                    ForEach(0..<7, id: \.self) { _ in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(PulseTheme.canvasBg)
                                .frame(width: 30, height: 30)
                            VStack(alignment: .leading, spacing: 5) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(PulseTheme.canvasBg)
                                    .frame(width: 110, height: 11)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(PulseTheme.canvasBg.opacity(0.7))
                                    .frame(width: 68, height: 8)
                            }
                            Spacer()
                            RoundedRectangle(cornerRadius: 4)
                                .fill(PulseTheme.canvasBg)
                                .frame(width: 44, height: 10)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                    }
                    Spacer()
                }
                .padding(.top, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(filteredApps) { app in
                            let selected = viewModel.selectedUninstallApp?.id == app.id
                            HStack(spacing: 9) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: app.appURL.path))
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 30, height: 30)

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 4) {
                                        Text(app.name)
                                            .font(.system(size: 12.5, weight: selected ? .bold : .semibold))
                                            .foregroundColor(selected ? PulseTheme.primaryDark : PulseTheme.textPrimary)
                                            .lineLimit(1)
                                        if app.isRunning {
                                            Circle()
                                                .fill(PulseTheme.primary)
                                                .frame(width: 6, height: 6)
                                                .help(L10n.t("uninst.running"))
                                        }
                                        if app.requiresAdminAuth {
                                            Image(systemName: "lock.shield.fill")
                                                .font(.system(size: 10))
                                                .foregroundColor(PulseTheme.amber)
                                                .help(L10n.t("uninst.requiresAdminHelp"))
                                        }
                                    }
                                    Text(app.version.isEmpty ? app.bundleID : "v\(app.version)")
                                        .font(.system(size: 10.5))
                                        .foregroundColor(PulseTheme.textMuted)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 4)

                                Text(app.bundleSize >= 0 ? ByteFormatter.string(app.bundleSize) : "···")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(selected ? PulseTheme.primaryDark : PulseTheme.textSecondary)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(selected ? PulseTheme.primaryTint : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(selected ? PulseTheme.primaryBorder : Color.clear, lineWidth: 1)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .onTapGesture {
                                Task { await viewModel.selectAppForUninstall(app) }
                            }
                        }
                    }
                    .padding(8)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    // MARK: - Right Artifact Detail Pane

    @ViewBuilder
    private var artifactDetailPane: some View {
        if let app = viewModel.selectedUninstallApp {
            let totalBytes = viewModel.appArtifacts.reduce(0) { $0 + $1.size }
            VStack(spacing: 14) {
                // Selected App Hero Card (with Uninstall CTA right in the App Name row)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 12) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: app.appURL.path))
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 46, height: 46)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(app.name)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                if !app.version.isEmpty {
                                    BadgePill(text: "v\(app.version)", fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                                }
                                if app.isRunning {
                                    BadgePill(text: L10n.t("uninst.running"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                                }
                                if app.requiresAdminAuth {
                                    adminAuthBadge
                                }
                            }
                            Text("\(app.bundleID) · \(app.appURL.path)")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(PulseTheme.textMuted)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        Spacer(minLength: 8)

                        // Uninstall button directly in the App name bar
                        PrimaryGreenButton(
                            title: viewModel.isUninstallingApp
                                ? L10n.t("common.cleaning")
                                : (viewModel.selectedUninstallCount > 0
                                    ? "\(L10n.t("uninst.uninstallBtn")) (\(viewModel.selectedUninstallCount))"
                                    : L10n.t("uninst.uninstallBtn")),
                            icon: "trash",
                            tint: PulseTheme.coral,
                            disabled: viewModel.selectedUninstallCount == 0 || viewModel.isUninstallingApp
                        ) {
                            if viewModel.ensureSignedInOrPrompt() {
                                showUninstallConfirm = true
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Text(L10n.fmt("uninst.leftoverSummary", ByteFormatter.string(totalBytes), viewModel.appArtifacts.count))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(PulseTheme.coral)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Spacer(minLength: 6)

                        AskAIPillButton(title: L10n.t("ai.canDelete")) {
                            viewModel.askAI(target: AIAskTarget(
                                title: app.name,
                                path: app.appURL.path,
                                sizeBytes: totalBytes,
                                category: L10n.t("nav.uninstaller"),
                                extraContext: "BundleID=\(app.bundleID), Version=\(app.version), Running=\(app.isRunning), RelatedArtifacts=\(viewModel.appArtifacts.count)",
                                kind: .deleteFile
                            ))
                        }

                        SecondaryOutlineButton(title: L10n.t("common.reveal"), icon: "folder") {
                            PermissionService.revealInFinder(app.appURL.path)
                        }
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PulseTheme.heroGradient))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                // Artifacts List Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(L10n.fmt("uninst.relatedHeader", viewModel.appArtifacts.count, ByteFormatter.string(viewModel.selectedUninstallBytes)))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Spacer()
                        Button(L10n.t("common.selectAll")) {
                            viewModel.setAllAppArtifactsSelected(true)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(PulseTheme.primaryDark)

                        Button(L10n.t("common.clearSel")) {
                            viewModel.setAllAppArtifactsSelected(false)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(PulseTheme.textSecondary)
                        .padding(.leading, 8)
                    }

                    if viewModel.isScanningAppArtifacts {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(L10n.t("common.scanning"))
                                .font(.system(size: 12.5))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 6) {
                                ForEach(viewModel.appArtifacts) { item in
                                    artifactRow(item, appName: app.name)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
            }
        } else {
            // Full-height balanced placeholder matching left pane height
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(PulseTheme.primaryTint)
                        .frame(width: 58, height: 58)
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(PulseTheme.primary)
                }
                Text(L10n.t("uninst.selectAppTitle"))
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.t("uninst.selectAppSub"))
                    .font(.system(size: 12.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        }
    }

    private func artifactRow(_ item: AppArtifactItem, appName: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: item.isSelected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 16))
                .foregroundColor(item.isSelected ? PulseTheme.primary : PulseTheme.textMuted)
                .onTapGesture {
                    viewModel.toggleAppArtifact(id: item.id)
                }

            BadgePill(text: item.kind.localizedTitle, fg: item.kind.color, bg: item.kind.bg)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)
                    if item.requiresAdminAuth {
                        adminAuthBadge
                    }
                }
                Text(item.path)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.toggleAppArtifact(id: item.id)
            }

            Text(ByteFormatter.string(item.size))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(PulseTheme.coral)
                .frame(width: 74, alignment: .trailing)

            AskAIPillButton(title: L10n.t("ai.askShort")) {
                viewModel.askAI(target: AIAskTarget(
                    title: item.name,
                    path: item.path,
                    sizeBytes: item.size,
                    category: "\(appName) · \(item.kind.localizedTitle)",
                    extraContext: "Artifact belonging to \(appName)",
                    kind: .deleteFile
                ))
            }

            Button {
                PermissionService.revealInFinder(item.path)
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textSecondary)
            }
            .buttonStyle(.plain)
            .help(L10n.t("common.revealFinder"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(item.isSelected ? PulseTheme.primaryTint.opacity(0.45) : PulseTheme.canvasBg.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(item.isSelected ? PulseTheme.primaryBorder.opacity(0.75) : PulseTheme.cardBorder, lineWidth: 1)
        )
    }

    private var adminAuthBadge: some View {
        HStack(spacing: 3.5) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 9.5, weight: .semibold))
            Text(L10n.t("uninst.requiresAdminBadge"))
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundColor(PulseTheme.amber)
        .padding(.horizontal, 7)
        .padding(.vertical, 2.5)
        .background(Capsule().fill(PulseTheme.amberTint))
        .overlay(Capsule().stroke(PulseTheme.amber.opacity(0.32), lineWidth: 0.8))
        .fixedSize(horizontal: true, vertical: false)
        .help(L10n.t("uninst.requiresAdminHelp"))
    }
}
