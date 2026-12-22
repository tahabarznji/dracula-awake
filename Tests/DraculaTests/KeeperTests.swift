import XCTest
@testable import Dracula

@MainActor final class KeeperTests: XCTestCase {
    private var power: Battery?
    private let suite = "dracula-tests-\(UUID().uuidString)"
    private var hot = false
    private var lidCalls: [String] = []
    private func make() -> Keeper {
        Keeper(defaults: UserDefaults(suiteName: suite)!, mac: .init(battery: { [unowned self] in power }, isHot: { [unowned self] in hot },
            lidCheckIn: { [unowned self] in lidCalls.append("in") }, lidEnd: { [unowned self] in lidCalls.append("end") }, lidReady: { [unowned self] in lidCalls.last == "in" }))
    }
    override func tearDown() { UserDefaults.standard.removePersistentDomain(forName: suite) }

    func testTimerEnds() {
        let k = make(), now = Date.now
        k.minutes = 30
        XCTAssertFalse(k.isOn, "choosing a time alone must not turn it on")
        k.start(now: now)
        k.check(now: now.addingTimeInterval(29 * 60)); XCTAssertTrue(k.isOn)
        k.check(now: now.addingTimeInterval(30 * 60)); XCTAssertFalse(k.isOn); XCTAssertEqual(k.notice, .timeUp)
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

    func testLidChecksInOnlyDuringASession() {
        let k = make()
        k.start(); XCTAssertEqual(lidCalls, []); XCTAssertFalse(k.lidReady)
        k.lid = true; XCTAssertEqual(lidCalls, ["in"]); XCTAssertTrue(k.lidReady)
        k.check(); XCTAssertEqual(lidCalls, ["in", "in"])
        k.stop(); XCTAssertEqual(lidCalls.last, "end"); XCTAssertFalse(k.lidReady)
        k.check(); XCTAssertEqual(lidCalls.last, "end", "must never check in while off")
        k.start(); k.lid = false; XCTAssertEqual(lidCalls.last, "end"); XCTAssertTrue(k.isOn)
    }

    func testHeatStopsAClosedLidOnBattery() {
        let k = make(); k.lid = true; hot = true
        power = Battery(percent: 80, pluggedIn: true); k.start(); XCTAssertTrue(k.isOn)
        power = Battery(percent: 80, pluggedIn: false); k.check(); XCTAssertFalse(k.isOn); XCTAssertEqual(lidCalls.last, "end")
    }

    func testOneSessionLengthIsNotSaved() {
        let k = make(), now = Date.now
        k.minutes = 60; k.start(length: 480, now: now)
        XCTAssertEqual(k.endsAt, now.addingTimeInterval(480 * 60)); XCTAssertEqual(k.minutes, 60); XCTAssertEqual(k.selected, 480)
        k.stop(); XCTAssertEqual(k.selected, 60)
    }
}
