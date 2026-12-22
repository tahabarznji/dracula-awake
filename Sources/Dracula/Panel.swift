import SwiftUI

struct Panel: View {
    @Bindable var keeper: Keeper
    @State private var atLogin = LoginItem.isOn
    @State private var loginError: String?
    @State private var custom = "45"     // text, so Set works without pressing Return first

    private let choices = [(30, "30 min"), (60, "1 hour"), (120, "2 hours"), (0, "Until I stop")]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(nsImage: keeper.isOn ? MenuIcon.awake : MenuIcon.asleep).resizable().frame(width: 34, height: 34)
                    .foregroundStyle(keeper.isOn ? Color.blood : .secondary).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(keeper.isOn ? "Dracula is awake" : "Dracula is asleep").font(.headline)
                    status.font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Keep this Mac awake", isOn: Binding(get: { keeper.isOn }, set: { $0 ? keeper.start() : keeper.stop() }))
                    .toggleStyle(.switch).labelsHidden().controlSize(.large)
            }
            if let text = keeper.notice ?? loginError {
                Text(text).font(.callout).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Stay awake for").font(.callout).foregroundStyle(.secondary)
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow { choice(choices[0]); choice(choices[1]) }
                    GridRow { choice(choices[2]); choice(choices[3]) }
                }
                HStack {
                    TextField("Minutes", text: $custom).frame(width: 60).multilineTextAlignment(.trailing).onSubmit(useCustom)
                    Text("minutes")
                    Spacer()
                    Button("Set", action: useCustom)
                }
            }

            Divider()
            VStack(spacing: 10) {
                setting("Keep the screen on too", $keeper.screenOn)
                setting("Turn off at \(Keeper.batteryLimit)% battery", $keeper.saveBattery)
                setting("Start at login", $atLogin)
            }
            Divider()
            Button("Quit Dracula") { NSApp.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary).keyboardShortcut("q")
        }
        .padding(16).frame(width: 290).tint(.blood)
        .onAppear { atLogin = LoginItem.isOn; if !choices.contains(where: { $0.0 == keeper.minutes }) { custom = String(keeper.minutes) } }
        .onChange(of: atLogin) { _, on in
            guard on != LoginItem.isOn else { return }
            do { try LoginItem.set(on); loginError = nil } catch { loginError = error.localizedDescription }
            atLogin = LoginItem.isOn
        }
    }

    @ViewBuilder private var status: some View {
        if let end = keeper.endsAt { Text("Until \(end.formatted(date: .omitted, time: .shortened))") }
        else { Text(keeper.isOn ? "Until you turn it off" : "Your Mac can sleep") }
    }

    private func choice(_ c: (Int, String)) -> some View {
        let picked = keeper.minutes == c.0
        return Button { pick(c.0) } label: {
            Text(c.1).frame(maxWidth: .infinity).padding(.vertical, 7)
                .background(picked ? AnyShapeStyle(Color.blood) : AnyShapeStyle(.quaternary), in: .rect(cornerRadius: 8))
                .foregroundStyle(picked ? .white : .primary).contentShape(.rect)
        }.buttonStyle(.plain).accessibilityAddTraits(picked ? .isSelected : [])
    }

    private func setting(_ title: String, _ on: Binding<Bool>) -> some View {
        Toggle(isOn: on) { Text(title).frame(maxWidth: .infinity, alignment: .leading) }.toggleStyle(.switch).controlSize(.mini)
    }

    private func useCustom() {
        guard let typed = Int(custom.trimmingCharacters(in: .whitespaces)) else { return NSSound.beep() }
        let minutes = min(max(typed, 1), 7 * 24 * 60)
        custom = String(minutes)
        pick(minutes)
    }

    /// Choosing a time also turns it on.
    private func pick(_ minutes: Int) {
        keeper.minutes = minutes
        if !keeper.isOn { keeper.start() }
    }
}

extension Color { static let blood = Color(red: 0.72, green: 0.07, blue: 0.13) }
