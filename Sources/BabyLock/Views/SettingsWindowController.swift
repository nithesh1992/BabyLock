import AppKit
import SwiftUI

/// Manages a single reusable native macOS Settings window hosted from the menu-bar accessory app.
/// Explicitly activates the app and orders the window front so it never opens behind other applications.
@MainActor
final class SettingsWindowController {
    private var window: NSWindow?

    func show(controller: AppController) {
        if let existing = window {
            present(existing)
            return
        }

        let hostingController = NSHostingController(rootView: SettingsView(controller: controller))
        let newWindow = NSWindow(contentViewController: hostingController)
        newWindow.title = "BabyLock Settings"
        newWindow.styleMask = [.titled, .closable, .miniaturizable]
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        newWindow.setFrameAutosaveName("BabyLockSettingsWindow")

        self.window = newWindow
        present(newWindow)
    }

    func close() {
        window?.close()
    }

    private func present(_ window: NSWindow) {
        NSApp.activate()
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
    }
}
