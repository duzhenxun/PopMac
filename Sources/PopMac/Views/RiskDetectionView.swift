import AppKit
import SwiftUI

enum RiskViewMode {
    case full
    case riskOnly
    case privacyOnly
}

struct RiskDetectionView: View {
    @ObservedObject var viewModel: AppViewModel
    var mode: RiskViewMode = .full
    var embedded: Bool = false
    @State private var showTCCExpanded: Bool = true
    @State private var selectedTCCFilter: String = "all"
    @State private var selectedTCCClients: Set<String> = []
    @State private var showTCCRevokeConfirm: Bool = false
    @State private var pendingResetTCCService: (service: String, title: String, count: Int)? = nil
    @State private var pendingWhitelistFinding: RiskFinding? = nil
    @State private var editingWhitelistEntry: RiskWhitelistEntry? = nil
    @State private var showWhitelistSection: Bool = false

    private let baselineCols = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()

    private static let shortDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "MM-dd HH:mm"
        return df
    }()

    var body: some View {
        let report = viewModel.riskReport
        let db = report?.dbStatus ?? viewModel.threatDBStatus
        let score = report?.score ?? 100
        let highCount = report?.findings.filter { $0.severity == .high }.count ?? 0
        let medCount = report?.findings.filter { $0.severity == .medium }.count ?? 0

        VStack(spacing: 0) {
            if !embedded {
                HStack(spacing: 10) {
                    Text(L10n.t("risk.title"))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)

                    if viewModel.isScanningRisk {
                        ProgressView().controlSize(.small)
                        Text(L10n.t("risk.scanningBtn"))
                            .font(.system(size: 12))
                            .foregroundColor(PulseTheme.primaryDark)
                    } else if let checkedAt = viewModel.lastRiskScanAt {
                        BadgePill(
                            text: L10n.fmt("risk.lastChecked", Self.timeFormatter.string(from: checkedAt)),
                            fg: PulseTheme.textSecondary,
                            bg: PulseTheme.canvasBg
                        )
                    }

                    Spacer()

                    if viewModel.isScanningRisk || viewModel.isDeepMalwareScanning {
                        Button {
                            viewModel.cancelDeepMalwareScan()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "stop.circle.fill")
                                    .font(.system(size: 12.5, weight: .semibold))
                                Text(L10n.t("risk.deep.cancelBtn"))
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7.5)
                            .background(Capsule().fill(PulseTheme.coral))
                        }
                        .buttonStyle(.plain)
                    } else {
                        PrimaryGreenButton(
                            title: L10n.t("risk.rescan"),
                            icon: "shield.lefthalf.filled",
                            disabled: false
                        ) {
                            viewModel.startUnifiedSecurityScan()
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color.white)
                .overlay(Divider(), alignment: .bottom)
            }

            ScrollView {
                VStack(spacing: 16) {
                    if mode == .privacyOnly {
                        if let tcc = report?.tccEntries, !tcc.isEmpty {
                            if !viewModel.hasFullDiskAccess {
                                privacyFDACompactBanner
                            }
                            tccAuditCard(tcc)
                                .onAppear {
                                    if let pref = viewModel.preferredTCCFilter {
                                        selectedTCCFilter = pref
                                        showTCCExpanded = true
                                        viewModel.preferredTCCFilter = nil
                                    }
                                }
                                .onChange(of: viewModel.preferredTCCFilter) { pref in
                                    if let pref {
                                        selectedTCCFilter = pref
                                        showTCCExpanded = true
                                        viewModel.preferredTCCFilter = nil
                                    }
                                }
                        } else if viewModel.isScanningRisk {
                            VStack(spacing: 12) {
                                ProgressView().controlSize(.regular)
                                Text(L10n.t("risk.scanningBtn"))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 48)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                        } else if !viewModel.hasFullDiskAccess {
                            privacyFDAGuideCard
                        } else {
                            EmptyStateCard(
                                icon: "hand.raised.fill",
                                title: L10n.t("security.privacy.emptyTitle"),
                                subtitle: L10n.t("security.privacy.emptySub")
                            )
                        }
                    } else {
                        // 1. Hero Score Card (Always anchored right at the top!)
                    HeroBannerCard(
                        icon: score >= 85 ? "checkmark.shield.fill" : "exclamationmark.shield.fill",
                        iconColor: score >= 85 ? PulseTheme.primary : (score >= 65 ? PulseTheme.amber : PulseTheme.coral),
                        iconBg: score >= 85 ? PulseTheme.primaryTint : (score >= 65 ? PulseTheme.amberTint : PulseTheme.coralTint),
                        subtitle: L10n.t("risk.heroSub")
                    ) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(L10n.t("risk.score"))
                                .font(.system(size: 19, weight: .bold))
                            Text("\(score)")
                                .font(.system(size: 26, weight: .heavy, design: .rounded))
                                .foregroundColor(score >= 85 ? PulseTheme.primary : (score >= 65 ? PulseTheme.amber : PulseTheme.coral))
                            Text("/ 100")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(PulseTheme.textMuted)

                            if highCount > 0 {
                                BadgePill(text: L10n.fmt("risk.highBadge", highCount), fg: PulseTheme.coral, bg: PulseTheme.coralTint)
                            }
                            if medCount > 0 {
                                BadgePill(text: L10n.fmt("risk.medBadge", medCount), fg: PulseTheme.amber, bg: PulseTheme.amberTint)
                            }
                            if highCount == 0 && medCount == 0 {
                                BadgePill(text: L10n.t("risk.healthyBadge"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                            }
                        }
                        .foregroundColor(PulseTheme.textPrimary)
                    } trailing: {
                        if viewModel.isScanningRisk || viewModel.isDeepMalwareScanning {
                            HStack(spacing: 5) {
                                Image(systemName: "stop.circle.fill")
                                    .font(.system(size: 12.5, weight: .semibold))
                                Text(L10n.t("risk.deep.cancelBtn"))
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(PulseTheme.coral))
                            .contentShape(Capsule())
                            .onTapGesture {
                                viewModel.cancelDeepMalwareScan()
                            }
                        } else {
                            PrimaryGreenButton(
                                title: L10n.t("risk.rescan"),
                                icon: "shield.lefthalf.filled",
                                disabled: false
                            ) {
                                viewModel.startUnifiedSecurityScan()
                            }
                        }
                    }

                    // 2. Live Scan Progress OR Deep Malware Scan Result (immediately below Score)
                    if viewModel.isScanningRisk {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small)
                                Text(viewModel.riskScanStep.isEmpty ? L10n.t("risk.scanningBtn") : viewModel.riskScanStep)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(PulseTheme.primaryDark)
                                Spacer()
                                Text("\(Int(viewModel.riskScanProgress * 100))%")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(PulseTheme.primary)
                            }
                            FlowingHorizontalProgressBar(progress: max(0.08, viewModel.riskScanProgress))
                                .frame(height: 8)
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PulseTheme.primaryTint.opacity(0.45)))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.primaryBorder, lineWidth: 1))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    if viewModel.isDeepMalwareScanning, let prog = viewModel.deepMalwareProgress {
                        deepMalwareProgressCard(prog)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    } else if let deepRes = viewModel.deepMalwareResult {
                        deepMalwareResultCard(deepRes)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // 3. Deep Risk Findings & Trusted Whitelist (directly below Score & Scan Status)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Text(L10n.fmt("risk.findingsTitle", report?.findings.count ?? 0))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Spacer()

                            if !viewModel.riskWhitelist.isEmpty {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) { showWhitelistSection.toggle() }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.shield.fill")
                                            .font(.system(size: 11))
                                        Text(L10n.fmt("risk.wl.badgeCount", viewModel.riskWhitelist.count))
                                            .font(.system(size: 11.5, weight: .semibold))
                                        Image(systemName: showWhitelistSection ? "chevron.up" : "chevron.down")
                                            .font(.system(size: 9.5, weight: .bold))
                                    }
                                    .foregroundColor(PulseTheme.primaryDark)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4.5)
                                    .background(Capsule().fill(PulseTheme.primaryTint))
                                    .overlay(Capsule().stroke(PulseTheme.primaryBorder, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if let findings = report?.findings, !findings.isEmpty {
                            LazyVStack(spacing: 10) {
                                ForEach(findings) { finding in
                                    riskRow(finding)
                                }
                            }
                        } else {
                            EmptyStateCard(
                                icon: "checkmark.seal.fill",
                                title: L10n.t("risk.emptyTitle"),
                                subtitle: L10n.t("risk.emptySub")
                            )
                        }

                        if showWhitelistSection && !viewModel.riskWhitelist.isEmpty {
                            Divider().padding(.vertical, 4)
                            riskWhitelistListSection
                        }
                    }
                    .padding(18)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                    // 3.5 Privacy Ghost Residuals & Startup Items Live Overview Grid
                    privacyAndStartupOverviewGrid(tccEntries: report?.tccEntries ?? [])

                    // 4. macOS Security Baselines (4 equal-height cards)
                    if let baselines = report?.baselines, !baselines.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L10n.t("risk.baselinesTitle"))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)

                            LazyVGrid(columns: baselineCols, spacing: 12) {
                                ForEach(baselines) { item in
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Image(systemName: item.icon)
                                                .font(.system(size: 18))
                                                .foregroundColor(item.isProtected ? PulseTheme.primary : PulseTheme.coral)
                                            Spacer()
                                            BadgePill(
                                                text: item.statusLabel,
                                                fg: item.isProtected ? PulseTheme.primaryDark : PulseTheme.coral,
                                                bg: item.isProtected ? PulseTheme.primaryTint : PulseTheme.coralTint
                                            )
                                        }
                                        Text(item.title)
                                            .font(.system(size: 13.5, weight: .bold))
                                            .foregroundColor(PulseTheme.textPrimary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.88)
                                        Text(item.detail)
                                            .font(.system(size: 11.5))
                                            .foregroundColor(PulseTheme.textSecondary)
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 4)
                                        if item.id == "firewall" && !item.isProtected {
                                            HStack(spacing: 6) {
                                                Button {
                                                    Task { await viewModel.enableFirewallOneClick() }
                                                } label: {
                                                    HStack(spacing: 4) {
                                                        if viewModel.isEnablingFirewall {
                                                            ProgressView()
                                                                .controlSize(.mini)
                                                                .tint(.white)
                                                        } else {
                                                            Image(systemName: "bolt.shield.fill")
                                                                .font(.system(size: 10.5, weight: .bold))
                                                        }
                                                        Text(viewModel.isEnablingFirewall ? L10n.t("risk.fw.enabling") : L10n.t("risk.fw.enableNow"))
                                                            .font(.system(size: 11, weight: .bold))
                                                            .lineLimit(1)
                                                    }
                                                    .foregroundColor(.white)
                                                    .padding(.horizontal, 9)
                                                    .padding(.vertical, 5)
                                                    .background(Capsule().fill(PulseTheme.primary))
                                                }
                                                .buttonStyle(.plain)
                                                .disabled(viewModel.isEnablingFirewall)

                                                Button {
                                                    viewModel.openFirewallSettings()
                                                } label: {
                                                    HStack(spacing: 3) {
                                                        Text(L10n.t("risk.fw.openSettings"))
                                                            .font(.system(size: 10.5, weight: .semibold))
                                                            .lineLimit(1)
                                                        Image(systemName: "arrow.up.right")
                                                            .font(.system(size: 9, weight: .bold))
                                                    }
                                                    .foregroundColor(viewModel.firewallEnableFailed ? PulseTheme.coral : PulseTheme.textPrimary)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 5)
                                                    .background(Capsule().fill(Color.white.opacity(0.92)))
                                                    .overlay(
                                                        Capsule().stroke(
                                                            viewModel.firewallEnableFailed ? PulseTheme.coral.opacity(0.65) : PulseTheme.cardBorder,
                                                            lineWidth: 1
                                                        )
                                                    )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                            .padding(.top, 2)
                                        }
                                    }
                                    .padding(14)
                                    .frame(maxWidth: .infinity, minHeight: 124, maxHeight: .infinity, alignment: .topLeading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(item.isProtected ? PulseTheme.primaryTint.opacity(0.35) : PulseTheme.coralTint.opacity(0.4))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(item.isProtected ? PulseTheme.primaryBorder.opacity(0.6) : PulseTheme.coral.opacity(0.35), lineWidth: 1)
                                    )
                                }
                            }
                        }
                        .padding(18)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    }

                    // 5. High-Risk TCC Privacy Permissions Audit Card (shown here only in .full mode; dedicated tab in hub)
                    if mode == .full, let tcc = report?.tccEntries, !tcc.isEmpty {
                        tccAuditCard(tcc)
                    }

                    // 6. Threat Signature Databases Reference Card (at bottom — Apple XProtect + Elastic YARA + MalwareBazaar)
                    threatDatabaseCard(db)
                    }
                }
                .padding(22)
            }
        }
        .sheet(item: $viewModel.hashLookupFinding) { finding in
            HashIntelLookupSheet(viewModel: viewModel, finding: finding)
                .disableMacFocusRing()
        }
        .sheet(item: $pendingWhitelistFinding) { finding in
            RiskWhitelistNoteSheet(
                title: finding.title,
                path: finding.targetPath,
                initialNote: "",
                isEditing: false,
                onSave: { note in
                    viewModel.addRiskWhitelist(for: finding, note: note)
                    pendingWhitelistFinding = nil
                },
                onCancel: { pendingWhitelistFinding = nil }
            )
            .disableMacFocusRing()
        }
        .sheet(item: $editingWhitelistEntry) { entry in
            RiskWhitelistNoteSheet(
                title: entry.title,
                path: entry.targetPath,
                initialNote: entry.note,
                isEditing: true,
                onSave: { note in
                    viewModel.updateRiskWhitelistNote(id: entry.id, note: note)
                    editingWhitelistEntry = nil
                },
                onCancel: { editingWhitelistEntry = nil }
            )
            .disableMacFocusRing()
        }
        .onChange(of: viewModel.hasFullDiskAccess) { granted in
            if granted && mode == .privacyOnly && !viewModel.isScanningRisk {
                Task { await viewModel.runRiskScan() }
            }
        }
    }

    // MARK: - Privacy Full Disk Access Guide Cards

    private var privacyFDAGuideCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(PulseTheme.amberTint)
                    .frame(width: 56, height: 56)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(PulseTheme.amber)
            }

            Text(L10n.t("security.privacy.fdaTitle"))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(PulseTheme.textPrimary)

            Text(L10n.t("security.privacy.fdaSub"))
                .font(.system(size: 13))
                .foregroundColor(PulseTheme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 520)

            Button {
                viewModel.openFullDiskAccessGuide()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(L10n.t("perm.grantFDA"))
                        .font(.system(size: 13.5, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(PulseTheme.primary)
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
        .padding(.horizontal, 24)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(PulseTheme.amber.opacity(0.35), lineWidth: 1)
        )
    }

    private var privacyFDACompactBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(PulseTheme.amber)

            Text(L10n.t("security.privacy.fdaBannerSub"))
                .font(.system(size: 12.5, weight: .medium))
                .foregroundColor(PulseTheme.textPrimary)

            Spacer()

            Button {
                viewModel.openFullDiskAccessGuide()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(L10n.t("perm.grantFDA"))
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .foregroundColor(PulseTheme.amber)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(PulseTheme.amberTint)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(PulseTheme.amber.opacity(0.4), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(PulseTheme.amber.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Deep Malware Scan Live Progress & Result Cards

    private func deepMalwareProgressCard(_ prog: DeepMalwareScanProgress) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text(prog.phaseLabel)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.purple)
                Spacer()
                if prog.totalFiles > 0 {
                    Text(L10n.fmt("risk.deep.progressCount", prog.scannedFiles, prog.totalFiles, prog.elapsedSeconds))
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                }
                Button {
                    viewModel.cancelDeepMalwareScan()
                } label: {
                    Text(L10n.t("common.cancel"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(PulseTheme.coral)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(PulseTheme.coralTint))
                }
                .buttonStyle(.plain)
            }

            FlowingHorizontalProgressBar(
                progress: prog.totalFiles > 0 ? max(0.04, prog.fraction) : 0.16,
                colors: [PulseTheme.sidebarTop, PulseTheme.primary],
                trackColor: PulseTheme.primaryTint
            )
            .frame(height: 9)

            if !prog.currentPath.isEmpty {
                HStack(spacing: 6) {
                    if let sc = prog.currentScope {
                        BadgePill(text: sc.title, fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                    }
                    Text(verbatim: L10n.fmt("risk.deep.currentFile", prog.currentPath))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            if prog.totalFiles > 0 {
                deepScopeCountersRow(
                    proc: prog.procCount,
                    startup: prog.startupCount,
                    apps: prog.appsCount,
                    downloads: prog.downloadsCount,
                    hits: prog.hitsCount
                )
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.purple.opacity(0.35), lineWidth: 1.2))
    }

    private func deepMalwareResultCard(_ res: DeepMalwareScanResult) -> some View {
        let isClean = res.hits.isEmpty
        let accent: Color = res.wasCancelled ? PulseTheme.amber : (isClean ? PulseTheme.primary : PulseTheme.coral)
        let accentTint: Color = res.wasCancelled ? PulseTheme.amberTint : (isClean ? PulseTheme.primaryTint : PulseTheme.coralTint)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: res.wasCancelled ? "pause.circle.fill" : (isClean ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"))
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text(res.wasCancelled ? L10n.t("risk.deep.cancelledTitle") : L10n.t("risk.deep.doneTitle"))
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Text(L10n.fmt("risk.deep.summaryMeta", res.scannedFiles, res.elapsedSeconds, res.yaraRuleCount, res.hashDBCount))
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                SecondaryOutlineButton(title: L10n.t("risk.rescan"), icon: "arrow.clockwise") {
                    viewModel.startUnifiedSecurityScan()
                }

                Button {
                    viewModel.deepMalwareResult = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(PulseTheme.textMuted)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(PulseTheme.canvasBg))
                }
                .buttonStyle(.plain)
            }

            deepScopeCountersRow(
                proc: res.procCount,
                startup: res.startupCount,
                apps: res.appsCount,
                downloads: res.downloadsCount,
                hits: res.hits.count
            )

            if isClean {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(PulseTheme.primary)
                    Text(L10n.t("risk.deep.cleanBanner"))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(PulseTheme.primaryDark)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(accentTint.opacity(0.6)))
            } else {
                Text(L10n.fmt("risk.deep.hitsBanner", res.hits.count))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(PulseTheme.coral)

                VStack(spacing: 8) {
                    ForEach(res.hits) { hit in
                        deepHitRow(hit)
                    }
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(accent.opacity(0.35), lineWidth: 1.2))
    }

    private func deepScopeCountersRow(proc: Int, startup: Int, apps: Int, downloads: Int, hits: Int) -> some View {
        HStack(spacing: 8) {
            scopeCounterChip(icon: "cpu", label: L10n.t("risk.deep.scopeProc"), count: proc)
            scopeCounterChip(icon: "bolt.fill", label: L10n.t("risk.deep.scopeStartup"), count: startup)
            scopeCounterChip(icon: "square.grid.2x2.fill", label: L10n.t("risk.deep.scopeApps"), count: apps)
            scopeCounterChip(icon: "arrow.down.circle.fill", label: L10n.t("risk.deep.scopeDownloads"), count: downloads)
            Spacer()
            if hits > 0 {
                BadgePill(text: "\(hits) Hit", fg: PulseTheme.coral, bg: PulseTheme.coralTint)
            }
        }
    }

    private func scopeCounterChip(icon: String, label: String, count: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(PulseTheme.textSecondary)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(PulseTheme.textSecondary)
            Text(verbatim: "\(count)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(PulseTheme.textPrimary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(PulseTheme.canvasBg))
    }

    private func deepHitRow(_ hit: DeepMalwareScanHit) -> some View {
        let finding = RiskFinding(
            id: "deep:\(hit.id)",
            category: hit.engine,
            title: "\(hit.threatName): \(hit.displayName)",
            detail: hit.detail,
            targetPath: hit.path,
            relatedPID: hit.pid,
            severity: .high,
            suggestion: L10n.t("ai.howToFix")
        )
        return HStack(alignment: .center, spacing: 10) {
            BadgePill(text: hit.engine, fg: PulseTheme.coral, bg: PulseTheme.coralTint)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(verbatim: "\(hit.threatName) · \(hit.displayName)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    BadgePill(text: hit.scope.title, fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                }
                Text(verbatim: hit.path)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 6)

            HStack(spacing: 6) {
                Button {
                    Task { await viewModel.lookupHashIntel(for: finding) }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "number.circle.fill").font(.system(size: 10.5))
                        Text(L10n.t("risk.intel.checkHash")).font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(PulseTheme.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(PulseTheme.blueTint))
                }
                .buttonStyle(.plain)

                Button {
                    pendingWhitelistFinding = finding
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "checkmark.shield").font(.system(size: 10.5))
                        Text(L10n.t("risk.wl.addBtn")).font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(PulseTheme.primaryDark)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(PulseTheme.primaryTint))
                }
                .buttonStyle(.plain)

                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: hit.path)])
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white))
                        .overlay(Circle().stroke(PulseTheme.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help(L10n.t("common.revealFinder"))

                AskAIPillButton(title: L10n.t("ai.howToFix")) {
                    viewModel.askAI(target: AIAskTarget(
                        title: "\(hit.threatName): \(hit.displayName)",
                        path: hit.path,
                        sizeBytes: nil,
                        category: "Deep Malware Scan (\(hit.engine))",
                        extraContext: "SHA-256: \(hit.sha256) · Detail: \(hit.detail)",
                        kind: .assessRisk
                    ))
                }
            }
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 10).fill(PulseTheme.coralTint.opacity(0.32)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(PulseTheme.coral.opacity(0.28), lineWidth: 1))
    }

    // MARK: - Threat Signature Databases Card

    private func threatDatabaseCard(_ db: ThreatDatabaseStatus) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Label(L10n.t("risk.intel.dbTitle"), systemImage: "shield.pattern.checkered")
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                Spacer()

                PrimaryGreenButton(
                    title: viewModel.isUpdatingThreatDB ? L10n.t("risk.intel.updating") : L10n.t("risk.intel.updateBtn"),
                    icon: "arrow.triangle.2.circlepath",
                    disabled: viewModel.isUpdatingThreatDB
                ) {
                    Task { await viewModel.updateThreatDatabases() }
                }
            }

            HStack(spacing: 10) {
                dbTile(
                    title: "Apple XProtect",
                    value: db.xprotectYARARuleCount > 0 ? "\(db.xprotectYARARuleCount) YARA" : (db.xprotectVersion.map { "v\($0)" } ?? "OK"),
                    sub: db.xprotectVersion.map { "v\($0) · \(L10n.t("risk.intel.builtinLocal"))" } ?? L10n.t("risk.intel.builtinLocal"),
                    color: PulseTheme.primaryDark,
                    bg: PulseTheme.primaryTint
                )

                dbTile(
                    title: "Elastic macOS YARA",
                    value: db.elasticRuleCount > 0
                        ? "\(db.elasticRuleCount) \(L10n.t("risk.intel.rulesUnit"))"
                        : "\(db.builtinIOCFamilyCount) \(L10n.t("risk.intel.familiesUnit"))",
                    sub: db.elasticUpdatedAt != nil
                        ? "\(db.elasticFileCount) files · \(Self.shortDateFormatter.string(from: db.elasticUpdatedAt!))"
                        : L10n.t("risk.intel.clickUpdateFree"),
                    color: PulseTheme.blue,
                    bg: PulseTheme.blueTint
                )

                let totalHashes = db.malwareBazaarHashCount + db.elasticHashCount
                dbTile(
                    title: "MalwareBazaar & VT",
                    value: "\(totalHashes) SHA-256",
                    sub: !viewModel.threatIntelConfig.malwareBazaarAuthKey.isEmpty || !viewModel.threatIntelConfig.virusTotalAPIKey.isEmpty
                        ? L10n.t("risk.intel.apiReady")
                        : L10n.t("risk.intel.hashOnlyOptional"),
                    color: PulseTheme.purple,
                    bg: PulseTheme.purpleTint
                )
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func dbTile(title: String, value: String, sub: String, color: Color, bg: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(1)
            Text(verbatim: value)
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(sub)
                .font(.system(size: 10.5))
                .foregroundColor(PulseTheme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(bg.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(color.opacity(0.18), lineWidth: 1))
    }

    // MARK: - TCC High-Risk Privacy Permissions Card (App-Centric with Real Icons & Filter Tabs)

    private struct AggregatedTCCApp: Identifiable {
        let id: String
        let client: String
        let appName: String
        let appPath: String?
        let isInstalled: Bool
        let isCommandLine: Bool
        let services: [String] // ordered canonical kTCCService keys
    }

    private func aggregateTCCApps(_ entries: [TCCPrivacyEntry]) -> [AggregatedTCCApp] {
        let order = [
            "kTCCServiceSystemPolicyAllFiles",
            "kTCCServiceScreenCapture",
            "kTCCServiceAccessibility",
            "kTCCServiceListenEvent"
        ]
        // Merge by resolved appPath when installed (so helper & main app stay distinct only if different clients),
        // or by client ID otherwise. Grouping by `client` keeps each TCC record exact while merging multiple permissions per app!
        let grouped = Dictionary(grouping: entries, by: \.client)
        return grouped.values.compactMap { list -> AggregatedTCCApp? in
            guard let first = list.first else { return nil }
            let srvSet = Set(list.map(\.service))
            let ordered = order.filter { srvSet.contains($0) }
            return AggregatedTCCApp(
                id: first.client,
                client: first.client,
                appName: first.appName,
                appPath: first.appPath,
                isInstalled: first.isInstalled,
                isCommandLine: first.isCommandLine,
                services: ordered
            )
        }
        .sorted { a, b in
            // Highest privilege count first, then installed before uninstalled, then name
            if a.services.count != b.services.count { return a.services.count > b.services.count }
            if a.isInstalled != b.isInstalled { return a.isInstalled && !b.isInstalled }
            return a.appName.localizedCaseInsensitiveCompare(b.appName) == .orderedAscending
        }
    }

    private func tccServiceStyle(_ service: String) -> (label: String, icon: String, fg: Color, bg: Color) {
        switch service {
        case "kTCCServiceSystemPolicyAllFiles":
            return (L10n.t("risk.tcc.short.fda"), "externaldrive.badge.checkmark", PulseTheme.amber, PulseTheme.amberTint)
        case "kTCCServiceScreenCapture":
            return (L10n.t("risk.tcc.short.screen"), "rectangle.dashed.badge.record", PulseTheme.purple, PulseTheme.purpleTint)
        case "kTCCServiceAccessibility":
            return (L10n.t("risk.tcc.short.accessibility"), "figure.arms.open", PulseTheme.blue, PulseTheme.blueTint)
        case "kTCCServiceListenEvent":
            return (L10n.t("risk.tcc.short.input"), "keyboard.badge.eye", PulseTheme.coral, PulseTheme.coralTint)
        default:
            return (service, "lock.shield", PulseTheme.textSecondary, PulseTheme.canvasBg)
        }
    }

    private func tccAuditCard(_ entries: [TCCPrivacyEntry]) -> some View {
        let allApps = aggregateTCCApps(entries)
        let activeApps = allApps.filter(\.isInstalled)
        let ghostApps = allApps.filter { !$0.isInstalled }
        let activeGrantsCount = entries.filter(\.isInstalled).count

        let fdaCount = activeApps.filter { $0.services.contains("kTCCServiceSystemPolicyAllFiles") }.count
        let screenCount = activeApps.filter { $0.services.contains("kTCCServiceScreenCapture") }.count
        let accCount = activeApps.filter { $0.services.contains("kTCCServiceAccessibility") }.count
        let inputCount = activeApps.filter { $0.services.contains("kTCCServiceListenEvent") }.count
        let uninstalledCount = ghostApps.count

        let filteredApps: [AggregatedTCCApp] = {
            switch selectedTCCFilter {
            case "all": return activeApps
            case "uninstalled": return ghostApps
            default: return activeApps.filter { $0.services.contains(selectedTCCFilter) }
            }
        }()

        return VStack(alignment: .leading, spacing: 12) {
            tccHeaderBar(activeApps: activeApps, allApps: allApps, activeGrants: activeGrantsCount)

            Text(L10n.t("risk.tcc.sub"))
                .font(.system(size: 12))
                .foregroundColor(PulseTheme.textSecondary)

            if showTCCExpanded {
                tccFilterPillsRow(
                    allCount: activeApps.count,
                    fdaCount: fdaCount,
                    screenCount: screenCount,
                    accCount: accCount,
                    inputCount: inputCount,
                    uninstalledCount: uninstalledCount
                )

                // Accurate explanation + 1-click category wipe buttons when viewing TCC.db ghost rows
                if selectedTCCFilter == "uninstalled" && uninstalledCount > 0 {
                    tccGhostResetBanner(allApps: allApps, ghostApps: ghostApps)
                }

                // Batch selection bar for installed apps (supports tccutil multi-revoke)
                let revocableInView = filteredApps.filter { $0.isInstalled && !$0.isCommandLine }
                let selectedAppsInView = revocableInView.filter { selectedTCCClients.contains($0.client) }
                if !revocableInView.isEmpty || !selectedTCCClients.isEmpty {
                    tccBatchActionBar(
                        revocableCount: revocableInView.count,
                        revocableClients: revocableInView.map(\.client),
                        selectedCount: selectedAppsInView.count
                    )
                }

                // Clean 2-column app card grid with real icons & colored permission badges
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 310), spacing: 10)], spacing: 10) {
                    ForEach(filteredApps) { app in
                        tccAppRowCard(app)
                    }
                }
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        .alert(L10n.t("risk.tcc.revokeConfirmTitle"), isPresented: $showTCCRevokeConfirm) {
            Button(L10n.t("common.cancel"), role: .cancel) {}
            Button(L10n.t("common.confirm"), role: .destructive) {
                let targets: [(client: String, services: [String])] = filteredApps
                    .filter { $0.isInstalled && !$0.isCommandLine && selectedTCCClients.contains($0.client) }
                    .map { app in
                        let svcs: [String]
                        if selectedTCCFilter.hasPrefix("kTCCService") {
                            svcs = [selectedTCCFilter]
                        } else {
                            svcs = app.services
                        }
                        return (app.client, svcs)
                    }
                selectedTCCClients.removeAll()
                Task { await viewModel.revokeSelectedTCCPermissions(targets) }
            }
        } message: {
            Text(L10n.fmt("risk.tcc.revokeConfirmMsg", filteredApps.filter { $0.isInstalled && !$0.isCommandLine && selectedTCCClients.contains($0.client) }.count))
        }
        .alert(
            pendingResetTCCService.map { L10n.fmt("risk.tcc.resetCategoryTitle", $0.title) } ?? "",
            isPresented: Binding(
                get: { pendingResetTCCService != nil },
                set: { if !$0 { pendingResetTCCService = nil } }
            )
        ) {
            Button(L10n.t("common.cancel"), role: .cancel) { pendingResetTCCService = nil }
            Button(L10n.t("common.confirm"), role: .destructive) {
                if let target = pendingResetTCCService {
                    pendingResetTCCService = nil
                    Task { await viewModel.resetTCCCategory(service: target.service, displayTitle: target.title) }
                }
            }
        } message: {
            if let target = pendingResetTCCService {
                Text(L10n.fmt("risk.tcc.resetCategoryMsg", target.title, target.count))
            }
        }
    }

    private func tccHeaderBar(activeApps: [AggregatedTCCApp], allApps: [AggregatedTCCApp], activeGrants: Int) -> some View {
        let canResetCurrentCategory = selectedTCCFilter == "kTCCServiceScreenCapture"
            || selectedTCCFilter == "kTCCServiceAccessibility"
            || selectedTCCFilter == "kTCCServiceListenEvent"
        let currentCatTitle = selectedTCCFilter.hasPrefix("kTCCService") ? tccServiceStyle(selectedTCCFilter).label : nil
        let currentCatTotalCount = allApps.filter { $0.services.contains(selectedTCCFilter) }.count

        return HStack(spacing: 8) {
            Label(
                L10n.fmt("risk.tcc.summaryTitle", activeApps.count, activeGrants),
                systemImage: "hand.raised.shield.fill"
            )
            .font(.system(size: 14.5, weight: .bold))
            .foregroundColor(PulseTheme.textPrimary)

            Spacer()

            // Optional category-wide reset ONLY for ScreenCapture / Accessibility / ListenEvent (never Full Disk Access!)
            if canResetCurrentCategory, let catTitle = currentCatTitle, currentCatTotalCount > 0 {
                Button {
                    pendingResetTCCService = (selectedTCCFilter, catTitle, currentCatTotalCount)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "trash.circle")
                            .font(.system(size: 11))
                        Text(L10n.t("risk.tcc.resetCategoryBtn"))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundColor(PulseTheme.coral)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4.5)
                    .background(Capsule().fill(PulseTheme.coralTint))
                    .overlay(Capsule().stroke(PulseTheme.coral.opacity(0.32), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isModifyingTCC)
            }

            // Direct deep-link button matching the currently active filter tab!
            Button {
                RiskDetectorService.openTCCPrivacyPane(for: selectedTCCFilter)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 11))
                    Text(currentCatTitle.map { L10n.fmt("risk.tcc.openPaneTitle", $0) } ?? L10n.t("risk.tcc.openPrivacy"))
                        .font(.system(size: 11.5, weight: .medium))
                }
                .foregroundColor(PulseTheme.textSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(PulseTheme.canvasBg))
                .overlay(Capsule().stroke(PulseTheme.cardBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Text(showTCCExpanded ? L10n.t("common.collapse") : L10n.t("common.expand"))
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(PulseTheme.primaryDark)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.16)) { showTCCExpanded.toggle() }
                }
        }
    }

    private func tccFilterPillsRow(
        allCount: Int,
        fdaCount: Int,
        screenCount: Int,
        accCount: Int,
        inputCount: Int,
        uninstalledCount: Int
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                tccFilterPill(id: "all", title: L10n.t("risk.tcc.filterAll"), count: allCount, tint: PulseTheme.primary)
                if fdaCount > 0 {
                    tccFilterPill(id: "kTCCServiceSystemPolicyAllFiles", title: L10n.t("risk.tcc.short.fda"), count: fdaCount, tint: PulseTheme.amber)
                }
                if screenCount > 0 {
                    tccFilterPill(id: "kTCCServiceScreenCapture", title: L10n.t("risk.tcc.short.screen"), count: screenCount, tint: PulseTheme.purple)
                }
                if accCount > 0 {
                    tccFilterPill(id: "kTCCServiceAccessibility", title: L10n.t("risk.tcc.short.accessibility"), count: accCount, tint: PulseTheme.blue)
                }
                if inputCount > 0 {
                    tccFilterPill(id: "kTCCServiceListenEvent", title: L10n.t("risk.tcc.short.input"), count: inputCount, tint: PulseTheme.coral)
                }
                if uninstalledCount > 0 {
                    tccFilterPill(id: "uninstalled", title: L10n.t("risk.tcc.filterUninstalled"), count: uninstalledCount, tint: PulseTheme.textSecondary)
                }
            }
        }
    }

    private func tccGhostResetBanner(allApps: [AggregatedTCCApp], ghostApps: [AggregatedTCCApp]) -> some View {
        let resettableServices: [(key: String, label: String, color: Color)] = [
            ("kTCCServiceScreenCapture", L10n.t("risk.tcc.short.screen"), PulseTheme.purple),
            ("kTCCServiceAccessibility", L10n.t("risk.tcc.short.accessibility"), PulseTheme.blue),
            ("kTCCServiceListenEvent", L10n.t("risk.tcc.short.input"), PulseTheme.coral)
        ]

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 13.5))
                    .foregroundColor(PulseTheme.amber)
                    .padding(.top, 1)
                Text(L10n.t("risk.tcc.uninstalledGuide"))
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                ForEach(resettableServices, id: \.key) { item in
                    let ghostCount = ghostApps.filter { $0.services.contains(item.key) }.count
                    let totalCount = allApps.filter { $0.services.contains(item.key) }.count
                    if ghostCount > 0 {
                        Button {
                            pendingResetTCCService = (item.key, item.label, totalCount)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "trash.circle.fill")
                                    .font(.system(size: 11))
                                Text(L10n.fmt("risk.tcc.wipeGhostCat", item.label, ghostCount))
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(item.color))
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.isModifyingTCC)
                    }
                }
                Spacer()
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PulseTheme.amberTint.opacity(0.6)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.amber.opacity(0.32), lineWidth: 1))
    }

    private func tccBatchActionBar(revocableCount: Int, revocableClients: [String], selectedCount: Int) -> some View {
        HStack(spacing: 8) {
            Button {
                let targetSet = Set(revocableClients)
                if targetSet.isSubset(of: selectedTCCClients) {
                    selectedTCCClients.subtract(targetSet)
                } else {
                    selectedTCCClients.formUnion(targetSet)
                }
            } label: {
                Text(L10n.fmt("risk.tcc.selectAllInstalled", revocableCount))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(PulseTheme.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(PulseTheme.canvasBg))
                    .overlay(Capsule().stroke(PulseTheme.cardBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)

            if selectedCount > 0 {
                Button {
                    selectedTCCClients.removeAll()
                } label: {
                    Text(L10n.t("risk.tcc.clearSelection"))
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textMuted)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    showTCCRevokeConfirm = true
                } label: {
                    HStack(spacing: 5) {
                        if viewModel.isModifyingTCC {
                            ProgressView().controlSize(.mini)
                        } else {
                            Image(systemName: "hand.raised.slash.fill")
                                .font(.system(size: 11))
                        }
                        Text(L10n.fmt("risk.tcc.revokeSelectedBtn", selectedCount))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(PulseTheme.coral))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isModifyingTCC)
            } else {
                Spacer()
            }
        }
    }

    private func tccFilterPill(id: String, title: String, count: Int, tint: Color) -> some View {
        let active = selectedTCCFilter == id
        return Button {
            selectedTCCFilter = id
        } label: {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                Text(verbatim: "\(count)")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(active ? Color.white.opacity(0.24) : tint.opacity(0.14)))
            }
            .foregroundColor(active ? .white : PulseTheme.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(active ? tint : PulseTheme.canvasBg))
            .overlay(Capsule().stroke(active ? tint : PulseTheme.cardBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func tccAppRowCard(_ app: AggregatedTCCApp) -> some View {
        let canRevoke = app.isInstalled && !app.isCommandLine
        let isChecked = selectedTCCClients.contains(app.client)
        let cardFill: Color = isChecked
            ? PulseTheme.primaryTint.opacity(0.45)
            : (app.isInstalled ? PulseTheme.canvasBg.opacity(0.75) : PulseTheme.coralTint.opacity(0.25))
        let cardStroke: Color = isChecked
            ? PulseTheme.primary.opacity(0.55)
            : (app.isInstalled ? PulseTheme.cardBorder : PulseTheme.coral.opacity(0.25))

        return HStack(alignment: .center, spacing: 10) {
            if canRevoke {
                Button {
                    if isChecked {
                        selectedTCCClients.remove(app.client)
                    } else {
                        selectedTCCClients.insert(app.client)
                    }
                } label: {
                    Image(systemName: isChecked ? "checkmark.square.fill" : "square")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(isChecked ? PulseTheme.primary : PulseTheme.textMuted)
                }
                .buttonStyle(.plain)
            }

            TCCAppIconView(appPath: app.appPath, isCommandLine: app.isCommandLine, isInstalled: app.isInstalled)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(verbatim: app.appName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(app.isInstalled ? PulseTheme.textPrimary : PulseTheme.textSecondary)
                        .lineLimit(1)

                    if !app.isInstalled {
                        BadgePill(text: L10n.t("risk.tcc.uninstalled"), fg: PulseTheme.coral, bg: PulseTheme.coralTint)
                    } else if app.isCommandLine {
                        BadgePill(text: L10n.t("risk.tcc.cliTool"), fg: PulseTheme.textSecondary, bg: Color.black.opacity(0.06))
                    }
                    Spacer(minLength: 0)
                }

                Text(verbatim: app.client)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(app.appPath ?? app.client)

                tccPermissionBadges(for: app.services)
            }

            tccAppActionButtons(for: app)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(cardFill))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(cardStroke, lineWidth: 1))
    }

    private func tccPermissionBadges(for services: [String]) -> some View {
        HStack(spacing: 5) {
            ForEach(services, id: \.self) { srv in
                let st = tccServiceStyle(srv)
                HStack(spacing: 3) {
                    Image(systemName: st.icon)
                        .font(.system(size: 9.5, weight: .semibold))
                    Text(st.label)
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .foregroundColor(st.fg)
                .padding(.horizontal, 6.5)
                .padding(.vertical, 2.5)
                .background(Capsule().fill(st.bg))
            }
        }
    }

    private func tccAppActionButtons(for app: AggregatedTCCApp) -> some View {
        VStack(alignment: .trailing, spacing: 6) {
            if let path = app.appPath, app.isInstalled {
                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white))
                        .overlay(Circle().stroke(PulseTheme.cardBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help(L10n.t("common.revealFinder"))
            }

            Button {
                let perms = app.services.map { tccServiceStyle($0).label }.joined(separator: ", ")
                viewModel.askAI(target: AIAskTarget(
                    title: app.appName,
                    path: app.appPath ?? app.client,
                    sizeBytes: nil,
                    category: "macOS Privacy Permission (\(perms))",
                    extraContext: "TCC Privacy Audit · Bundle/Client: \(app.client) · Installed: \(app.isInstalled) · Granted Permissions: \(perms)",
                    kind: .assessRisk
                ))
            } label: {
                Image(systemName: "sparkles")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(PulseTheme.purple)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(PulseTheme.purpleTint))
            }
            .buttonStyle(.plain)
            .help(L10n.t("ai.askSafeTitle"))
        }
    }

    // MARK: - Risk Finding Row (with SHA-256 Threat Intel Lookup + Ask AI)

    private func riskRow(_ finding: RiskFinding) -> some View {
        HStack(alignment: .top, spacing: 12) {
            BadgePill(text: finding.severity.label, fg: finding.severity.color, bg: finding.severity.bg)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(finding.title)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    BadgePill(text: finding.category, fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                }
                Text(finding.detail)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(PulseTheme.textSecondary)
                Text("\(L10n.t("risk.suggestionPrefix"))\(finding.suggestion)")
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.primaryDark)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                HStack(spacing: 6) {
                    if let path = finding.targetPath, !path.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "number.circle.fill")
                                .font(.system(size: 10.5, weight: .bold))
                            Text(L10n.t("risk.intel.checkHash"))
                                .font(.system(size: 11, weight: .semibold))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundColor(PulseTheme.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(PulseTheme.blueTint))
                        .overlay(Capsule().stroke(PulseTheme.blue.opacity(0.28), lineWidth: 1))
                        .contentShape(Capsule())
                        .onTapGesture {
                            Task { await viewModel.lookupHashIntel(for: finding) }
                        }
                        .help(L10n.t("risk.intel.hashOnlyTip"))
                    }

                    AskAIPillButton(title: L10n.t("ai.howToFix")) {
                        viewModel.askAI(target: AIAskTarget(
                            title: finding.title,
                            path: finding.targetPath,
                            sizeBytes: nil,
                            category: "Security Risk (\(finding.category) · \(finding.severity.label))",
                            extraContext: "\(finding.detail) | Suggestion: \(finding.suggestion)",
                            kind: .assessRisk
                        ))
                    }
                }

                HStack(spacing: 6) {
                    Button {
                        pendingWhitelistFinding = finding
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.shield")
                                .font(.system(size: 11, weight: .semibold))
                            Text(L10n.t("risk.wl.addBtn"))
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundColor(PulseTheme.primaryDark)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.primaryTint))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.primaryBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    if finding.id == "baseline:firewall" {
                        PrimaryGreenButton(
                            title: viewModel.isEnablingFirewall ? L10n.t("risk.fw.enabling") : L10n.t("risk.fw.enableFull"),
                            icon: "bolt.shield.fill",
                            disabled: viewModel.isEnablingFirewall
                        ) {
                            Task { await viewModel.enableFirewallOneClick() }
                        }
                        SecondaryOutlineButton(title: L10n.t("risk.fw.openSettings"), icon: "gearshape") {
                            viewModel.openFirewallSettings()
                        }
                    } else if finding.id == "tcc:ghost_residuals" {
                        PrimaryGreenButton(
                            title: L10n.t("risk.gotoPrivacyGhosts"),
                            icon: "hand.raised.fill"
                        ) {
                            viewModel.openPrivacyGhostResiduals()
                        }
                    } else if let path = finding.targetPath, !path.isEmpty {
                        SecondaryOutlineButton(title: L10n.t("common.reveal"), icon: "folder") {
                            PermissionService.revealInFinder(path)
                        }
                    } else if finding.category == L10n.t("nav.startup") {
                        SecondaryOutlineButton(title: L10n.t("risk.gotoStartup")) {
                            viewModel.activeSecurityTab = .startup
                            viewModel.selectedSection = .risk
                        }
                    } else if finding.category == L10n.t("nav.ports") {
                        SecondaryOutlineButton(title: L10n.t("risk.gotoPorts")) {
                            viewModel.activeSecurityTab = .ports
                            viewModel.selectedSection = .risk
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(finding.severity.bg.opacity(0.42)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(finding.severity.color.opacity(0.25), lineWidth: 1))
    }

    private func privacyAndStartupOverviewGrid(tccEntries: [TCCPrivacyEntry]) -> some View {
        let allApps = aggregateTCCApps(tccEntries)
        let activeApps = allApps.filter(\.isInstalled)
        let ghostApps = allApps.filter { !$0.isInstalled }
        let startups = viewModel.startupItems
        let enabledStartups = startups.filter(\.isEnabled)
        let runningStartups = startups.filter(\.isRunning)
        let orphanStartups = startups.filter { StartupManagerService.isSafeOrphanPlist($0) }
        let unsignedStartups = enabledStartups.filter { $0.codeSign == .unsigned || $0.codeSign == .invalid }

        let cols = [
            GridItem(.flexible(minimum: 280), spacing: 14, alignment: .top),
            GridItem(.flexible(minimum: 280), spacing: 14, alignment: .top)
        ]

        return LazyVGrid(columns: cols, spacing: 14) {
            // Card 1: Privacy & TCC Database Ghost Residuals
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(ghostApps.isEmpty ? PulseTheme.primaryTint : PulseTheme.amberTint)
                            .frame(width: 32, height: 32)
                        Image(systemName: "hand.raised.fill")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundColor(ghostApps.isEmpty ? PulseTheme.primary : PulseTheme.amber)
                    }
                    Text(L10n.t("risk.overview.privacyCardTitle"))
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)

                    Spacer(minLength: 6)

                    if !ghostApps.isEmpty {
                        PrimaryGreenButton(
                            title: L10n.t("risk.gotoPrivacyGhosts"),
                            icon: "trash",
                            tint: PulseTheme.amber
                        ) {
                            viewModel.openPrivacyGhostResiduals()
                        }
                    } else {
                        SecondaryOutlineButton(title: L10n.t("risk.overview.viewPrivacyBtn"), icon: "arrow.right") {
                            viewModel.openSecurityTab(.privacy)
                        }
                    }
                }

                HStack(spacing: 7) {
                    BadgePill(
                        text: L10n.fmt("risk.overview.activeAppsFmt", activeApps.count),
                        fg: PulseTheme.primaryDark,
                        bg: PulseTheme.primaryTint
                    )

                    Button {
                        viewModel.openPrivacyGhostResiduals()
                    } label: {
                        BadgePill(
                            text: L10n.fmt("risk.overview.ghostAppsFmt", ghostApps.count),
                            fg: ghostApps.isEmpty ? PulseTheme.textSecondary : .white,
                            bg: ghostApps.isEmpty ? PulseTheme.canvasBg : Color(red: 0.36, green: 0.42, blue: 0.50)
                        )
                    }
                    .buttonStyle(.plain)
                }

                Divider()

                if ghostApps.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(PulseTheme.primary)
                        Text(L10n.t("risk.overview.privacyCleanLine"))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(PulseTheme.primaryDark)
                    }
                    .frame(minHeight: 72, alignment: .topLeading)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(ghostApps.prefix(4)) { ghost in
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(PulseTheme.coral)
                                    .frame(width: 5.5, height: 5.5)
                                Text(ghost.appName)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .lineLimit(1)
                                BadgePill(
                                    text: L10n.t("risk.tcc.uninstalledTag"),
                                    fg: PulseTheme.coral,
                                    bg: PulseTheme.coralTint
                                )
                                Spacer(minLength: 4)
                                Text(ghost.services.map { tccServiceStyle($0).label }.joined(separator: " · "))
                                    .font(.system(size: 11))
                                    .foregroundColor(PulseTheme.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(minHeight: 72, alignment: .topLeading)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

            // Card 2: Startup & Background Items Data Overview
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(PulseTheme.blueTint)
                            .frame(width: 32, height: 32)
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundColor(PulseTheme.blue)
                    }
                    Text(L10n.t("risk.overview.startupCardTitle"))
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                        .lineLimit(1)

                    Spacer(minLength: 6)

                    SecondaryOutlineButton(title: L10n.t("risk.overview.manageStartupBtn"), icon: "arrow.right") {
                        viewModel.openSecurityTab(.startup)
                    }
                }

                HStack(spacing: 7) {
                    BadgePill(
                        text: L10n.fmt("risk.overview.startupStatsFmt", startups.count, enabledStartups.count, runningStartups.count),
                        fg: PulseTheme.blue,
                        bg: PulseTheme.blueTint
                    )
                    if !orphanStartups.isEmpty {
                        BadgePill(
                            text: L10n.fmt("risk.overview.startupOrphanBadgeFmt", orphanStartups.count),
                            fg: PulseTheme.amber,
                            bg: PulseTheme.amberTint
                        )
                    }
                    if !unsignedStartups.isEmpty {
                        BadgePill(
                            text: L10n.fmt("risk.overview.startupUnsignedBadgeFmt", unsignedStartups.count),
                            fg: PulseTheme.coral,
                            bg: PulseTheme.coralTint
                        )
                    }
                }

                Divider()

                let notableStartups = startups.sorted { a, b in
                    if a.codeSign.isRisky != b.codeSign.isRisky { return a.codeSign.isRisky }
                    if a.isRunning != b.isRunning { return a.isRunning }
                    if a.isEnabled != b.isEnabled { return a.isEnabled }
                    return a.effectiveTitle.localizedCaseInsensitiveCompare(b.effectiveTitle) == .orderedAscending
                }

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(notableStartups.prefix(4)) { item in
                        HStack(spacing: 7) {
                            Circle()
                                .fill(item.isRunning ? PulseTheme.primary : (item.isEnabled ? PulseTheme.blue : PulseTheme.textMuted))
                                .frame(width: 5.5, height: 5.5)
                            Text(item.effectiveTitle)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(PulseTheme.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(item.domain.localizedTitle)
                                .font(.system(size: 10.5))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(1)
                            BadgePill(
                                text: item.codeSign.localizedTitle,
                                fg: item.codeSign.color,
                                bg: item.codeSign.bg
                            )
                        }
                    }
                }
                .frame(minHeight: 72, alignment: .topLeading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        }
    }

    private var riskWhitelistListSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("risk.wl.sectionTitle"))
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(PulseTheme.primaryDark)

            LazyVStack(spacing: 8) {
                ForEach(viewModel.riskWhitelist) { entry in
                    HStack(alignment: .center, spacing: 10) {
                        BadgePill(text: L10n.t("risk.wl.trustedTag"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(verbatim: entry.title)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .lineLimit(1)
                                BadgePill(text: entry.category, fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                            }
                            if !entry.note.isEmpty {
                                HStack(spacing: 4) {
                                    Image(systemName: "tag.fill")
                                        .font(.system(size: 9.5))
                                        .foregroundColor(PulseTheme.primary)
                                    Text(verbatim: entry.note)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(PulseTheme.primaryDark)
                                }
                            }
                            if let p = entry.targetPath, !p.isEmpty {
                                Text(verbatim: p)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundColor(PulseTheme.textMuted)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                        }

                        Spacer(minLength: 8)

                        Button {
                            editingWhitelistEntry = entry
                        } label: {
                            Text(L10n.t("risk.wl.editNoteBtn"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4.5)
                                .background(Capsule().fill(Color.white))
                                .overlay(Capsule().stroke(PulseTheme.cardBorder, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.removeRiskWhitelist(id: entry.id)
                        } label: {
                            Text(L10n.t("risk.wl.removeBtn"))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(PulseTheme.coral)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4.5)
                                .background(Capsule().fill(PulseTheme.coralTint))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PulseTheme.primaryTint.opacity(0.28)))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.primaryBorder.opacity(0.55), lineWidth: 1))
                }
            }
        }
    }
}

// MARK: - Add / Edit Risk Whitelist Note Sheet

private struct RiskWhitelistNoteSheet: View {
    let title: String
    let path: String?
    let isEditing: Bool
    let onSave: (String) -> Void
    let onCancel: () -> Void

    @State private var noteText: String

    init(
        title: String,
        path: String?,
        initialNote: String,
        isEditing: Bool,
        onSave: @escaping (String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.title = title
        self.path = path
        self.isEditing = isEditing
        self.onSave = onSave
        self.onCancel = onCancel
        _noteText = State(initialValue: initialNote)
    }

    private var presetKeys: [String] {
        ["risk.wl.presetOffice", "risk.wl.presetDev", "risk.wl.presetDriver", "risk.wl.presetScript"]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(PulseTheme.primaryTint).frame(width: 34, height: 34)
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(PulseTheme.primary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(isEditing ? L10n.t("risk.wl.sheetEditTitle") : L10n.t("risk.wl.sheetTitle"))
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Text(L10n.t("risk.wl.sheetSub"))
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(PulseTheme.textPrimary)
                if let path, !path.isEmpty {
                    Text(verbatim: path)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(PulseTheme.textMuted)
                        .lineLimit(2)
                        .truncationMode(.middle)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 9).fill(PulseTheme.canvasBg))

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.t("risk.wl.noteLabel"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(PulseTheme.textPrimary)

                TextField(L10n.t("risk.wl.notePlaceholder"), text: $noteText)
                    .textFieldStyle(.roundedBorder)

                HStack(spacing: 6) {
                    ForEach(presetKeys, id: \.self) { key in
                        let preset = L10n.t(key)
                        Button {
                            noteText = preset
                        } label: {
                            Text(preset)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(PulseTheme.primaryDark)
                                .padding(.horizontal, 8.5)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(PulseTheme.primaryTint))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack {
                Spacer()
                SecondaryOutlineButton(title: L10n.t("common.cancel")) {
                    onCancel()
                }
                PrimaryGreenButton(
                    title: isEditing ? L10n.t("common.save") : L10n.t("risk.wl.confirmAddBtn"),
                    icon: "checkmark.shield.fill"
                ) {
                    onSave(noteText)
                }
            }
            .padding(.top, 4)
        }
        .padding(20)
        .frame(width: 480)
        .background(Color.white)
    }
}

// MARK: - SHA-256 Threat Intelligence Lookup Sheet

private struct HashIntelLookupSheet: View {
    @ObservedObject var viewModel: AppViewModel
    let finding: RiskFinding
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(PulseTheme.blueTint)
                        .frame(width: 34, height: 34)
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(PulseTheme.blue)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("risk.intel.sheetTitle"))
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Text(finding.title)
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
                SecondaryOutlineButton(title: L10n.t("common.close")) { dismiss() }
            }
            .padding(16)
            .background(Color.white)
            Divider()

            if viewModel.isLookingUpHash {
                VStack(spacing: 12) {
                    ProgressView().controlSize(.regular)
                    Text(L10n.t("risk.intel.hashing"))
                        .font(.system(size: 13))
                        .foregroundColor(PulseTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let err = viewModel.hashLookupError {
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(PulseTheme.amber)
                    Text(err)
                        .font(.system(size: 12.5))
                        .foregroundColor(PulseTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let res = viewModel.hashLookupResult {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // Verdict Banner
                        HStack(spacing: 10) {
                            Image(systemName: res.isMalicious ? "exclamationmark.octagon.fill" : "checkmark.seal.fill")
                                .font(.system(size: 24))
                                .foregroundColor(res.isMalicious ? PulseTheme.coral : PulseTheme.primary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(res.isMalicious ? L10n.t("risk.intel.verdictHit") : L10n.t("risk.intel.verdictClean"))
                                    .font(.system(size: 14.5, weight: .bold))
                                    .foregroundColor(res.isMalicious ? PulseTheme.coral : PulseTheme.primaryDark)
                                Text(L10n.t("risk.intel.hashOnlyTip"))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(res.isMalicious ? PulseTheme.coralTint : PulseTheme.primaryTint))

                        // Binary Path & SHA-256
                        VStack(alignment: .leading, spacing: 6) {
                            Text(res.resolvedBinaryPath)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(2)
                                .truncationMode(.middle)
                            HStack(spacing: 8) {
                                Text(verbatim: "SHA-256: \(res.sha256)")
                                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                    .foregroundColor(PulseTheme.textPrimary)
                                    .textSelection(.enabled)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                                SecondaryOutlineButton(title: L10n.t("common.copy"), icon: "doc.on.doc") {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(res.sha256, forType: .string)
                                    viewModel.showToast("SHA-256 Copied")
                                }
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(PulseTheme.canvasBg))

                        // 4 Engine Rows
                        intelRow(
                            engine: "Built-in macOS IOC",
                            result: res.builtinIOCMatch ?? L10n.t("risk.intel.clean"),
                            hit: res.builtinIOCMatch != nil
                        )
                        intelRow(
                            engine: "Elastic macOS YARA",
                            result: res.elasticYARAMatches.isEmpty ? L10n.t("risk.intel.clean") : res.elasticYARAMatches.joined(separator: ", "),
                            hit: !res.elasticYARAMatches.isEmpty
                        )
                        intelRow(
                            engine: "abuse.ch MalwareBazaar",
                            result: res.localHashMatch ?? res.malwareBazaarSummary,
                            hit: res.localHashMatch != nil || res.malwareBazaarHit
                        )
                        intelRow(
                            engine: "VirusTotal (70+ AV)",
                            result: res.virusTotalSummary,
                            hit: res.virusTotalHit
                        )

                        // Quick Web Lookup Links (Hash-Only)
                        HStack(spacing: 10) {
                            SecondaryOutlineButton(title: "VirusTotal Web", icon: "safari") {
                                if let url = URL(string: "https://www.virustotal.com/gui/file/\(res.sha256)") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            SecondaryOutlineButton(title: "MalwareBazaar Web", icon: "safari") {
                                if let url = URL(string: "https://bazaar.abuse.ch/sample/\(res.sha256)/") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            Spacer()
                        }
                        .padding(.top, 4)
                    }
                    .padding(16)
                }
            }
        }
        .frame(width: 600, height: 470)
    }

    private func intelRow(engine: String, result: String, hit: Bool) -> some View {
        HStack {
            Text(engine)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(PulseTheme.textPrimary)
            Spacer()
            BadgePill(
                text: result,
                fg: hit ? PulseTheme.coral : PulseTheme.primaryDark,
                bg: hit ? PulseTheme.coralTint : PulseTheme.primaryTint
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(hit ? PulseTheme.coral.opacity(0.35) : PulseTheme.cardBorder, lineWidth: 1))
    }
}

private enum TCCIconCache {
    @MainActor static var images: [String: NSImage] = [:]

    @MainActor static func icon(for path: String) -> NSImage {
        if let cached = images[path] { return cached }
        let img = NSWorkspace.shared.icon(forFile: path)
        img.size = NSSize(width: 34, height: 34)
        images[path] = img
        return img
    }
}

private struct TCCAppIconView: View {
    let appPath: String?
    let isCommandLine: Bool
    let isInstalled: Bool

    var body: some View {
        Group {
            if let path = appPath, isInstalled {
                Image(nsImage: TCCIconCache.icon(for: path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else if isCommandLine {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(red: 0.14, green: 0.17, blue: 0.22))
                    Image(systemName: "terminal.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }
                .frame(width: 34, height: 34)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(PulseTheme.coralTint)
                    Image(systemName: "app.dashed")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(PulseTheme.coral)
                }
                .frame(width: 34, height: 34)
            }
        }
    }
}
