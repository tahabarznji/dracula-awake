import Foundation
import Observation

/// Decides when the Mac is kept awake: on/off, the timer and the low battery rule.
@MainActor @Observable
final class Keeper {
    static let batteryLimit = 20

    private(set) var isOn = false
    private(set) var endsAt: Date?
    private(set) var notice: String?

    /// Minutes to stay awake; 0 means until turned off.
    var minutes: Int { didSet { defaults.set(minutes, forKey: "minutes"); if isOn { start() } } }
    var screenOn: Bool { didSet { defaults.set(screenOn, forKey: "screenOn"); if isOn { hold() } } }
    var saveBattery: Bool { didSet { defaults.set(saveBattery, forKey: "saveBattery"); check() } }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let battery: () -> Battery?
    @ObservationIgnored private let blocker = SleepBlocker()
    @ObservationIgnored private var timer: Timer?

    init(defaults: UserDefaults = .standard, battery: @escaping () -> Battery? = Battery.read) {
        self.defaults = defaults
        self.battery = battery
        defaults.register(defaults: ["screenOn": true, "saveBattery": true])
        minutes = max(0, defaults.integer(forKey: "minutes"))
        screenOn = defaults.bool(forKey: "screenOn")
        saveBattery = defaults.bool(forKey: "saveBattery")
    }

    func start(now: Date = .now) {
        notice = nil
        endsAt = minutes > 0 ? now.addingTimeInterval(Double(minutes) * 60) : nil
        hold()
        check(now: now)
        guard isOn else { return }
        timer?.invalidate()
        // A repeating check, not one long timer, so the end time is also right after the Mac has slept.
        let t = Timer(timeInterval: 5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
        t.tolerance = 1
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop(_ why: String? = nil) {
        blocker.release()
        timer?.invalidate(); timer = nil
        isOn = false; endsAt = nil; notice = why
    }

    /// Turns off when the time is up or the battery is low.
    func check(now: Date = .now) {
        guard isOn else { return }
        if let endsAt, now >= endsAt { return stop("Time's up. Your Mac can sleep again.") }
        if saveBattery, let b = battery(), !b.pluggedIn, b.percent <= Self.batteryLimit {
            stop("Off because the battery is at \(b.percent)%.")
        }
    }

    private func hold() {
        isOn = blocker.hold(screenOn: screenOn)
        if !isOn { stop("macOS didn't allow Dracula to keep the Mac awake.") }
    }
}
