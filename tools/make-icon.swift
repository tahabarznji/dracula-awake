// Draws the app icon: swift tools/make-icon.swift assets/icon.png
import AppKit

let size = 1024.0
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let g = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = g
g.cgContext.translateBy(x: 0, y: size); g.cgContext.scaleBy(x: size / 100, y: -size / 100)     // 100 x 100 grid, y down

func rgb(_ hex: Int) -> NSColor { NSColor(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1) }
func shape(_ color: Int, _ pts: [(Double, Double)], round: Double = 1.5) {
    let p = NSBezierPath(); p.move(to: NSPoint(x: pts[0].0, y: pts[0].1)); pts.dropFirst().forEach { p.line(to: NSPoint(x: $0.0, y: $0.1)) }; p.close()
    p.lineJoinStyle = .round; p.lineWidth = round; rgb(color).set(); p.fill(); p.stroke()
}
func oval(_ color: Int, _ x: Double, _ y: Double, _ w: Double, _ h: Double) { rgb(color).set(); NSBezierPath(ovalIn: NSRect(x: x - w / 2, y: y - h / 2, width: w, height: h)).fill() }

let tile = NSBezierPath(roundedRect: NSRect(x: 10, y: 10, width: 80, height: 80), xRadius: 18, yRadius: 18)
tile.addClip()
NSGradient(starting: rgb(0x16203F), ending: rgb(0x3B2A55))!.draw(in: NSRect(x: 10, y: 10, width: 80, height: 80), angle: 90)
oval(0xF6E7B8, 50, 44, 62, 62)                                                                                  // moon
shape(0x8E1020, [(17, 58), (34, 72), (50, 90), (66, 72), (83, 58), (88, 92), (12, 92)])                         // cape lining
shape(0x15121C, [(12, 66), (30, 80), (44, 92), (8, 92)]); shape(0x15121C, [(88, 66), (70, 80), (56, 92), (92, 92)])
shape(0xC9D3C4, [(29, 44), (21, 36), (24, 54), (31, 58)]); shape(0xC9D3C4, [(71, 44), (79, 36), (76, 54), (69, 58)])   // ears
shape(0xDDE5D8, [(30, 34), (70, 34), (71, 56), (63, 70), (50, 77), (37, 70), (29, 56)], round: 4)               // face
shape(0x15121C, [(28, 46), (29, 30), (38, 22), (62, 22), (71, 30), (72, 46), (66, 35), (58, 33), (50, 42), (42, 33), (34, 35)])  // hair
for x in [41.0, 59.0] { oval(0xFFFFFF, x, 51, 13, 13); oval(0xB81221, x, 51, 7.5, 7.5); oval(0x15121C, x, 51, 3.6, 3.6); oval(0xFFFFFF, x + 1.6, 49.4, 1.8, 1.8) }
shape(0x6E0E1A, [(42, 64), (58, 64), (54, 68), (46, 68)])
shape(0xFFFFFF, [(43.5, 64), (47, 64), (45.2, 70)], round: 0.4); shape(0xFFFFFF, [(53, 64), (56.5, 64), (54.8, 70)], round: 0.4)

try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
