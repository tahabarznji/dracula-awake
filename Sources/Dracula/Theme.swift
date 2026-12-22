import SwiftUI

extension Color {
    init(_ light: UInt32, _ dark: UInt32) {
        func rgb(_ v: UInt32) -> NSColor {
            NSColor(srgbRed: Double(v >> 16) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, alpha: 1)
        }
        self.init(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? rgb(dark) : rgb(light) })
    }
    init(_ both: UInt32) { self.init(both, both) }
}

/// The colours of the design: light, dark.
enum Theme {
    static let panel = Color(0xF7F6F8, 0x211F27), text = Color(0x1C1A21, 0xF4F2F7), text2 = Color(0x5F5A68, 0xB3AEBD), line = Color(0xDEDBE3, 0x393642)
    static let control = Color(0xE9E6EC, 0x35323D), controlHover = Color(0xDDD9E2, 0x413D4B), controlPress = Color(0xCFCAD6, 0x514C5E)
    static let field = Color(0xFFFFFF, 0x17151C), edge = Color(0x8A8593, 0x7D7889)
    static let accent = Color(0xB81221, 0xD92637), accentHover = Color(0xA00E1C, 0xC91F30), accentPress = Color(0x860A16, 0xAC1625)
    static let accentSoft = Color(0xFBE9EA, 0x40212A), accentText = Color(0xB81221, 0xFF9298)
    static let track = Color(0x85808D, 0x77727F), bigOn = Color(0xD92637), bigOff = Color(0x6A6574, 0x797384)
    static let day = Color(0xE6E2EA, 0x34313C), dayText2 = Color(0x5A5563, 0xBBB6C5), nightText2 = Color(0xD0D3E6)
    static let night = LinearGradient(colors: [Color(0x16203F), Color(0x3B2A55)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let waitBack = Color(0xFFF2D1, 0x392B10), waitLine = Color(0xA86400, 0xEFB347), waitText = Color(0x5A3600, 0xFFE3AE)
    static let readyBack = Color(0x1D6B45, 0x24784F)
}
