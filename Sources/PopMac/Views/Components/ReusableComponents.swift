import AppKit
import SwiftUI

// MARK: - Responsive Hero Layout (gives left content priority; stacks buttons onto row 2 on narrow windows)

private struct HeroResponsiveLayout: Layout {
    var horizontalSpacing: CGFloat = 16
    var verticalSpacing: CGFloat = 12
    var minLeftWidth: CGFloat = 390

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else {
            return subviews.first?.sizeThatFits(proposal) ?? .zero
        }
        let trailingSize = subviews[1].sizeThatFits(.unspecified)
        guard let totalWidth = proposal.width, totalWidth.isFinite else {
            let leftSize = subviews[0].sizeThatFits(.unspecified)
            return CGSize(
                width: leftSize.width + horizontalSpacing + trailingSize.width,
                height: max(leftSize.height, trailingSize.height)
            )
        }

        let leftAvailable = totalWidth - horizontalSpacing - trailingSize.width
        if leftAvailable >= minLeftWidth {
            let leftSize = subviews[0].sizeThatFits(ProposedViewSize(width: leftAvailable, height: nil))
            return CGSize(width: totalWidth, height: max(leftSize.height, trailingSize.height))
        } else {
            let leftSize = subviews[0].sizeThatFits(ProposedViewSize(width: totalWidth, height: nil))
            let fitTrailing = subviews[1].sizeThatFits(ProposedViewSize(width: totalWidth, height: nil))
            return CGSize(width: totalWidth, height: leftSize.height + verticalSpacing + fitTrailing.height)
        }
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else {
            subviews.first?.place(at: bounds.origin, proposal: proposal)
            return
        }
        let totalWidth = bounds.width
        let trailingIdeal = subviews[1].sizeThatFits(.unspecified)
        let leftAvailable = totalWidth - horizontalSpacing - trailingIdeal.width

        if leftAvailable >= minLeftWidth {
            let leftProposal = ProposedViewSize(width: leftAvailable, height: nil)
            let leftSize = subviews[0].sizeThatFits(leftProposal)
            let leftY = bounds.midY - leftSize.height / 2
            subviews[0].place(
                at: CGPoint(x: bounds.minX, y: leftY),
                anchor: .topLeading,
                proposal: leftProposal
            )

            let trailingY = bounds.midY - trailingIdeal.height / 2
            subviews[1].place(
                at: CGPoint(x: bounds.maxX - trailingIdeal.width, y: trailingY),
                anchor: .topLeading,
                proposal: ProposedViewSize(trailingIdeal)
            )
        } else {
            let fullProposal = ProposedViewSize(width: totalWidth, height: nil)
            let leftSize = subviews[0].sizeThatFits(fullProposal)
            subviews[0].place(
                at: CGPoint(x: bounds.minX, y: bounds.minY),
                anchor: .topLeading,
                proposal: fullProposal
            )

            let trailingSize = subviews[1].sizeThatFits(fullProposal)
            let trailingX = max(bounds.minX, bounds.maxX - trailingSize.width)
            subviews[1].place(
                at: CGPoint(x: trailingX, y: bounds.minY + leftSize.height + verticalSpacing),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: min(totalWidth, trailingSize.width), height: trailingSize.height)
            )
        }
    }
}

// MARK: - Top Summary Hero Card (matches reference screenshot)

struct HeroBannerCard<Trailing: View>: View {
    let icon: String
    let iconColor: Color
    let iconBg: Color
    let titleView: AnyView
    let subtitle: String
    @ViewBuilder let trailing: () -> Trailing

    init<Title: View>(
        icon: String,
        iconColor: Color = PulseTheme.primary,
        iconBg: Color = PulseTheme.primaryTint,
        subtitle: String,
        @ViewBuilder title: () -> Title,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.icon = icon
        self.iconColor = iconColor
        self.iconBg = iconBg
        self.subtitle = subtitle
        self.titleView = AnyView(title())
        self.trailing = trailing
    }

    var body: some View {
        HeroResponsiveLayout(horizontalSpacing: 16, verticalSpacing: 12, minLeftWidth: 390) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(iconBg)
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(iconColor)
                }

                VStack(alignment: .leading, spacing: 5) {
                    titleView
                    Text(subtitle)
                        .font(.system(size: 12.5))
                        .foregroundColor(PulseTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            trailing()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(PulseTheme.heroGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
    }
}

// MARK: - Disk Gradient Usage Bar (matches screenshot strip)

struct DiskUsageBarCard: View {
    let usedBytes: Int64
    let totalBytes: Int64
    let availableBytes: Int64
    var actionTitle: String? = nil
    var actionIcon: String = "sparkles"
    var action: (() -> Void)? = nil

    private var fraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1, max(0.02, Double(usedBytes) / Double(totalBytes)))
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Text(L10n.t("disk.used"))
                            .font(.system(size: 13))
                            .foregroundColor(PulseTheme.textSecondary)
                        Text(ByteFormatter.string(usedBytes))
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                        Text("/ \(L10n.t("disk.total")) \(ByteFormatter.string(totalBytes))")
                            .font(.system(size: 13))
                            .foregroundColor(PulseTheme.textSecondary)
                    }
                    Spacer()
                    HStack(spacing: 5) {
                        Text(L10n.t("disk.available"))
                            .font(.system(size: 13))
                            .foregroundColor(PulseTheme.textSecondary)
                        Text(ByteFormatter.string(availableBytes))
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(PulseTheme.textPrimary)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(red: 0.92, green: 0.94, blue: 0.96))
                            .frame(height: 8)
                        Capsule()
                            .fill(PulseTheme.diskBarGradient)
                            .frame(width: max(8, geo.size.width * fraction), height: 8)
                            .animation(.easeInOut(duration: 0.35), value: fraction)
                    }
                }
                .frame(height: 8)
            }
            .frame(maxWidth: .infinity)

            if let actionTitle, let action {
                PrimaryGreenButton(title: actionTitle, icon: actionIcon, action: action)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(PulseTheme.cardBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
    }
}

// MARK: - Live Sparkline / Waveform Chart (real-time animated telemetry + optional hover crosshair)

private enum WaveformTimeFormatter {
    static let hms: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return df
    }()
}

struct LiveWaveformChart: View {
    let values: [Double]
    let maxValue: Double
    let strokeColor: Color
    var secondaryValues: [Double]? = nil
    var secondaryColor: Color = PulseTheme.amber
    var height: CGFloat = 78
    var interactive: Bool = false
    var timestamps: [Date] = []
    var primaryLabel: String? = nil
    var secondaryLabel: String? = nil
    var valueFormatter: ((Double) -> String)? = nil

    @State private var hoverX: CGFloat? = nil

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let cap = max(maxValue, 1)
            let hoverIndex: Int? = {
                guard interactive, let hx = hoverX, values.count >= 2, w > 0 else { return nil }
                let stepX = w / CGFloat(values.count - 1)
                return max(0, min(values.count - 1, Int((hx / stepX).rounded())))
            }()

            ZStack(alignment: .topLeading) {
                // Base grid & waveforms (clipped to chart bounds)
                ZStack {
                    VStack {
                        Divider().opacity(0.35)
                        Spacer()
                        Divider().opacity(0.35)
                        Spacer()
                        Divider().opacity(0.35)
                    }

                    if values.count >= 2 {
                        areaPath(for: values, cap: cap, width: w, height: h)
                            .fill(
                                LinearGradient(
                                    colors: [strokeColor.opacity(0.28), strokeColor.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        linePath(for: values, cap: cap, width: w, height: h)
                            .stroke(strokeColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    }

                    if let sec = secondaryValues, sec.count >= 2 {
                        linePath(for: sec, cap: cap, width: w, height: h)
                            .stroke(secondaryColor, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round, dash: [4, 2]))
                    }

                    // Hover Crosshair lines + glowing dots
                    if let idx = hoverIndex {
                        let stepX = w / CGFloat(max(1, values.count - 1))
                        let px = CGFloat(idx) * stepX
                        let py = yPos(for: values[idx], cap: cap, height: h)

                        // Vertical guide line
                        Path { p in
                            p.move(to: CGPoint(x: px, y: 0))
                            p.addLine(to: CGPoint(x: px, y: h))
                        }
                        .stroke(PulseTheme.textMuted.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                        // Horizontal guide line at primary value
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: py))
                            p.addLine(to: CGPoint(x: w, y: py))
                        }
                        .stroke(strokeColor.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                        // Secondary data dot (when dual-line)
                        if let sec = secondaryValues, idx < sec.count {
                            let py2 = yPos(for: sec[idx], cap: cap, height: h)
                            Circle()
                                .fill(Color.white)
                                .frame(width: 9, height: 9)
                                .overlay(Circle().fill(secondaryColor).frame(width: 5.5, height: 5.5))
                                .shadow(color: secondaryColor.opacity(0.35), radius: 2)
                                .position(x: px, y: py2)
                        }

                        // Primary data dot
                        Circle()
                            .fill(Color.white)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().fill(strokeColor).frame(width: 6, height: 6))
                            .shadow(color: strokeColor.opacity(0.4), radius: 3)
                            .position(x: px, y: py)
                    }
                }
                .clipped()

                // Floating inspection tooltip (unclipped vertically/horizontally, edge-clamped)
                if let idx = hoverIndex {
                    let stepX = w / CGFloat(max(1, values.count - 1))
                    let px = CGFloat(idx) * stepX
                    let py = yPos(for: values[idx], cap: cap, height: h)
                    let isCompact = h < 74
                    let hasSecondary = (secondaryValues != nil && idx < (secondaryValues?.count ?? 0))
                    let estW: CGFloat = isCompact ? 96 : (hasSecondary ? 152 : 136)
                    let estH: CGFloat = isCompact ? 24 : (hasSecondary ? 62 : 44)
                    let flipLeft = (px + 12 + estW) > w
                    let tipX: CGFloat = flipLeft ? max(4, px - estW - 10) : min(w - estW - 4, px + 10)
                    let tipY: CGFloat = max(4, min(max(4, h - estH - 4), py - estH * 0.5))

                    hoverTooltip(idx: idx, compact: isCompact)
                        .fixedSize()
                        .offset(x: tipX, y: tipY)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover(coordinateSpace: .local) { phase in
                guard interactive else { return }
                switch phase {
                case .active(let loc):
                    hoverX = loc.x
                case .ended:
                    hoverX = nil
                }
            }
        }
        .frame(height: height)
    }

    private func yPos(for value: Double, cap: Double, height: CGFloat) -> CGFloat {
        let ratio = min(1, max(0, value / cap))
        return height - CGFloat(ratio) * (height - 6) - 3
    }

    private func formattedValue(_ v: Double) -> String {
        if let valueFormatter { return valueFormatter(v) }
        return String(format: "%.1f", v)
    }

    private func timeCaption(for idx: Int) -> String {
        let count = values.count
        if idx < timestamps.count, let lastTs = timestamps.last {
            let ts = timestamps[idx]
            let secAgo = max(0, Int(lastTs.timeIntervalSince(ts).rounded()))
            let hms = WaveformTimeFormatter.hms.string(from: ts)
            return secAgo == 0 ? "\(hms) · 0s" : "\(hms) · -\(secAgo)s"
        }
        let secAgo = max(0, count - 1 - idx)
        return secAgo == 0 ? "0s" : "-\(secAgo)s"
    }

    private func compactTimeCaption(for idx: Int) -> String {
        if idx < timestamps.count, let lastTs = timestamps.last {
            let secAgo = max(0, Int(lastTs.timeIntervalSince(timestamps[idx]).rounded()))
            return secAgo == 0 ? "0s" : "-\(secAgo)s"
        }
        let secAgo = max(0, values.count - 1 - idx)
        return secAgo == 0 ? "0s" : "-\(secAgo)s"
    }

    @ViewBuilder
    private func hoverTooltip(idx: Int, compact: Bool) -> some View {
        let primaryVal = formattedValue(values[idx])
        if compact {
            HStack(spacing: 5) {
                Circle().fill(strokeColor).frame(width: 5.5, height: 5.5)
                Text(verbatim: compactTimeCaption(for: idx))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)
                Text(verbatim: primaryVal)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(PulseTheme.textPrimary)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 3.5)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.96)))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.10), radius: 5, y: 2)
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: timeCaption(for: idx))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundColor(PulseTheme.textMuted)

                HStack(spacing: 5) {
                    Circle().fill(strokeColor).frame(width: 6, height: 6)
                    if let primaryLabel, !primaryLabel.isEmpty {
                        Text(primaryLabel)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(PulseTheme.textSecondary)
                    }
                    Text(verbatim: primaryVal)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(PulseTheme.textPrimary)
                }

                if let sec = secondaryValues, idx < sec.count {
                    HStack(spacing: 5) {
                        Circle().fill(secondaryColor).frame(width: 6, height: 6)
                        if let secondaryLabel, !secondaryLabel.isEmpty {
                            Text(secondaryLabel)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                        Text(verbatim: formattedValue(sec[idx]))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(PulseTheme.textPrimary)
                    }
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.96)))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.12), radius: 6, y: 2)
        }
    }

    private func linePath(for series: [Double], cap: Double, width: CGFloat, height: CGFloat) -> Path {
        var path = Path()
        let count = series.count
        guard count >= 2 else { return path }
        let stepX = width / CGFloat(max(1, count - 1))
        for i in 0..<count {
            let x = CGFloat(i) * stepX
            let y = yPos(for: series[i], cap: cap, height: height)
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return path
    }

    private func areaPath(for series: [Double], cap: Double, width: CGFloat, height: CGFloat) -> Path {
        var path = linePath(for: series, cap: cap, width: width, height: height)
        guard series.count >= 2 else { return path }
        path.addLine(to: CGPoint(x: width, y: height))
        path.addLine(to: CGPoint(x: 0, y: height))
        path.closeSubpath()
        return path
    }
}

// MARK: - Small Reusable Pills

struct BadgePill: View {
    let text: String
    let fg: Color
    let bg: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(fg)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(Capsule().fill(bg))
    }
}

struct PrimaryGreenButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = PulseTheme.primary
    var disabled: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: .semibold))
            }
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .foregroundColor(.white)
        .padding(.horizontal, 15)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(disabled ? tint.opacity(0.42) : (isHovered ? tint.opacity(0.88) : tint))
        )
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onHover { isHovered = !disabled && $0 }
        .onTapGesture {
            if !disabled { action() }
        }
        .opacity(disabled ? 0.72 : 1.0)
    }
}

struct SecondaryOutlineButton: View {
    let title: String
    var icon: String? = nil
    var disabled: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
            }
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .foregroundColor(disabled ? PulseTheme.textMuted : PulseTheme.textPrimary)
        .padding(.horizontal, 13)
        .padding(.vertical, 7.5)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isHovered ? PulseTheme.canvasBg : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onHover { isHovered = !disabled && $0 }
        .onTapGesture {
            if !disabled { action() }
        }
    }
}

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(PulseTheme.primary)
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(PulseTheme.textPrimary)
            Text(subtitle)
                .font(.system(size: 12.5))
                .foregroundColor(PulseTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
    }
}

struct PopSegmentedOption<Value: Hashable>: Identifiable {
    let value: Value
    let label: String
    var id: Value { value }
}

private struct PopSegmentedItemView: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Text(label)
            .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
            .foregroundStyle(isSelected ? Color.white : (isHovered ? PulseTheme.textPrimary : PulseTheme.textSecondary))
            .transaction { $0.animation = nil }
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 12)
            .frame(height: 26)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(
                        isSelected
                            ? PulseTheme.primary
                            : (isHovered ? Color.white.opacity(0.92) : Color.clear)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .onHover { isHovered = $0 }
            .onTapGesture(perform: action)
    }
}

/// Unified emerald segmented pill control without macOS native blue focus ring or label indent.
struct PopSegmentedControl<Value: Hashable>: View {
    let options: [PopSegmentedOption<Value>]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options) { option in
                PopSegmentedItemView(
                    label: option.label,
                    isSelected: selection == option.value
                ) {
                    selection = option.value
                }
            }
        }
        .padding(3)
        .frame(height: 32)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(PulseTheme.canvasBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
        .fixedSize(horizontal: true, vertical: false)
    }
}

/// Crisp custom SwiftUI rotating arc spinner (replaces dull grey AppKit ProgressView inside pills).
struct PopTabSpinner: View {
    let color: Color
    let trackColor: Color
    var size: CGFloat = 12
    @State private var spinning = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: 1.8)
            Circle()
                .trim(from: 0, to: 0.68)
                .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                .rotationEffect(.degrees(spinning ? 360 : 0))
                .animation(.linear(duration: 0.8).repeatForever(autoreverses: false), value: spinning)
        }
        .frame(width: size, height: size)
        .onAppear { spinning = true }
    }
}

/// Polished hub top-bar tab pill with explicit per-element styling (no macOS 27 text color desync),
/// crisp active emerald state, and clear non-blocking background-scanning indicator.
struct PopHubTabPill: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let isBusy: Bool
    let badgeText: String?
    var badgeIsAlert: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        let iconColor: Color = isSelected
            ? .white
            : (isBusy ? PulseTheme.primary : (isHovered ? PulseTheme.textPrimary : PulseTheme.textSecondary))
        let titleColor: Color = isSelected
            ? .white
            : (isHovered ? PulseTheme.textPrimary : PulseTheme.textPrimary.opacity(0.80))
        let pillBg: Color = isSelected
            ? PulseTheme.primary
            : (isHovered ? Color.white : (isBusy ? PulseTheme.primaryTint.opacity(0.75) : Color.clear))

        HStack(spacing: 5.5) {
            Image(systemName: icon)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(iconColor)
                .transaction { $0.animation = nil }

            Text(title)
                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(titleColor)
                .transaction { $0.animation = nil }
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            if isBusy {
                PopTabSpinner(
                    color: isSelected ? .white : PulseTheme.primary,
                    trackColor: isSelected ? Color.white.opacity(0.30) : PulseTheme.primary.opacity(0.22),
                    size: 11.5
                )
            } else if let badgeText {
                Text(verbatim: badgeText)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        isSelected
                            ? Color.white
                            : (badgeIsAlert ? Color.white : PulseTheme.primaryDark)
                    )
                    .transaction { $0.animation = nil }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule().fill(
                            isSelected
                                ? Color.white.opacity(0.24)
                                : (badgeIsAlert ? PulseTheme.coral : PulseTheme.primaryTint)
                        )
                    )
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 29)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(pillBg)
                .shadow(
                    color: isSelected
                        ? PulseTheme.primary.opacity(0.22)
                        : (isHovered ? Color.black.opacity(0.05) : .clear),
                    radius: 3,
                    y: 1
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { isHovered = $0 }
        .onTapGesture(perform: action)
    }
}

/// Clean 32pt search bar aligned pixel-for-pixel with PopSegmentedControl (no heavy focus bezel).
struct PopSearchField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(PulseTheme.textMuted)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .foregroundColor(PulseTheme.textPrimary)
            if !text.isEmpty {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textMuted)
                    .contentShape(Circle())
                    .onTapGesture { text = "" }
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(PulseTheme.canvasBg.opacity(0.65))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(PulseTheme.cardBorder, lineWidth: 1)
        )
    }
}

// MARK: - Cached macOS Process & App Icon View (shared by Resource Monitor & Detail Windows)

enum ProcessIconCache {
    @MainActor private static let iconCache: NSCache<NSString, NSImage> = {
        let c = NSCache<NSString, NSImage>()
        c.countLimit = 80
        return c
    }()
    @MainActor private static var resolvedAppPathCache: [String: String] = [:]

    /// Extracts the outermost `.app` bundle path from a binary/helper path so Chrome/Electron/App helpers inherit the real app icon.
    static func enclosingAppPath(for executablePath: String) -> String? {
        guard !executablePath.isEmpty else { return nil }
        if let range = executablePath.range(of: ".app/") {
            return String(executablePath[..<range.upperBound].dropLast())
        }
        if executablePath.hasSuffix(".app") {
            return executablePath
        }
        return nil
    }

    @MainActor static func existingAppPath(for executablePath: String) -> String? {
        guard !executablePath.isEmpty else { return nil }
        if let cached = resolvedAppPathCache[executablePath] {
            return cached.isEmpty ? nil : cached
        }
        if resolvedAppPathCache.count > 300 {
            resolvedAppPathCache.removeAll(keepingCapacity: true)
        }
        if let appPath = enclosingAppPath(for: executablePath),
           FileManager.default.fileExists(atPath: appPath) {
            resolvedAppPathCache[executablePath] = appPath
            return appPath
        }
        resolvedAppPathCache[executablePath] = ""
        return nil
    }

    /// Renders a lightweight single-representation 64x64px (32pt @2x) icon instead of caching
    /// multi-megabyte 1024x1024 ICNS representations from NSWorkspace, reducing icon RAM by ~95%.
    @MainActor static func icon(for appPath: String) -> NSImage {
        let key = appPath as NSString
        if let img = iconCache.object(forKey: key) { return img }
        let raw = NSWorkspace.shared.icon(forFile: appPath)
        let targetPt = NSSize(width: 32, height: 32)
        let compact = NSImage(size: targetPt, flipped: false) { rect in
            raw.draw(in: rect, from: .zero, operation: .copy, fraction: 1.0)
            return true
        }
        iconCache.setObject(compact, forKey: key)
        return compact
    }
}

struct ProcessIconView: View {
    let executablePath: String
    let processName: String
    var size: CGFloat = 24

    var body: some View {
        let corner = max(5, size * 0.25)
        if let appPath = ProcessIconCache.existingAppPath(for: executablePath) {
            Image(nsImage: ProcessIconCache.icon(for: appPath))
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        } else {
            let low = processName.lowercased()
            let isCLI = [
                "node", "python", "python3", "ruby", "go", "java", "swift",
                "clang", "zsh", "bash", "sh", "bun", "deno", "docker", "git", "rustc", "cargo"
            ].contains { low.hasPrefix($0) }
            let isSys = executablePath.hasPrefix("/System/") || executablePath.hasPrefix("/usr/") || executablePath.hasPrefix("/sbin/")
            ZStack {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(isCLI ? PulseTheme.tealTint : (isSys ? PulseTheme.blueTint : Color.white))
                    .frame(width: size, height: size)
                    .overlay(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .stroke(PulseTheme.cardBorder, lineWidth: 0.8)
                    )
                Image(systemName: isCLI ? "terminal.fill" : (isSys ? "gearshape.fill" : "app.fill"))
                    .font(.system(size: size * 0.46, weight: .semibold))
                    .foregroundColor(isCLI ? PulseTheme.teal : (isSys ? PulseTheme.blue : PulseTheme.textMuted))
            }
        }
    }
}

// MARK: - Cached App Name & Icon Resolver for Junk/Cache Items

struct JunkItemAppInfo {
    let displayName: String
    let appPath: String
}

@MainActor
enum JunkAppResolver {
    private static var indexBuilt = false
    private static var byBundleID: [String: JunkItemAppInfo] = [:]
    private static var byName: [String: JunkItemAppInfo] = [:]
    private static var byCompactName: [String: JunkItemAppInfo] = [:]
    private static var itemCache: [String: JunkItemAppInfo?] = [:]

    private static let genericNames: Set<String> = [
        "cache", "caches", "data", "tmp", "temp", "logs", "log", "default",
        "gpucache", "code cache", "shadercache", "storage", "files"
    ]

    private static let noisySuffixes: [String] = [
        ".shipit", ".helper", ".updater", ".agent", ".daemon", ".mac",
        "-updater", "_updater", " updater",
        "-shipit", "_shipit",
        "-helper", "_helper", " helper",
        "-desktop-updater", "-desktop",
        "-cache", "_cache", " cache", " caches"
    ]

    static func resolve(name: String, path: String) -> JunkItemAppInfo? {
        if let cached = itemCache[path] {
            return cached
        }
        ensureIndex()

        let candidates = extractCandidates(name: name, path: path)
        var resolved: JunkItemAppInfo? = nil

        for raw in candidates {
            if let hit = matchCandidate(raw) {
                resolved = hit
                break
            }
        }

        itemCache[path] = resolved
        return resolved
    }

    private static func ensureIndex() {
        guard !indexBuilt else { return }
        indexBuilt = true

        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        let roots = [
            "/Applications",
            (home as NSString).appendingPathComponent("Applications"),
            "/System/Applications",
            "/System/Applications/Utilities"
        ]

        for root in roots {
            guard let entries = try? fm.contentsOfDirectory(atPath: root) else { continue }
            for entry in entries {
                let full = (root as NSString).appendingPathComponent(entry)
                if entry.hasSuffix(".app") {
                    indexAppBundle(at: full)
                } else {
                    // One level deep for folders like /Applications/Utilities or /Applications/Setapp
                    var isDir: ObjCBool = false
                    if fm.fileExists(atPath: full, isDirectory: &isDir), isDir.boolValue,
                       let subEntries = try? fm.contentsOfDirectory(atPath: full) {
                        for sub in subEntries where sub.hasSuffix(".app") {
                            indexAppBundle(at: (full as NSString).appendingPathComponent(sub))
                        }
                    }
                }
            }
        }
    }

    private static func indexAppBundle(at appPath: String) {
        let url = URL(fileURLWithPath: appPath)
        let bundle = Bundle(url: url)
        let displayName = cleanAppDisplayName(for: appPath, bundle: bundle)
        let info = JunkItemAppInfo(displayName: displayName, appPath: appPath)

        if let bid = bundle?.bundleIdentifier?.lowercased(), !bid.isEmpty, byBundleID[bid] == nil {
            byBundleID[bid] = info
        }

        let rawFileName = url.deletingPathExtension().lastPathComponent
        let bundleName = bundle?.infoDictionary?["CFBundleName"] as? String
        let bundleDisplayName = bundle?.infoDictionary?["CFBundleDisplayName"] as? String
        let allNames = [displayName, rawFileName, bundleName, bundleDisplayName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for n in allNames {
            let low = n.lowercased()
            if byName[low] == nil {
                byName[low] = info
            }
            let compact = compactKey(low)
            if compact.count >= 3, byCompactName[compact] == nil {
                byCompactName[compact] = info
            }
        }
    }

    private static func cleanAppDisplayName(for appPath: String, bundle: Bundle?) -> String {
        let fmName = FileManager.default.displayName(atPath: appPath)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !fmName.isEmpty {
            if fmName.lowercased().hasSuffix(".app") {
                return String(fmName.dropLast(4))
            }
            return fmName
        }
        if let localized = bundle?.localizedInfoDictionary?["CFBundleDisplayName"] as? String, !localized.isEmpty {
            return localized
        }
        if let display = bundle?.infoDictionary?["CFBundleDisplayName"] as? String, !display.isEmpty {
            return display
        }
        if let name = bundle?.infoDictionary?["CFBundleName"] as? String, !name.isEmpty {
            return name
        }
        return URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
    }

    private static func extractCandidates(name: String, path: String) -> [String] {
        var result: [String] = []
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && !genericNames.contains(trimmed.lowercased()) {
            result.append(trimmed)
        }

        let components = (path as NSString).pathComponents
        let parentMarkers = ["Caches", "Containers", "Group Containers", "Application Support", "Logs", "HTTPStorages", "Saved Application State"]
        for (idx, comp) in components.enumerated() where parentMarkers.contains(comp) {
            if idx + 1 < components.count {
                let candidate = components[idx + 1]
                if !candidate.isEmpty && !genericNames.contains(candidate.lowercased()) && !result.contains(candidate) {
                    result.append(candidate)
                }
            }
        }
        return result
    }

    private static func matchCandidate(_ raw: String) -> JunkItemAppInfo? {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("@") {
            cleaned = String(cleaned.dropFirst())
        }
        if cleaned.lowercased().hasSuffix(".savedstate") {
            cleaned = String(cleaned.dropLast(".savedstate".count))
        }

        // 1. Direct & variant Bundle ID lookup (handles group.*, TEAMID.*, *.ShipIt, parent bundle ID)
        for bid in bundleIDVariants(for: cleaned) {
            if let hit = byBundleID[bid] {
                return hit
            }
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bid) {
                let info = JunkItemAppInfo(
                    displayName: cleanAppDisplayName(for: url.path, bundle: Bundle(url: url)),
                    appPath: url.path
                )
                byBundleID[bid] = info
                return info
            }
        }

        // 2. Direct app display name / filename lookup (with noisy updater/helper suffixes stripped)
        for nameVar in nameVariants(for: cleaned) {
            if let hit = byName[nameVar] {
                return hit
            }
            let compact = compactKey(nameVar)
            if compact.count >= 3, let hit = byCompactName[compact] {
                return hit
            }
        }

        // 3. Fallback: last segment of reverse-DNS bundle ID (e.g. com.vendor.roxybrowser -> roxybrowser)
        let dotParts = cleaned.split(separator: ".").map(String.init)
        if dotParts.count >= 3, let last = dotParts.last {
            for nameVar in nameVariants(for: last) where nameVar.count >= 4 {
                if let hit = byName[nameVar] {
                    return hit
                }
                let compact = compactKey(nameVar)
                if compact.count >= 4, let hit = byCompactName[compact] {
                    return hit
                }
            }
        }

        return nil
    }

    private static func bundleIDVariants(for raw: String) -> [String] {
        guard raw.contains(".") else { return [] }
        var base = raw.lowercased()
        var list: [String] = []
        func push(_ s: String) {
            guard s.contains("."), !list.contains(s) else { return }
            list.append(s)
        }

        push(base)
        if base.hasPrefix("group.") {
            base = String(base.dropFirst("group.".count))
            push(base)
        }
        // Strip 10-character Apple Team ID prefix like "UBF8T346G9.com.microsoft.teams"
        let parts = base.split(separator: ".", maxSplits: 1).map(String.init)
        if parts.count == 2, parts[0].count == 10, parts[0].allSatisfy({ $0.isLetter || $0.isNumber }) {
            base = parts[1]
            push(base)
        }

        // Strip trailing helper/shipit/updater suffixes
        var stripped = base
        for suffix in [".shipit", ".helper", ".updater", ".agent", ".daemon", ".mac"] {
            if stripped.hasSuffix(suffix) {
                stripped = String(stripped.dropLast(suffix.count))
                push(stripped)
            }
        }

        // Walk 1 parent level for sub-helper bundle IDs (e.g. com.foo.bar.renderer -> com.foo.bar)
        let segs = stripped.split(separator: ".")
        if segs.count >= 4 {
            push(segs.dropLast().joined(separator: "."))
        }
        return list
    }

    private static func nameVariants(for raw: String) -> [String] {
        let low = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !low.isEmpty else { return [] }
        var list: [String] = [low]
        var cur = low
        var changed = true
        while changed {
            changed = false
            for suffix in noisySuffixes where cur.hasSuffix(suffix) && cur.count > suffix.count + 1 {
                cur = String(cur.dropLast(suffix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                if !cur.isEmpty && !list.contains(cur) {
                    list.append(cur)
                }
                changed = true
            }
        }
        return list
    }

    private static func compactKey(_ s: String) -> String {
        String(s.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) })
    }
}
