import XCTest
@testable import Dracula

final class ArtTests: XCTestCase {
    /// A typing mistake in the SVG would otherwise only show as an empty space.
    func testEveryPictureDraws() {
        for (i, art) in [Art.menuOn, Art.menuOff, Art.box, Art.lid, Art.face, Art.shutEyes, Art.openEyes, Art.sky, Art.lidWait, Art.lidReady,
                         Art.clock, Art.battery, Art.heat, Art.problem, Art.tick].enumerated() {
            XCTAssertGreaterThan(art.size.width, 0, "picture \(i)")
        }
    }
}
