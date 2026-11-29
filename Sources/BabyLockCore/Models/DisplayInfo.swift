import CoreGraphics
import Foundation

/// Unprocessed display metadata captured from AppKit / CoreGraphics.
public struct RawDisplayDescriptor: Sendable, Hashable {
    public let id: CGDirectDisplayID
    public let name: String
    public let width: Int
    public let height: Int
    public let isMain: Bool
    public let isBuiltIn: Bool

    public init(
        id: CGDirectDisplayID,
        name: String,
        width: Int,
        height: Int,
        isMain: Bool,
        isBuiltIn: Bool
    ) {
        self.id = id
        self.name = name
        self.width = width
        self.height = height
        self.isMain = isMain
        self.isBuiltIn = isBuiltIn
    }
}

/// Stable, disambiguated representation of a connected macOS display.
public struct DisplayInfo: Identifiable, Hashable, Sendable {
    public let id: CGDirectDisplayID
    public let rawName: String
    public let displayName: String
    public let width: Int
    public let height: Int
    public let isMain: Bool
    public let isBuiltIn: Bool

    public init(
        id: CGDirectDisplayID,
        rawName: String,
        displayName: String,
        width: Int,
        height: Int,
        isMain: Bool,
        isBuiltIn: Bool
    ) {
        self.id = id
        self.rawName = rawName
        self.displayName = displayName
        self.width = width
        self.height = height
        self.isMain = isMain
        self.isBuiltIn = isBuiltIn
    }

    public var resolutionLabel: String {
        "\(width) × \(height)"
    }
}

/// Pure display naming and selection logic, separated from `NSScreen` for unit testing.
public enum DisplayResolver {
    /// Converts raw displays into `DisplayInfo`, numbering identical monitor names (e.g. "Studio Display (1)").
    public static func disambiguate(_ rawDisplays: [RawDisplayDescriptor]) -> [DisplayInfo] {
        var nameCounts: [String: Int] = [:]
        for raw in rawDisplays {
            nameCounts[raw.name, default: 0] += 1
        }

        var seenIndices: [String: Int] = [:]
        return rawDisplays.map { raw in
            let count = nameCounts[raw.name] ?? 1
            let displayName: String
            if count > 1 {
                let index = (seenIndices[raw.name] ?? 0) + 1
                seenIndices[raw.name] = index
                displayName = "\(raw.name) (\(index))"
            } else {
                displayName = raw.name
            }
            return DisplayInfo(
                id: raw.id,
                rawName: raw.name,
                displayName: displayName,
                width: raw.width,
                height: raw.height,
                isMain: raw.isMain,
                isBuiltIn: raw.isBuiltIn
            )
        }
    }

    /// Selects the target display by saved hardware ID, then name fallback, then external monitor preference.
    /// Returns `nil` safely when no displays are attached.
    public static func preferredDisplay(
        from displays: [DisplayInfo],
        savedID: CGDirectDisplayID?,
        savedName: String?
    ) -> DisplayInfo? {
        guard !displays.isEmpty else { return nil }

        if let savedID, let exactMatch = displays.first(where: { $0.id == savedID }) {
            return exactMatch
        }

        if let savedName, !savedName.isEmpty {
            if let nameMatch = displays.first(where: { $0.displayName == savedName || $0.rawName == savedName }) {
                return nameMatch
            }
        }

        // Default to an external display when available so the parent's primary laptop display stays free.
        if let external = displays.last(where: { !$0.isBuiltIn }) {
            return external
        }

        return displays.last
    }
}
