import AppKit

/// The app's own picture of a screen being touched, drawn to match the app icon. It is used
/// in the menu bar and in the panel, so the three states look the same in both places.
enum StatusGlyph {
    static let size = NSSize(width: 20, height: 18)

    /// Where fingers on the panel land in the picture's screen. Positions run from 0 to 1 across
    /// the panel, y downwards. The screen is cut into a few sectors and a finger shows in the
    /// middle of its own, so the picture is only drawn again when a finger crosses into another.
    /// Each new picture costs: the system redraws the menu bar item on every display, and
    /// measured, that was nearly all the app did while a finger moved.
    static func spots(for touches: [CGPoint]) -> [NSPoint] {
        let columns = 5, rows = 3
        var spots: [NSPoint] = []
        for touch in touches {
            let column = min(columns - 1, max(0, Int(touch.x * CGFloat(columns))))
            let row = min(rows - 1, max(0, Int(touch.y * CGFloat(rows))))
            let spot = NSPoint(x: 5 + CGFloat(column) * 2.5, y: 4.75 + CGFloat(row) * 2.5)
            if !spots.contains(spot) { spots.append(spot) }       // two fingers in one sector are one spot
        }
        return spots
    }

    /// A template image: the system colours it for the menu bar, the views tint it themselves.
    /// While touch is on, `spots` are the fingers on the panel; with none, the screen is empty.
    /// Off looks the same here: the menu bar tells the two apart by greying the icon out.
    static func image(_ state: MenuBarState, spots: [NSPoint] = []) -> NSImage {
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
            case .on:           // the fingers that are on the panel, if any
                for spot in spots {
                    NSBezierPath(ovalIn: NSRect(x: spot.x - 1.5, y: spot.y - 1.5, width: 3, height: 3)).fill()
                }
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
