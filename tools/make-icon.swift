// Turns the icon artwork into a PNG and adds its soft shadow: swift tools/make-icon.swift assets/icon.svg assets/icon.png
import AppKit

let art = NSImage(contentsOfFile: CommandLine.arguments[1])!
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let shadow = NSShadow()
shadow.shadowOffset = NSSize(width: 0, height: -12); shadow.shadowBlurRadius = 24
shadow.shadowColor = NSColor(red: 0.04, green: 0.03, blue: 0.08, alpha: 0.38)
shadow.set()
art.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
