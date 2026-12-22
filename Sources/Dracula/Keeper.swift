import Foundation
import Observation

/// Decides when the Mac is kept awake: on/off, the timer, the lid, and the battery and heat rules.
@MainActor @Observable
final class Keeper {
    static let batteryLimit = 20

    /// Everything Keeper asks the Mac, so tests can answer instead.
    struct Mac {
        var battery: () -> Battery? = Battery.read
        var isHot: () -> Bool = { [.serious, .critical].contains(ProcessInfo.processInfo.thermalState) }
        var lidCheckIn: () -> Void = LidGuard.checkIn
        var lidEnd: () -> Void = LidGuard.end
        var lidReady: () -> Bool = { LidGuard.isInstalled && LidGuard.isSleepDisabled }
    }

    /// Why it turned itself off.
    enum Notice: Equatable {
        case timeUp, battery(Int), hot, refused
        var text: String {
            switch self {
            case .timeUp: "Time's up. Your Mac can sleep again."
            case .battery(let percent): "Off because the battery is at \(percent)%."
            case .hot: "Off because the Mac was getting too hot."
            case .refused: "macOS didn't allow Dracula to keep the Mac awake."
            }
        }
    }

    private(set) var isOn = false
    private(set) var endsAt: Date?
    private(set) var notice: Notice?
    private var session: Int?
    /// The length to show as chosen: the running session's, or the saved one.
    var selected: Int { session ?? minutes }
    /// True once macOS confirms that closing the lid is safe.
    private(set) var lidReady = false

    /// Minutes to stay awake; 0 means until turned off.
    var minutes: Int { didSet { defaults.set(minutes, forKey: "minutes"); if isOn { start() } } }
    var screenOn: Bool { didSet { defaults.set(screenOn, forKey: "screenOn"); if isOn { hold() } } }
    var saveBattery: Bool { didSet { defaults.set(saveBattery, forKey: "saveBattery"); check() } }
    var lid: Bool { didSet { defaults.set(lid, forKey: "lid"); if !lid { mac.lidEnd() }; check() } }

    @ObservationIgnored var onChange: () -> Void = {}
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let mac: Mac
    @ObservationIgnored private let blocker = SleepBlocker()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var activity: NSObjectProtocol?

    init(defaults: UserDefaults = .standard, mac: Mac = Mac()) {
        self.defaults = defaults
        self.mac = mac
        defaults.register(defaults: ["screenOn": true, "saveBattery": true])
        minutes = max(0, defaults.integer(forKey: "minutes"))
        screenOn = defaults.bool(forKey: "screenOn")
        saveBattery = defaults.bool(forKey: "saveBattery")
        lid = defaults.bool(forKey: "lid")
    }

    /// `length` is for one session only; without it the chosen time is used.
    func start(length: Int? = nil, now: Date = .now) {
        let length = length ?? minutes
        notice = nil
        session = length
        endsAt = length > 0 ? now.addingTimeInterval(Double(length) * 60) : nil
        hold()
        check(now: now)
        guard isOn else { return }
        timer?.invalidate()
        // A repeating check, not one long timer, so the end time is also right after the Mac has slept.
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        timer = t
        // Without this macOS may slow the timer down in the background, and the lid helper would give up on us.
        if activity == nil { activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Keeping the Mac awake") }
    }

    func stop(_ why: Notice? = nil) {
        mac.lidEnd()
        blocker.release()
        timer?.invalidate(); timer = nil
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
        isOn = false; endsAt = nil; session = nil; notice = why; lidReady = false
        onChange()
    }

    /// Turns off when the time is up, the battery is low or the Mac is too hot. Otherwise checks in with the lid helper.
    func check(now: Date = .now) {
        guard isOn else { return }
        if let endsAt, now >= endsAt { return stop(.timeUp) }
        if let b = mac.battery(), !b.pluggedIn {
            if saveBattery, b.percent <= Self.batteryLimit { return stop(.battery(b.percent)) }
            if lid, mac.isHot() { return stop(.hot) }
        }
        if lid { mac.lidCheckIn() }
        let ready = lid && mac.lidReady()
        if ready != lidReady { lidReady = ready }
        onChange()
    }

    private func hold() {
        isOn = blocker.hold(screenOn: screenOn)
        if !isOn { stop(.refused) }
    }
}
