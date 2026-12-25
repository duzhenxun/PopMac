import SwiftUI

/// Unified "Security" hub combining Risk Audit, Privacy Permissions (TCC),
/// Port Manager, and Startup Items under one top 4-tab bar with live badges.
struct SecurityHubView: View {
    @ObservedObject var viewModel: AppViewModel

    private var activePrivacyAppCount: Int {
        guard let entries = viewModel.riskReport?.tccEntries else { return 0 }
        return Set(entries.filter(\.isInstalled).map(\.client)).count
    }

    private var brokenStartupCount: Int {
        viewModel.startupItems.filter { StartupManagerService.isSafeOrphanPlist($0) }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            // Unified Top Bar: Title + 4 Non-Blocking Live Pill Tabs + Context-Aware Right Actions
            HStack(spacing: 12) {
                Text(L10n.t("nav.risk"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                HStack(spacing: 4) {
                    ForEach(SecurityCenterTab.allCases) { tab in
                        let badge = tabBadge(for: tab)
                        PopHubTabPill(
                            icon: tab.systemImage,
                            title: tab.title,
                            isSelected: viewModel.activeSecurityTab == tab,
                            isBusy: isTabBusy(tab),
                            badgeText: badge?.text,
                            badgeIsAlert: badge?.isAlert ?? false
                        ) {
                            viewModel.activeSecurityTab = tab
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

                rightActionsForCurrentTab
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 13)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            // Active Tab Content (each child keeps its own ScrollView, sheets & alerts)
            switch viewModel.activeSecurityTab {
            case .risk:
                RiskDetectionView(viewModel: viewModel, mode: .riskOnly, embedded: true)
            case .privacy:
                RiskDetectionView(viewModel: viewModel, mode: .privacyOnly, embedded: true)
            case .ports:
                PortManagerView(viewModel: viewModel, embedded: true)
            case .startup:
                StartupManagerView(viewModel: viewModel, embedded: true)
            }
        }
        .task(id: viewModel.activeSecurityTab) {
            switch viewModel.activeSecurityTab {
            case .risk, .privacy:
                if viewModel.riskReport == nil && !viewModel.isScanningRisk {
                    await viewModel.runRiskScan()
                }
            case .ports:
                if viewModel.ports.isEmpty && !viewModel.isScanningPorts {
                    await viewModel.scanPorts()
                }
            case .startup:
                if viewModel.startupItems.isEmpty && !viewModel.isScanningStartup {
                    await viewModel.scanStartupItems()
                }
            }
        }
    }

    // MARK: - Tab Busy & Badge State

    private func isTabBusy(_ tab: SecurityCenterTab) -> Bool {
        switch tab {
        case .risk:
            return viewModel.isScanningRisk || viewModel.isDeepMalwareScanning || viewModel.isUpdatingThreatDB
        case .privacy:
            return viewModel.isScanningRisk
        case .ports:
            return viewModel.isScanningPorts || viewModel.isAnalyzingPortsAI
        case .startup:
            return viewModel.isScanningStartup || viewModel.isCleaningStartup || viewModel.isAnalyzingStartupAI
        }
    }

    private func tabBadge(for tab: SecurityCenterTab) -> (text: String, isAlert: Bool)? {
        switch tab {
        case .risk:
            let high = viewModel.highRiskCount
            if high > 0 { return ("\(high)", true) }
            let total = viewModel.riskReport?.findings.count ?? 0
            return total > 0 ? ("\(total)", false) : nil
        case .privacy:
            let ghost = viewModel.tccGhostAppCount
            let c = activePrivacyAppCount
            if ghost > 0 {
                return ("\(c)+\(ghost)", true)
            }
            return c > 0 ? ("\(c)", false) : nil
        case .ports:
            let c = viewModel.listeningPortCount
            return c > 0 ? ("\(c)", false) : nil
        case .startup:
            if brokenStartupCount > 0 {
                return ("\(viewModel.startupItems.count)", false)
            }
            let c = viewModel.startupItems.count
            return c > 0 ? ("\(c)", false) : nil
        }
    }

    // MARK: - Context-Aware Right Toolbar Actions

    @ViewBuilder
    private var rightActionsForCurrentTab: some View {
        switch viewModel.activeSecurityTab {
        case .risk:
            EmptyView()

        case .privacy:
            PrimaryGreenButton(
                title: L10n.t("common.refresh"),
                icon: "arrow.clockwise",
                disabled: viewModel.isScanningRisk
            ) {
                Task { await viewModel.runRiskScan() }
            }

        case .ports:
            EmptyView()

        case .startup:
            HStack(spacing: 8) {
                SecondaryOutlineButton(title: L10n.t("startup.loginSettings"), icon: "gearshape") {
                    PermissionService.openLoginItemsSettings()
                }
                PrimaryGreenButton(
                    title: L10n.t("common.rescan"),
                    icon: "arrow.clockwise",
                    disabled: viewModel.isScanningStartup
                ) {
                    Task { await viewModel.scanStartupItems() }
                }
            }
        }
    }
}
