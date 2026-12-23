import AppKit

extension NSImage {
    /// Aura's mark for the menu bar: a lowercase "a" with an arc of light. Resources/AppIcon.svg draws the same shapes.
    static let auraMenuBar: NSImage = {
        let side: CGFloat = 18
        let image = NSImage(size: NSSize(width: side, height: side), flipped: true) { _ in
            // The shapes are laid out in a 100-unit box with the y axis pointing down.
            let transform = NSAffineTransform()
            transform.scale(by: side / 100)
            transform.concat()
            NSColor.black.setStroke()

            let letter = NSBezierPath(ovalIn: NSRect(x: 33, y: 35, width: 44, height: 44))
            letter.move(to: NSPoint(x: 80, y: 34))
            letter.line(to: NSPoint(x: 80, y: 80))
            letter.lineWidth = 9
            letter.lineCapStyle = .round
            letter.stroke()

            let arc = NSBezierPath()
            arc.appendArc(withCenter: NSPoint(x: 55, y: 57), radius: 38, startAngle: 180, endAngle: 270)
            arc.lineWidth = 6
            arc.lineCapStyle = .round
            NSColor.black.withAlphaComponent(0.55).setStroke()
            arc.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Aura"
        return image
    }()
}
