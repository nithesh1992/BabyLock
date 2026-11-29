import Foundation

/// Interactive playground content modes tailored to different toddler moods and ages.
public enum PlaygroundMode: String, CaseIterable, Identifiable, Sendable, Codable {
    case magicMix
    case abc123
    case animals
    case bubbles

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .magicMix: return "Magic Mix"
        case .abc123: return "ABC & 123"
        case .animals: return "Animal Friends"
        case .bubbles: return "Shapes & Bubbles"
        }
    }

    public var shortTitle: String {
        switch self {
        case .magicMix: return "Mix"
        case .abc123: return "ABC"
        case .animals: return "Animals"
        case .bubbles: return "Bubbles"
        }
    }

    public var subtitle: String {
        switch self {
        case .magicMix: return "Colorful emojis, letters, and ripples"
        case .abc123: return "Big rounded letters paired with A-to-Z friends"
        case .animals: return "Cheerful animals, nature, and bouncy bursts"
        case .bubbles: return "Gentle pastel bubbles, stars, and hearts"
        }
    }

    public var symbolName: String {
        switch self {
        case .magicMix: return "sparkles"
        case .abc123: return "textformat.abc"
        case .animals: return "pawprint.fill"
        case .bubbles: return "bubbles.and.sparkles.fill"
        }
    }

    public var emojis: [String] {
        switch self {
        case .magicMix:
            return [
                "🐶", "🐱", "🐰", "🦊", "🐻", "🐼", "🐨", "🐯", "🦁", "🐮",
                "🐷", "🐸", "🐵", "🐥", "🦄", "🐝", "🦋", "🐢", "🐙", "🐳",
                "🐬", "🌈", "⭐️", "🌟", "🍎", "🍓", "🍌", "🎈", "🎉", "🌸",
                "🌼", "🚗", "🚀", "⚽️", "🎵", "❤️"
            ]
        case .abc123:
            return [
                "⭐️", "🌟", "🎈", "🎨", "🧩", "📚", "🌈", "🎵", "🚀", "🦄"
            ]
        case .animals:
            return [
                "🐶", "🐱", "🐰", "🦊", "🐻", "🐼", "🐨", "🐯", "🦁", "🐮",
                "🐷", "🐸", "🐵", "🐥", "🦄", "🐝", "🦋", "🐢", "🐙", "🐳",
                "🐬", "🦒", "🐘", "🦓", "🐧", "🦉", "🐞", "🦕", "🦖", "🦆"
            ]
        case .bubbles:
            return ["🫧", "⭐️", "✨", "💛", "💜", "💙", "🩷", "🌈", "☁️", "🌙"]
        }
    }
}
