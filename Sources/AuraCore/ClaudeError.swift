import Foundation

public enum ClaudeError: Error, Equatable {
    case api(status: Int, type: String, message: String)
    case refused
    case truncated
    case interrupted
}

extension ClaudeError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .api(401, _, _): "The API key is invalid or has expired."
        case .api(_, "overloaded_error", _): "Claude is overloaded. Try again in a few minutes."
        case .api(let status, let type, let message): "Claude API error \(status) (\(type)): \(message)"
        case .refused: "Claude declined to process this text."
        case .truncated: "The result was cut off because it is too long. Select a shorter passage."
        case .interrupted: "The connection was lost before the result was complete."
        }
    }
}
