import SwiftUI

@main
enum Main {
    static func main() {
        if let code = Remote.run(Array(CommandLine.arguments.dropFirst())) { exit(code) }
        DraculaApp.main()
    }
}

struct DraculaApp: App {
    @State private var keeper: Keeper

    init() {
        let keeper = Keeper()
        _keeper = State(initialValue: keeper)
        Remote.listen(keeper)
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { keeper.stop() }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            Panel(keeper: keeper)
        } label: {
            Image(nsImage: keeper.isOn ? MenuIcon.awake : MenuIcon.asleep)
                .accessibilityLabel(keeper.isOn ? "Dracula, keeping the Mac awake" : "Dracula, off")
        }
        .menuBarExtraStyle(.window)
    }
}
