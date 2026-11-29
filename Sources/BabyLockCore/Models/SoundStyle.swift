import Foundation

/// Audio feedback style played on keypresses and playground taps.
public enum SoundStyle: String, CaseIterable, Identifiable, Sendable, Codable {
    case chimes
    case systemPops
    case silent

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .chimes: return "Musical Chimes"
        case .systemPops: return "Playful Pops"
        case .silent: return "Silent"
        }
    }

    public var shortTitle: String {
        switch self {
        case .chimes: return "Chimes"
        case .systemPops: return "Pops"
        case .silent: return "Off"
        }
    }

    public var symbolName: String {
        switch self {
        case .chimes: return "music.note"
        case .systemPops: return "speaker.wave.2.fill"
        case .silent: return "speaker.slash.fill"
        }
    }

    public var isAudible: Bool {
        self != .silent
    }
}
