import AppKit
import SwiftUI

/// Double-click Startup Item Inspector showing associated App, full ProgramArguments,
/// trigger policies, code signature, pretty-printed plist XML (auto-converting binary plists),
/// AI deep analysis, enable/disable toggle, and safe orphan trash.
struct StartupInspectorSheet: View {
    @ObservedObject var viewModel: AppViewModel
    let initialItem: StartupItem
    let onRequestTrash: (StartupItem) -> Void
    let onClose: () -> Void

    enum Tab: String, CaseIterable, Identifiable {
        case overview
        case xml
        var id: String { rawValue }
    }

    @State private var activeTab: Tab = .overview
    @State private var xmlSource: String = ""
    @State private var xmlWasBinary: Bool = false
    @State private var isLoadingXML: Bool = true

    private var currentItem: StartupItem {
        viewModel.startupItems.first { $0.id == initialItem.id } ?? initialItem
    }

    private var joinedCommand: String {
        let item = currentItem
        if !item.arguments.isEmpty {
            return item.arguments.map { arg in
                arg.contains(" ") ? "\"\(arg)\"" : arg
            }.joined(separator: " ")
        }
        return item.programPath
    }

    var body: some View {
        let item = currentItem
        let isOrphan = StartupManagerService.isSafeOrphanPlist(item)

        VStack(spacing: 0) {
            // 1. Header
            let hasMatchedApp = (item.appName?.isEmpty == false)
            HStack(spacing: 12) {
                if let appPath = item.appPath, !appPath.isEmpty {
                    ProcessIconView(
                        executablePath: appPath,
                        processName: item.effectiveTitle,
                        size: 42
                    )
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(PulseTheme.canvasBg)
                            .frame(width: 42, height: 42)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(PulseTheme.cardBorder, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                            )
                        Image(systemName: "questionmark.app.dashed")
                            .font(.system(size: 19, weight: .medium))
                            .foregroundColor(PulseTheme.textMuted)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(verbatim: hasMatchedApp ? item.effectiveTitle : L10n.t("startup.unknownApp"))
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundColor(hasMatchedApp ? PulseTheme.textPrimary : PulseTheme.textSecondary)
                            .lineLimit(1)

                        if !hasMatchedApp || (item.appName != nil && item.displayName.caseInsensitiveCompare(item.appName!) != .orderedSame) {
                            Text(verbatim: item.displayName)
                                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                .foregroundColor(PulseTheme.textSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(PulseTheme.canvasBg))
                        }

                        BadgePill(
                            text: item.isEnabled ? L10n.t("risk.base.enabled") : L10n.t("risk.base.disabled"),
                            fg: item.isEnabled ? PulseTheme.primaryDark : PulseTheme.textMuted,
                            bg: item.isEnabled ? PulseTheme.primaryTint : PulseTheme.canvasBg
                        )

                        BadgePill(
                            text: item.codeSign.localizedTitle,
                            fg: item.codeSign.color,
                            bg: item.codeSign.bg
                        )

                        if item.isRunning {
                            BadgePill(text: L10n.t("startup.running"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
                        }
                    }

                    Text(verbatim: "Label: \(item.label) · \(item.domain.localizedTitle)")
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 8)

                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(PulseTheme.canvasBg))
                    .contentShape(Circle())
                    .onTapGesture(perform: onClose)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            // 2. Sub-Tabs (Overview & Args / plist XML Source)
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    PopHubTabPill(
                        icon: "list.bullet.rectangle.fill",
                        title: L10n.t("startup.insp.tabOverview"),
                        isSelected: activeTab == .overview,
                        isBusy: false,
                        badgeText: item.arguments.isEmpty ? nil : "\(item.arguments.count)"
                    ) { activeTab = .overview }

                    PopHubTabPill(
                        icon: "doc.plaintext.fill",
                        title: L10n.t("startup.insp.tabXML"),
                        isSelected: activeTab == .xml,
                        isBusy: isLoadingXML && activeTab == .xml,
                        badgeText: xmlWasBinary ? "XML" : nil
                    ) { activeTab = .xml }
                }
                .padding(3.5)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color(red: 0.94, green: 0.96, blue: 0.97)))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

                Spacer()

                if activeTab == .xml && !xmlSource.isEmpty {
                    SecondaryOutlineButton(title: L10n.t("startup.insp.copyXML"), icon: "doc.on.doc") {
                        copyToClipboard(xmlSource)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 12)

            // 3. Content
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch activeTab {
                    case .overview:
                        overviewContent(item: item)
                    case .xml:
                        xmlContent
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 4. Bottom Action Bar
            HStack(spacing: 8) {
                // Ask AI deep explanation with full XML & args
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11.5, weight: .bold))
                    Text(L10n.t("proc.insp.askAI"))
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7.5)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient(colors: [PulseTheme.purple, PulseTheme.blue], startPoint: .leading, endPoint: .trailing))
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .onTapGesture {
                    askAIWithFullContext(item: item)
                }

                SecondaryOutlineButton(title: L10n.t("startup.revealPlist"), icon: "folder") {
                    PermissionService.revealInFinder(item.plistPath)
                }

                if !joinedCommand.isEmpty {
                    SecondaryOutlineButton(title: L10n.t("proc.insp.copyCmd"), icon: "doc.on.doc") {
                        copyToClipboard(joinedCommand)
                    }
                }

                Spacer(minLength: 6)

                let isManageable = StartupManagerService.isManageableThirdPartyPlist(item)
                if isOrphan || isManageable {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(L10n.t("cleaner.detailDeleteOne"))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7.5)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.coral))
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .onTapGesture {
                        onClose()
                        onRequestTrash(item)
                    }
                }

                if isManageable {
                    HStack(spacing: 4) {
                        if !item.domain.isUserEditable {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        Text(item.isEnabled ? L10n.t("startup.insp.disableBtn") : L10n.t("startup.insp.enableBtn"))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(item.isEnabled ? PulseTheme.coral : PulseTheme.primaryDark)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7.5)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(item.isEnabled ? PulseTheme.coralTint : PulseTheme.primaryTint)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .onTapGesture {
                        Task { await viewModel.toggleStartupItem(item) }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.white)
            .overlay(Divider(), alignment: .top)
        }
        .frame(width: 720, height: 580)
        .background(PulseTheme.canvasBg)
        .preferredColorScheme(.light)
        .task {
            await loadPlistXML()
        }
    }

    // MARK: - Overview Tab

    @ViewBuilder
    private func overviewContent(item: StartupItem) -> some View {
        if let ann = viewModel.startupAIAnnotations[item.id] {
            AIInlineAnnotationBadge(annotation: ann)
        }

        // Paths card (Associated App / Program / Plist File)
        VStack(alignment: .leading, spacing: 10) {
            if let appPath = item.appPath, !appPath.isEmpty {
                pathRow(
                    label: L10n.t("startup.insp.linkedApp"),
                    value: "\(item.appName ?? "")  (\(appPath))",
                    rawPath: appPath
                )
                Divider().opacity(0.6)
            }

            if !item.programPath.isEmpty {
                pathRow(
                    label: L10n.t("startup.insp.program"),
                    value: item.programPath,
                    rawPath: item.programPath
                )
                Divider().opacity(0.6)
            }

            pathRow(
                label: L10n.t("startup.insp.plistFile"),
                value: item.plistPath,
                rawPath: item.plistPath
            )
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))

        // ProgramArguments card
        if !item.arguments.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("startup.insp.arguments"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(PulseTheme.textSecondary)
                    Spacer()
                    Text(L10n.t("proc.insp.copyCmd"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(PulseTheme.primaryDark)
                        .contentShape(Rectangle())
                        .onTapGesture { copyToClipboard(joinedCommand) }
                }

                VStack(alignment: .leading, spacing: 5) {
                    ForEach(Array(item.arguments.enumerated()), id: \.offset) { idx, arg in
                        HStack(alignment: .top, spacing: 8) {
                            Text(verbatim: "[\(idx)]")
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(PulseTheme.textMuted)
                                .frame(width: 28, alignment: .trailing)
                            Text(verbatim: arg)
                                .font(.system(size: 11.5, design: .monospaced))
                                .foregroundColor(PulseTheme.textPrimary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PulseTheme.canvasBg))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        }

        // Signature & Trigger Policies card
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(L10n.t("proc.insp.codeSign"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 120, alignment: .leading)
                BadgePill(
                    text: item.signerAuthority ?? item.codeSign.localizedTitle,
                    fg: item.codeSign.color,
                    bg: item.codeSign.bg
                )
                Spacer()
            }

            Divider().opacity(0.55)

            HStack(spacing: 8) {
                Text(L10n.t("startup.insp.strategy"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 120, alignment: .leading)

                if item.runAtLoad {
                    BadgePill(text: L10n.t("startup.insp.runAtLoad"), fg: PulseTheme.blue, bg: PulseTheme.blueTint)
                }
                if item.keepAlive {
                    BadgePill(text: L10n.t("startup.keepAlive"), fg: PulseTheme.purple, bg: PulseTheme.purpleTint)
                }
                BadgePill(text: item.domain.localizedTitle, fg: PulseTheme.textSecondary, bg: PulseTheme.canvasBg)
                Spacer()
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    // MARK: - XML Tab

    @ViewBuilder
    private var xmlContent: some View {
        if isLoadingXML {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(L10n.t("common.scanning"))
                    .font(.system(size: 12.5))
                    .foregroundColor(PulseTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else if xmlSource.isEmpty {
            EmptyStateCard(
                icon: "doc.badge.ellipsis",
                title: L10n.t("startup.insp.tabXML"),
                subtitle: L10n.t("startup.insp.xmlError")
            )
        } else {
            ScrollView(.horizontal, showsIndicators: true) {
                Text(verbatim: xmlSource)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textPrimary)
                    .textSelection(.enabled)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
        }
    }

    // MARK: - Helpers

    private func pathRow(label: String, value: String, rawPath: String) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Text(label)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(PulseTheme.textSecondary)
                .frame(width: 120, alignment: .leading)
            Text(verbatim: value)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundColor(PulseTheme.textPrimary)
                .textSelection(.enabled)
                .lineLimit(2)
                .truncationMode(.middle)
            Spacer(minLength: 4)
            Image(systemName: "doc.on.doc")
                .font(.system(size: 11.5))
                .foregroundColor(PulseTheme.textSecondary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
                .onTapGesture { copyToClipboard(rawPath) }
            if FileManager.default.fileExists(atPath: rawPath) {
                Image(systemName: "folder")
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
                    .onTapGesture { PermissionService.revealInFinder(rawPath) }
            }
        }
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        viewModel.showToast(L10n.t("proc.insp.copied"))
    }

    private func loadPlistXML() async {
        isLoadingXML = true
        let path = currentItem.plistPath
        let loaded = await Task.detached(priority: .userInitiated) { () -> (String, Bool) in
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
                return ("", false)
            }
            // Binary plists start with "bplist" — decode and pretty-print as readable XML
            let isBinary = data.prefix(6) == Data("bplist".utf8)
            if isBinary,
               let obj = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
               let xmlData = try? PropertyListSerialization.data(fromPropertyList: obj, format: .xml, options: 0),
               let xmlStr = String(data: xmlData, encoding: .utf8) {
                return (xmlStr, true)
            }
            if let text = String(data: data, encoding: .utf8) {
                return (text, false)
            }
            return ("", false)
        }.value
        xmlSource = loaded.0
        xmlWasBinary = loaded.1
        isLoadingXML = false
    }

    private func askAIWithFullContext(item: StartupItem) {
        var ctx = [
            "Label=\(item.label)",
            "Domain=\(item.domain.localizedTitle)",
            "Signature=\(item.codeSign.localizedTitle)",
            "Authority=\(item.signerAuthority ?? "None")",
            "RunAtLoad=\(item.runAtLoad)",
            "KeepAlive=\(item.keepAlive)",
            "plist=\(item.plistPath)"
        ]
        if let app = item.appName { ctx.append("App=\(app)") }
        if !joinedCommand.isEmpty { ctx.append("Command=\(joinedCommand)") }
        if !xmlSource.isEmpty {
            ctx.append("XML=\(String(xmlSource.prefix(800)))")
        }
        onClose()
        viewModel.askAI(target: AIAskTarget(
            title: item.effectiveTitle,
            path: item.programPath.isEmpty ? item.plistPath : item.programPath,
            sizeBytes: nil,
            category: "Startup Item (\(item.domain.localizedTitle))",
            extraContext: ctx.joined(separator: ", "),
            kind: .disableStartup
        ))
    }
}
