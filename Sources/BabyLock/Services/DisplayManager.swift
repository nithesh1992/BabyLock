import AppKit
import BabyLockCore
import CoreGraphics
import Foundation

/// Observes connected macOS displays and maps stable hardware `CGDirectDisplayID`s back to `NSScreen`s.
@MainActor
final class DisplayManager {
    private var screenObserver: NSObjectProtocol?
    var onDisplaysChanged: (([DisplayInfo]) -> Void)?

    init() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.onDisplaysChanged?(self.connectedDisplays())
            }
        }
    }

    func stopObserving() {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
    }

    /// Returns all currently attached displays with disambiguated names and hardware IDs.
    func connectedDisplays() -> [DisplayInfo] {
        let screens = NSScreen.screens
        let primaryScreen = screens.first

        let raw: [RawDisplayDescriptor] = screens.compactMap { screen in
            guard let id = Self.displayID(for: screen) else { return nil }
            return RawDisplayDescriptor(
                id: id,
                name: screen.localizedName,
                width: Int(screen.frame.width.rounded()),
                height: Int(screen.frame.height.rounded()),
                isMain: screen == primaryScreen || CGDisplayIsMain(id) != 0,
                isBuiltIn: CGDisplayIsBuiltin(id) != 0
            )
        }
        return DisplayResolver.disambiguate(raw)
    }

    /// Resolves the live `NSScreen` matching a hardware display ID.
    func screen(for id: CGDirectDisplayID) -> NSScreen? {
        NSScreen.screens.first { Self.displayID(for: $0) == id }
    }

    static func displayID(for screen: NSScreen) -> CGDirectDisplayID? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        guard let number = screen.deviceDescription[key] as? NSNumber else { return nil }
        return CGDirectDisplayID(number.uint32Value)
    }
}
