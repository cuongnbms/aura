import Foundation

public enum ClaudeModel: String, CaseIterable, Sendable {
    case haiku = "claude-haiku-5-5"
    case sonnet = "claude-sonnet-5-6"
    case opus = "claude-opus-5-6"

    public var label: String {
        switch self {
        case .haiku: "Haiku 5.5"
        case .sonnet: "Sonnet 5.6"
        case .opus: "Opus 5.6"
        }
    }
}

/// The raw value is what is stored and what the prompts call the language.
public enum OutputLanguage: String, CaseIterable, Sendable {
    case vietnamese = "Vietnamese"
    case english = "English"
    case japanese = "Japanese"
    case korean = "Korean"
    case simplifiedChinese = "Simplified Chinese"
    case traditionalChinese = "Traditional Chinese"
    case french = "French"
    case german = "German"
    case spanish = "Spanish"

    public var label: String {
        switch self {
        case .simplifiedChinese: "Chinese (Simplified)"
        case .traditionalChinese: "Chinese (Traditional)"
        default: rawValue
        }
    }
}

/// The user's choices, kept in UserDefaults. A missing or unknown value reads as the default.
public struct Settings {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var model: ClaudeModel {
        get { ClaudeModel(rawValue: defaults.string(forKey: "model") ?? "") ?? .haiku }
        nonmutating set { defaults.set(newValue.rawValue, forKey: "model") }
    }

    public var language: OutputLanguage {
        get { OutputLanguage(rawValue: defaults.string(forKey: "language") ?? "") ?? .vietnamese }
        nonmutating set { defaults.set(newValue.rawValue, forKey: "language") }
    }
}
