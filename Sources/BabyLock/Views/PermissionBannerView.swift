import SwiftUI

/// Guides the parent through required macOS Accessibility & Input Monitoring permissions
/// and alerts if another app has Secure Keyboard Entry enabled.
struct PermissionBannerView: View {
    let controller: AppController

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if controller.needsPermissions {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "hand.raised.fill")
                            .foregroundStyle(.orange)
                        Text("Permissions Required")
                            .font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Button {
                            controller.refreshStatus()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .buttonStyle(.borderless)
                        .help("Re-check permissions")
                    }

                    Text("Enable both macOS privacy toggles so BabyLock can safely intercept keystrokes.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    permissionRow(
                        title: "Accessibility",
                        granted: controller.accessibilityGranted,
                        action: controller.openAccessibilitySettings
                    )

                    permissionRow(
                        title: "Input Monitoring",
                        granted: controller.inputMonitoringGranted,
                        action: controller.openInputMonitoringSettings
                    )
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.orange.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.orange.opacity(0.28), lineWidth: 1)
                )
            }

            if controller.secureInputActive {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .foregroundStyle(.orange)
                        .font(.system(size: 13))
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Secure Keyboard Entry Active")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Another app (such as a password field or Terminal) is temporarily blocking global key capture.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(9)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.yellow.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.orange.opacity(0.25), lineWidth: 1)
                )
            }
        }
    }

    private func permissionRow(title: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(granted ? .green : .orange)
                .font(.system(size: 13))
            Text(title)
                .font(.system(size: 12, weight: .medium))
            Spacer()
            if granted {
                Text("Enabled")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            } else {
                Button("Open Settings", action: action)
                    .controlSize(.small)
                    .buttonStyle(.bordered)
            }
        }
    }
}
