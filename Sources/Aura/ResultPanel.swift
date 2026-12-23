import AppKit
import AuraCore
import SwiftUI

@MainActor @Observable
final class ResultModel {
    var text = ""
    var error: String?
    var isRunning = false
    var needsKey = false
    var action = TextAction.translate
    var title = ""
    var copied = false

    func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}

/// Floating panel shown next to the pointer without activating Aura.
@MainActor
final class ResultPanel: NSPanel {
    private let model = ResultModel()
    private var task: Task<Void, Never>?

    init(enterKey: @escaping () -> Void) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 420, height: 240),
                   styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .nonactivatingPanel],
                   backing: .buffered, defer: true)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        useGlassChrome()
        // The header has its own close button; Esc and ⌘W still close the panel.
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        contentView = NSHostingView(rootView: ResultView(model: model, close: { [weak self] in self?.close() }) { [weak self] in
            self?.close()
            enterKey()
        })
    }

    override var canBecomeKey: Bool { true }

    /// Esc closes the panel.
    override func cancelOperation(_ sender: Any?) { close() }

    override func close() {
        task?.cancel()
        super.close()
    }

    func run(_ action: TextAction, on text: String) {
        task?.cancel()
        // Read once, so a change in the menu applies to the next run and not to this one.
        let settings = Settings()
        let (claude, language) = (settings.model, settings.language)
        title = action.title(in: language)
        model.action = action
        model.title = title
        model.copied = false
        model.text = ""
        model.error = nil
        model.needsKey = false
        model.isRunning = true
        setContentSize(NSSize(width: 420, height: 240))
        moveNearPointer()
        orderFrontRegardless()
        makeKey()

        task = Task { [model] in
            do {
                // Off the main thread: macOS may ask the user to allow Keychain access.
                guard let key = try await Task.detached(operation: { try APIKeyStore.load() }).value else {
                    if Task.isCancelled { return }
                    model.needsKey = true
                    model.isRunning = false
                    return
                }
                for try await fragment in ClaudeClient(apiKey: key).stream(action, text: text, model: claude, language: language) {
                    if Task.isCancelled { return }
                    model.text += fragment
                }
                if Task.isCancelled { return }
            } catch {
                if Task.isCancelled { return }
                model.error = error.localizedDescription
                if case ClaudeError.api(401, _, _) = error { model.needsKey = true }
            }
            model.isRunning = false
        }
    }

    private func moveNearPointer() {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let x = min(max(pointer.x + 12, area.minX), area.maxX - frame.width)
        let y = min(max(pointer.y - 12 - frame.height, area.minY), area.maxY - frame.height)
        setFrameOrigin(NSPoint(x: x, y: y))
    }
}

private extension TextAction {
    var symbol: String {
        switch self {
        case .translate: "character.bubble"
        case .summarize: "text.alignleft"
        }
    }

    var progress: String {
        switch self {
        case .translate: "Translating…"
        case .summarize: "Summarizing…"
        }
    }
}

private struct ResultView: View {
    let model: ResultModel
    let close: () -> Void
    let enterKey: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                GlassHeader(symbol: model.action.symbol, title: model.title)
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("Close (esc)")
                .accessibilityLabel("Close")
            }
            .padding(.horizontal, 16)
            .padding(.top, 13)
            .padding(.bottom, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !model.text.isEmpty {
                        Text(model.text)
                            .font(.system(size: 14))
                            .lineSpacing(5)
                            .textSelection(.enabled)
                            .frame(maxWidth: 600, alignment: .leading)
                    } else if model.isRunning {
                        Text(model.action.progress).font(.system(size: 14)).foregroundStyle(.secondary)
                    }
                    if let error = model.error {
                        Notice(symbol: "exclamationmark.triangle.fill", tint: .red, text: error)
                    }
                    if model.needsKey {
                        if model.error == nil {
                            Notice(symbol: "key.fill", tint: Aura.violet, text: "Aura needs a Claude API key.")
                        }
                        Button("Enter API Key…", action: enterKey).controlSize(.large)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }

            HStack {
                Text("esc to close").font(.system(size: 11)).foregroundStyle(.tertiary)
                Spacer()
                Button(action: model.copy) {
                    Label(model.copied ? "Copied" : "Copy", systemImage: model.copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.borderless)
                .disabled(model.text.isEmpty || model.isRunning)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 11)
        }
        .frame(minWidth: 280, minHeight: 140)
        .overlay(alignment: .top) {
            if model.isRunning { AuraStreak().transition(.opacity) }
        }
        .animation(.easeOut(duration: 0.4), value: model.isRunning)
        .background(GlassBackground())
        .ignoresSafeArea()
    }
}

/// A tinted block for an error or a missing key.
private struct Notice: View {
    let symbol: String
    let tint: Color
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint)
            Text(text).font(.system(size: 13)).lineSpacing(3).textSelection(.enabled)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
