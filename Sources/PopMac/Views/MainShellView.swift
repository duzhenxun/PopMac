import SwiftUI

struct MainShellView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var hoveredSection: NavSection? = nil
    @State private var showLanguagePopover: Bool = false
    @State private var hoverLanguageBtn: Bool = false
    @State private var hoverUpdateCheckBtn: Bool = false
    @State private var hoverUpgradeCardBtn: Bool = false

    var body: some View {
        HStack(spacing: 0) {
            // Left Emerald Sidebar
            sidebarView
                .frame(width: 220)

            // Main Light Workspace
            ZStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    contentView
                        .id(viewModel.language)
                }
                .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .background(PulseTheme.canvasBg)

                if let message = viewModel.toastMessage {
                    HStack(spacing: 8) {
                        Image(systemName: viewModel.toastIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundColor(.white)
                        Text(message)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(viewModel.toastIsError ? PulseTheme.coral : PulseTheme.textPrimary.opacity(0.92))
                            .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                    )
                    .padding(.bottom, 18)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .preferredColorScheme(.light)
        .sheet(item: $viewModel.aiAskTarget) { target in
            AIAskSheet(viewModel: viewModel, target: target)
        }
        .sheet(isPresented: $viewModel.showAIConfigSheet) {
            AIConfigSheet(viewModel: viewModel)
        }
        .sheet(item: $viewModel.aiGatePrompt) { reason in
            AIAccessGateSheet(viewModel: viewModel, reason: reason)
        }
    }

    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Brand header + Frosted Glass Language Switcher (custom popover avoids macOS Menu black-text override)
            HStack(alignment: .center, spacing: 9) {
                PopMacAppBadgeView(size: 32, frostedOnGreen: true)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .center, spacing: 4) {
                        HStack(alignment: .center, spacing: 4) {
                            Text("PopMac")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)

                            Text("AI")
                                .font(.system(size: 8.5, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1.5)
                                .background(
                                    Capsule()
                                        .fill(PulseTheme.coral)
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(Color.white.opacity(0.45), lineWidth: 0.7)
                                )
                                .shadow(color: PulseTheme.coral.opacity(0.4), radius: 3, y: 1)
                                .offset(y: -1)
                                .contentShape(Capsule())
                                .onTapGesture {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        viewModel.selectedSection = .aiAssistant
                                    }
                                }
                                .help(L10n.t("nav.aiAssistant"))
                        }

                        Spacer(minLength: 4)

                        // Frosted glass pill switcher — strictly single-line across all 7 languages
                        HStack(spacing: 3) {
                            Image(systemName: "globe")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(viewModel.language.shortBadge)
                                .font(.system(size: 10, weight: .semibold))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 7.5, weight: .bold))
                                .opacity(0.85)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .fixedSize(horizontal: true, vertical: true)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(hoverLanguageBtn ? 0.28 : 0.18))
                        )
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.32), lineWidth: 0.8)
                        )
                        .contentShape(Capsule())
                        .onHover { hoverLanguageBtn = $0 }
                        .onTapGesture { showLanguagePopover.toggle() }
                        .popover(isPresented: $showLanguagePopover, arrowEdge: .bottom) {
                            languagePopoverContent
                        }
                        .help("Switch Language")
                    }

                    Text(L10n.t("brand.subtitle"))
                        .font(.system(size: 10.5))
                        .foregroundColor(.white.opacity(0.84))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 16)
            .padding(.bottom, 14)

            // Navigation items (custom interactive containers prevent macOS default blue focus ring)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(NavSection.allCases) { section in
                        sidebarItem(section)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 2)
            }

            Spacer(minLength: 8)

            // Version & Auto-Update footer
            sidebarVersionFooter
        }
        .background(PulseTheme.sidebarGradient)
    }

    private var sidebarVersionFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let update = viewModel.availableUpdate {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color(red: 1.0, green: 0.84, blue: 0.30))
                            .frame(width: 7, height: 7)
                            .shadow(color: Color.yellow.opacity(0.6), radius: 3)

                        Text(L10n.fmt("update.availableTitle", update.version))
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        Button {
                            viewModel.openUpdateReleasePage()
                        } label: {
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(.white.opacity(0.82))
                        }
                        .buttonStyle(.plain)
                        .help(L10n.t("update.viewNotes"))
                    }

                    if viewModel.isUpdatingApp {
                        updateProgressSection
                    } else {
                        let metaText: String = {
                            if update.sizeBytes > 0 {
                                return "v\(L10n.appVersion) → v\(update.version) · \(ByteFormatter.string(update.sizeBytes))"
                            }
                            return "v\(L10n.appVersion) → v\(update.version)"
                        }()
                        Text(metaText)
                            .font(.system(size: 10, design: .rounded))
                            .foregroundColor(.white.opacity(0.82))
                            .lineLimit(1)

                        Button {
                            Task { await viewModel.startAutoUpgrade() }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.system(size: 11, weight: .bold))
                                Text(L10n.t("update.autoUpgradeBtn"))
                                    .font(.system(size: 11.5, weight: .bold))
                                    .lineLimit(1)
                            }
                            .foregroundColor(PulseTheme.primaryDark)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.white.opacity(hoverUpgradeCardBtn ? 1.0 : 0.94))
                                    .shadow(color: Color.black.opacity(0.10), radius: 4, y: 2)
                            )
                        }
                        .buttonStyle(.plain)
                        .onHover { hoverUpgradeCardBtn = $0 }
                    }
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.white.opacity(0.16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(Color.white.opacity(0.32), lineWidth: 0.9)
                        )
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(L10n.t("sidebar.localOnly"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.90))
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if viewModel.isCheckingUpdate {
                        SidebarRunningSpinner(isActiveRow: false)
                    } else if !viewModel.isUpdatingApp {
                        Button {
                            Task { await viewModel.checkForUpdates(manual: true) }
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white.opacity(hoverUpdateCheckBtn ? 1.0 : 0.72))
                                .padding(4)
                                .background(
                                    Circle()
                                        .fill(Color.white.opacity(hoverUpdateCheckBtn ? 0.18 : 0.0))
                                )
                        }
                        .buttonStyle(.plain)
                        .onHover { hoverUpdateCheckBtn = $0 }
                        .help(L10n.t("update.checkNow"))
                    }
                }

                Text(L10n.t("sidebar.noUpload"))
                    .font(.system(size: 10.5))
                    .foregroundColor(.white.opacity(0.72))
                    .lineLimit(1)
            }
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 14)
        .animation(.easeInOut(duration: 0.2), value: viewModel.availableUpdate?.version)
    }

    @ViewBuilder
    private var updateProgressSection: some View {
        switch viewModel.updatePhase {
        case .downloading(let progress, let received, let total):
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.fmt("update.downloadingPct", Int(progress * 100)))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.92))
                    Spacer()
                    if total > 0 {
                        Text("\(ByteFormatter.string(received))/\(ByteFormatter.string(total))")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundColor(.white.opacity(0.78))
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.24))
                        Capsule()
                            .fill(Color.white)
                            .frame(width: max(6, geo.size.width * CGFloat(progress)))
                    }
                }
                .frame(height: 5)
            }
        case .verifying:
            HStack(spacing: 6) {
                SidebarRunningSpinner(isActiveRow: false)
                Text(L10n.t("update.verifying"))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
            }
        case .installing:
            HStack(spacing: 6) {
                SidebarRunningSpinner(isActiveRow: false)
                Text(L10n.t("update.installing"))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
            }
        case .relaunching:
            HStack(spacing: 6) {
                SidebarRunningSpinner(isActiveRow: false)
                Text(L10n.t("update.relaunching"))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
            }
        case .idle, .checking:
            EmptyView()
        }
    }

    private var languagePopoverContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.t("settings.language"))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(PulseTheme.textMuted)
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 2)

            ForEach(AppLanguage.allCases) { lang in
                let active = viewModel.language == lang
                HStack(spacing: 9) {
                    Text(lang.shortBadge)
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundColor(active ? .white : PulseTheme.textSecondary)
                        .frame(width: 34, height: 19)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(active ? PulseTheme.primary : PulseTheme.canvasBg)
                        )
                    Text(lang.nativeName)
                        .font(.system(size: 13, weight: active ? .bold : .medium))
                        .foregroundColor(active ? PulseTheme.primaryDark : PulseTheme.textPrimary)
                    Spacer()
                    if active {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(PulseTheme.primary)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(active ? PulseTheme.primaryTint : Color.clear)
                )
                .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .onTapGesture {
                    viewModel.language = lang
                    showLanguagePopover = false
                }
            }
        }
        .padding(8)
        .frame(width: 190)
        .background(Color.white)
        .preferredColorScheme(.light)
    }

    private func sidebarItem(_ section: NavSection) -> some View {
        let isActive = viewModel.selectedSection == section
        let isHovered = hoveredSection == section
        let isBusy = viewModel.isSectionBusy(section)
        let hasUnreadDone = !isBusy && viewModel.completedUnreadSections.contains(section)
        let badge = sidebarBadge(for: section)

        return HStack(spacing: 8) {
            Image(systemName: section.systemImage)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 20)
                .foregroundColor(isActive ? PulseTheme.primaryDark : .white.opacity(0.94))

            Text(section.title)
                .font(.system(size: 13.5, weight: isActive ? .bold : .medium))
                .foregroundColor(isActive ? PulseTheme.primaryDark : .white.opacity(0.96))
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Spacer(minLength: 4)

            if isBusy {
                SidebarRunningSpinner(isActiveRow: isActive)
            } else {
                HStack(spacing: 5) {
                    if let badge {
                        Text(badge.text)
                            .font(.system(size: 9.5, weight: .bold, design: .rounded))
                            .foregroundColor(badge.fg)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(badge.bg))
                    }
                    if hasUnreadDone {
                        Circle()
                            .fill(PulseTheme.coral)
                            .frame(width: 8, height: 8)
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(0.92), lineWidth: 1.5)
                            )
                            .shadow(color: PulseTheme.coral.opacity(0.45), radius: 3, y: 0)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7.5)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isActive ? Color.white : (isHovered ? Color.white.opacity(0.14) : Color.clear))
                .shadow(color: isActive ? Color.black.opacity(0.08) : .clear, radius: 4, y: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                hoveredSection = hovering ? section : (hoveredSection == section ? nil : hoveredSection)
            }
        }
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.15)) {
                viewModel.selectedSection = section
                viewModel.completedUnreadSections.remove(section)
            }
        }
    }

    private func compactBadgeSize(_ bytes: Int64) -> String {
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

    private func sidebarBadge(for section: NavSection) -> (text: String, fg: Color, bg: Color)? {
        switch section {
        case .cleaner:
            let selectedTotal = viewModel.selectedJunkBytes + viewModel.selectedLargeFilesBytes + viewModel.totalDuplicateReclaimBytes
            if selectedTotal > 0 {
                return (compactBadgeSize(selectedTotal), .white, PulseTheme.coral)
            }
            let foundTotal = viewModel.totalJunkFoundBytes + viewModel.totalLargeFilesBytes
            if foundTotal > 0 {
                return (compactBadgeSize(foundTotal), .white, Color.white.opacity(0.24))
            }
            return nil
        case .uninstaller:
            let c = viewModel.installedApps.count
            return c > 0 ? ("\(c)", .white, Color.white.opacity(0.22)) : nil
        case .risk:
            let r = viewModel.highRiskCount
            if r > 0 {
                return ("\(r)", .white, PulseTheme.coral)
            }
            return nil
        case .aiAssistant:
            return ("AI", .white, viewModel.selectedSection == .aiAssistant ? PulseTheme.primary : Color.white.opacity(0.24))
        default:
            return nil
        }
    }

    @ViewBuilder
    private var contentView: some View {
        switch viewModel.selectedSection {
        case .cleaner:
            StorageCleanerHubView(viewModel: viewModel)
        case .uninstaller:
            AppUninstallerView(viewModel: viewModel)
        case .resources:
            ResourceMonitorView(viewModel: viewModel)
        case .risk:
            SecurityHubView(viewModel: viewModel)
        case .logs:
            ActivityLogView(viewModel: viewModel)
        case .aiAssistant:
            AIAssistantView(viewModel: viewModel)
        case .settings:
            SettingsView(viewModel: viewModel)
        }
    }
}

private struct SidebarRunningSpinner: View {
    let isActiveRow: Bool
    @State private var spinning = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    isActiveRow ? PulseTheme.primary.opacity(0.22) : Color.white.opacity(0.28),
                    lineWidth: 2
                )
            Circle()
                .trim(from: 0, to: 0.68)
                .stroke(
                    isActiveRow ? PulseTheme.primary : Color.white,
                    style: StrokeStyle(lineWidth: 2, lineCap: .round)
                )
                .rotationEffect(.degrees(spinning ? 360 : 0))
                .animation(.linear(duration: 0.85).repeatForever(autoreverses: false), value: spinning)
        }
        .frame(width: 13, height: 13)
        .onAppear { spinning = true }
    }
}
