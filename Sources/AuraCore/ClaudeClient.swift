import Foundation

/// Calls the Claude Messages API over HTTP; Anthropic has no official Swift SDK.
public struct ClaudeClient: Sendable {
    private let apiKey: String
    private let session: URLSession

    public init(apiKey: String, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    /// Streams the result as text fragments. Cancelling the consuming task cancels the request.
    public func stream(_ action: TextAction, text: String, model: ClaudeModel,
                       language: OutputLanguage) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let request = try makeRequest(action, text: text, model: model, language: language)
                    let (bytes, response) = try await session.bytes(for: request)
                    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                    guard status == 200 else {
                        var body = Data()
                        for try await byte in bytes { body.append(byte) }
                        throw Self.apiError(status: status, body: body)
                    }
                    try await Self.read(bytes, status: status) { continuation.yield($0) }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func makeRequest(_ action: TextAction, text: String, model: ClaudeModel,
                             language: OutputLanguage) throws -> URLRequest {
        var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        var body: [String: Any] = [
            "model": model.rawValue,
            "max_tokens": 64_000,
            "stream": true,
            "system": action.systemPrompt(in: language),
            "messages": [["role": "user", "content": action.userMessage(for: text, in: language)]],
        ]
        // The models think by default; with less thinking, the first words appear sooner.
        switch model {
        case .haiku: body["thinking"] = ["type": "disabled"]
        // Thinking cannot be turned off here: the API answers 400.
        case .sonnet, .opus: body["output_config"] = ["effort": "low"]
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private static func read(_ bytes: URLSession.AsyncBytes, status: Int, onText: (String) -> Void) async throws {
        var stopReason: String?
        for try await line in bytes.lines where line.hasPrefix("data:") {
            let data = Data(line.dropFirst("data:".count).utf8)
            guard let event = try? JSONDecoder().decode(StreamEvent.self, from: data) else { continue }
            switch event.type {
            case "content_block_delta":
                if event.delta?.type == "text_delta", let text = event.delta?.text { onText(text) }
            case "message_delta":
                stopReason = event.delta?.stop_reason ?? stopReason
            case "error":
                throw apiError(status: status, body: data)
            case "message_stop":
                switch stopReason {
                case "refusal": throw ClaudeError.refused
                case "max_tokens", "model_context_window_exceeded": throw ClaudeError.truncated
                default: return
                }
            default:
                continue  // The API may add event types.
            }
        }
        throw ClaudeError.interrupted
    }

    private static func apiError(status: Int, body: Data) -> ClaudeError {
        let error = (try? JSONDecoder().decode(ErrorBody.self, from: body))?.error
        return .api(status: status, type: error?.type ?? "unknown", message: error?.message ?? "")
    }
}

private struct StreamEvent: Decodable {
    struct Delta: Decodable {
        let type: String?
        let text: String?
        let stop_reason: String?
    }
    let type: String
    let delta: Delta?
}

private struct ErrorBody: Decodable {
    struct Detail: Decodable {
        let type: String
        let message: String
    }
    let error: Detail
}
