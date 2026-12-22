import Foundation
import IOKit

/// The app's side of the lid helper: installing it and checking in with it. See helper/dracula-lid.sh.
enum LidGuard {
    private static let tool = "/Library/PrivilegedHelperTools/dracula-lid"
    private static let lease = "/Library/Application Support/Dracula/lease"
    private static var bundled: URL? { Bundle.main.url(forResource: "dracula-lid", withExtension: "sh") }

    /// False as well when an older version of the helper is installed.
    static var isInstalled: Bool {
        guard let bundled else { return false }
        return FileManager.default.contentsEqual(atPath: bundled.path, andPath: tool) && FileManager.default.isWritableFile(atPath: lease)
    }

    /// Tells the helper that a session is running.
    static func checkIn() { setLease(.now) }
    /// Ends it. The helper puts normal sleep back within a few seconds.
    static func end() { setLease(.distantPast) }

    private static func setLease(_ date: Date) {
        let time = max(date.timeIntervalSince1970, 0)
        try? FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: time)], ofItemAtPath: lease)
    }

    /// What macOS itself says, not what we asked for.
    static var isSleepDisabled: Bool {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool ?? false
    }

    static func install() async throws { try await runAsAdmin(["install", NSUserName()]) }
    static func remove() async throws { try await runAsAdmin(["remove"]) }

    /// macOS shows its own password window. The password never reaches Dracula.
    private static func runAsAdmin(_ args: [String]) async throws {
        guard let script = Bundle.main.url(forResource: "install", withExtension: "sh") else { throw Failure(text: "Open Dracula from Dracula.app first.") }
        try await Task.detached {
            let p = Process(), pipe = Pipe()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", """
                on run argv
                    set cmd to "/bin/sh"
                    repeat with a in argv
                        set cmd to cmd & " " & quoted form of a
                    end repeat
                    do shell script cmd with prompt "Dracula needs this once, to keep your Mac awake with the lid closed." with administrator privileges
                end run
                """, script.path] + args
            p.standardError = pipe; p.standardOutput = FileHandle.nullDevice
            try p.run()
            let err = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            p.waitUntilExit()
            if err.contains("-128") { throw Failure(text: "Cancelled. Nothing was changed.") }
            guard p.terminationStatus == 0 else { throw Failure(text: "Could not set up the lid helper: \(err.prefix(160))") }
        }.value
    }

    struct Failure: LocalizedError { let text: String; var errorDescription: String? { text } }
}
