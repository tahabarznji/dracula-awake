import AppKit

/// Menu bar pictures: a wide-awake Dracula, or his closed coffin. Drawn on a 100 x 100 grid.
enum MenuIcon {
    static let awake = image { ctx in
        // Head with pointed ears, and the cape collar
        fill([(50, 2), (76, 10), (84, 34), (99, 26), (88, 58), (74, 80), (50, 92), (26, 80), (12, 58), (1, 26), (16, 34), (24, 10)])
        fill([(2, 62), (30, 84), (50, 100), (70, 84), (98, 62), (92, 100), (8, 100)])
        ctx.setBlendMode(.clear)
        // Face below the widow's peak
        fill([(26, 30), (38, 24), (50, 38), (62, 24), (74, 30), (76, 54), (66, 72), (50, 82), (34, 72), (24, 54)])
        ctx.setBlendMode(.normal)
        for x in [30.0, 56.0] { NSBezierPath(ovalIn: NSRect(x: x, y: 42, width: 14, height: 14)).fill() }
        fill([(36, 63), (64, 63), (60, 76), (55, 66), (45, 66), (40, 76)])
    }

    static let asleep = image { ctx in
        fill([(34, 2), (66, 2), (84, 30), (68, 98), (32, 98), (16, 30)])
        ctx.setBlendMode(.clear)
        NSRect(x: 45, y: 20, width: 10, height: 50).fill()
        NSRect(x: 33, y: 33, width: 34, height: 10).fill()
    }

    private static func fill(_ points: [(Double, Double)]) {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: points[0].0, y: points[0].1))
        for p in points.dropFirst() { path.line(to: NSPoint(x: p.0, y: p.1)) }
        path.close()
        path.fill()
    }

    private static func image(_ draw: @escaping (CGContext) -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            ctx.scaleBy(x: rect.width / 100, y: rect.height / 100)
            NSColor.black.set()
            draw(ctx)
            ctx.endTransparencyLayer()
            return true
        }
        image.isTemplate = true     // macOS colours it for light and dark menu bars
        return image
    }
}
