import AppKit
import SwiftUI

// MARK: - Native AppKit File-URL Drag Source (drops PopMac.app directly into System Settings)

struct DraggableAppIconView: NSViewRepresentable {
    let appURL: URL
    var iconSize: CGFloat = 56
    var onDragStateChanged: ((Bool) -> Void)? = nil
    var onDroppedOutside: (() -> Void)? = nil

    func makeNSView(context: Context) -> DraggableAppIconNSView {
        let view = DraggableAppIconNSView(appURL: appURL, iconSize: iconSize)
        view.onDragStateChanged = onDragStateChanged
        view.onDroppedOutside = onDroppedOutside
        return view
    }

    func updateNSView(_ nsView: DraggableAppIconNSView, context: Context) {
        nsView.appURL = appURL
        nsView.iconSize = iconSize
        nsView.onDragStateChanged = onDragStateChanged
        nsView.onDroppedOutside = onDroppedOutside
        nsView.refreshIcon()
    }
}

final class DraggableAppIconNSView: NSView, NSDraggingSource {
    var appURL: URL
    var iconSize: CGFloat
    var onDragStateChanged: ((Bool) -> Void)?
    var onDroppedOutside: (() -> Void)?

    private let imageView = NSImageView()
    private var mouseDownPoint: NSPoint?
    private var isDraggingNow = false

    init(appURL: URL, iconSize: CGFloat) {
        self.appURL = appURL
        self.iconSize = iconSize
        super.init(frame: NSRect(x: 0, y: 0, width: iconSize, height: iconSize))
        wantsLayer = true
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: iconSize),
            imageView.heightAnchor.constraint(equalToConstant: iconSize)
        ])
        refreshIcon()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func refreshIcon() {
        let icon = NSWorkspace.shared.icon(forFile: appURL.path)
        icon.size = NSSize(width: iconSize, height: iconSize)
        imageView.image = icon
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownPoint = convert(event.locationInWindow, from: nil)
        NSCursor.closedHand.set()
    }

    override func mouseUp(with event: NSEvent) {
        mouseDownPoint = nil
        NSCursor.openHand.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard !isDraggingNow else { return }
        let current = convert(event.locationInWindow, from: nil)
        if let start = mouseDownPoint {
            let dist = hypot(current.x - start.x, current.y - start.y)
            if dist < 2.5 { return }
        }

        // Provide the real PopMac.app file URL so System Settings -> Full Disk Access accepts the drop natively
        let fileURL = appURL.standardizedFileURL as NSURL
        let draggingItem = NSDraggingItem(pasteboardWriter: fileURL)
        let dragImage = NSWorkspace.shared.icon(forFile: appURL.path)
        dragImage.size = NSSize(width: iconSize, height: iconSize)
        draggingItem.setDraggingFrame(bounds, contents: dragImage)

        isDraggingNow = true
        onDragStateChanged?(true)
        beginDraggingSession(with: [draggingItem], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? [.copy, .link, .generic] : .copy
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        isDraggingNow = false
        mouseDownPoint = nil
        NSCursor.openHand.set()
        let droppedOutsideSelf: Bool
        if let winFrame = window?.frame {
            droppedOutsideSelf = !winFrame.contains(screenPoint)
        } else {
            droppedOutsideSelf = true
        }
        onDragStateChanged?(false)
        if droppedOutsideSelf {
            onDroppedOutside?()
        }
    }
}

// MARK: - Looping Interactive Drag Animation Stage

struct FDADragAnimationStage: View {
    let appURL: URL
    let compact: Bool
    var onDroppedOutside: (() -> Void)? = nil
    @State private var phase: Int = 0
    @State private var isUserDragging: Bool = false

    private var appIcon: NSImage {
        NSWorkspace.shared.icon(forFile: appURL.path)
    }

    // phase 0: rest on left | phase 1: glide to right | phase 2: toggle turns ON | phase 3: hold success
    private var ghostMovingRight: Bool { phase == 1 || phase == 2 }
    private var mockToggleOn: Bool { phase == 2 || phase == 3 }
    private var showGhost: Bool { !isUserDragging && (phase == 0 || phase == 1) }

    var body: some View {
        ZStack {
            HStack(spacing: compact ? 10 : 18) {
                // LEFT: Real Interactive Draggable PopMac Icon Card
                VStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(PulseTheme.primaryTint.opacity(isUserDragging ? 0.9 : (phase == 0 ? 0.72 : 0.42)))
                            .frame(width: compact ? 74 : 84, height: compact ? 74 : 84)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(
                                        PulseTheme.primary.opacity(isUserDragging ? 0.95 : 0.65),
                                        style: StrokeStyle(lineWidth: 1.5, dash: [5, 3])
                                    )
                            )
                            .scaleEffect(phase == 0 && !isUserDragging ? 1.04 : 1.0)
                            .animation(.easeInOut(duration: 0.6), value: phase)

                        DraggableAppIconView(
                            appURL: appURL,
                            iconSize: compact ? 50 : 58,
                            onDragStateChanged: { dragging in
                                withAnimation(.easeOut(duration: 0.15)) {
                                    isUserDragging = dragging
                                }
                            },
                            onDroppedOutside: onDroppedOutside
                        )
                        .frame(width: compact ? 54 : 62, height: compact ? 54 : 62)
                    }

                    HStack(spacing: 3) {
                        Image(systemName: "hand.draw.fill")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(L10n.t("fda.dragMe"))
                            .font(.system(size: 10.5, weight: .bold))
                            .lineLimit(1)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(PulseTheme.primary))
                }
                .frame(width: compact ? 92 : 112)

                // CENTER: Flowing animated arrows
                VStack(spacing: 4) {
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { idx in
                            Image(systemName: "chevron.right")
                                .font(.system(size: compact ? 11 : 13, weight: .bold))
                                .foregroundColor(PulseTheme.primary.opacity(arrowOpacity(index: idx)))
                                .animation(.easeInOut(duration: 0.4), value: phase)
                        }
                    }
                    Text("PopMac.app")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundColor(PulseTheme.textMuted)
                        .lineLimit(1)
                }

                // RIGHT: Mini macOS System Settings -> Full Disk Access Mockup
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34)).frame(width: 6, height: 6)
                        Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18)).frame(width: 6, height: 6)
                        Circle().fill(Color(red: 0.16, green: 0.79, blue: 0.25)).frame(width: 6, height: 6)
                        Text(L10n.t("fda.mockSettings"))
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundColor(PulseTheme.textSecondary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }

                    Divider().opacity(0.6)

                    // Mock existing row
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(PulseTheme.canvasBg)
                            .frame(width: 16, height: 16)
                            .overlay(
                                Image(systemName: "terminal.fill")
                                    .font(.system(size: 8.5))
                                    .foregroundColor(PulseTheme.textMuted)
                            )
                        RoundedRectangle(cornerRadius: 3)
                            .fill(PulseTheme.canvasBg)
                            .frame(width: compact ? 52 : 76, height: 7)
                        Spacer(minLength: 0)
                        Capsule()
                            .fill(Color.gray.opacity(0.25))
                            .frame(width: 24, height: 13)
                    }
                    .opacity(0.65)

                    // Drop-zone PopMac row that lights up and toggles ON
                    HStack(spacing: 5) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 16, height: 16)
                            .opacity(mockToggleOn ? 1.0 : 0.28)
                            .scaleEffect(mockToggleOn ? 1.0 : 0.82)

                        Text("PopMac")
                            .font(.system(size: compact ? 10.5 : 11, weight: .bold))
                            .foregroundColor(mockToggleOn ? PulseTheme.textPrimary : PulseTheme.textMuted)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        Spacer(minLength: 2)

                        // Animated macOS Toggle Switch
                        ZStack(alignment: mockToggleOn ? .trailing : .leading) {
                            Capsule()
                                .fill(mockToggleOn ? PulseTheme.primary : Color.gray.opacity(0.28))
                                .frame(width: 24, height: 13)
                            Circle()
                                .fill(Color.white)
                                .shadow(color: .black.opacity(0.16), radius: 1, y: 0.5)
                                .frame(width: 10, height: 10)
                                .padding(1.5)
                        }
                        .animation(.spring(response: 0.35, dampingFraction: 0.72), value: mockToggleOn)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(mockToggleOn ? PulseTheme.primaryTint : PulseTheme.canvasBg.opacity(0.85))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(
                                mockToggleOn ? PulseTheme.primary : PulseTheme.primary.opacity(0.4),
                                style: StrokeStyle(lineWidth: 1, dash: mockToggleOn ? [] : [4, 2.5])
                            )
                    )
                    .animation(.easeInOut(duration: 0.25), value: mockToggleOn)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
                .shadow(color: .black.opacity(0.04), radius: 5, y: 2)
            }
            .padding(compact ? 12 : 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(PulseTheme.heroGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(PulseTheme.primaryBorder.opacity(0.65), lineWidth: 1)
            )

            // Non-interactive animated ghost cursor & icon gliding from left to right
            if showGhost {
                ZStack(alignment: .bottomTrailing) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: compact ? 30 : 34, height: compact ? 30 : 34)
                        .shadow(color: PulseTheme.primary.opacity(0.35), radius: 6, y: 3)
                    Image(systemName: "hand.point.up.left.fill")
                        .font(.system(size: compact ? 13 : 15))
                        .foregroundColor(PulseTheme.textPrimary)
                        .background(Circle().fill(Color.white.opacity(0.9)).padding(-2))
                        .offset(x: 6, y: 6)
                }
                .opacity(phase == 1 ? 0.92 : 0.0)
                .offset(
                    x: ghostMovingRight ? (compact ? 64 : 118) : (compact ? -92 : -156),
                    y: ghostMovingRight ? 12 : -8
                )
                .animation(.easeInOut(duration: 0.95), value: phase)
                .allowsHitTesting(false)
            }
        }
        .task {
            while !Task.isCancelled {
                phase = 0
                try? await Task.sleep(nanoseconds: 700_000_000)
                if Task.isCancelled { break }
                phase = 1
                try? await Task.sleep(nanoseconds: 1_050_000_000)
                if Task.isCancelled { break }
                phase = 2
                try? await Task.sleep(nanoseconds: 1_100_000_000)
                if Task.isCancelled { break }
                phase = 3
                try? await Task.sleep(nanoseconds: 550_000_000)
            }
        }
    }

    private func arrowOpacity(index: Int) -> Double {
        if phase == 1 { return 0.95 }
        if phase == 0 && index == 0 { return 0.85 }
        if phase == 2 && index == 2 { return 0.9 }
        return 0.3
    }
}

// MARK: - Floating Non-Obstructing Companion Guide Panel (stays visible beside System Settings)

@MainActor
final class FDACompanionPanelController: NSObject, NSWindowDelegate {
    static let shared = FDACompanionPanelController()
    private var panel: NSPanel?

    func openBesideSettings(viewModel: AppViewModel) {
        PermissionService.openFullDiskAccessSettings()

        // Slight delay so System Settings finishes opening/positioning, then dock neatly beside it
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self, weak viewModel] in
            Task { @MainActor [weak self, weak viewModel] in
                guard let self, let viewModel else { return }
                self.showPanel(viewModel: viewModel)
            }
        }
    }

    func handleDroppedIntoSettings(viewModel: AppViewModel) {
        // Close the floating drag guide immediately so macOS's password / Touch ID prompt is 100% unobstructed
        close()

        // Silently poll for up to 25 seconds so PopMac updates its permission badge automatically once password is entered
        Task { @MainActor [weak viewModel] in
            for _ in 0..<25 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let viewModel else { return }
                viewModel.refreshPermissionStatus()
                if viewModel.hasFullDiskAccess {
                    break
                }
            }
        }
    }

    func close() {
        panel?.orderOut(nil)
        panel = nil
    }

    func windowWillClose(_ notification: Notification) {
        panel = nil
    }

    private func showPanel(viewModel: AppViewModel) {
        let size = NSSize(width: 386, height: 326)
        if let existing = panel {
            existing.level = .floating
            positionSafelyBesideSettings(panel: existing, size: size)
            existing.orderFrontRegardless()
            return
        }

        let rootView = FDACompanionDragView(
            viewModel: viewModel,
            onDroppedOutside: { [weak self, weak viewModel] in
                guard let self, let viewModel else { return }
                self.handleDroppedIntoSettings(viewModel: viewModel)
            },
            onClose: { [weak self] in
                self?.close()
            }
        )
        let hosting = NSHostingView(rootView: rootView.disableMacFocusRing())
        hosting.frame = NSRect(origin: .zero, size: size)

        let p = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .nonactivatingPanel, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        p.delegate = self
        p.title = L10n.t("fda.companionTitle")
        p.isFloatingPanel = true
        p.level = .floating
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.isMovableByWindowBackground = true
        p.contentView = hosting

        positionSafelyBesideSettings(panel: p, size: size)
        p.orderFrontRegardless()
        self.panel = p
    }

    /// Places the drag guide cleanly beside System Settings on the same display (preferring the side with more free room)
    /// so neither System Settings nor its password authentication sheet is ever covered.
    private func positionSafelyBesideSettings(panel: NSPanel, size: NSSize) {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? (NSScreen.main?.frame.height ?? 900)
        let gap: CGFloat = 16

        if let settingsRect = findSystemSettingsWindowRect(primaryScreenHeight: primaryHeight) {
            let center = NSPoint(x: settingsRect.midX, y: settingsRect.midY)
            let targetScreen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? NSScreen.main ?? NSScreen.screens.first
            if let vf = targetScreen?.visibleFrame {
                let spaceRight = vf.maxX - settingsRect.maxX
                let spaceLeft = settingsRect.minX - vf.minX
                let targetY = min(max(vf.minY + 24, settingsRect.maxY - size.height), vf.maxY - size.height - 16)

                if spaceRight >= size.width + gap {
                    panel.setFrameOrigin(NSPoint(x: settingsRect.maxX + gap, y: targetY))
                    return
                } else if spaceLeft >= size.width + gap {
                    panel.setFrameOrigin(NSPoint(x: settingsRect.minX - size.width - gap, y: targetY))
                    return
                } else {
                    // If System Settings is very wide, snap to the outer edge with more space
                    let x = spaceRight >= spaceLeft ? (vf.maxX - size.width - 16) : (vf.minX + 16)
                    panel.setFrameOrigin(NSPoint(x: x, y: targetY))
                    return
                }
            }
        }

        // Fallback: dock cleanly to top-right edge of the active screen
        if let vf = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            panel.setFrameOrigin(NSPoint(
                x: vf.maxX - size.width - 24,
                y: vf.maxY - size.height - 44
            ))
        }
    }

    private func findSystemSettingsWindowRect(primaryScreenHeight: CGFloat) -> NSRect? {
        let settingsPID = NSWorkspace.shared.runningApplications
            .first(where: { $0.bundleIdentifier == "com.apple.systempreferences" })?
            .processIdentifier

        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        let targetOwners: Set<String> = ["System Settings", "System Preferences", "系统设置", "系統設定"]
        for info in list {
            let pidMatch: Bool
            if let settingsPID, let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t {
                pidMatch = (ownerPID == settingsPID)
            } else {
                pidMatch = false
            }
            let nameMatch = (info[kCGWindowOwnerName as String] as? String).map { targetOwners.contains($0) } ?? false
            guard pidMatch || nameMatch,
                  let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let x = boundsDict["X"], let y = boundsDict["Y"],
                  let w = boundsDict["Width"], let h = boundsDict["Height"],
                  w >= 450, h >= 350 else {
                continue
            }
            // CoreGraphics uses top-left origin relative to the primary display (screens[0])
            let cocoaY = primaryScreenHeight - y - h
            return NSRect(x: x, y: cocoaY, width: w, height: h)
        }
        return nil
    }
}

private struct FDACompanionDragView: View {
    @ObservedObject var viewModel: AppViewModel
    let onDroppedOutside: () -> Void
    let onClose: () -> Void
    @State private var pulseDot = false

    private var appURL: URL {
        PermissionService.currentAppBundleURL()
    }

    var body: some View {
        VStack(spacing: 14) {
            if viewModel.hasFullDiskAccess {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(PulseTheme.primaryTint)
                            .frame(width: 64, height: 64)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(PulseTheme.primary)
                    }
                    Text(L10n.t("fda.grantedTitle"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Text(L10n.t("fda.grantedSub"))
                        .font(.system(size: 12.5))
                        .foregroundColor(PulseTheme.textSecondary)
                        .multilineTextAlignment(.center)
                    PrimaryGreenButton(title: L10n.t("common.close"), icon: "checkmark") {
                        onClose()
                    }
                    .padding(.top, 4)
                }
                .padding(20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Text(L10n.t("fda.companionStep"))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(PulseTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                FDADragAnimationStage(
                    appURL: appURL,
                    compact: true,
                    onDroppedOutside: onDroppedOutside
                )

                // Live 1s Auto-Polling Status Strip
                HStack(spacing: 7) {
                    Circle()
                        .fill(PulseTheme.primary)
                        .frame(width: 7, height: 7)
                        .opacity(pulseDot ? 1.0 : 0.3)
                        .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: pulseDot)
                    Text(L10n.t("fda.autoPolling"))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(PulseTheme.primaryDark)
                    Spacer()
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(PulseTheme.primaryTint.opacity(0.65)))

                Spacer(minLength: 0)

                HStack(spacing: 8) {
                    SecondaryOutlineButton(title: L10n.t("fda.openSettingsAgain"), icon: "gearshape") {
                        PermissionService.openFullDiskAccessSettings()
                    }
                    Spacer()
                    SecondaryOutlineButton(title: L10n.t("fda.relaunch"), icon: "arrow.triangle.2.circlepath") {
                        PermissionService.relaunchCurrentApp()
                    }
                }
            }
        }
        .padding(16)
        .frame(width: 386, height: 326)
        .background(PulseTheme.canvasBg)
        .preferredColorScheme(.light)
        .onAppear { pulseDot = true }
        .task {
            // Auto-poll permission every 1 second while companion panel is open
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { break }
                viewModel.refreshPermissionStatus()
                if viewModel.hasFullDiskAccess {
                    Task { await viewModel.scanJunk() }
                    try? await Task.sleep(nanoseconds: 1_800_000_000)
                    if !Task.isCancelled {
                        onClose()
                    }
                    break
                }
            }
        }
    }
}

// MARK: - Main Full Disk Access Modal Sheet

struct FullDiskAccessSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var statusNote: String? = nil
    @State private var statusOK: Bool = true
    @State private var pulseDot: Bool = false

    private var appURL: URL {
        PermissionService.currentAppBundleURL()
    }

    private var appPath: String {
        appURL.path
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(viewModel.hasFullDiskAccess ? PulseTheme.primaryTint : PulseTheme.amberTint)
                        .frame(width: 36, height: 36)
                    Image(systemName: viewModel.hasFullDiskAccess ? "checkmark.shield.fill" : "lock.shield.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(viewModel.hasFullDiskAccess ? PulseTheme.primary : PulseTheme.amber)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("fda.title"))
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    BadgePill(
                        text: viewModel.hasFullDiskAccess ? L10n.t("perm.fdaGranted") : L10n.t("perm.standard"),
                        fg: viewModel.hasFullDiskAccess ? PulseTheme.primaryDark : PulseTheme.amber,
                        bg: viewModel.hasFullDiskAccess ? PulseTheme.primaryTint : PulseTheme.amberTint
                    )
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
                    if viewModel.hasFullDiskAccess {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 28))
                                .foregroundColor(PulseTheme.primary)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.t("fda.grantedTitle"))
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(PulseTheme.primaryDark)
                                Text(L10n.t("fda.grantedSub"))
                                    .font(.system(size: 12.5))
                                    .foregroundColor(PulseTheme.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PulseTheme.primaryTint))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(PulseTheme.primaryBorder, lineWidth: 1))
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.t("fda.dragHintTitle"))
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(PulseTheme.textPrimary)
                            Text(L10n.t("fda.dragHintSub"))
                                .font(.system(size: 12.5))
                                .foregroundColor(PulseTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        // Interactive Looping Drag Demo + Real Draggable PopMac Icon
                        FDADragAnimationStage(appURL: appURL, compact: false)

                        // Auto-polling indicator
                        HStack(spacing: 7) {
                            Circle()
                                .fill(PulseTheme.primary)
                                .frame(width: 7, height: 7)
                                .opacity(pulseDot ? 1.0 : 0.3)
                                .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: pulseDot)
                            Text(L10n.t("fda.autoPolling"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundColor(PulseTheme.primaryDark)
                            Spacer()
                            Button(L10n.t("fda.relaunch")) {
                                PermissionService.relaunchCurrentApp()
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(PulseTheme.blue)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(PulseTheme.primaryTint.opacity(0.55)))

                        // Troubleshooting note for stale macOS TCC entries after app updates
                        HStack(alignment: .top, spacing: 9) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 13.5))
                                .foregroundColor(PulseTheme.amber)
                                .padding(.top, 1)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.t("fda.alreadyOnTitle"))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(PulseTheme.textPrimary)
                                Text(L10n.t("fda.alreadyOnBody"))
                                    .font(.system(size: 11.5))
                                    .foregroundColor(PulseTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(11)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PulseTheme.amberTint.opacity(0.75)))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(PulseTheme.amber.opacity(0.35), lineWidth: 1))
                    }

                    // Path & Optional Helper Actions
                    Text(L10n.fmt("fda.currentPath", appPath))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(PulseTheme.textMuted)
                        .textSelection(.enabled)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg))

                    HStack(spacing: 8) {
                        SecondaryOutlineButton(title: L10n.t("fda.copyApps"), icon: "arrow.down.app.fill") {
                            switch PermissionService.copyCurrentAppToApplications() {
                            case .success(let dest):
                                statusOK = true
                                statusNote = dest
                                PermissionService.revealInFinder(dest)
                            case .failure(let err):
                                statusOK = false
                                statusNote = err.localizedDescription
                            }
                        }

                        SecondaryOutlineButton(title: L10n.t("fda.revealApp"), icon: "folder.fill") {
                            PermissionService.revealInFinder(appPath)
                        }
                    }

                    if let note = statusNote {
                        Text(note)
                            .font(.system(size: 12))
                            .foregroundColor(statusOK ? PulseTheme.primaryDark : PulseTheme.coral)
                    }
                }
                .padding(18)
            }

            Divider()
            HStack(spacing: 10) {
                SecondaryOutlineButton(title: L10n.t("fda.recheck"), icon: "arrow.clockwise") {
                    viewModel.refreshPermissionStatus()
                    if viewModel.hasFullDiskAccess {
                        Task { await viewModel.scanJunk() }
                        dismiss()
                    }
                }
                Spacer()
                if !viewModel.hasFullDiskAccess {
                    PrimaryGreenButton(title: L10n.t("fda.openSettings"), icon: "gearshape.fill") {
                        dismiss()
                        FDACompanionPanelController.shared.openBesideSettings(viewModel: viewModel)
                    }
                }
            }
            .padding(14)
            .background(Color.white)
        }
        .frame(width: 600, height: 548)
        .onAppear { pulseDot = true }
        .task {
            // Auto-poll permission every 1 second while sheet is visible
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { break }
                let hadAccess = viewModel.hasFullDiskAccess
                viewModel.refreshPermissionStatus()
                if !hadAccess && viewModel.hasFullDiskAccess {
                    Task { await viewModel.scanJunk() }
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    if !Task.isCancelled { dismiss() }
                    break
                }
            }
        }
    }
}
