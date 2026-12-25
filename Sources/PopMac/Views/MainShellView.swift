import SwiftUI
import AppKit

struct MainShellView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var hoveredSection: NavSection? = nil
    @State private var showLanguagePopover: Bool = false
    @State private var hoverLanguageBtn: Bool = false
    @State private var hoverAccountCard: Bool = false
    @State private var hoverOpenSourceLink: Bool = false

    var body: some View {
        HStack(spacing: 0) {
            // Left Emerald Sidebar
            sidebarView
                .frame(width: 220)

            // Main Light Workspace
            ZStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    if let updatedVer = viewModel.justUpdatedBannerVersion {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(PulseTheme.primaryDark)
                            Text(L10n.fmt("update.justUpdatedBanner", updatedVer))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(PulseTheme.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(PulseTheme.textSecondary)
                                    .padding(5)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                viewModel.justUpdatedBannerVersion = nil
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(PulseTheme.primaryTint)
                        .overlay(
                            Rectangle()
                                .fill(PulseTheme.primary.opacity(0.25))
                                .frame(height: 1),
                            alignment: .bottom
                        )
                    }

                    if let warning = viewModel.deviceWarningMessage {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(PulseTheme.coral)
                            Text(warning)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(PulseTheme.textPrimary)
                                .lineLimit(2)
                            Spacer()
                            Button {
                                viewModel.deviceWarningMessage = nil
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(PulseTheme.textSecondary)
                                    .padding(5)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(PulseTheme.coralTint)
                        .overlay(
                            Rectangle()
                                .fill(PulseTheme.coral.opacity(0.25))
                                .frame(height: 1),
                            alignment: .bottom
                        )
                    }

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
                .disableMacFocusRing()
        }
        .sheet(isPresented: $viewModel.showAIConfigSheet) {
            AIConfigSheet(viewModel: viewModel)
                .disableMacFocusRing()
        }
        .sheet(isPresented: $viewModel.showMemberShareSheet) {
            MemberShareCenterView(viewModel: viewModel)
                .disableMacFocusRing()
        }
        .sheet(isPresented: $viewModel.showAboutSheet) {
            AboutPopMacSheet(viewModel: viewModel)
                .disableMacFocusRing()
        }
        .alert(L10n.t("cloud.deviceWarningTitle"), isPresented: $viewModel.showDeviceWarningAlert) {
            Button(L10n.t("cloud.deviceWarningDismiss"), role: .cancel) { }
        } message: {
            Text(viewModel.deviceWarningMessage ?? "")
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
                                .disableMacFocusRing()
                        }
                        .help("Switch Language")
                    }

                    Text(L10n.t("brand.subtitle"))
                        .font(.system(size: 10.5, weight: .medium))
                        .lineLimit(1)
                        .foregroundColor(.white.opacity(hoverOpenSourceLink ? 1.0 : 0.88))
                        .contentShape(Rectangle())
                        .onHover { hoverOpenSourceLink = $0 }
                        .onTapGesture {
                            NSWorkspace.shared.open(AppUpdateService.openSourceRepoURL)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isLink)
                        .help(L10n.t("sidebar.openSourceHelp"))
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

            // Background Auto-Update Ready / Downloading Card (sits right above User Account card)
            SidebarUpdateCardView(viewModel: viewModel)

            // User Account & Membership Card (only item at sidebar bottom)
            sidebarAccountCard
                .padding(.horizontal, 12)
                .padding(.bottom, 14)
        }
        .background(PulseTheme.sidebarGradient)
    }

    private var sidebarAccountCard: some View {
        HStack(spacing: 9) {
            if let acc = viewModel.cloudAccount {
                    ZStack {
                        Circle()
                            .fill(
                                acc.isLifetimeMember
                                    ? LinearGradient(
                                        colors: [Color(red: 1.0, green: 0.84, blue: 0.30), Color(red: 0.96, green: 0.62, blue: 0.14)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [Color.white.opacity(0.28), Color.white.opacity(0.16)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                            )
                            .frame(width: 32, height: 32)
                        if acc.isLifetimeMember {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(.white)
                        } else {
                            let initial = acc.email.first.map { String($0).uppercased() } ?? "U"
                            Text(verbatim: initial)
                                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: acc.email)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        if acc.isLifetimeMember {
                            HStack(spacing: 3.5) {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 9.5, weight: .bold))
                                Text(L10n.t("cloud.memberBadge"))
                                    .font(.system(size: 10, weight: .bold))
                                    .lineLimit(1)
                            }
                            .foregroundColor(Color(red: 1.0, green: 0.93, blue: 0.62))
                        } else if acc.trialRemaining > 0 {
                            Text(L10n.fmt("sidebar.trialLeft", acc.trialRemaining))
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.84))
                                .lineLimit(1)
                        } else {
                            Text(L10n.t("sidebar.upgradePro"))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.55))
                                .lineLimit(1)
                        }
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.20))
                            .frame(width: 32, height: 32)
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("sidebar.signInTitle"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(L10n.t("sidebar.signInSub"))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.82))
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 2)

                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.68))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.white.opacity(hoverAccountCard ? 0.22 : 0.14))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(Color.white.opacity(hoverAccountCard ? 0.34 : 0.22), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .onHover { hoverAccountCard = $0 }
            .onTapGesture {
                if viewModel.cloudAccount != nil {
                    viewModel.openShareCenter()
                } else {
                    viewModel.showAIConfigSheet = true
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
    }

    private var languagePopoverContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.t("settings.language"))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(PulseTheme.textMuted)
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 2)

            let isAuto = viewModel.followsSystemLanguage
            HStack(spacing: 9) {
                Text(L10n.t("settings.autoBadge"))
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundColor(isAuto ? .white : PulseTheme.textSecondary)
                    .frame(width: 34, height: 19)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(isAuto ? PulseTheme.primary : PulseTheme.canvasBg)
                    )
                Text(L10n.t("settings.followSystem"))
                    .font(.system(size: 13, weight: isAuto ? .bold : .medium))
                    .foregroundColor(isAuto ? PulseTheme.primaryDark : PulseTheme.textPrimary)
                Spacer()
                if isAuto {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(PulseTheme.primary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isAuto ? PulseTheme.primaryTint : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .onTapGesture {
                viewModel.selectSystemLanguage()
                showLanguagePopover = false
            }

            Divider()
                .padding(.vertical, 2)

            ForEach(AppLanguage.allCases) { lang in
                let active = !viewModel.followsSystemLanguage && viewModel.language == lang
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
                    viewModel.selectManualLanguage(lang)
                    showLanguagePopover = false
                }
            }
        }
        .padding(8)
        .frame(width: 204)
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
        case .home:
            HomeView(viewModel: viewModel)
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
