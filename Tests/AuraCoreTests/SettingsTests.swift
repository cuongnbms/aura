import Foundation
import Testing
@testable import AuraCore

@Suite struct SettingsTests {
    @Test func `names the output language in the panel title`() {
        #expect(TextAction.translate.title(in: .vietnamese) == "Translate to Vietnamese")
        #expect(TextAction.translate.title(in: .simplifiedChinese) == "Translate to Chinese (Simplified)")
        #expect(TextAction.summarize.title(in: .korean) == "Summarize in Korean")
    }

    private func withDefaults(_ body: (UserDefaults) -> Void) throws {
        let name = "aura-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    @Test func `defaults to Haiku and Vietnamese`() throws {
        try withDefaults {
            #expect(Settings(defaults: $0).model == .haiku)
            #expect(Settings(defaults: $0).language == .vietnamese)
        }
    }

    @Test func `keeps the chosen model and language`() throws {
        try withDefaults {
            Settings(defaults: $0).model = .sonnet
            Settings(defaults: $0).language = .japanese
            #expect(Settings(defaults: $0).model == .sonnet)
            #expect(Settings(defaults: $0).language == .japanese)
        }
    }

    // A model that a later version drops must not break the app.
    @Test func `falls back to the defaults for unknown stored values`() throws {
        try withDefaults {
            $0.set("gone", forKey: "model")
            $0.set("gone", forKey: "language")
            #expect(Settings(defaults: $0).model == .haiku)
            #expect(Settings(defaults: $0).language == .vietnamese)
        }
    }
}
