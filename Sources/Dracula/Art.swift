import AppKit
import SwiftUI

/// All artwork, as SVG. macOS draws it sharply at any size.
enum Art {
    // Menu bar. Template images, so macOS colours them for light and dark menu bars.
    static let menuOn = svg(18, 18, template: true, """
        <path d="M5.4 .8H12.6A4.6 4.6 0 0 1 17.2 5.4V9.6C16.7 6.6 15.2 4.9 13.2 4.9C11.2 4.9 9.7 6 9 8.3C8.3 6 6.8 4.9 4.8 4.9C2.8 4.9 1.3 6.6 .8 9.6V5.4A4.6 4.6 0 0 1 5.4 .8Z"/><circle cx="5.3" cy="9.6" r="1.8"/><circle cx="12.7" cy="9.6" r="1.8"/><path d="M5.3 13H8.3L6.8 17ZM9.7 13H12.7L11.2 17Z"/>
        """)
    static let menuOff = svg(18, 18, template: true, """
        <path fill-rule="evenodd" d="M6.9 1H11.1Q11.7 1 12 1.5L13.9 5.2Q14.1 5.6 14 6.1L12.1 16.2Q11.95 17 11.2 17H6.8Q6.05 17 5.9 16.2L4 6.1Q3.9 5.6 4.1 5.2L6 1.5Q6.3 1 6.9 1ZM9.7 5.1A2.9 2.9 0 1 0 11.5 9.1A2.5 2.5 0 0 1 9.7 5.1Z"/>
        """)

    // The header picture, in the layers that move separately
    static let box = svg(112, 112, """
        <path d="M42 11H70L85 37L71 101H41L27 37Z" fill="#3D1A28" stroke="#3D1A28" stroke-width="9" stroke-linejoin="round"/><path d="M43 14H69L81.5 37L68.5 98H43.5L30.5 37Z" fill="#B81221" stroke="#B81221" stroke-width="3" stroke-linejoin="round"/>
        """)
    static let lid = svg(112, 112, """
        <path d="M42 11H70L85 37L71 101H41L27 37Z" fill="#8E4150" stroke="#3D1A28" stroke-width="5" stroke-linejoin="round"/><path d="M45.5 18H66.5L77 38L65.5 94H46.5L35 38Z" fill="none" stroke="#B4626E" stroke-width="2.5" stroke-linejoin="round"/><path d="M61 35.5A10.5 10.5 0 1 0 66 51A8.5 8.5 0 0 1 61 35.5Z" fill="#F6E7B8"/>
        """)
    static let face = svg(112, 112, """
        <rect width="112" height="112" fill="#FFF3DC"/><path d="M0 0H112V62C109 42 98 30 83 30C69 30 60 38 56 53C52 38 43 30 29 30C14 30 3 42 0 62Z" fill="#17121D"/><path d="M0 76Q28 90 56 90Q84 90 112 76V112H0Z" fill="#B81221"/><path d="M41 89H53L47 102.5ZM59 89H71L65 102.5Z" fill="#fff" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>
        """)
    static let shutEyes = svg(112, 112, """
        <g fill="none" stroke="#17121D" stroke-width="4.5" stroke-linecap="round"><path d="M21 62Q33 72 45 62"/><path d="M67 62Q79 72 91 62"/></g>
        """)
    static let openEyes = svg(112, 112, """
        <circle cx="33" cy="63" r="15" fill="#E0283A"/><circle cx="33" cy="63" r="9" fill="#17121D"/><circle cx="36.15" cy="59.4" r="3.06" fill="#fff"/><circle cx="79" cy="63" r="15" fill="#E0283A"/><circle cx="79" cy="63" r="9" fill="#17121D"/><circle cx="82.15" cy="59.4" r="3.06" fill="#fff"/>
        """)
    static let sky = svg(286, 112, """
        <g fill="#F6E7B8"><circle cx="128" cy="14" r="1.5"/><circle cx="206" cy="10" r="1.2"/><path d="M254 72A13 13 0 1 0 268.5 91A11 11 0 0 1 254 72Z"/><circle cx="272" cy="60" r="1.2"/><circle cx="222" cy="100" r="1.2"/><circle cx="270" cy="14" r="1.5"/></g>
        """)

    // Message pictures, coloured like the text next to them
    static let lidWait = line(44, 36, 2.5, """
        <rect x="8" y="3" width="28" height="22" rx="3"/><path d="M2 31H42"/><path d="M22 8.5V14.5M22 19.2V19.3" stroke-width="3"/>
        """)
    static let lidReady = line(44, 36, 3.5, """
        <path d="M14 11.5L20 17.5L31 5"/><rect x="2" y="25" width="40" height="7" rx="3" fill="#000" stroke="none"/>
        """)
    static let clock = line(18, 18, 1.7, #"<circle cx="9" cy="9" r="7"/><path d="M9 5V9L11.5 10.8"/>"#)
    static let battery = line(18, 18, 1.7, """
        <rect x="1" y="5" width="13.5" height="8" rx="2"/><path d="M16.8 8V10"/><path d="M4 8V10" stroke-width="2.4"/>
        """)
    static let heat = line(18, 18, 1.7, """
        <path d="M5.5 10.2V3.5A2 2 0 0 1 9.5 3.5V10.2A3.7 3.7 0 1 1 5.5 10.2Z"/><path d="M7.5 7V13" stroke-width="2.2"/><path d="M13 3.5H15.5M13 7H15.5"/>
        """)
    static let problem = line(18, 18, 1.7, #"<circle cx="9" cy="9" r="7"/><path d="M6.5 6.5L11.5 11.5M11.5 6.5L6.5 11.5"/>"#)
    static let tick = line(11, 11, 2, #"<path d="M1.5 6L4.2 8.7L9.5 2.5"/>"#)

    private static func line(_ w: Int, _ h: Int, _ width: Double, _ body: String) -> NSImage {
        svg(w, h, template: true, "<g fill=\"none\" stroke=\"#000\" stroke-width=\"\(width)\" stroke-linecap=\"round\" stroke-linejoin=\"round\">\(body)</g>")
    }

    private static func svg(_ w: Int, _ h: Int, template: Bool = false, _ body: String) -> NSImage {
        let text = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"\(w)\" height=\"\(h)\" viewBox=\"0 0 \(w) \(h)\">\(body)</svg>"
        let image = NSImage(data: Data(text.utf8)) ?? NSImage()
        image.isTemplate = template
        return image
    }
}
