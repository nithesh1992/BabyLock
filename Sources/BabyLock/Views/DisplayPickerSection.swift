import BabyLockCore
import CoreGraphics
import SwiftUI

/// Visual multi-monitor selector cards for choosing which display hosts the playground.
struct DisplayPickerSection: View {
    let displays: [DisplayInfo]
    let selectedID: CGDirectDisplayID?
    let activeLockedID: CGDirectDisplayID?
    let isLocked: Bool
    let onSelect: (DisplayInfo) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Playground Display")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if displays.count > 1 {
                    Text(isLocked ? "Click to move" : "\(displays.count) connected")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                }
            }

            if displays.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "display.trianglebadge.exclamationmark")
                        .foregroundStyle(.secondary)
                    Text("No active displays detected")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                )
            } else {
                VStack(spacing: 6) {
                    ForEach(displays) { display in
                        displayRow(display)
                    }
                }
            }
        }
    }

    private func displayRow(_ display: DisplayInfo) -> some View {
        let isSelected = display.id == selectedID
        let isPlayingHere = isLocked && display.id == activeLockedID

        return Button {
            onSelect(display)
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.06))
                        .frame(width: 30, height: 26)
                    Image(systemName: display.isBuiltIn ? "laptopcomputer" : "display")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                }

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(display.displayName)
                            .font(.system(size: 12.5, weight: .medium))
                            .lineLimit(1)
                        if display.isMain {
                            Text("Main")
                                .font(.system(size: 9.5, weight: .semibold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Color.primary.opacity(0.08)))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text(display.resolutionLabel)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 4)

                if isPlayingHere {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                        Text("Live")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.green)
                    }
                } else if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.08),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
