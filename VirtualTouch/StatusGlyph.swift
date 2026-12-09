import AppKit

/// The app's own picture of a screen being touched, drawn to match the app icon. It is used
/// in the menu bar and in the panel, so the three states look the same in both places.
enum StatusGlyph {
    static let size = NSSize(width: 20, height: 18)

    /// A template image: the system colours it for the menu bar, the views tint it themselves.
    static func image(_ state: MenuBarState) -> NSImage {
        let image = NSImage(size: size, flipped: true) { _ in
            NSColor.black.set()

            // The screen. Its outline stays whole in every state: broken up, it turns to noise
            // at menu bar size.
            let screen = NSBezierPath(roundedRect: NSRect(x: 1.5, y: 1.5, width: 17, height: 11.5),
                                      xRadius: 2.5, yRadius: 2.5)
            screen.lineWidth = 1.5
            screen.stroke()

            let stand = NSBezierPath()
            stand.lineWidth = 1.5
            stand.lineCapStyle = .round
            stand.move(to: NSPoint(x: 10, y: 13.4))
            stand.line(to: NSPoint(x: 10, y: 15.9))
            stand.move(to: NSPoint(x: 6.6, y: 16.3))
            stand.line(to: NSPoint(x: 13.4, y: 16.3))
            stand.stroke()

            switch state {
            case .off:
                break
            case .on:           // a touch point and the ring around it
                let centre = NSPoint(x: 11.6, y: 7.25)
                NSBezierPath(ovalIn: NSRect(x: centre.x - 2, y: centre.y - 2, width: 4, height: 4)).fill()
                let ring = NSBezierPath(ovalIn: NSRect(x: centre.x - 3.9, y: centre.y - 3.9, width: 7.8, height: 7.8))
                ring.lineWidth = 1
                NSColor.black.withAlphaComponent(0.55).set()
                ring.stroke()
            case .attention:    // an exclamation mark
                let mark = NSBezierPath()
                mark.lineWidth = 1.8
                mark.lineCapStyle = .round
                mark.move(to: NSPoint(x: 10, y: 4.5))
                mark.line(to: NSPoint(x: 10, y: 7.6))
                mark.stroke()
                NSBezierPath(ovalIn: NSRect(x: 9, y: 9.3, width: 2, height: 2)).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
