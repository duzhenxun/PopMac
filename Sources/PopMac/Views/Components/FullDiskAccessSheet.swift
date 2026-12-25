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

// MARK: - Compact Mini Overlay Drag Card (floats inside System Settings's left sidebar, pointing >>> into the real list)

private struct FDAMiniSidebarDragCard: View {
    @ObservedObject var viewModel: AppViewModel
    let appURL: URL
    let onDroppedOutside: () -> Void
    let onClose: () -> Void

    @State private var phase: Int = 0
    @State private var isUserDragging: Bool = false
    @State private var closeHovered: Bool = false

    private var appIcon: NSImage {
        NSWorkspace.shared.icon(forFile: appURL.path)
    }

    private var showGhost: Bool {
        !isUserDragging && phase == 1
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if viewModel.hasFullDiskAccess {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(PulseTheme.primary)
                    Text(L10n.t("fda.grantedTitle"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(PulseTheme.primaryDark)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .padding(14)
                .frame(width: FDACompanionPanelController.panelSize.width, height: FDACompanionPanelController.panelSize.height)
            } else {
                ZStack {
                    HStack(spacing: 10) {
                        // Left: Dashed Emerald Box + Real Draggable PopMac Icon + "按住拖动我" Pill
                        VStack(spacing: 6) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .fill(Color.white.opacity(0.65))
                                    .frame(width: 68, height: 68)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .stroke(
                                                PulseTheme.primary.opacity(isUserDragging ? 0.95 : 0.65),
                                                style: StrokeStyle(lineWidth: 1.4, dash: [5, 3])
                                            )
                                    )
                                    .scaleEffect(phase == 0 && !isUserDragging ? 1.03 : 1.0)
                                    .animation(.easeInOut(duration: 0.55), value: phase)

                                DraggableAppIconView(
                                    appURL: appURL,
                                    iconSize: 48,
                                    onDragStateChanged: { dragging in
                                        withAnimation(.easeOut(duration: 0.15)) {
                                            isUserDragging = dragging
                                        }
                                    },
                                    onDroppedOutside: onDroppedOutside
                                )
                                .frame(width: 50, height: 50)
                            }

                            HStack(spacing: 3) {
                                Image(systemName: "hand.draw.fill")
                                    .font(.system(size: 9, weight: .semibold))
                                Text(L10n.t("fda.dragMe"))
                                    .font(.system(size: 10.5, weight: .bold))
                                    .lineLimit(1)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(PulseTheme.primary))
                        }

                        // Right: Animated >>> Chevrons + PopMac.app pointing directly into the real list on the right
                        VStack(spacing: 5) {
                            HStack(spacing: 3) {
                                ForEach(0..<3, id: \.self) { idx in
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundColor(PulseTheme.primary.opacity(arrowOpacity(index: idx)))
                                        .animation(.easeInOut(duration: 0.32), value: phase)
                                }
                            }
                            Text("PopMac.app")
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundColor(PulseTheme.textSecondary)
                                .lineLimit(1)
                        }
                        .padding(.trailing, 2)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .frame(
                        width: FDACompanionPanelController.panelSize.width,
                        height: FDACompanionPanelController.panelSize.height
                    )

                    // Subtle ghost icon gliding from the left box toward the right edge (>>>)
                    if showGhost {
                        ZStack(alignment: .bottomTrailing) {
                            Image(nsImage: appIcon)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 26, height: 26)
                                .shadow(color: PulseTheme.primary.opacity(0.32), radius: 5, y: 2)
                            Image(systemName: "hand.point.up.left.fill")
                                .font(.system(size: 12))
                                .foregroundColor(PulseTheme.textPrimary)
                                .background(Circle().fill(Color.white.opacity(0.9)).padding(-1.5))
                                .offset(x: 5, y: 5)
                        }
                        .opacity(0.88)
                        .offset(x: phase == 1 ? 46 : -36, y: -8)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                    }
                }
            }

            // Tiny unobtrusive close button in top-right corner
            Button {
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(closeHovered ? PulseTheme.textPrimary : PulseTheme.textMuted)
                    .frame(width: 17, height: 17)
                    .background(
                        Circle()
                            .fill(closeHovered ? Color.black.opacity(0.08) : Color.black.opacity(0.04))
                    )
            }
            .buttonStyle(.plain)
            .onHover { closeHovered = $0 }
            .padding(6)
        }
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.91, green: 0.99, blue: 0.95),
                            Color(red: 0.97, green: 1.00, blue: 0.99)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(Color(red: 0.30, green: 0.72, blue: 0.96).opacity(0.65), lineWidth: 1.3)
        )
        .shadow(color: Color(red: 0.16, green: 0.52, blue: 0.95).opacity(0.22), radius: 10, y: 3)
        .padding(8) // room for soft outer glow shadow inside transparent borderless panel
        .preferredColorScheme(.light)
        .task {
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.45)) { phase = 0 }
                try? await Task.sleep(nanoseconds: 750_000_000)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.85)) { phase = 1 }
                try? await Task.sleep(nanoseconds: 950_000_000)
                if Task.isCancelled { break }
                withAnimation(.easeInOut(duration: 0.35)) { phase = 2 }
                try? await Task.sleep(nanoseconds: 450_000_000)
            }
        }
        .task {
            // Auto-poll permission every 1s while card is open
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { break }
                viewModel.refreshPermissionStatus()
                if viewModel.hasFullDiskAccess {
                    Task { await viewModel.scanJunk() }
                    try? await Task.sleep(nanoseconds: 1_400_000_000)
                    if !Task.isCancelled {
                        onClose()
                    }
                    break
                }
            }
        }
    }

    private func arrowOpacity(index: Int) -> Double {
        switch phase {
        case 0: return index == 0 ? 0.92 : 0.32
        case 1: return index <= 1 ? 0.95 : 0.65
        default: return index == 2 ? 0.98 : 0.45
        }
    }
}

// MARK: - Standalone Sheet Drag Stage (kept for FullDiskAccessSheet modal)

struct FDADragAnimationStage: View {
    let appURL: URL
    let compact: Bool
    var onDroppedOutside: (() -> Void)? = nil
    @State private var phase: Int = 0
    @State private var isUserDragging: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(PulseTheme.primaryTint.opacity(0.8))
                    .frame(width: 72, height: 72)
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(PulseTheme.primary.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                    )

                DraggableAppIconView(
                    appURL: appURL,
                    iconSize: 50,
                    onDragStateChanged: { isUserDragging = $0 },
                    onDroppedOutside: onDroppedOutside
                )
                .frame(width: 52, height: 52)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 10, weight: .semibold))
                    Text(L10n.t("fda.dragMe"))
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(PulseTheme.primary))

                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { idx in
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(PulseTheme.primary.opacity(phase == idx ? 1.0 : 0.35))
                    }
                    Text("PopMac.app")
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundColor(PulseTheme.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(PulseTheme.heroGradient))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(PulseTheme.primaryBorder.opacity(0.6), lineWidth: 1))
        .task {
            while !Task.isCancelled {
                for step in 0..<3 {
                    withAnimation(.easeInOut(duration: 0.35)) { phase = step }
                    try? await Task.sleep(nanoseconds: 450_000_000)
                    if Task.isCancelled { return }
                }
            }
        }
    }
}

// MARK: - Floating Borderless Mini Card Controller (docks inside System Settings's left sidebar per user's mockup)

@MainActor
final class FDACompanionPanelController: NSObject, NSWindowDelegate {
    static let shared = FDACompanionPanelController()
    /// Inner card size (matches the System Settings ~215pt left sidebar width cleanly without overlapping the right list)
    static let panelSize = NSSize(width: 184, height: 122)
    /// Outer panel size includes 8pt transparent margin around the card for the soft glow shadow
    private static let windowSize = NSSize(width: 200, height: 138)

    private var panel: NSPanel?
    private var followTask: Task<Void, Never>?

    func openBesideSettings(viewModel: AppViewModel) {
        openInsideSettingsSidebar(viewModel: viewModel)
    }

    func openInsideSettingsSidebar(viewModel: AppViewModel) {
        PermissionService.openFullDiskAccessSettings()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self, weak viewModel] in
            Task { @MainActor [weak self, weak viewModel] in
                guard let self, let viewModel else { return }
                self.showPanel(viewModel: viewModel)
            }
        }
    }

    func handleDroppedIntoSettings(viewModel: AppViewModel) {
        // Dismiss immediately so macOS's Touch ID / password sheet is 100% unobstructed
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
        followTask?.cancel()
        followTask = nil
        panel?.orderOut(nil)
        panel = nil
    }

    func windowWillClose(_ notification: Notification) {
        followTask?.cancel()
        followTask = nil
        panel = nil
    }

    private func showPanel(viewModel: AppViewModel) {
        let size = Self.windowSize
        if let existing = panel {
            existing.level = .floating
            positionOverSettingsSidebar(panel: existing, size: size)
            existing.orderFrontRegardless()
            startFollowingSettingsWindow()
            return
        }

        let rootView = FDAMiniSidebarDragCard(
            viewModel: viewModel,
            appURL: PermissionService.currentAppBundleURL(),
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
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.delegate = self
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.isFloatingPanel = true
        p.level = .floating
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.isMovableByWindowBackground = true
        p.contentView = hosting

        positionOverSettingsSidebar(panel: p, size: size)
        p.orderFrontRegardless()
        self.panel = p
        startFollowingSettingsWindow()
    }

    private func startFollowingSettingsWindow() {
        followTask?.cancel()
        followTask = Task { @MainActor [weak self] in
            // Re-snap over System Settings's left sidebar as System Settings finishes launching or moves,
            // and hide automatically if the user closes System Settings.
            var missingTicks = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 280_000_000)
                if Task.isCancelled { break }
                guard let self, let p = self.panel else { break }

                let primaryHeight = NSScreen.screens.first?.frame.height ?? (NSScreen.main?.frame.height ?? 900)
                if let rect = self.findSystemSettingsWindowRect(primaryScreenHeight: primaryHeight) {
                    missingTicks = 0
                    let targetOrigin = self.sidebarOverlayOrigin(for: rect, panelSize: Self.windowSize)
                    let cur = p.frame.origin
                    if hypot(cur.x - targetOrigin.x, cur.y - targetOrigin.y) > 2 {
                        p.setFrameOrigin(targetOrigin)
                    }
                } else {
                    missingTicks += 1
                    // If System Settings was closed by user after opening, dismiss the overlay card too
                    if missingTicks >= 8 {
                        let settingsRunning = NSWorkspace.shared.runningApplications.contains {
                            $0.bundleIdentifier == "com.apple.systempreferences"
                        }
                        if !settingsRunning {
                            self.close()
                            break
                        }
                    }
                }
            }
        }
    }

    /// Computes the exact left-sidebar overlay position inside System Settings matching the user's Image 2 mockup:
    /// horizontally tucked inside the ~215pt left navigation sidebar (`minX + 20`, leaving the right Full Disk Access
    /// list 100% uncovered), and vertically centered just below the middle of the sidebar.
    private func sidebarOverlayOrigin(for settingsRect: NSRect, panelSize: NSSize) -> NSPoint {
        let center = NSPoint(x: settingsRect.midX, y: settingsRect.midY)
        let targetScreen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? NSScreen.main ?? NSScreen.screens.first
        // Place at x = settingsRect.minX + 20 (with 8pt shadow padding -> visual card starts at +28 inside the ~215pt sidebar)
        var targetX = settingsRect.minX + 20
        // Vertically place slightly below midpoint (46% from bottom) matching Image 2
        var targetY = settingsRect.minY + (settingsRect.height - panelSize.height) * 0.46

        if let vf = targetScreen?.visibleFrame {
            targetX = min(max(vf.minX + 4, targetX), vf.maxX - panelSize.width - 4)
            targetY = min(max(vf.minY + 4, targetY), vf.maxY - panelSize.height - 4)
        }
        return NSPoint(x: round(targetX), y: round(targetY))
    }

    private func positionOverSettingsSidebar(panel: NSPanel, size: NSSize) {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? (NSScreen.main?.frame.height ?? 900)
        if let settingsRect = findSystemSettingsWindowRect(primaryScreenHeight: primaryHeight) {
            panel.setFrameOrigin(sidebarOverlayOrigin(for: settingsRect, panelSize: size))
            return
        }

        // Fallback while System Settings is still cold-starting (will auto-snap onto sidebar within 0.3s via followTask)
        if let vf = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame {
            panel.setFrameOrigin(NSPoint(
                x: round(vf.midX - 330),
                y: round(vf.midY - size.height * 0.5)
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

                        FDADragAnimationStage(appURL: appURL, compact: false)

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
                PrimaryGreenButton(title: L10n.t("fda.openSettings"), icon: "gearshape.fill") {
                    dismiss()
                    FDACompanionPanelController.shared.openInsideSettingsSidebar(viewModel: viewModel)
                }
            }
            .padding(14)
            .background(Color.white)
        }
        .frame(width: 600, height: 548)
        .onAppear { pulseDot = true }
        .task {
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
