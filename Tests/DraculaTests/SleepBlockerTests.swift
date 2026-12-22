import XCTest
@testable import Dracula

final class SleepBlockerTests: XCTestCase {
    /// Asks macOS itself which assertions this process holds.
    private func held() throws -> String {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset"); p.arguments = ["-g", "assertions"]; p.standardOutput = pipe
        try p.run()
        let out = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        return out.split(separator: "\n").filter { $0.contains("pid \(getpid())(") }.joined(separator: "\n")
    }

    func testMacOSSeesTheAssertion() throws {
        let b = SleepBlocker()
        XCTAssertTrue(b.hold(screenOn: true))
        XCTAssertTrue(try held().contains("PreventUserIdleDisplaySleep"))
        XCTAssertTrue(b.hold(screenOn: false))
        let now = try held()
        XCTAssertTrue(now.contains("PreventUserIdleSystemSleep"))
        XCTAssertFalse(now.contains("PreventUserIdleDisplaySleep"), "the old assertion must be released")
        b.release()
        XCTAssertFalse(b.isHolding)
        XCTAssertEqual(try held(), "")
    }
}
