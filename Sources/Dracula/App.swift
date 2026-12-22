import SwiftUI

@main
struct DraculaApp: App {
    var body: some Scene {
        MenuBarExtra("Dracula", systemImage: "moon") {
            Button("Quit Dracula") { NSApp.terminate(nil) }
        }
    }
}
