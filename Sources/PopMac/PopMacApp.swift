import AppKit
import SwiftUI

final class PopMacAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            NotificationCenter.default.post(name: .popMacIncomingURL, object: url)
        }
    }
}

@main
struct PopMacApp: App {
    @NSApplicationDelegateAdaptor(PopMacAppDelegate.self) private var appDelegate
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup("PopMac") {
            MainShellView(viewModel: viewModel)
                .frame(minWidth: 820, minHeight: 540)
                .onOpenURL { url in
                    viewModel.handleIncomingURL(url)
                }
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
