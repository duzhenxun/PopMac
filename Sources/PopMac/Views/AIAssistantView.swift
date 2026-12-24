import SwiftUI

// MARK: - Compact "能不能删 [AI]" Pill Button (matches user's reference screenshot)

struct AskAIPillButton: View {
    var title: String = L10n.t("ai.canDelete")
    var tooltip: String? = nil
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Group {
            if title.isEmpty {
                Text("AI")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(isHovered ? PulseTheme.coral.opacity(0.86) : PulseTheme.coral)
                    )
            } else {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(PulseTheme.coral)
                        .lineLimit(1)
                    Text("AI")
                        .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 4.5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(PulseTheme.coral))
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(PulseTheme.coralTint.opacity(isHovered ? 0.95 : 0.65))
                )
                .overlay(
                    Capsule()
                        .stroke(PulseTheme.coral.opacity(0.32), lineWidth: 1)
                )
            }
        }
        .contentShape(Capsule())
        .onHover { isHovered = $0 }
        .onTapGesture { action() }
        .help(tooltip ?? (title.isEmpty ? L10n.t("ai.canDisable") : title))
    }
}

// MARK: - Shared AI Batch Analyze Button, Smart Category Filter Bar & Inline Row Annotation

struct AIBatchAnalyzeButton: View {
    let isAnalyzing: Bool
    let hasResult: Bool
    var disabled: Bool = false
    let action: () -> Void
    @State private var isHovered = false

    private var isDisabled: Bool { disabled || isAnalyzing }

    var body: some View {
        HStack(spacing: 6) {
            if isAnalyzing {
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.8)
                    .tint(.white)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: 12.5, weight: .bold))
            }
            Text(isAnalyzing ? L10n.t("ai.batchAnalyzing") : (hasResult ? L10n.t("ai.batchReanalyze") : L10n.t("ai.batchAnalyze")))
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .foregroundColor(.white)
        .padding(.horizontal, 15)
        .padding(.vertical, 8.5)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isDisabled
                            ? [PulseTheme.purple.opacity(0.45), PulseTheme.coral.opacity(0.45)]
                            : (isHovered
                                ? [PulseTheme.purple.opacity(0.9), PulseTheme.coral.opacity(0.9)]
                                : [PulseTheme.purple, PulseTheme.coral]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .shadow(color: PulseTheme.purple.opacity(isDisabled ? 0 : 0.22), radius: 6, y: 2)
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onHover { isHovered = !isDisabled && $0 }
        .onTapGesture {
            if !isDisabled { action() }
        }
    }
}

struct AICategoryFilterBar: View {
    let annotations: [String: AIBatchAnnotation]
    let itemIDs: [String]
    let usedLLM: Bool
    var context: AIBatchDisplayContext = .service
    @Binding var selectedCategory: AIItemCategory?

    private var counts: [AIItemCategory: Int] {
        var map: [AIItemCategory: Int] = [:]
        for id in itemIDs {
            if let cat = annotations[id]?.category {
                map[cat, default: 0] += 1
            }
        }
        return map
    }

    private var totalAnnotated: Int {
        counts.values.reduce(0, +)
    }

    var body: some View {
        if totalAnnotated > 0 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    // Source badge
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10, weight: .bold))
                        Text(usedLLM ? L10n.t("ai.batchSourceLLM") : L10n.t("ai.batchSourceLocal"))
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundColor(PulseTheme.purple)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(PulseTheme.purpleTint))

                    // All categories pill
                    categoryPill(
                        title: L10n.t("ai.cat.all"),
                        icon: nil,
                        count: totalAnnotated,
                        active: selectedCategory == nil,
                        fg: PulseTheme.primaryDark,
                        bg: PulseTheme.primaryTint,
                        activeBg: PulseTheme.primary
                    ) {
                        selectedCategory = nil
                    }

                    ForEach(AIItemCategory.orderedCases(for: context)) { cat in
                        let c = counts[cat] ?? 0
                        if c > 0 {
                            categoryPill(
                                title: cat.localizedTitle(for: context),
                                icon: cat.systemImage(for: context),
                                count: c,
                                active: selectedCategory == cat,
                                fg: cat.color(for: context),
                                bg: cat.bg(for: context),
                                activeBg: cat.color(for: context)
                            ) {
                                selectedCategory = (selectedCategory == cat) ? nil : cat
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func categoryPill(
        title: String,
        icon: String?,
        count: Int,
        active: Bool,
        fg: Color,
        bg: Color,
        activeBg: Color,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(title)
                .font(.system(size: 11.5, weight: active ? .bold : .medium))
                .lineLimit(1)
            Text(verbatim: "\(count)")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(
                    Capsule().fill(active ? Color.white.opacity(0.24) : Color.black.opacity(0.06))
                )
        }
        .fixedSize(horizontal: true, vertical: false)
        .foregroundColor(active ? .white : fg)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(active ? activeBg : bg))
        .overlay(Capsule().stroke(active ? Color.clear : fg.opacity(0.22), lineWidth: 1))
        .contentShape(Capsule())
        .onTapGesture(perform: action)
    }
}

struct AIInlineAnnotationBadge: View {
    let annotation: AIBatchAnnotation
    var context: AIBatchDisplayContext = .service

    private var catColor: Color { annotation.category.color(for: context) }
    private var catBg: Color { annotation.category.bg(for: context) }

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            HStack(spacing: 3) {
                Image(systemName: annotation.category.systemImage(for: context))
                    .font(.system(size: 9.5, weight: .bold))
                Text(annotation.category.localizedTitle(for: context))
                    .font(.system(size: 10, weight: .bold))
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .foregroundColor(catColor)
            .padding(.horizontal, 6.5)
            .padding(.vertical, 2)
            .background(Capsule().fill(catBg))

            Text(verbatim: annotation.advice.isEmpty ? annotation.summary : "\(annotation.summary) · \(annotation.advice)")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(PulseTheme.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(catBg.opacity(0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(catColor.opacity(0.18), lineWidth: 0.8)
        )
    }
}

// MARK: - Dedicated "AI 助手" Sidebar Page

struct AIAssistantView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var draftText: String = ""

    private var quickPrompts: [String] {
        [
            L10n.t("cleaner.heroSub"),
            "\(L10n.t("res.cpu")) / \(L10n.t("res.memory")) / \(L10n.t("res.diskCardTitle"))?",
            L10n.t("risk.heroSub"),
            "~/Library/Caches & Xcode DerivedData — \(L10n.t("ai.sheet.deleteTitle"))"
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 10) {
                Text(L10n.t("nav.aiAssistant"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                if viewModel.aiConfig.provider == .popmacCloud, let acc = viewModel.cloudAccount {
                    Button {
                        viewModel.showAIConfigSheet = true
                    } label: {
                        if acc.isLifetimeMember {
                            BadgePill(
                                text: "PopMac Cloud · \(L10n.t("cloud.memberBadge"))",
                                fg: PulseTheme.primaryDark,
                                bg: PulseTheme.primaryTint
                            )
                        } else {
                            BadgePill(
                                text: "PopMac Cloud · \(acc.trialRemaining)",
                                fg: acc.trialRemaining > 0 ? PulseTheme.primaryDark : PulseTheme.coral,
                                bg: acc.trialRemaining > 0 ? PulseTheme.primaryTint : PulseTheme.coralTint
                            )
                        }
                    }
                    .buttonStyle(.plain)
                } else if viewModel.aiConfig.isReadyForRemoteCall {
                    BadgePill(
                        text: "\(viewModel.aiConfig.provider.rawValue) · \(viewModel.aiConfig.model)",
                        fg: PulseTheme.primaryDark,
                        bg: PulseTheme.primaryTint
                    )
                } else {
                    Button {
                        viewModel.showAIConfigSheet = true
                    } label: {
                        BadgePill(
                            text: L10n.t("ai.notConfigured"),
                            fg: PulseTheme.amber,
                            bg: PulseTheme.amberTint
                        )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                SecondaryOutlineButton(
                    title: L10n.t("ai.configModel"),
                    icon: "slider.horizontal.3"
                ) {
                    viewModel.showAIConfigSheet = true
                }

                SecondaryOutlineButton(title: L10n.t("ai.clearChat"), icon: "trash", disabled: viewModel.aiMessages.isEmpty) {
                    viewModel.clearAIChat()
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            // Context Strip
            HStack(spacing: 10) {
                Label(L10n.t("ai.contextAttached"), systemImage: "sparkles")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(PulseTheme.primaryDark)
                    .fixedSize(horizontal: true, vertical: false)
                Text("\(ByteFormatter.string(viewModel.totalJunkFoundBytes)) · SSD \(ByteFormatter.string(viewModel.telemetry.diskAvailableBytes)) · Ports \(viewModel.listeningPortCount) · Risks \(viewModel.highRiskCount)")
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 8)
                Text(L10n.t("ai.metadataOnly"))
                    .font(.system(size: 11))
                    .foregroundColor(PulseTheme.textMuted)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 9)
            .background(PulseTheme.primaryTint.opacity(0.55))
            .overlay(Divider(), alignment: .bottom)

            // Chat History (strictly constrained to viewport width so bubbles never overflow horizontally)
            GeometryReader { geo in
                let contentWidth = max(320, geo.size.width - 44)
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 14) {
                            if viewModel.aiMessages.isEmpty {
                                welcomePanel
                            } else {
                                ForEach(viewModel.aiMessages) { msg in
                                    chatBubble(msg, maxBubbleWidth: contentWidth)
                                        .id(msg.id)
                                }
                                if viewModel.isAIChatLoading {
                                    HStack {
                                        HStack(spacing: 8) {
                                            ProgressView().controlSize(.small)
                                            Text(L10n.t("ai.thinking"))
                                                .font(.system(size: 12.5))
                                                .foregroundColor(PulseTheme.textSecondary)
                                        }
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(PulseTheme.cardBorder, lineWidth: 1))
                                        Spacer()
                                    }
                                    .id("loading")
                                }
                            }
                        }
                        .frame(width: contentWidth)
                        .padding(22)
                    }
                    .onChange(of: viewModel.aiMessages.count) { _ in
                        if let last = viewModel.aiMessages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
            }

            // Input Bar
            HStack(spacing: 10) {
                TextField(L10n.t("ai.inputPlaceholder"), text: $draftText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(PulseTheme.canvasBg))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    .onSubmit { submitDraft() }

                PrimaryGreenButton(
                    title: L10n.t("ai.send"),
                    icon: "paperplane.fill",
                    disabled: draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isAIChatLoading
                ) {
                    submitDraft()
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .top)
        }
    }

    private var welcomePanel: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(PulseTheme.primaryTint)
                    .frame(width: 64, height: 64)
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(PulseTheme.primary)
            }
            .padding(.top, 16)

            VStack(spacing: 6) {
                Text("PopMac AI Advisor")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.t("ai.welcomeSub"))
                    .font(.system(size: 13))
                    .foregroundColor(PulseTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 520)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(quickPrompts, id: \.self) { prompt in
                    Button {
                        Task { await viewModel.sendAIChatMessage(prompt) }
                    } label: {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "sparkle")
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.primary)
                                .padding(.top, 2)
                            Text(prompt)
                                .font(.system(size: 12.5))
                                .foregroundColor(PulseTheme.textPrimary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(PulseTheme.cardBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: 680)
        }
    }

    private func chatBubble(_ msg: AIChatMessage, maxBubbleWidth: CGFloat) -> some View {
        HStack(alignment: .top) {
            if msg.isUser {
                Spacer(minLength: 48)
                Text(msg.content)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(PulseTheme.primary)
                    )
                    .frame(maxWidth: min(maxBubbleWidth * 0.72, 560), alignment: .trailing)
            } else {
                MarkdownMessageView(markdown: msg.content)
                    .textSelection(.enabled)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(PulseTheme.cardBorder, lineWidth: 1)
                    )
                    .frame(maxWidth: min(maxBubbleWidth * 0.92, 820), alignment: .leading)
                Spacer(minLength: 24)
            }
        }
        .frame(width: maxBubbleWidth)
    }

    private func submitDraft() {
        let text = draftText
        draftText = ""
        Task { await viewModel.sendAIChatMessage(text) }
    }
}

// MARK: - "能不能删 [AI]" Instant Analysis Sheet

struct AIAskSheet: View {
    @ObservedObject var viewModel: AppViewModel
    let target: AIAskTarget
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.coralTint)
                        .frame(width: 36, height: 36)
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(PulseTheme.coral)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(target.kind.sheetTitle)
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Text(target.title + (target.sizeBytes.map { " · \(ByteFormatter.string($0))" } ?? ""))
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                }
                Spacer()
                Button(L10n.t("common.close")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(16)
            .background(Color.white)
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let path = target.path, !path.isEmpty {
                        HStack {
                            Image(systemName: "folder.fill")
                                .foregroundColor(PulseTheme.textMuted)
                            Text(path)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundColor(PulseTheme.textSecondary)
                                .textSelection(.enabled)
                                .lineLimit(2)
                            Spacer()
                            Button(L10n.t("common.reveal")) {
                                PermissionService.revealInFinder(path)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(PulseTheme.blue)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg))
                    }

                    if viewModel.isAIAskLoading {
                        HStack(spacing: 10) {
                            ProgressView().controlSize(.small)
                            Text(L10n.t("ai.analyzingItem"))
                                .font(.system(size: 13))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                    } else if let ans = viewModel.aiAskAnswer {
                        // Verdict Banner
                        let (fg, bg, icon) = verdictStyle(ans.verdict)
                        HStack(spacing: 10) {
                            Image(systemName: icon)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(fg)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(L10n.t("ai.verdict.prefix"))\(target.kind.verdictLabel(for: ans.verdict))")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(fg)
                                Text("\(L10n.t("ai.sourcePrefix"))\(ans.modelLabel)")
                                    .font(.system(size: 11))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            Spacer()
                            if !ans.isFromRemoteAI {
                                Button(L10n.t("ai.configRemote")) {
                                    dismiss()
                                    viewModel.showAIConfigSheet = true
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(PulseTheme.primaryDark)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.white))
                            }
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(bg))

                        answerSection(title: L10n.t("ai.sec.purpose"), icon: "info.circle.fill", color: PulseTheme.blue, body: ans.purpose)
                        answerSection(title: target.kind.impactTitle, icon: "exclamationmark.triangle.fill", color: PulseTheme.amber, body: ans.impact)
                        answerSection(title: L10n.t("ai.sec.advice"), icon: "checkmark.shield.fill", color: PulseTheme.primary, body: ans.advice)
                    }
                }
                .padding(18)
            }

            Divider()
            HStack {
                SecondaryOutlineButton(title: L10n.t("ai.configModel"), icon: "slider.horizontal.3") {
                    dismiss()
                    viewModel.showAIConfigSheet = true
                }
                Spacer()
                PrimaryGreenButton(
                    title: L10n.t("ai.continueChat"),
                    icon: "bubble.left.and.bubble.right.fill",
                    disabled: viewModel.isAIAskLoading || viewModel.aiAskAnswer == nil
                ) {
                    viewModel.continueAskInAssistant()
                }
            }
            .padding(14)
            .background(Color.white)
        }
        .frame(width: 580, height: 470)
    }

    private func verdictStyle(_ verdict: AIDeleteVerdict) -> (Color, Color, String) {
        switch verdict {
        case .safeToDelete:
            return (PulseTheme.primaryDark, PulseTheme.primaryTint, "checkmark.circle.fill")
        case .caution:
            return (PulseTheme.amber, PulseTheme.amberTint, "exclamationmark.triangle.fill")
        case .keep:
            return (PulseTheme.coral, PulseTheme.coralTint, "xmark.shield.fill")
        }
    }

    private func answerSection(title: String, icon: String, color: Color, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(color)
            MarkdownMessageView(markdown: body)
                .textSelection(.enabled)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }
}

// MARK: - Reusable AI Model Configuration Form & Sheet

struct AIConfigFormView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var showAPIKey = false
    @State private var cloudEmailInput = ""
    @State private var cloudOTPInput = ""
    @State private var otpSent = false
    @State private var redeemCodeInput = ""
    @State private var friendRefCodeInput = ""
    @State private var lockedPreviewPreset: AIProviderPreset? = nil

    private var isMember: Bool { viewModel.isLifetimeMember }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1. Always-visible PopMac Account & Membership card
            popMacCloudCard

            Divider()
                .opacity(0.45)

            // 2. Model Provider Dropdown (single clean Menu; custom providers locked to Lifetime Members)
            HStack(spacing: 10) {
                Text(L10n.t("ai.providerLabel"))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(PulseTheme.textPrimary)

                Menu {
                    Button {
                        lockedPreviewPreset = nil
                        viewModel.aiConfig.provider = .popmacCloud
                        viewModel.aiConfig.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
                        viewModel.aiConfig.model = AIProviderPreset.popmacCloud.defaultModel
                        viewModel.aiConfig.apiKey = PopMacCloudKeychain.loadToken() ?? ""
                        viewModel.aiTestResultText = nil
                    } label: {
                        HStack {
                            Text(L10n.t("cloud.providerOfficial"))
                            if viewModel.aiConfig.provider == .popmacCloud {
                                Image(systemName: "checkmark")
                            }
                        }
                    }

                    Divider()

                    ForEach(AIProviderPreset.allCases.filter { $0 != .popmacCloud }) { preset in
                        Button {
                            if isMember {
                                lockedPreviewPreset = nil
                                viewModel.aiConfig.provider = preset
                                viewModel.aiConfig.baseURL = preset.defaultBaseURL
                                viewModel.aiConfig.model = preset.defaultModel
                                viewModel.aiTestResultText = nil
                            } else {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    lockedPreviewPreset = preset
                                }
                            }
                        } label: {
                            HStack {
                                Text(isMember ? preset.localizedName : "\(preset.localizedName)\(L10n.t("cloud.providerLockedSuffix"))")
                                if isMember && viewModel.aiConfig.provider == preset {
                                    Image(systemName: "checkmark")
                                } else if !isMember {
                                    Image(systemName: "lock.fill")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(
                            viewModel.aiConfig.provider == .popmacCloud
                                ? L10n.t("cloud.providerOfficial")
                                : viewModel.aiConfig.provider.localizedName
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(PulseTheme.textSecondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(PulseTheme.cardBorder, lineWidth: 1))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                if isMember {
                    BadgePill(
                        text: L10n.t("cloud.customUnlockedBadge"),
                        fg: PulseTheme.primaryDark,
                        bg: PulseTheme.primaryTint
                    )
                } else {
                    BadgePill(
                        text: L10n.t("cloud.customLockedBadge"),
                        fg: PulseTheme.textSecondary,
                        bg: PulseTheme.canvasBg
                    )
                }
                Spacer()
            }

            // 3. Locked prompt for non-members OR editable BYOK fields for Lifetime Members
            if !isMember {
                if let preview = lockedPreviewPreset {
                    lockedCustomProviderBanner(for: preview)
                }
            } else if viewModel.aiConfig.provider != .popmacCloud {
                byokFields
            }

            Text(L10n.t("ai.privacyNote"))
                .font(.system(size: 11.5))
                .foregroundColor(PulseTheme.textMuted)
        }
        .onAppear {
            if viewModel.cloudAccount != nil {
                Task { await viewModel.refreshCloudAccount(notifyOnUpgrade: true) }
            }
        }
        .task(id: "\(viewModel.cloudAccount?.email ?? "none")-\(viewModel.isLifetimeMember)") {
            guard viewModel.cloudAccount != nil, !viewModel.isLifetimeMember else { return }
            while !Task.isCancelled && !viewModel.isLifetimeMember && viewModel.cloudAccount != nil {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if Task.isCancelled || viewModel.isLifetimeMember || viewModel.cloudAccount == nil { break }
                await viewModel.refreshCloudAccount(notifyOnUpgrade: true)
            }
        }
        .onChange(of: viewModel.isLifetimeMember) { unlocked in
            if unlocked {
                lockedPreviewPreset = nil
            } else if viewModel.aiConfig.provider != .popmacCloud {
                viewModel.aiConfig.provider = .popmacCloud
                viewModel.aiConfig.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
                viewModel.aiConfig.model = AIProviderPreset.popmacCloud.defaultModel
            }
        }
    }

    private func lockedCustomProviderBanner(for preset: AIProviderPreset) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "lock.circle.fill")
                .font(.system(size: 22))
                .foregroundColor(PulseTheme.primary)
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.fmt("cloud.lockedTitleFmt", preset.localizedName))
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Text(L10n.t("cloud.lockedDesc"))
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textSecondary)
            }
            Spacer()
            PrimaryGreenButton(title: L10n.t("cloud.upgradeBtn"), icon: "crown.fill") {
                viewModel.openCloudPricingPage()
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 11).fill(PulseTheme.canvasBg))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(PulseTheme.primaryBorder.opacity(0.75), lineWidth: 1))
    }

    private var popMacCloudCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let acc = viewModel.cloudAccount {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Image(systemName: acc.isLifetimeMember ? "crown.fill" : "checkmark.seal.fill")
                                .foregroundColor(PulseTheme.primary)
                            Text(acc.email)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                        }
                        Text(
                            acc.isLifetimeMember
                                ? L10n.t("cloud.memberSubtitle")
                                : L10n.t("cloud.trialSubtitle")
                        )
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.textSecondary)
                    }
                    Spacer()
                    if acc.isLifetimeMember {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(L10n.t("cloud.memberBadge"))
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundColor(PulseTheme.primaryDark)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.white.opacity(0.85)))
                            Text(L10n.t("cloud.memberUnlocked"))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                    } else {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(acc.trialRemaining > 0 ? L10n.fmt("cloud.trialLeftFmt", acc.trialRemaining) : L10n.t("cloud.trialExhausted"))
                                .font(.system(size: 18, weight: .heavy, design: .rounded))
                                .foregroundColor(acc.trialRemaining > 0 ? PulseTheme.primaryDark : PulseTheme.coral)
                            Text(acc.trialRemaining > 0 ? L10n.t("cloud.trialLabel") : L10n.t("cloud.needUpgrade"))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                    }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 12).fill(PulseTheme.primaryTint))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(PulseTheme.primaryBorder.opacity(0.6), lineWidth: 1))

                // In-app Activation / Redeem Code input (shown for non-members)
                if !acc.isLifetimeMember {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.t("cloud.redeemTitle"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(PulseTheme.textPrimary)
                        HStack(spacing: 8) {
                            TextField("POPMAC-XXXX-XXXX-XXXX", text: $redeemCodeInput)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 12.5, design: .monospaced))
                            PrimaryGreenButton(
                                title: viewModel.isRedeemingCode ? "..." : L10n.t("cloud.redeemBtn"),
                                icon: "ticket.fill",
                                disabled: viewModel.isRedeemingCode || redeemCodeInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ) {
                                Task {
                                    if await viewModel.redeemCloudCode(redeemCodeInput) {
                                        redeemCodeInput = ""
                                    }
                                }
                            }
                        }
                    }
                }

                // Pre-payment optional friend share code binding (for non-members who haven't bound yet)
                if !acc.isLifetimeMember && acc.canBindReferrer {
                    DisclosureGroup {
                        HStack(spacing: 8) {
                            TextField(L10n.t("share.bindCodePh"), text: $friendRefCodeInput)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 12, design: .monospaced))
                            SecondaryOutlineButton(
                                title: viewModel.isSavingReferral ? "..." : L10n.t("share.bindBtn"),
                                icon: "checkmark.seal",
                                disabled: viewModel.isSavingReferral || friendRefCodeInput.trimmingCharacters(in: .whitespacesAndNewlines).count < 4
                            ) {
                                Task {
                                    if await viewModel.bindFriendReferralCode(friendRefCodeInput) {
                                        friendRefCodeInput = ""
                                    }
                                }
                            }
                        }
                        .padding(.top, 6)
                    } label: {
                        Label(L10n.t("share.prePayBindTitle"), systemImage: "gift.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(PulseTheme.primaryDark)
                    }
                }

                HStack(spacing: 10) {
                    if !acc.isLifetimeMember {
                        PrimaryGreenButton(title: L10n.t("cloud.upgradeBtn"), icon: "crown.fill") {
                            viewModel.openCloudPricingPage()
                        }
                        HStack(spacing: 5) {
                            if viewModel.isSyncingMembership {
                                ProgressView().controlSize(.mini)
                            } else {
                                Circle()
                                    .fill(PulseTheme.primary)
                                    .frame(width: 6, height: 6)
                            }
                            Text(L10n.t("cloud.autoSyncWatching"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                    } else {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11.5))
                                .foregroundColor(PulseTheme.primary)
                            Text(L10n.t("cloud.autoSynced"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                    }
                    Spacer()
                    Button(L10n.t("cloud.signOut")) {
                        viewModel.signOutCloudAccount()
                        otpSent = false
                        cloudOTPInput = ""
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(PulseTheme.coral)
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundColor(PulseTheme.primary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("cloud.loginTitle"))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Text(L10n.t("cloud.loginDesc"))
                                .font(.system(size: 11.5))
                                .foregroundColor(PulseTheme.textSecondary)
                        }
                    }

                    if viewModel.isWaitingBrowserLogin {
                        HStack(spacing: 10) {
                            ProgressView().controlSize(.small)
                            Text(L10n.t("cloud.waitingBrowser"))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(PulseTheme.primaryDark)
                            Spacer()
                            SecondaryOutlineButton(title: L10n.t("cloud.reopenBrowser"), icon: "safari") {
                                viewModel.reopenBrowserAuthPage()
                            }
                            Button(L10n.t("common.cancel")) {
                                viewModel.cancelBrowserCloudLogin()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 12))
                            .foregroundColor(PulseTheme.textSecondary)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(PulseTheme.primaryTint))
                    } else {
                        HStack(spacing: 10) {
                            PrimaryGreenButton(
                                title: viewModel.isCloudAuthBusy ? L10n.t("cloud.openingBrowser") : L10n.t("cloud.webLoginBtn"),
                                icon: "arrow.up.right.square.fill",
                                disabled: viewModel.isCloudAuthBusy
                            ) {
                                Task { await viewModel.startBrowserCloudLogin() }
                            }
                            SecondaryOutlineButton(title: L10n.t("cloud.viewPricingBtn"), icon: "safari") {
                                viewModel.openCloudPricingPage()
                            }
                        }
                    }

                    if let msg = viewModel.cloudStatusMessage, !msg.isEmpty {
                        Text(msg)
                            .font(.system(size: 11.5))
                            .foregroundColor(PulseTheme.primaryDark)
                    }

                    DisclosureGroup(L10n.t("cloud.altEmailDisclosure")) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                TextField("you@example.com", text: $cloudEmailInput)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 12.5))
                                SecondaryOutlineButton(
                                    title: viewModel.isCloudAuthBusy ? "..." : (otpSent ? L10n.t("cloud.resendCode") : L10n.t("cloud.sendCode")),
                                    icon: "envelope.fill",
                                    disabled: viewModel.isCloudAuthBusy || cloudEmailInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ) {
                                    Task {
                                        if await viewModel.sendCloudOTP(email: cloudEmailInput) {
                                            otpSent = true
                                        }
                                    }
                                }
                            }

                            if otpSent {
                                HStack(spacing: 8) {
                                    TextField(L10n.t("cloud.codePlaceholder"), text: $cloudOTPInput)
                                        .textFieldStyle(.roundedBorder)
                                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                    PrimaryGreenButton(
                                        title: viewModel.isCloudAuthBusy ? "..." : L10n.t("cloud.verifyLogin"),
                                        icon: "checkmark.circle.fill",
                                        disabled: viewModel.isCloudAuthBusy || cloudOTPInput.trimmingCharacters(in: .whitespacesAndNewlines).count < 6
                                    ) {
                                        Task {
                                            if await viewModel.verifyCloudOTP(email: cloudEmailInput, code: cloudOTPInput) {
                                                cloudOTPInput = ""
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(PulseTheme.textSecondary)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 12).fill(PulseTheme.canvasBg))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(PulseTheme.cardBorder, lineWidth: 1))
            }
        }
    }

    private var byokFields: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Base URL
            VStack(alignment: .leading, spacing: 5) {
                Text(L10n.t("ai.baseURLLabel"))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(PulseTheme.textPrimary)
                TextField("https://api.deepseek.com/v1", text: $viewModel.aiConfig.baseURL)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12.5, design: .monospaced))
            }

            // API Key
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("API Key")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                    if !viewModel.aiConfig.provider.requiresAPIKey {
                        BadgePill(text: L10n.t("ai.noKeyOllama"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                    }
                    Spacer()
                    Button(showAPIKey ? L10n.t("ai.hide") : L10n.t("ai.show")) { showAPIKey.toggle() }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundColor(PulseTheme.blue)
                }
                if showAPIKey {
                    TextField("sk-...", text: $viewModel.aiConfig.apiKey)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12.5, design: .monospaced))
                } else {
                    SecureField(viewModel.aiConfig.provider.requiresAPIKey ? L10n.t("ai.keyPlaceholder") : "Optional", text: $viewModel.aiConfig.apiKey)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12.5, design: .monospaced))
                }
            }

            // Model name + Ollama detect
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(L10n.t("ai.modelLabel"))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Spacer()
                    if viewModel.aiConfig.provider == .ollama {
                        Button(L10n.t("ai.detectOllama")) {
                            Task { await viewModel.detectLocalOllamaModels() }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(PulseTheme.primaryDark)
                    }
                }
                TextField("deepseek-chat / qwen-plus / gpt-4o-mini", text: $viewModel.aiConfig.model)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12.5, design: .monospaced))

                if !viewModel.detectedOllamaModels.isEmpty && viewModel.aiConfig.provider == .ollama {
                    HStack(spacing: 6) {
                        ForEach(viewModel.detectedOllamaModels.prefix(6), id: \.self) { m in
                            Button(m) { viewModel.aiConfig.model = m }
                                .buttonStyle(.plain)
                                .font(.system(size: 11, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(viewModel.aiConfig.model == m ? PulseTheme.primaryTint : PulseTheme.canvasBg))
                                .foregroundColor(viewModel.aiConfig.model == m ? PulseTheme.primaryDark : PulseTheme.textSecondary)
                        }
                    }
                }
            }
        }
    }
}

struct AIConfigSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(L10n.t("ai.configModel"), systemImage: "brain.head.profile")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                Button(L10n.t("common.done")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(16)
            .background(Color.white)
            Divider()

            ScrollView {
                AIConfigFormView(viewModel: viewModel)
                    .padding(20)
            }
        }
        .frame(width: 620, height: 460)
    }
}
