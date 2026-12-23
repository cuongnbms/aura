import AppKit
import SwiftUI

/// Window for entering the Claude API key.
@MainActor
final class KeyWindow {
    private var window: NSWindow?

    func show() {
        let window = window ?? NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView],
                                        backing: .buffered, defer: true)
        window.title = "Aura – Claude API key"
        window.useGlassChrome()
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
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
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                GlassHeader(symbol: "key.fill", title: "Claude API key")
                Text("The key is stored in this Mac’s Keychain.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            SecureField("sk-ant-…", text: $model.key)
                .textFieldStyle(.roundedBorder)
                .controlSize(.large)
                .onSubmit(save)
            if let error = model.error {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.red)
            }
            HStack {
                Link("Create a key in Claude Console", destination: URL(string: "https://platform.claude.com/settings/keys")!)
                    .font(.system(size: 12))
                Spacer()
                Button("Save", action: save)
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
                    .disabled(trimmed.isEmpty)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 18)
        .frame(width: 420)
        .background(GlassBackground().ignoresSafeArea())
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
