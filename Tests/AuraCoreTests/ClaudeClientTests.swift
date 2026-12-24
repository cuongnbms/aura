import Foundation
import Testing
@testable import AuraCore

/// Answers URLSession requests in place of the network and records what was sent.
final class StubProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var status = 200
    nonisolated(unsafe) static var body = ""
    nonisolated(unsafe) static var request: URLRequest?
    nonisolated(unsafe) static var sentBody = Data()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        Self.request = request
        Self.sentBody = request.httpBodyStream.map(Self.read) ?? request.httpBody ?? Data()
        let response = HTTPURLResponse(url: request.url!, statusCode: Self.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(Self.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    private static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
            data.append(contentsOf: buffer[..<count])
        }
        return data
    }
}

@Suite(.serialized) struct ClaudeClientTests {
    private func run(_ action: TextAction = .translate, text: String = "안녕하세요", status: Int = 200,
                     model: ClaudeModel = .haiku, language: OutputLanguage = .vietnamese, body: String) async -> (output: String, error: ClaudeError?) {
        StubProtocol.status = status
        StubProtocol.body = body
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        let client = ClaudeClient(apiKey: "test-key", session: URLSession(configuration: configuration))
        var output = ""
        do {
            for try await fragment in client.stream(action, text: text, model: model, language: language) { output += fragment }
            return (output, nil)
        } catch {
            return (output, error as? ClaudeError)
        }
    }

    private func delta(_ text: String) -> String {
        "event: content_block_delta\ndata: {\"type\": \"content_block_delta\", \"index\": 0, \"delta\": {\"type\": \"text_delta\", \"text\": \"\(text)\"}}\n\n"
    }
    private func stop(_ reason: String) -> String {
        "event: message_delta\ndata: {\"type\": \"message_delta\", \"delta\": {\"stop_reason\": \"\(reason)\"}}\n\n"
            + "event: message_stop\ndata: {\"type\": \"message_stop\"}\n\n"
    }

    @Test func `joins text deltas and ignores other events`() async {
        let result = await run(body: "event: ping\ndata: {\"type\": \"ping\"}\n\n"
            + "event: new_kind\ndata: {\"type\": \"new_kind\"}\n\n"
            + "event: content_block_delta\ndata: {\"type\": \"content_block_delta\", \"index\": 0, \"delta\": {\"type\": \"thinking_delta\", \"thinking\": \"hmm\"}}\n\n"
            + delta("Xin ") + delta("chào") + stop("end_turn"))
        #expect(result.output == "Xin chào")
        #expect(result.error == nil)
    }

    @Test func `sends a Haiku streaming request with the selection and key`() async throws {
        _ = await run(.summarize, text: "회의는 3시", body: stop("end_turn"))
        let request = try #require(StubProtocol.request)
        #expect(request.url?.absoluteString == "https://api.anthropic.com/v1/messages")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "x-api-key") == "test-key")
        #expect(request.value(forHTTPHeaderField: "anthropic-version") == "2026-10-21")
        #expect(request.value(forHTTPHeaderField: "content-type") == "application/json")
        let json = try #require(JSONSerialization.jsonObject(with: StubProtocol.sentBody) as? [String: Any])
        #expect(json["model"] as? String == "claude-haiku-5-5")
        #expect(json["stream"] as? Bool == true)
        #expect((json["thinking"] as? [String: String]) == ["type": "disabled"])
        #expect((json["system"] as? String)?.contains("Summarize") == true)
        let messages = try #require(json["messages"] as? [[String: String]])
        #expect(messages.first?["content"]?.contains("<selected_text>\n회의는 3시\n</selected_text>") == true)
    }

    // With the request only in the system prompt, Haiku sometimes echoed the Korean text back.
    @Test func `asks for the Vietnamese translation after the selection`() async throws {
        _ = await run(.translate, text: "회의는 3시", body: stop("end_turn"))
        let json = try #require(JSONSerialization.jsonObject(with: StubProtocol.sentBody) as? [String: Any])
        let messages = try #require(json["messages"] as? [[String: String]])
        #expect(messages == [["role": "user", "content": """
            <selected_text>
            회의는 3시
            </selected_text>

            Vietnamese translation of the text above:
            """]])
    }

    // With the language named only after the selection, Haiku summarized some Korean messages in Korean.
    @Test func `asks for the Vietnamese summary before and after the selection`() async throws {
        _ = await run(.summarize, text: "Hello, 회의는 3시", body: stop("end_turn"))
        let json = try #require(JSONSerialization.jsonObject(with: StubProtocol.sentBody) as? [String: Any])
        let messages = try #require(json["messages"] as? [[String: String]])
        #expect(messages == [["role": "user", "content": """
            Write a Vietnamese summary of the selected text below.

            <selected_text>
            Hello, 회의는 3시
            </selected_text>

            Summarize the text above in a few short lines for a reader who understands only Vietnamese. Write the whole summary in Vietnamese.
            """]])
        #expect((json["system"] as? String)?.contains("The reader understands only Vietnamese") == true)
    }

    // These models reject disabled thinking with a 400.
    @Test(arguments: [(ClaudeModel.sonnet, "claude-sonnet-5-6"), (.opus, "claude-opus-5-6")])
    func `asks Sonnet and Opus for low effort instead of disabled thinking`(model: ClaudeModel, id: String) async throws {
        _ = await run(model: model, body: stop("end_turn"))
        let json = try #require(JSONSerialization.jsonObject(with: StubProtocol.sentBody) as? [String: Any])
        #expect(json["model"] as? String == id)
        #expect(json["thinking"] == nil)
        #expect((json["output_config"] as? [String: String]) == ["effort": "low"])
    }

    @Test func `asks for the chosen output language`() async throws {
        let cues = [
            (TextAction.translate, "", "Japanese translation of the text above:"),
            (.summarize, "Write a Japanese summary of the selected text below.\n\n",
             "Summarize the text above in a few short lines for a reader who understands only Japanese. Write the whole summary in Japanese."),
        ]
        for (action, opening, cue) in cues {
            _ = await run(action, text: "Hello", language: .japanese, body: stop("end_turn"))
            let json = try #require(JSONSerialization.jsonObject(with: StubProtocol.sentBody) as? [String: Any])
            let system = try #require(json["system"] as? String)
            #expect(system.contains("Japanese"))
            #expect(!system.contains("Vietnamese"))
            #expect((json["messages"] as? [[String: String]])?.first?["content"]
                == "\(opening)<selected_text>\nHello\n</selected_text>\n\n\(cue)")
        }
    }

    @Test func `reports an HTTP error with its type and message`() async {
        let result = await run(status: 401, body: #"{"type":"error","error":{"type":"authentication_error","message":"invalid x-api-key"}}"#)
        #expect(result.error == .api(status: 401, type: "authentication_error", message: "invalid x-api-key"))
    }

    @Test func `keeps partial text and reports an error event inside a 200 stream`() async {
        let result = await run(body: delta("Xin")
            + "event: error\ndata: {\"type\": \"error\", \"error\": {\"type\": \"overloaded_error\", \"message\": \"Overloaded\"}}\n\n")
        #expect(result.output == "Xin")
        #expect(result.error == .api(status: 200, type: "overloaded_error", message: "Overloaded"))
    }

    @Test func `reports a refusal`() async {
        #expect(await run(body: stop("refusal")).error == .refused)
    }

    @Test func `reports output cut at the token limit`() async {
        let result = await run(body: delta("Xin") + stop("max_tokens"))
        #expect(result.output == "Xin")
        #expect(result.error == .truncated)
    }

    @Test func `reports a stream that ends without message_stop`() async {
        #expect(await run(body: delta("Xin")).error == .interrupted)
    }
}
