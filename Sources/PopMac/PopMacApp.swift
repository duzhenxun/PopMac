import AppKit
import SwiftUI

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
        }
        .defaultSize(width: 1040, height: 680)
        .windowStyle(.titleBar)

        MenuBarExtra {
            MenuBarMonitorView(viewModel: viewModel)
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
