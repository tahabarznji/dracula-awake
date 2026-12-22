import SwiftUI

@main
struct DraculaApp: App {
    @State private var keeper = Keeper()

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
