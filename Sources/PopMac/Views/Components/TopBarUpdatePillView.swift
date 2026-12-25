import AppKit
import SwiftUI

// MARK: - Emerald Sidebar Frosted Update Card + Compact Version Popover

struct SidebarUpdateCardView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var isCardHovered: Bool = false
    @State private var isPopoverHovered: Bool = false
    @State private var showPopover: Bool = false
    @State private var dismissWorkItem: DispatchWorkItem? = nil

    private var isReadyToRestart: Bool {
        if case .readyToRestart = viewModel.updatePhase { return true }
        return false
    }

    private var downloadingFraction: Double? {
        switch viewModel.updatePhase {
        case .downloading(let progress, _, _):
            return min(1.0, max(0.04, progress))
        case .verifying, .installing:
            return 1.0
        default:
            return nil
        }
    }

    private var targetVersion: String {
        if case .readyToRestart(let staged) = viewModel.updatePhase {
            return staged.version
        }
        return viewModel.availableUpdate?.version ?? ""
    }

    private var shouldShowCard: Bool {
        isReadyToRestart || downloadingFraction != nil
    }

    var body: some View {
        if shouldShowCard {
            cardContent
                .popover(isPresented: $showPopover, arrowEdge: .trailing) {
                    compactVersionPopover
                        .disableMacFocusRing()
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    private var cardContent: some View {
        HStack(spacing: 9) {
            // Left 32x32 circular badge matching sidebarAccountCard proportions
            ZStack(alignment: .topTrailing) {
                if isReadyToRestart {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 32, height: 32)
                        .shadow(color: Color.black.opacity(0.10), radius: 3, y: 1)
                        .overlay(
                            Image(systemName: "arrow.down.to.line")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.primaryDark)
                        )

                    Circle()
                        .fill(PulseTheme.coral)
                        .frame(width: 8.5, height: 8.5)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.4))
                        .offset(x: 1, y: -1)
                } else if let frac = downloadingFraction {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.16))
                            .frame(width: 32, height: 32)
                        Circle()
                            .stroke(Color.white.opacity(0.26), lineWidth: 2.3)
                            .frame(width: 24, height: 24)
                        Circle()
                            .trim(from: 0, to: frac)
                            .stroke(Color.white, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 24, height: 24)
                            .animation(.easeOut(duration: 0.2), value: frac)
                        Image(systemName: "arrow.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 2.5) {
                if isReadyToRestart {
                    Text(L10n.t("update.pill.clickToRestart"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(L10n.fmt("update.sidebar.readySubFmt", targetVersion))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Color(red: 0.88, green: 1.0, blue: 0.94))
                        .lineLimit(1)
                } else if let frac = downloadingFraction {
                    Text(L10n.fmt("update.pill.downloadingFmt", Int((frac * 100).rounded())))
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(.white)
                        .monospacedDigit()
                        .lineLimit(1)

                    Text(L10n.fmt("update.sidebar.downloadingSubFmt", targetVersion))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.84))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 2)

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.75))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.white.opacity(isCardHovered ? 0.25 : 0.17))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(Color.white.opacity(isCardHovered ? 0.46 : 0.30), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isCardHovered = hovering
            }
            if isReadyToRestart {
                updatePopoverHoverState()
            }
        }
        .onTapGesture {
            if isReadyToRestart {
                showPopover = false
                viewModel.confirmRestartToApplyUpdate()
            } else {
                showPopover.toggle()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var compactVersionPopover: some View {
        let release = viewModel.availableUpdate
        let pubDate = AppUpdateService.formatPublishedDate(release?.publishedAt)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(PulseTheme.primary)
                    .frame(width: 7, height: 7)
                Text(L10n.t("update.popover.readyTitle"))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(PulseTheme.primaryDark)
            }

            // Version comparison: v1.0.4 (当前) -> v1.0.5 (最新)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("v\(L10n.appVersion)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(PulseTheme.textSecondary)
                Text("(\(L10n.t("update.pill.current")))")
                    .font(.system(size: 11))
                    .foregroundColor(PulseTheme.textMuted)

                Image(systemName: "arrow.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(PulseTheme.textMuted)
                    .padding(.horizontal, 2)

                Text("v\(targetVersion)")
                    .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                    .foregroundColor(PulseTheme.primaryDark)
                Text("(\(L10n.t("update.pill.latest")))")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(PulseTheme.primary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(PulseTheme.primaryTint.opacity(0.65))
            )

            if let pubDate {
                Text(L10n.fmt("update.pill.publishedFmt", pubDate))
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textMuted)
            }

            Divider()

            HStack(alignment: .center, spacing: 12) {
                Button {
                    showPopover = false
                    viewModel.openUpdateReleasePage()
                } label: {
                    Text(L10n.t("update.pill.viewFullNotes"))
                        .font(.system(size: 12, weight: .medium))
                        .underline()
                        .foregroundColor(PulseTheme.primaryDark)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 6)

                if isReadyToRestart {
                    PrimaryGreenButton(
                        title: L10n.t("update.pill.restartNowBtn"),
                        icon: "arrow.clockwise"
                    ) {
                        showPopover = false
                        viewModel.confirmRestartToApplyUpdate()
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 268, alignment: .leading)
        .background(Color.white)
        .preferredColorScheme(.light)
        .onHover { hovering in
            isPopoverHovered = hovering
            updatePopoverHoverState()
        }
    }

    private func updatePopoverHoverState() {
        dismissWorkItem?.cancel()
        if isCardHovered || isPopoverHovered {
            if !showPopover {
                showPopover = true
            }
        } else {
            let work = DispatchWorkItem {
                if !isCardHovered && !isPopoverHovered {
                    showPopover = false
                }
            }
            dismissWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
        }
    }
}
