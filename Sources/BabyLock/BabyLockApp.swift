import AppKit
import BabyLockArt
import SwiftUI

/// Bridges AppKit lifecycle hooks for deterministic event-tap and panel teardown on termination.
@MainActor
final class AppLifecycleDelegate: NSObject, NSApplicationDelegate {
    static weak var activeController: AppController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationWillTerminate(_ notification: Notification) {
        Self.activeController?.shutdown()
    }
}

@main
@MainActor
struct BabyLockApp: App {
    @NSApplicationDelegateAdaptor(AppLifecycleDelegate.self) private var appDelegate
    @State private var controller: AppController

    init() {
        let appController = AppController()
        _controller = State(initialValue: appController)
        AppLifecycleDelegate.activeController = appController
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView(controller: controller)
        } label: {
            Image(nsImage: Art.menuBaby(locked: controller.isLocked))
                .renderingMode(.template)
                .accessibilityLabel(controller.isLocked ? "BabyLock: Keyboard locked" : "BabyLock")
        }
        .menuBarExtraStyle(.window)
    }
}
