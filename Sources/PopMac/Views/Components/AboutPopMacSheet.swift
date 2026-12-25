import AppKit
import SwiftUI

struct AboutPopMacSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 8) {
                PopMacAppBadgeView(size: 64, frostedOnGreen: false)

                Text("PopMac")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                Text(L10n.fmt("about.versionFmt", L10n.appVersion, buildNumber))
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundColor(PulseTheme.textSecondary)

                HStack(spacing: 4) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(L10n.t("brand.subtitle"))
                        .font(.system(size: 12, weight: .semibold))
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundColor(PulseTheme.primaryDark)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(PulseTheme.primaryTint)
                )
                .contentShape(Capsule())
                .onTapGesture {
                    NSWorkspace.shared.open(AppUpdateService.openSourceRepoURL)
                }
                .help(L10n.t("sidebar.openSourceHelp"))
            }
            .padding(.top, 4)

            updateStatusCard

            HStack(spacing: 10) {
                SecondaryOutlineButton(
                    title: L10n.t("about.sourceBtn"),
                    icon: "chevron.left.forwardslash.chevron.right"
                ) {
                    NSWorkspace.shared.open(AppUpdateService.openSourceRepoURL)
                }

                SecondaryOutlineButton(
                    title: L10n.t("about.websiteBtn"),
                    icon: "globe"
                ) {
                    NSWorkspace.shared.open(AppUpdateService.defaultReleasePageURL)
                }
            }

            HStack(spacing: 10) {
                SecondaryOutlineButton(
                    title: viewModel.isCheckingUpdate ? L10n.t("update.checking") : L10n.t("menu.checkUpdates"),
                    icon: "arrow.triangle.2.circlepath",
                    disabled: viewModel.isCheckingUpdate || viewModel.isUpdatingApp
                ) {
                    Task { await viewModel.checkForUpdates(manual: true) }
                }

                PrimaryGreenButton(
                    title: L10n.t("common.close"),
                    icon: "xmark"
                ) {
                    dismiss()
                }
            }
        }
        .padding(24)
        .frame(width: 340)
        .background(Color.white)
    }

    @ViewBuilder
    private var updateStatusCard: some View {
        switch viewModel.updatePhase {
        case .checking:
            statusPill(icon: "arrow.triangle.2.circlepath", text: L10n.t("update.checking"), tint: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
        case .downloading(let progress, let received, let total):
            VStack(spacing: 6) {
                HStack {
                    Text(L10n.t("about.updating"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(PulseTheme.primaryDark)
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.primaryDark)
                }
                ProgressView(value: progress)
                    .tint(PulseTheme.primary)
                if total > 0 {
                    Text("\(ByteFormatter.string(received)) / \(ByteFormatter.string(total))")
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundColor(PulseTheme.textMuted)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PulseTheme.primaryTint.opacity(0.7)))
        case .verifying:
            statusPill(icon: "checkmark.shield", text: L10n.t("update.verifying"), tint: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
        case .installing:
            statusPill(icon: "shippingbox", text: L10n.t("update.installing"), tint: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
        case .readyToRestart:
            PrimaryGreenButton(
                title: L10n.t("update.pill.clickToRestart"),
                icon: "arrow.down.circle.fill"
            ) {
                viewModel.confirmRestartToApplyUpdate()
            }
        case .relaunching:
            statusPill(icon: "arrow.clockwise", text: L10n.t("update.relaunching"), tint: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
        case .idle:
            if let release = viewModel.availableUpdate {
                statusPill(icon: "arrow.down.circle.fill", text: L10n.fmt("update.availableTitle", release.version), tint: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
            } else {
                statusPill(icon: "checkmark.circle.fill", text: L10n.t("about.upToDate"), tint: PulseTheme.textSecondary, bg: Color(red: 0.95, green: 0.96, blue: 0.97))
            }
        }
    }

    private func statusPill(icon: String, text: String, tint: Color, bg: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11.5, weight: .semibold))
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
        }
        .foregroundColor(tint)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(bg))
    }
}
