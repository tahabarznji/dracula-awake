import XCTest
@testable import Dracula

@MainActor final class KeeperTests: XCTestCase {
    private var power: Battery?
    private let suite = "dracula-tests-\(UUID().uuidString)"
    private func make() -> Keeper { Keeper(defaults: UserDefaults(suiteName: suite)!) { [unowned self] in power } }
    override func tearDown() { UserDefaults.standard.removePersistentDomain(forName: suite) }

    func testTimerEnds() {
        let k = make(), now = Date.now
        k.minutes = 30
        XCTAssertFalse(k.isOn, "choosing a time alone must not turn it on")
        k.start(now: now)
        k.check(now: now.addingTimeInterval(29 * 60)); XCTAssertTrue(k.isOn)
        k.check(now: now.addingTimeInterval(30 * 60)); XCTAssertFalse(k.isOn); XCTAssertNotNil(k.notice)
    }

    func testNoTimerRunsUntilStopped() {
        let k = make()
        k.start()
        k.check(now: .distantFuture); XCTAssertTrue(k.isOn); XCTAssertNil(k.endsAt)
        k.stop(); XCTAssertFalse(k.isOn); XCTAssertNil(k.notice)
    }

    func testLowBattery() {
        let k = make()
        power = Battery(percent: 21, pluggedIn: false); k.start(); XCTAssertTrue(k.isOn)
        power = Battery(percent: 20, pluggedIn: true); k.check(); XCTAssertTrue(k.isOn)
        power = Battery(percent: 20, pluggedIn: false); k.check(); XCTAssertFalse(k.isOn)
        k.start(); XCTAssertFalse(k.isOn, "must not start on a low battery")
        k.saveBattery = false; k.start(); XCTAssertTrue(k.isOn)
    }

    func testRemembersSettings() {
        let k = make()
        XCTAssertTrue(k.screenOn); XCTAssertTrue(k.saveBattery)
        k.minutes = 45; k.screenOn = false
        let again = make()
        XCTAssertEqual(again.minutes, 45); XCTAssertFalse(again.screenOn); XCTAssertFalse(again.isOn)
    }
}
