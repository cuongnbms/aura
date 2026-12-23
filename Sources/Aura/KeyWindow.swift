import AppKit
import SwiftUI

/// Window for entering the Claude API key.
@MainActor
final class KeyWindow {
    private var window: NSWindow?

    func show() {
        let window = window ?? NSWindow(contentRect: .zero, styleMask: [.titled, .closable],
                                        backing: .buffered, defer: true)
        window.title = "Aura – Claude API key"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: KeyView(model: KeyModel()) { [weak window] in window?.close() })
        window.setContentSize(window.contentView!.fittingSize)
        window.center()
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

// A model instead of @State: the @State macro ships only with Xcode, not the Command Line Tools.
@MainActor @Observable
private final class KeyModel {
    var key = ""
    var error: String?
}

private struct KeyView: View {
    @Bindable var model: KeyModel
    let close: () -> Void

    private var trimmed: String { model.key.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Key được lưu trong Keychain của máy này.").foregroundStyle(.secondary)
            SecureField("sk-ant-…", text: $model.key).onSubmit(save)
            if let error = model.error { Text(error).foregroundStyle(.red) }
            HStack {
                Link("Tạo key trên Claude Console", destination: URL(string: "https://platform.claude.com/settings/keys")!)
                Spacer()
                Button("Lưu", action: save).keyboardShortcut(.defaultAction).disabled(trimmed.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        do {
            try APIKeyStore.save(trimmed)
            close()
        } catch {
            model.error = error.localizedDescription
        }
    }
}
