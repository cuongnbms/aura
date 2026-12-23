import AppKit
import AuraCore
import os

/// Receives the selected text from macOS Services.
/// The method names must match the `NSMessage` values in Resources/Info.plist.
@MainActor
final class ServiceProvider: NSObject {
    private let panel: ResultPanel
    private let logger = Logger(subsystem: "local.aura.Aura", category: "services")

    init(panel: ResultPanel) {
        self.panel = panel
    }

    @objc func translate(_ pboard: NSPasteboard, userData: String,
                         error: AutoreleasingUnsafeMutablePointer<NSString>) {
        handle(.translate, pboard: pboard, error: error)
    }

    @objc func summarize(_ pboard: NSPasteboard, userData: String,
                         error: AutoreleasingUnsafeMutablePointer<NSString>) {
        handle(.summarize, pboard: pboard, error: error)
    }

    private func handle(_ action: TextAction, pboard: NSPasteboard,
                        error: AutoreleasingUnsafeMutablePointer<NSString>) {
        guard let text = pboard.string(forType: .string), !text.isEmpty else {
            logger.error("\(action.rawValue, privacy: .public): no text on pasteboard")
            error.pointee = "Aura did not receive any text."
            return
        }
        // Log only the length: the selection may be private.
        logger.notice("\(action.rawValue, privacy: .public): received \(text.count, privacy: .public) characters")
        panel.run(action, on: text)
    }
}
