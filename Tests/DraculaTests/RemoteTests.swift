import XCTest
@testable import Dracula

final class RemoteTests: XCTestCase {
    func testCommands() throws {
        func cmd(_ s: String) throws -> Remote.Command? { try Remote.parse(s.split(separator: " ").map(String.init))?.command }
        XCTAssertEqual(try cmd("start"), .start(minutes: nil))
        XCTAssertEqual(try cmd("start --hours 8 --json"), .start(minutes: 480))
        XCTAssertEqual(try cmd("start --hours 0.5"), .start(minutes: 30))
        XCTAssertEqual(try cmd("start --no-limit"), .start(minutes: 0))
        XCTAssertEqual(try cmd("stop --json"), .stop)
        XCTAssertNil(try cmd(""), "no arguments opens the app")
        XCTAssertNil(try cmd("-NSSomething YES"), "macOS and Xcode pass arguments like this")
        for bad in ["start --hours", "start --hours x", "start --hours -1", "start --hours nan", "start --minutes 99999", "stop now", "dance"] {
            XCTAssertThrowsError(try cmd(bad), bad)
        }
    }
}
