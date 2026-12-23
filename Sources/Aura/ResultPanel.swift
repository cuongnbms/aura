import AppKit
import AuraCore
import SwiftUI

@MainActor @Observable
final class ResultModel {
    var text = ""
    var error: String?
    var isRunning = false
    var needsKey = false
}

/// Floating panel shown next to the pointer without activating Aura.
@MainActor
final class ResultPanel: NSPanel {
    private let model = ResultModel()
    private var task: Task<Void, Never>?

    init(enterKey: @escaping () -> Void) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 420, height: 240),
                   styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel],
                   backing: .buffered, defer: true)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        contentView = NSHostingView(rootView: ResultView(model: model) { [weak self] in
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
        title = action.title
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
                for try await fragment in ClaudeClient(apiKey: key).stream(action, text: text) {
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

private struct ResultView: View {
    let model: ResultModel
    let enterKey: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if !model.text.isEmpty { Text(model.text).textSelection(.enabled) }
                    if let error = model.error { Text(error).foregroundStyle(.red) }
                    if model.needsKey {
                        if model.error == nil { Text("Aura cần Claude API key để chạy.") }
                        Button("Nhập API key…", action: enterKey)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            Divider()
            HStack {
                if model.isRunning { ProgressView().controlSize(.small) }
                Spacer()
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(model.text, forType: .string)
                }
                .disabled(model.text.isEmpty || model.isRunning)
            }
            .padding(8)
        }
        .frame(minWidth: 280, minHeight: 140)
    }
}
