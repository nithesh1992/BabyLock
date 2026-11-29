import AppKit
import BabyLockCore
import CoreGraphics
import Foundation
import Observation

/// Central `@MainActor @Observable` coordinator connecting settings, display management,
/// global keyboard interception, audio synthesis, and the full-screen playground panel.
@MainActor
@Observable
final class AppController {
    let settings: AppSettings

    private(set) var isLocked = false
    private(set) var displays: [DisplayInfo] = []
    private(set) var activeDisplayID: CGDirectDisplayID?
    private(set) var accessibilityGranted = false
    private(set) var inputMonitoringGranted = false
    private(set) var tapReady = false
    private(set) var secureInputActive = false
    private(set) var launchAtLogin = false
    private(set) var launchAtLoginRequiresApproval = false
    private(set) var launchAtLoginError: String?
    private(set) var lockedSince: Date?
    private(set) var sessionKeyCount = 0

    @ObservationIgnored let engine = PlaygroundEngine()
    @ObservationIgnored private let displayManager = DisplayManager()
    @ObservationIgnored private let interceptor = KeyboardInterceptor()
    @ObservationIgnored private let soundEngine = SoundEngine()
    @ObservationIgnored private let loginItemManager = LoginItemManager()
    @ObservationIgnored private let settingsWindowController = SettingsWindowController()
    @ObservationIgnored private var playgroundPanel: PlaygroundPanel?
    @ObservationIgnored private var playgroundSize: CGSize = .zero

    init(settings: AppSettings? = nil) {
        self.settings = settings ?? AppSettings()
        configureServices()
        refreshDisplays()
        refreshLoginItemStatus()
        interceptor.start(promptIfNeeded: true)
        applyStatus(interceptor.currentStatus())
    }

    /// Currently selected target display (matching saved ID, saved name, or external monitor default).
    var targetDisplay: DisplayInfo? {
        DisplayResolver.preferredDisplay(
            from: displays,
            savedID: settings.selectedDisplayID,
            savedName: settings.selectedDisplayName
        )
    }

    var needsPermissions: Bool {
        !tapReady
    }

    // MARK: - Lock / Unlock

    func toggleLock() {
        if isLocked {
            unlock()
        } else {
            lock()
        }
    }

    func lock(on displayID: CGDirectDisplayID? = nil) {
        refreshDisplays()
        interceptor.refreshAndRetryIfNeeded()

        guard tapReady else {
            openAccessibilitySettings()
            return
        }

        let resolvedDisplay: DisplayInfo?
        if let displayID {
            resolvedDisplay = displays.first(where: { $0.id == displayID }) ?? targetDisplay
        } else {
            resolvedDisplay = targetDisplay
        }

        guard let display = resolvedDisplay,
              let screen = displayManager.screen(for: display.id) else {
            return
        }

        settings.selectDisplay(display)
        activeDisplayID = display.id

        if let existing = playgroundPanel {
            existing.move(to: screen, displayID: display.id)
            existing.orderFrontRegardless()
            playgroundSize = screen.frame.size
        } else {
            engine.reset()
            playgroundSize = screen.frame.size
            let panel = PlaygroundPanel(
                screen: screen,
                displayID: display.id,
                rootView: makePlaygroundView()
            )
            playgroundPanel = panel
            panel.orderFrontRegardless()
        }

        if !isLocked {
            lockedSince = Date()
            sessionKeyCount = 0
        }

        isLocked = true
        interceptor.isLocked = true
        soundEngine.prepareForSession(style: settings.soundStyle)
    }

    func unlock() {
        guard isLocked || playgroundPanel != nil else { return }
        isLocked = false
        interceptor.isLocked = false
        activeDisplayID = nil
        lockedSince = nil

        playgroundPanel?.orderOut(nil)
        playgroundPanel = nil
        engine.reset()
        soundEngine.endSession()
    }

    /// Selects a monitor; if already locked, moves the active playground directly to that monitor.
    func selectDisplay(_ display: DisplayInfo) {
        settings.selectDisplay(display)
        if isLocked {
            lock(on: display.id)
        }
    }

    // MARK: - Status & System Actions

    func refreshStatus() {
        refreshDisplays()
        interceptor.refreshAndRetryIfNeeded()
        applyStatus(interceptor.currentStatus())
        refreshLoginItemStatus()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = loginItemManager.setEnabled(enabled)
        refreshLoginItemStatus()
    }

    func openLoginItemsSettings() {
        loginItemManager.openLoginItemsSettings()
    }

    @ObservationIgnored private var previewStopTask: Task<Void, Never>?

    func previewSound() {
        let style = settings.soundStyle == .silent ? .chimes : settings.soundStyle
        soundEngine.prepareForSession(style: style)
        soundEngine.playFeedback(
            for: "A",
            style: style,
            volume: settings.soundVolume,
            speakLetters: settings.speakLetters,
            bypassThrottle: true
        )
        previewStopTask?.cancel()
        if !isLocked {
            previewStopTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled, let self, !self.isLocked else { return }
                self.soundEngine.endSession()
            }
        }
    }

    func openAccessibilitySettings() {
        openPrivacyPane("Privacy_Accessibility")
    }

    func openInputMonitoringSettings() {
        openPrivacyPane("Privacy_ListenEvent")
    }

    func openSettingsWindow() {
        settingsWindowController.show(controller: self)
    }

    func shutdown() {
        previewStopTask?.cancel()
        previewStopTask = nil
        unlock()
        settingsWindowController.close()
        interceptor.stop()
        displayManager.stopObserving()
    }

    // MARK: - Private wiring

    private func configureServices() {
        interceptor.onToggleShortcut = { [weak self] in
            self?.toggleLock()
        }

        interceptor.onLockedKeyDown = { [weak self] character in
            self?.handleLockedKeyDown(character)
        }

        interceptor.onStatusChanged = { [weak self] status in
            self?.applyStatus(status)
        }

        displayManager.onDisplaysChanged = { [weak self] updated in
            self?.handleDisplaysChanged(updated)
        }
    }

    private func makePlaygroundView() -> PlaygroundView {
        PlaygroundView(
            settings: settings,
            engine: engine,
            onBoundsChange: { [weak self] newSize in
                self?.playgroundSize = newSize
            },
            onPointerBurst: { [weak self] point, size in
                self?.handlePointerBurst(at: point, in: size)
            },
            onPointerTrail: { [weak self] point in
                self?.handlePointerTrail(at: point)
            },
            onPointerEnd: { [weak self] in
                self?.engine.endPointerTrail()
            }
        )
    }

    private func handleLockedKeyDown(_ character: String?) {
        guard isLocked else { return }
        sessionKeyCount += 1

        let bounds = playgroundSize == .zero
            ? (playgroundPanel?.frame.size ?? CGSize(width: 1440, height: 900))
            : playgroundSize

        let reducedMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || settings.reducedIntensity
        engine.spawnKeyPress(
            character: character,
            in: bounds,
            mode: settings.mode,
            theme: settings.theme,
            reducedMotion: reducedMotion
        )

        soundEngine.playFeedback(
            for: character,
            style: settings.soundStyle,
            volume: settings.soundVolume,
            speakLetters: settings.speakLetters
        )
    }

    private func handlePointerBurst(at point: CGPoint, in size: CGSize) {
        guard isLocked else { return }
        sessionKeyCount += 1
        let reducedMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || settings.reducedIntensity
        engine.spawnPointerBurst(
            at: point,
            in: size,
            mode: settings.mode,
            theme: settings.theme,
            reducedMotion: reducedMotion
        )
        soundEngine.playFeedback(
            for: nil,
            style: settings.soundStyle,
            volume: settings.soundVolume,
            speakLetters: false
        )
    }

    private func handlePointerTrail(at point: CGPoint) {
        guard isLocked else { return }
        let reducedMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || settings.reducedIntensity
        engine.spawnPointerTrail(
            at: point,
            theme: settings.theme,
            reducedMotion: reducedMotion
        )
    }

    private func refreshDisplays() {
        displays = displayManager.connectedDisplays()
    }

    private func handleDisplaysChanged(_ updated: [DisplayInfo]) {
        displays = updated
        guard isLocked, let panel = playgroundPanel else { return }

        if let matchingScreen = displayManager.screen(for: panel.displayID) {
            // Re-align frame cleanly when display resolution, scaling, or arrangement changes.
            panel.move(to: matchingScreen, displayID: panel.displayID)
            playgroundSize = matchingScreen.frame.size
        } else {
            // Active display was disconnected; unlock cleanly so the user is never stuck.
            unlock()
        }
    }

    private func applyStatus(_ status: InterceptorStatus) {
        accessibilityGranted = status.accessibilityGranted
        inputMonitoringGranted = status.inputMonitoringGranted
        tapReady = status.tapActive
        secureInputActive = status.secureInputActive
    }

    private func refreshLoginItemStatus() {
        launchAtLogin = loginItemManager.isEnabled
        launchAtLoginRequiresApproval = loginItemManager.requiresApproval
    }

    private func openPrivacyPane(_ anchor: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
