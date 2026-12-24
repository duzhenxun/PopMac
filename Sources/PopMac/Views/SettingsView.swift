import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L10n.t("settings.title"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                SecondaryOutlineButton(title: L10n.t("common.refresh"), icon: "arrow.clockwise") {
                    viewModel.refreshPermissionStatus()
                    viewModel.showToast(viewModel.hasFullDiskAccess ? L10n.t("perm.fdaGranted") : L10n.t("perm.standard"))
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                VStack(spacing: 16) {
                    // Privacy Statement (Pinned at top for immediate trust)
                    settingsCard(title: L10n.t("set.privacyCard"), icon: "checkmark.seal.fill") {
                        VStack(alignment: .leading, spacing: 8) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(L10n.t("set.privacy1"))
                                Text(L10n.t("set.privacy2"))
                                Text(L10n.t("set.privacy3"))
                                Text(L10n.t("set.privacy4"))
                            }
                            .font(.system(size: 12.5))
                            .foregroundColor(PulseTheme.textSecondary)

                            Button {
                                NSWorkspace.shared.open(AppUpdateService.openSourceRepoURL)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                    Text(L10n.t("set.viewSourceBtn"))
                                        .font(.system(size: 12, weight: .semibold))
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundColor(PulseTheme.primaryDark)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(PulseTheme.primary.opacity(0.10))
                                )
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 2)

                            Divider()
                                .padding(.vertical, 4)

                            Toggle(isOn: $viewModel.allowAIDiskScanTools) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.t("set.aiDiskScanToggle"))
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(PulseTheme.textPrimary)
                                    Text(L10n.t("set.aiDiskScanDesc"))
                                        .font(.system(size: 11.5))
                                        .foregroundColor(PulseTheme.textMuted)
                                }
                            }
                            .toggleStyle(.switch)
                            .tint(PulseTheme.primary)
                        }
                    }

                    // Permission Card
                    settingsCard(title: L10n.t("set.permCard"), icon: "lock.shield.fill") {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text(L10n.t("set.fdaTitle"))
                                        .font(.system(size: 13.5, weight: .semibold))
                                    BadgePill(
                                        text: viewModel.hasFullDiskAccess ? L10n.t("perm.fdaGranted") : L10n.t("perm.standard"),
                                        fg: viewModel.hasFullDiskAccess ? PulseTheme.primaryDark : PulseTheme.amber,
                                        bg: viewModel.hasFullDiskAccess ? PulseTheme.primaryTint : PulseTheme.amberTint
                                    )
                                }
                                Text(L10n.t("set.fdaDesc"))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            Spacer()
                            PrimaryGreenButton(title: L10n.t("set.openSetupGuide"), icon: "arrow.up.forward.app") {
                                viewModel.openFullDiskAccessGuide()
                            }
                        }
                    }

                    // Live Monitor & Menu Bar Settings
                    settingsCard(title: L10n.t("set.monitorCard"), icon: "waveform.path.ecg") {
                        VStack(spacing: 14) {
                            // Menu Bar Multi-Select Metrics Grid (3x2 symmetric)
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .center) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L10n.t("menubar.mode.title"))
                                            .font(.system(size: 13.5, weight: .semibold))
                                        Text(L10n.t("menubar.mode.sub"))
                                            .font(.system(size: 12))
                                            .foregroundColor(PulseTheme.textSecondary)
                                    }
                                    Spacer()
                                    // Live preview pill of top menu bar
                                    HStack(spacing: 5) {
                                        PopMacMarkView(size: 13, color: PulseTheme.textPrimary)
                                        if let preview = MenuBarMetricItem.formatMenuBarText(selected: viewModel.menuBarMetrics, telemetry: viewModel.telemetry) {
                                            Text(preview)
                                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        } else {
                                            Text(L10n.t("menubar.mode.iconOnly"))
                                                .font(.system(size: 11, weight: .medium))
                                        }
                                    }
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(PulseTheme.canvasBg))
                                    .overlay(Capsule().stroke(PulseTheme.cardBorder, lineWidth: 1))

                                    if !viewModel.menuBarMetrics.isEmpty {
                                        Button(L10n.t("menubar.mode.iconOnly")) {
                                            viewModel.clearMenuBarMetrics()
                                        }
                                        .buttonStyle(.plain)
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundColor(PulseTheme.primaryDark)
                                        .padding(.leading, 4)
                                    }
                                }

                                LazyVGrid(
                                    columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                                    spacing: 10
                                ) {
                                    ForEach(MenuBarMetricItem.allCases) { metric in
                                        let active = viewModel.menuBarMetrics.contains(metric)
                                        let preview = metric.formattedSegment(for: viewModel.telemetry, compact: false)
                                        HStack(spacing: 8) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                    .fill(active ? PulseTheme.primary : Color.white)
                                                    .frame(width: 26, height: 26)
                                                Image(systemName: metric.systemImage)
                                                    .font(.system(size: 11.5, weight: .semibold))
                                                    .foregroundColor(active ? .white : PulseTheme.textSecondary)
                                            }
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(metric.localizedTitle)
                                                    .font(.system(size: 12.5, weight: active ? .bold : .medium))
                                                    .foregroundColor(active ? PulseTheme.primaryDark : PulseTheme.textPrimary)
                                                    .lineLimit(1)
                                                Text(preview)
                                                    .font(.system(size: 10.5, design: .monospaced))
                                                    .foregroundColor(active ? PulseTheme.primary : PulseTheme.textMuted)
                                                    .lineLimit(1)
                                            }
                                            Spacer(minLength: 0)
                                            Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                                .font(.system(size: 14))
                                                .foregroundColor(active ? PulseTheme.primary : PulseTheme.cardBorder)
                                        }
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 9)
                                        .frame(maxWidth: .infinity, minHeight: 46)
                                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(active ? PulseTheme.primaryTint : PulseTheme.canvasBg.opacity(0.75)))
                                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(active ? PulseTheme.primaryBorder : PulseTheme.cardBorder, lineWidth: active ? 1.5 : 1))
                                        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        .onTapGesture {
                                            viewModel.toggleMenuBarMetric(metric)
                                        }
                                    }
                                }
                            }

                            Divider()

                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.t("set.intervalTitle"))
                                        .font(.system(size: 13.5, weight: .semibold))
                                    Text(L10n.t("set.intervalSub"))
                                        .font(.system(size: 12))
                                        .foregroundColor(PulseTheme.textSecondary)
                                }
                                Spacer()
                                PopSegmentedControl(
                                    options: [
                                        PopSegmentedOption(value: 0.5, label: "0.5s"),
                                        PopSegmentedOption(value: 1.0, label: "1.0s"),
                                        PopSegmentedOption(value: 2.0, label: "2.0s"),
                                        PopSegmentedOption(value: 3.0, label: "3.0s"),
                                    ],
                                    selection: $viewModel.refreshInterval
                                )
                            }
                        }
                    }

                    // Exclusion Whitelist
                    settingsCard(title: L10n.t("set.exclCard"), icon: "hand.raised.fill") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(L10n.t("set.exclSub"))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.textSecondary)
                                Spacer()
                                SecondaryOutlineButton(title: L10n.t("set.addExcl"), icon: "plus") {
                                    addExclusionFolder()
                                }
                            }

                            if viewModel.exclusionPaths.isEmpty {
                                Text(L10n.t("set.exclEmpty"))
                                    .font(.system(size: 12))
                                    .foregroundColor(PulseTheme.textMuted)
                                    .padding(.vertical, 6)
                            } else {
                                ForEach(viewModel.exclusionPaths, id: \.self) { path in
                                    HStack {
                                        Image(systemName: "folder.fill")
                                            .foregroundColor(PulseTheme.primary)
                                        Text(path)
                                            .font(.system(size: 12, design: .monospaced))
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                        Spacer()
                                        Button {
                                            viewModel.exclusionPaths.removeAll { $0 == path }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(PulseTheme.textMuted)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(8)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg))
                                }
                            }
                        }
                    }

                    // Threat Intelligence & Signature DB Settings (Elastic YARA + MalwareBazaar + VirusTotal)
                    settingsCard(title: L10n.t("set.intelCard"), icon: "shield.pattern.checkered") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L10n.t("set.intelSub"))
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.textSecondary)

                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text("abuse.ch MalwareBazaar Auth-Key")
                                        .font(.system(size: 12.5, weight: .semibold))
                                    Spacer()
                                    Text("auth.abuse.ch")
                                        .font(.system(size: 11))
                                        .foregroundColor(PulseTheme.blue)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            if let url = URL(string: "https://auth.abuse.ch/") {
                                                NSWorkspace.shared.open(url)
                                            }
                                        }
                                }
                                SecureField(L10n.t("set.intelBazaarPlaceholder"), text: $viewModel.threatIntelConfig.malwareBazaarAuthKey)
                                    .textFieldStyle(.roundedBorder)
                            }

                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text("VirusTotal API Key (v3)")
                                        .font(.system(size: 12.5, weight: .semibold))
                                    Spacer()
                                    Text("virustotal.com")
                                        .font(.system(size: 11))
                                        .foregroundColor(PulseTheme.blue)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            if let url = URL(string: "https://www.virustotal.com/gui/my-apikey") {
                                                NSWorkspace.shared.open(url)
                                            }
                                        }
                                }
                                SecureField(L10n.t("set.intelVTPlaceholder"), text: $viewModel.threatIntelConfig.virusTotalAPIKey)
                                    .textFieldStyle(.roundedBorder)
                            }

                            HStack(spacing: 10) {
                                PrimaryGreenButton(
                                    title: viewModel.isUpdatingThreatDB ? L10n.t("risk.intel.updating") : L10n.t("risk.intel.updateBtn"),
                                    icon: "arrow.triangle.2.circlepath",
                                    disabled: viewModel.isUpdatingThreatDB
                                ) {
                                    Task { await viewModel.updateThreatDatabases() }
                                }
                                Text(L10n.fmt("set.intelStatus", viewModel.threatDBStatus.elasticRuleCount, viewModel.threatDBStatus.malwareBazaarHashCount + viewModel.threatDBStatus.elasticHashCount))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(PulseTheme.textMuted)
                                Spacer()
                            }
                        }
                    }
                }
                .padding(22)
            }
        }
    }

    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.system(size: 14.5, weight: .bold))
                .foregroundColor(PulseTheme.textPrimary)
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func addExclusionFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = L10n.t("set.addExcl")
        if panel.runModal() == .OK, let url = panel.url {
            let p = url.standardizedFileURL.path
            if !viewModel.exclusionPaths.contains(p) {
                viewModel.exclusionPaths.append(p)
            }
        }
    }
}
