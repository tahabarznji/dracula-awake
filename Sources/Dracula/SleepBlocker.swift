import IOKit.pwr_mgt

/// Holds one macOS power assertion. macOS drops it by itself if the app quits or crashes.
final class SleepBlocker {
    private var id: IOPMAssertionID?
    var isHolding: Bool { id != nil }

    /// Returns false if macOS refused.
    func hold(screenOn: Bool) -> Bool {
        release()
        let type = screenOn ? kIOPMAssertPreventUserIdleDisplaySleep : kIOPMAssertPreventUserIdleSystemSleep
        var new = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                                 "Dracula is keeping this Mac awake" as CFString, &new)
        guard result == kIOReturnSuccess else { return false }
        id = new
        return true
    }

    func release() {
        if let id { IOPMAssertionRelease(id) }
        id = nil
    }

    deinit { release() }
}
