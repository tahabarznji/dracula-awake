import AppKit

/// Terminal commands: `Dracula start --hours 8`, `status`, `stop`.
/// The command talks to the running app, which answers by writing a small state file.
struct Reply: Codable, Equatable {
    var on = false
    var endsAt: Date?
    var lidClosedOK = false
    var notice: String?
    var request: String?
    var pid: Int32 = 0
}

enum Remote {
    static let name = Notification.Name("io.github.tahabarznji.dracula-awake.command")
    static let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Dracula/state.json")

    enum Command: Equatable { case start(minutes: Int?), status, stop, help }

    /// nil when the arguments are not ours, so the app opens normally.
    static func parse(_ args: [String]) throws -> (command: Command, json: Bool)? {
        guard let first = args.first, !first.hasPrefix("-") || ["-h", "--help"].contains(first) else { return nil }
        var rest = Array(args.dropFirst()), minutes: Int?
        let json = rest.contains("--json"); rest.removeAll { $0 == "--json" }
        if first == "start", let flag = rest.first, let unit = ["--minutes": 1.0, "--hours": 60.0][flag] {
            guard rest.count == 2, let n = Double(rest[1]), n > 0, n * unit <= 7 * 24 * 60 else { throw Bad(text: "\(flag) needs a number, up to 7 days.") }
            minutes = max(1, Int((n * unit).rounded())); rest = []
        } else if first == "start", rest == ["--no-limit"] { minutes = 0; rest = [] }
        guard rest.isEmpty else { throw Bad(text: "Unknown option: \(rest[0])") }
        switch first {
        case "start": return (.start(minutes: minutes), json)
        case "status": return (.status, json)
        case "stop": return (.stop, json)
        case "help", "-h", "--help": return (.help, json)
        default: throw Bad(text: "Unknown command: \(first)")
        }
    }
    struct Bad: Error { let text: String }

    // MARK: Terminal side

    static let help = """
        Dracula keeps this Mac awake.

          Dracula start [--hours N | --minutes N | --no-limit] [--json]
          Dracula status [--json]
          Dracula stop [--json]

        Exit codes: 0 done, 1 failed, 2 wrong arguments.
        """

    /// Returns an exit code, or nil to open the app.
    static func run(_ args: [String]) -> Int32? {
        do {
            guard let (command, json) = try parse(args) else { return nil }
            if command == .help { print(help); return 0 }
            let running = read().map { $0.pid > 0 && kill($0.pid, 0) == 0 } ?? false
            var text = ""
            switch command {
            case .start(let m): text = "start " + (m.map(String.init) ?? "default")
            case .stop: text = "stop"
            default: text = "status"
            }
            if !running, command == .status || command == .stop { return show(Reply(), json, ok: true) }
            if !running { try Process.run(URL(fileURLWithPath: "/usr/bin/open"), arguments: ["-g", Bundle.main.bundlePath]).waitUntilExit() }

            let id = UUID().uuidString
            for _ in 0..<40 {       // repeated, because a freshly opened app may not be listening yet
                DistributedNotificationCenter.default().postNotificationName(name, object: "\(id) \(text)", userInfo: nil, deliverImmediately: true)
                Thread.sleep(forTimeInterval: 0.25)
                if let r = read(), r.request == id {
                    if case .start = command { return show(r, json, ok: r.on) }
                    return show(r, json, ok: true)
                }
            }
            FileHandle.standardError.write(Data("Dracula didn't answer.\n".utf8)); return 1
        } catch let e as Bad { FileHandle.standardError.write(Data("\(e.text)\n\n\(help)\n".utf8)); return 2 }
        catch { FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8)); return 1 }
    }

    static func read() -> Reply? { (try? Data(contentsOf: file)).flatMap { try? decoder.decode(Reply.self, from: $0) } }
    private static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()
    private static let encoder: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = .sortedKeys; return e }()

    private static func show(_ r: Reply, _ json: Bool, ok: Bool) -> Int32 {
        if json {
            var out: [String: Any] = ["ok": ok, "awake": r.on, "lid_closed_ok": r.lidClosedOK]
            if let end = r.endsAt { out["remaining_seconds"] = max(0, Int(end.timeIntervalSinceNow)) }
            if let n = r.notice { out["message"] = n }
            let data = try? JSONSerialization.data(withJSONObject: out, options: .sortedKeys)
            print(String(decoding: data ?? Data("{}".utf8), as: UTF8.self))
        } else {
            let until = r.endsAt.map { "until \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "until you stop it"
            print(r.on ? "Awake \(until). Lid closed: \(r.lidClosedOK ? "stays awake" : "sleeps")." : "Off. \(r.notice ?? "Your Mac can sleep.")")
        }
        return ok ? 0 : 1
    }

    // MARK: App side

    @MainActor static func listen(_ keeper: Keeper) {
        var last: Reply?, request: String?
        func write() {
            let now = Reply(on: keeper.isOn, endsAt: keeper.endsAt, lidClosedOK: keeper.lidReady, notice: keeper.notice?.text, request: request, pid: getpid())
            guard now != last else { return }
            last = now
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? encoder.encode(now).write(to: file, options: .atomic)
        }
        keeper.onChange = write
        write()
        DistributedNotificationCenter.default().addObserver(forName: name, object: nil, queue: .main) { note in
            let words = (note.object as? String ?? "").split(separator: " ").map(String.init)
            MainActor.assumeIsolated {
                guard words.count >= 2, words[0] != request else { return }
                request = words[0]
                if words[1] == "start", words.count == 3 { keeper.start(length: Int(words[2]).map { min(max($0, 0), 7 * 24 * 60) }) }
                if words[1] == "stop" { keeper.stop() }
                write()
            }
        }
    }
}
