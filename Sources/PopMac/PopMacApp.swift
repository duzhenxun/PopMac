import AppKit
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

final class PopMacAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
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
            // Clean up unused default menus (keep pasteboard for Cmd+C/V/X/A in inputs)
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .undoRedo) {}
            CommandGroup(replacing: .sidebar) {}
            CommandGroup(replacing: .toolbar) {}
            CommandGroup(replacing: .windowSize) {}

            // App menu: About (with version & open source), Check Updates, Settings, Membership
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
            }

            // Features menu: direct access to every tool and sub-tab
            CommandMenu(L10n.t("menu.features")) {
                Button(L10n.t("nav.resources")) {
                    PopMacWindowRouter.bringMainWindowToFront()
                    viewModel.selectedSection = .resources
                }
                .keyboardShortcut("1", modifiers: .command)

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

                Button(L10n.t("nav.uninstaller")) {
                    PopMacWindowRouter.bringMainWindowToFront()
                    viewModel.selectedSection = .uninstaller
                }
                .keyboardShortcut("3", modifiers: .command)

                Button(L10n.t("nav.risk")) {
                    PopMacWindowRouter.bringMainWindowToFront()
                    viewModel.openSecurityTab(.risk)
                }
                .keyboardShortcut("4", modifiers: .command)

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

                Button(L10n.t("nav.aiAssistant")) {
                    PopMacWindowRouter.bringMainWindowToFront()
                    viewModel.selectedSection = .aiAssistant
                }
                .keyboardShortcut("5", modifiers: .command)

                Button(L10n.t("nav.logs")) {
                    PopMacWindowRouter.bringMainWindowToFront()
                    viewModel.selectedSection = .logs
                }
                .keyboardShortcut("6", modifiers: .command)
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
