import AppKit
import BabyLockCore
import SwiftUI

extension PaletteColor {
    func swiftUIColor(opacity: Double = 1.0) -> Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }
}

/// Custom `NSHostingView` that accepts clicks without activating the app or stealing focus from work windows.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}

/// Non-activating `.screenSaver`-level borderless panel hosting the SwiftUI toddler playground.
/// AppKit is intentionally retained for this thin window shell because SwiftUI `Window` scenes cannot
/// configure `.nonactivatingPanel`, `.screenSaver` level, or non-focus-stealing behavior natively.
@MainActor
final class PlaygroundPanel: NSPanel {
    private(set) var displayID: CGDirectDisplayID

    init<Content: View>(screen: NSScreen, displayID: CGDirectDisplayID, rootView: Content) {
        self.displayID = displayID
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isOpaque = true
        hasShadow = false
        backgroundColor = .black

        let hostingView = FirstMouseHostingView(rootView: rootView)
        hostingView.sizingOptions = []
        hostingView.frame = NSRect(origin: .zero, size: screen.frame.size)
        hostingView.autoresizingMask = [.width, .height]
        contentView = hostingView

        setFrame(screen.frame, display: true, animate: false)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func move(to screen: NSScreen, displayID: CGDirectDisplayID) {
        self.displayID = displayID
        setFrame(screen.frame, display: true, animate: false)
    }
}
