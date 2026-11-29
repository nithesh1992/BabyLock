import BabyLockArt
import BabyLockCore
import SwiftUI

/// Native macOS grouped Settings window built in SwiftUI.
struct SettingsView: View {
    @MainActor private static let aboutIcon = Art.appIconImage(size: 160)
    let controller: AppController

    var body: some View {
        TabView {
            generalTab
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }

            playgroundTab
                .tabItem {
                    Label("Playground", systemImage: "sparkles")
                }

            audioTab
                .tabItem {
                    Label("Audio", systemImage: "speaker.wave.2")
                }

            aboutTab
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 470, height: 400)
        .onAppear {
            controller.refreshStatus()
        }
    }

    // MARK: - General

    private var generalTab: some View {
        @Bindable var settings = controller.settings

        let launchBinding = Binding<Bool>(
            get: { controller.launchAtLogin },
            set: { controller.setLaunchAtLogin($0) }
        )

        return Form {
            Section("Startup & Controls") {
                Toggle("Launch BabyLock at Login", isOn: launchBinding)

                if controller.launchAtLoginRequiresApproval {
                    HStack {
                        Text("Waiting for approval in System Settings → Login Items.")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("Open…", action: controller.openLoginItemsSettings)
                            .controlSize(.small)
                    }
                }

                if let error = controller.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Toggle("Show subtle unlock hint on playground", isOn: $settings.showUnlockHint)

                LabeledContent("Global Toggle Shortcut") {
                    Text("⌃⌥⌘L")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                }
            }

            Section("macOS Privacy & Diagnostics") {
                permissionStatusRow(
                    label: "Accessibility",
                    granted: controller.accessibilityGranted,
                    action: controller.openAccessibilitySettings
                )
                permissionStatusRow(
                    label: "Input Monitoring",
                    granted: controller.inputMonitoringGranted,
                    action: controller.openInputMonitoringSettings
                )
                LabeledContent("Secure Keyboard Entry") {
                    Text(controller.secureInputActive ? "Active in another app" : "Clear")
                        .foregroundStyle(controller.secureInputActive ? .orange : .secondary)
                }

                HStack {
                    Spacer()
                    Button("Refresh Diagnostics") {
                        controller.refreshStatus()
                    }
                    .controlSize(.small)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func permissionStatusRow(label: String, granted: Bool, action: @escaping () -> Void) -> some View {
        LabeledContent(label) {
            HStack(spacing: 8) {
                Label(granted ? "Granted" : "Required", systemImage: granted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(granted ? .green : .orange)
                if !granted {
                    Button("Open Settings", action: action)
                        .controlSize(.small)
                }
            }
        }
    }

    // MARK: - Playground

    private var playgroundTab: some View {
        @Bindable var settings = controller.settings
        let previewPair = settings.theme.previewColors

        return Form {
            Section {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [previewPair.0.swiftUIColor(), previewPair.1.swiftUIColor()],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 68)

                    HStack(spacing: 14) {
                        ForEach(Array(settings.mode.emojis.prefix(5).enumerated()), id: \.offset) { _, emoji in
                            Text(emoji)
                                .font(.system(size: 26))
                                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                        }
                    }
                }
            }

            Section("Visual Style") {
                Picker("Theme", selection: $settings.theme) {
                    ForEach(PlaygroundTheme.allCases) { theme in
                        Text(theme.fullName).tag(theme)
                    }
                }

                Picker("Content Mode", selection: $settings.mode) {
                    ForEach(PlaygroundMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
            }

            Section("Motion & Interaction") {
                Toggle("Ambient floating shapes while idle", isOn: $settings.ambientAnimations)
                Toggle("Mouse & trackpad sparkle trails", isOn: $settings.pointerSparkles)
                Toggle("Gentle motion (calmer speed & bursts)", isOn: $settings.reducedIntensity)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Audio

    private var audioTab: some View {
        @Bindable var settings = controller.settings

        return Form {
            Section("Sound Effects") {
                Picker("Sound Style", selection: $settings.soundStyle) {
                    ForEach(SoundStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }

                LabeledContent("Volume (\(Int((settings.soundVolume * 100).rounded()))%)") {
                    HStack(spacing: 10) {
                        Slider(value: $settings.soundVolume, in: AppSettings.volumeRange)
                            .frame(width: 160)
                            .disabled(!settings.soundStyle.isAudible)
                        Button("Test") {
                            controller.previewSound()
                        }
                        .controlSize(.small)
                        .disabled(!settings.soundStyle.isAudible)
                    }
                }

                Text("Volume is capped at 70% and throttled to keep frantic key mashing gentle on little ears.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Early Learning") {
                Toggle("Speak typed letters & numbers", isOn: $settings.speakLetters)
                    .disabled(!settings.soundStyle.isAudible)
                Text("Pairs great with ABC & 123 mode. Uses macOS built-in speech synthesis.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - About

    private var aboutTab: some View {
        VStack(spacing: 12) {
            Image(nsImage: Self.aboutIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: .black.opacity(0.16), radius: 8, y: 4)

            Text("BabyLock")
                .font(.system(size: 20, weight: .bold, design: .rounded))

            Text("Version \(appVersion) · Native macOS Toddler Playground")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("Turns frantic keyboard smashes into colorful animations and gentle musical chimes while keeping your open apps completely safe.")
                .font(.system(size: 12))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 330)

            Divider()
                .frame(width: 240)
                .padding(.vertical, 4)

            Button("Reset Preferences to Defaults") {
                controller.settings.resetToDefaults()
            }
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0"
    }
}
