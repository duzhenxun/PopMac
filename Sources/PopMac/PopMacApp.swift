import AppKit
import Combine
import SwiftUI

extension View {
    /// Suppresses macOS default blue rectangular focus rings on custom-styled controls.
    @ViewBuilder
    func disableMacFocusRing() -> some View {
        if #available(macOS 14.0, *) {
            self.focusEffectDisabled()
        } else {
            self
        }
    }
}

enum PopMacWindowRouter {
    static let mainWindowID = "main"
    static var openMainWindowCallback: (() -> Void)?

    static func bringMainWindowToFront() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        if let mainWindow = findMainWindow() {
            if mainWindow.isMiniaturized {
                mainWindow.deminiaturize(nil)
            }
            mainWindow.makeKeyAndOrderFront(nil)
            mainWindow.orderFrontRegardless()
        }
    }

    static func findMainWindow() -> NSWindow? {
        NSApp.windows.first { win in
            let cls = NSStringFromClass(type(of: win))
            return win.canBecomeMain
                && win.styleMask.contains(.titled)
                && !(win is NSPanel)
                && !cls.contains("StatusBar")
                && !cls.contains("MenuBarExtra")
        }
    }
}

/// Synchronizes AppKit-managed standard macOS top menu bar items (File, Edit, View, Window, Help,
/// Services, Hide, Quit, etc.) with the active in-app `L10n` language in real time.
@MainActor
enum MainMenuLocalizer {
    private static let fileTag = 9101
    private static let editTag = 9102
    private static let viewTag = 9103
    private static let windowTag = 9104
    private static let helpTag = 9105

    static func scheduleApply() {
        applyCurrentLanguage()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            applyCurrentLanguage()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            applyCurrentLanguage()
        }
    }

    static func applyCurrentLanguage() {
        guard let mainMenu = NSApp.mainMenu else { return }

        for (index, topItem) in mainMenu.items.enumerated() {
            guard let submenu = topItem.submenu else { continue }

            // Tag standard AppKit top-level menus once so repeated language switches stay accurate
            if index > 0 {
                if topItem.tag == 0 {
                    if submenu == NSApp.windowsMenu || submenu.items.contains(where: { $0.action == #selector(NSWindow.performMiniaturize(_:)) }) {
                        topItem.tag = windowTag
                    } else if submenu == NSApp.helpMenu {
                        topItem.tag = helpTag
                    } else if submenu.items.contains(where: { $0.action == #selector(NSText.copy(_:)) || $0.action == #selector(NSText.paste(_:)) }) {
                        topItem.tag = editTag
                    } else if submenu.items.contains(where: { $0.action == #selector(NSWindow.performClose(_:)) }) {
                        topItem.tag = fileTag
                    } else if submenu.items.contains(where: { $0.action == #selector(NSWindow.toggleFullScreen(_:)) }) {
                        topItem.tag = viewTag
                    }
                }

                switch topItem.tag {
                case fileTag:
                    topItem.title = L10n.t("menu.file")
                    submenu.title = L10n.t("menu.file")
                case editTag:
                    topItem.title = L10n.t("menu.edit")
                    submenu.title = L10n.t("menu.edit")
                case viewTag:
                    topItem.title = L10n.t("menu.view")
                    submenu.title = L10n.t("menu.view")
                case windowTag:
                    topItem.title = L10n.t("menu.window")
                    submenu.title = L10n.t("menu.window")
                case helpTag:
                    topItem.title = L10n.t("menu.help")
                    submenu.title = L10n.t("menu.help")
                default:
                    break
                }
            }

            localizeSubmenuItems(submenu)
        }
    }

    private static func localizeSubmenuItems(_ menu: NSMenu) {
        for item in menu.items {
            if let sub = item.submenu, sub == NSApp.servicesMenu {
                item.title = L10n.t("menu.services")
                sub.title = L10n.t("menu.services")
                continue
            }

            switch item.action {
            case #selector(NSApplication.hide(_:)):
                item.title = L10n.t("menu.hideApp")
            case #selector(NSApplication.hideOtherApplications(_:)):
                item.title = L10n.t("menu.hideOthers")
            case #selector(NSApplication.unhideAllApplications(_:)):
                item.title = L10n.t("menu.showAll")
            case #selector(NSApplication.terminate(_:)):
                item.title = L10n.t("menu.quitApp")
            case #selector(NSWindow.performClose(_:)):
                item.title = L10n.t("menu.close")
            case #selector(NSText.cut(_:)):
                item.title = L10n.t("menu.cut")
            case #selector(NSText.copy(_:)):
                item.title = L10n.t("menu.copy")
            case #selector(NSText.paste(_:)):
                item.title = L10n.t("menu.paste")
            case #selector(NSText.delete(_:)):
                item.title = L10n.t("menu.delete")
            case #selector(NSResponder.selectAll(_:)):
                item.title = L10n.t("menu.selectAll")
            case #selector(NSWindow.performMiniaturize(_:)):
                item.title = L10n.t("menu.minimize")
            case #selector(NSWindow.performZoom(_:)):
                item.title = L10n.t("menu.zoom")
            case #selector(NSApplication.arrangeInFront(_:)):
                item.title = L10n.t("menu.bringAllToFront")
            case #selector(NSWindow.toggleFullScreen(_:)):
                item.title = L10n.t("menu.fullScreen")
            default:
                break
            }
        }
    }
}

final class PopMacAppDelegate: NSObject, NSApplicationDelegate {
    private var languageCancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        Task { @MainActor in
            MainMenuLocalizer.scheduleApply()
            self.languageCancellable = L10n.shared.$language
                .receive(on: DispatchQueue.main)
                .sink { _ in
                    MainMenuLocalizer.scheduleApply()
                }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            if let openMain = PopMacWindowRouter.openMainWindowCallback {
                openMain()
            } else {
                PopMacWindowRouter.bringMainWindowToFront()
            }
        } else {
            PopMacWindowRouter.bringMainWindowToFront()
        }
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            NotificationCenter.default.post(name: .popMacIncomingURL, object: url)
        }
        if let openMain = PopMacWindowRouter.openMainWindowCallback {
            openMain()
        } else {
            PopMacWindowRouter.bringMainWindowToFront()
        }
    }
}

private struct MainWindowContainer: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        MainShellView(viewModel: viewModel)
            .frame(minWidth: 820, minHeight: 540)
            .onOpenURL { url in
                viewModel.handleIncomingURL(url)
            }
            .onAppear {
                PopMacWindowRouter.openMainWindowCallback = { [openWindow] in
                    NSApp.setActivationPolicy(.regular)
                    openWindow(id: PopMacWindowRouter.mainWindowID)
                    DispatchQueue.main.async {
                        PopMacWindowRouter.bringMainWindowToFront()
                    }
                }
                MainMenuLocalizer.scheduleApply()
            }
    }
}

/// Reactive top menu bar commands observing `L10n.shared` so every menu title & item
/// updates immediately when the user switches languages.
private struct PopMacMenuCommands: Commands {
    @ObservedObject var viewModel: AppViewModel
    @ObservedObject var l10n = L10n.shared

    var body: some Commands {
        // Clean up unused default menus (keep pasteboard for Cmd+C/V/X/A in inputs)
        CommandGroup(replacing: .newItem) {}
        CommandGroup(replacing: .undoRedo) {}
        CommandGroup(replacing: .sidebar) {}
        CommandGroup(replacing: .toolbar) {}
        CommandGroup(replacing: .windowSize) {}

        // App menu: About, Check Updates, Settings, Membership & Language submenu
        CommandGroup(replacing: .appInfo) {
            Button(L10n.t("menu.about")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.showAboutSheet = true
            }
            Button(L10n.t("menu.checkUpdates")) {
                PopMacWindowRouter.bringMainWindowToFront()
                Task { await viewModel.checkForUpdates(manual: true) }
            }
            Divider()
            Button(L10n.t("menu.settings")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.selectedSection = .settings
            }
            .keyboardShortcut(",", modifiers: .command)
            Button(L10n.t("menu.memberCenter")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openShareCenter()
            }
            Menu(L10n.t("menu.language")) {
                languageButtons
            }
        }

        // Features menu: direct access to every tool and sub-tab
        CommandMenu(L10n.t("menu.features")) {
            Button(L10n.t("nav.home")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.selectedSection = .home
            }
            .keyboardShortcut("1", modifiers: .command)

            Divider()

            Button(L10n.t("nav.cleaner")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openStorageTab(.junk)
            }
            .keyboardShortcut("2", modifiers: .command)

            Button(L10n.t("cleaner.tab.appJunk")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openStorageTab(.appJunk)
            }
            Button(L10n.t("cleaner.tab.largeFiles")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openStorageTab(.largeFiles)
            }
            Button(L10n.t("cleaner.tab.duplicates")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openStorageTab(.duplicates)
            }
            Button(L10n.t("cleaner.tab.similarPhotos")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openStorageTab(.similarPhotos)
            }

            Divider()

            Button(L10n.t("nav.risk")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openSecurityTab(.risk)
            }
            .keyboardShortcut("3", modifiers: .command)

            Button(L10n.t("security.tab.privacy")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openSecurityTab(.privacy)
            }
            Button(L10n.t("security.tab.ports")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openSecurityTab(.ports)
            }
            Button(L10n.t("security.tab.startup")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openSecurityTab(.startup)
            }

            Divider()

            Button(L10n.t("nav.uninstaller")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.selectedSection = .uninstaller
            }
            .keyboardShortcut("4", modifiers: .command)

            Button(L10n.t("nav.resources")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.selectedSection = .resources
            }
            .keyboardShortcut("5", modifiers: .command)

            Divider()

            Button(L10n.t("nav.logs")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.selectedSection = .logs
            }
            .keyboardShortcut("6", modifiers: .command)

            Button(L10n.t("nav.aiAssistant")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.selectedSection = .aiAssistant
            }
            .keyboardShortcut("7", modifiers: .command)
        }

        // Monitors & Quick Actions menu
        CommandMenu(L10n.t("menu.monitors")) {
            Button(L10n.t("menu.refreshMonitor")) {
                Task { await viewModel.sampleTelemetryOnce(includeProcesses: true) }
            }
            .keyboardShortcut("r", modifiers: .command)

            Button(L10n.t("menu.scanJunk")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.openStorageTab(.junk)
                Task { await viewModel.scanJunk() }
            }

            Divider()

            Button(L10n.t("menu.cpuWindow")) {
                HardwareDetailWindowController.shared.show(.cpu, viewModel: viewModel)
            }
            Button(L10n.t("menu.memoryWindow")) {
                HardwareDetailWindowController.shared.show(.memory, viewModel: viewModel)
            }
            Button(L10n.t("menu.diskWindow")) {
                HardwareDetailWindowController.shared.show(.disk, viewModel: viewModel)
            }
            Button(L10n.t("menu.networkWindow")) {
                HardwareDetailWindowController.shared.show(.network, viewModel: viewModel)
            }
        }

        // Dedicated Top-Level Language Switcher Menu (shows active language checkmark)
        CommandMenu(L10n.t("menu.language")) {
            languageButtons
        }

        // Clean Help menu
        CommandGroup(replacing: .help) {
            Button(L10n.t("menu.website")) {
                NSWorkspace.shared.open(AppUpdateService.defaultReleasePageURL)
            }
            Button(L10n.t("menu.github")) {
                NSWorkspace.shared.open(AppUpdateService.openSourceRepoURL)
            }
            Divider()
            Button(L10n.t("menu.about")) {
                PopMacWindowRouter.bringMainWindowToFront()
                viewModel.showAboutSheet = true
            }
        }
    }

    @ViewBuilder
    private var languageButtons: some View {
        Button {
            viewModel.selectSystemLanguage()
            MainMenuLocalizer.scheduleApply()
        } label: {
            let prefix = l10n.followsSystemLanguage ? "✓ " : "    "
            Text("\(prefix)🌐 \(L10n.t("settings.followSystem"))")
        }

        Divider()

        ForEach(AppLanguage.allCases) { lang in
            Button {
                viewModel.selectManualLanguage(lang)
                MainMenuLocalizer.scheduleApply()
            } label: {
                let prefix = (!l10n.followsSystemLanguage && l10n.language == lang) ? "✓ " : "    "
                Text("\(prefix)\(lang.flagEmoji) \(lang.nativeName)")
            }
        }
    }
}

@main
struct PopMacApp: App {
    @NSApplicationDelegateAdaptor(PopMacAppDelegate.self) private var appDelegate
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        Window("PopMac", id: PopMacWindowRouter.mainWindowID) {
            MainWindowContainer(viewModel: viewModel)
                .disableMacFocusRing()
        }
        .defaultSize(width: 1040, height: 680)
        .windowStyle(.titleBar)
        .commands {
            PopMacMenuCommands(viewModel: viewModel)
        }

        MenuBarExtra {
            MenuBarMonitorView(viewModel: viewModel)
                .disableMacFocusRing()
        } label: {
            HStack(spacing: 4) {
                Image(nsImage: PopMacBrandGeometry.menuBarTemplateImage)
                if let text = MenuBarMetricItem.formatMenuBarText(selected: viewModel.menuBarMetrics, telemetry: viewModel.telemetry) {
                    Text(text)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
