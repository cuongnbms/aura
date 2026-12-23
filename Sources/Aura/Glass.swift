import AppKit
import SwiftUI

/// The blurred system material both windows sit on. It follows light and dark mode.
struct GlassBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

extension NSWindow {
    /// Hides the title bar and lets the content fill the whole window, which is then dragged by its background.
    /// The style mask must contain `.fullSizeContentView`.
    func useGlassChrome() {
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        isMovableByWindowBackground = true
    }
}

/// Icon and title that open both windows.
struct GlassHeader: View {
    let symbol: String
    let title: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Aura.gradient)
            Text(title).font(.system(size: 13, weight: .semibold))
        }
    }
}

enum Aura {
    static let teal = Color(hue: 0.50, saturation: 0.75, brightness: 0.85)
    static let violet = Color(hue: 0.73, saturation: 0.60, brightness: 0.95)
    static let gradient = LinearGradient(colors: [teal, violet], startPoint: .leading, endPoint: .trailing)
}

/// A thin light that sweeps along the top edge while Claude is answering.
struct AuraStreak: View {
    private let period = 1.6
    private let share = 0.45

    var body: some View {
        Group {
            if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                Aura.gradient.opacity(0.7)
            } else {
                TimelineView(.animation) { context in
                    let phase = context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: period) / period
                    GeometryReader { geometry in
                        let width = geometry.size.width
                        LinearGradient(colors: [.clear, Aura.teal, Aura.violet, .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: width * share)
                            .offset(x: width * (phase * (1 + share) - share))
                    }
                }
            }
        }
        .frame(height: 2)
        .shadow(color: Aura.violet.opacity(0.6), radius: 5, y: 1)
        .accessibilityHidden(true)
    }
}
