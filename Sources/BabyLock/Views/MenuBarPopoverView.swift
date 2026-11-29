import AppKit
import BabyLockArt
import BabyLockCore
import SwiftUI

/// Modern macOS Control Center-inspired SwiftUI popover hosted by `MenuBarExtra(.window)`.
struct MenuBarPopoverView: View {
    let controller: AppController
    @Environment(\.dismiss) private var dismiss

    @MainActor private static let appIcon = Art.appIconImage(size: 72)

    var body: some View {
        @Bindable var settings = controller.settings

        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if controller.needsPermissions || controller.secureInputActive {
                PermissionBannerView(controller: controller)
            }

            primaryLockButton

            DisplayPickerSection(
                displays: controller.displays,
                selectedID: controller.targetDisplay?.id,
                activeLockedID: controller.activeDisplayID,
                isLocked: controller.isLocked,
                onSelect: { display in
                    controller.selectDisplay(display)
                }
            )

            playgroundCustomizationSection

            audioSection(volume: $settings.soundVolume)

            Divider()

            footerSection
        }
        .padding(14)
        .frame(width: 320)
        .onAppear {
            controller.refreshStatus()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 10) {
            Image(nsImage: Self.appIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: 34, height: 34)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("BabyLock")
                    .font(.system(size: 14, weight: .semibold))
                statusSubtitle
            }

            Spacer()

            Button {
                dismiss()
                controller.openSettingsWindow()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Open BabyLock Settings")
        }
    }

    private var statusSubtitle: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusColor)
                .frame(width: 7, height: 7)

            if controller.isLocked {
                Text("Locked · \(controller.sessionKeyCount) taps")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            } else if controller.needsPermissions {
                Text("Needs permissions")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.orange)
            } else {
                Text("Ready")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var statusColor: Color {
        if controller.isLocked { return .green }
        if controller.needsPermissions { return .orange }
        return .secondary.opacity(0.55)
    }

    // MARK: - Primary Action

    private var primaryLockButton: some View {
        let isLocked = controller.isLocked
        let canLock = !controller.displays.isEmpty
        let gradient = isLocked
            ? LinearGradient(
                colors: [Color(red: 0.94, green: 0.34, blue: 0.48), Color(red: 0.96, green: 0.54, blue: 0.36)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            : LinearGradient(
                colors: [Color(red: 0.36, green: 0.36, blue: 0.94), Color(red: 0.61, green: 0.36, blue: 0.96)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

        return Button {
            if isLocked {
                controller.unlock()
            } else {
                controller.lock()
                if controller.isLocked {
                    dismiss()
                }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isLocked ? "lock.open.fill" : "lock.fill")
                    .font(.system(size: 14, weight: .semibold))
                Text(isLocked ? "Unlock Keyboard" : "Lock Keyboard")
                    .font(.system(size: 13.5, weight: .semibold))
                Spacer()
                Text("⌃⌥⌘L")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.white.opacity(0.22)))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(gradient))
            .shadow(color: Color.black.opacity(0.14), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
        .disabled(!isLocked && !canLock)
        .opacity((!isLocked && !canLock) ? 0.55 : 1)
    }

    // MARK: - Theme & Mode

    private var playgroundCustomizationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Theme & Mode")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                ForEach(PlaygroundTheme.allCases) { theme in
                    themeSwatch(theme, isSelected: controller.settings.theme == theme)
                }
            }

            HStack(spacing: 6) {
                ForEach(PlaygroundMode.allCases) { mode in
                    modePill(mode, isSelected: controller.settings.mode == mode)
                }
            }
        }
    }

    private func themeSwatch(_ theme: PlaygroundTheme, isSelected: Bool) -> some View {
        let pair = theme.previewColors
        return Button {
            controller.settings.theme = theme
        } label: {
            VStack(spacing: 4) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [pair.0.swiftUIColor(), pair.1.swiftUIColor()],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 28, height: 28)
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.35), radius: 2)
                        }
                    }
                    .overlay(
                        Circle()
                            .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: isSelected ? 2 : 1)
                            .padding(-2)
                    )

                Text(theme.title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(theme.subtitle)
    }

    private func modePill(_ mode: PlaygroundMode, isSelected: Bool) -> some View {
        Button {
            controller.settings.mode = mode
        } label: {
            VStack(spacing: 3) {
                Image(systemName: mode.symbolName)
                    .font(.system(size: 12, weight: .medium))
                Text(mode.shortTitle)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
            }
            .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help(mode.subtitle)
    }

    // MARK: - Audio

    private func audioSection(volume: Binding<Double>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Sound")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if controller.settings.soundStyle.isAudible {
                    Button {
                        controller.settings.speakLetters.toggle()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: controller.settings.speakLetters ? "waveform.circle.fill" : "waveform.circle")
                                .font(.system(size: 11))
                            Text("Say ABCs")
                                .font(.system(size: 10.5, weight: .medium))
                        }
                        .foregroundStyle(controller.settings.speakLetters ? Color.accentColor : .secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(
                            Capsule()
                                .fill(controller.settings.speakLetters ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.05))
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Gently speak typed letters and numbers")
                }
            }

            HStack(spacing: 6) {
                ForEach(SoundStyle.allCases) { style in
                    let selected = controller.settings.soundStyle == style
                    Button {
                        controller.settings.soundStyle = style
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: style.symbolName)
                                .font(.system(size: 11))
                            Text(style.shortTitle)
                                .font(.system(size: 11.5, weight: selected ? .semibold : .regular))
                        }
                        .foregroundStyle(selected ? Color.accentColor : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(selected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(selected ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if controller.settings.soundStyle.isAudible {
                HStack(spacing: 8) {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Slider(value: volume, in: AppSettings.volumeRange)
                        .controlSize(.small)
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Footer

    private var footerSection: some View {
        HStack {
            Button {
                dismiss()
                controller.openSettingsWindow()
            } label: {
                Label("Settings…", systemImage: "slider.horizontal.3")
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            Spacer()

            Button {
                NSApp.terminate(nil)
            } label: {
                Text("Quit BabyLock")
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
    }
}
