import SwiftUI

struct Panel: View {
    @Bindable var keeper: Keeper
    @State private var atLogin = LoginItem.isOn
    @State private var problem: String?
    @State private var settingUp = false
    @State private var custom = "45"     // text, so Set works without pressing Return first

    private let choices = [(60, "1 hour"), (120, "2 hours"), (240, "4 hours"), (480, "8 hours"), (1440, "24 hours"), (0, "No limit")]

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
            if let text = problem ?? keeper.notice {
                Text(text).font(.callout).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Stay awake for").font(.callout).foregroundStyle(.secondary)
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow { ForEach(choices[..<3], id: \.0, content: choice) }
                    GridRow { ForEach(choices[3...], id: \.0, content: choice) }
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
                setting("Stay awake with the lid closed", Binding(get: { keeper.lid }, set: setLid)).disabled(settingUp)
                if keeper.lid, keeper.isOn {
                    Label(keeper.lidReady ? "Ready. You can close the lid." : "Not ready yet. Keep the lid open.",
                          systemImage: keeper.lidReady ? "checkmark.circle.fill" : "hourglass")
                        .font(.callout).foregroundStyle(keeper.lidReady ? .green : .orange).frame(maxWidth: .infinity, alignment: .leading)
                }
                setting("Keep the screen on too", $keeper.screenOn)
                setting("Turn off at \(Keeper.batteryLimit)% battery", $keeper.saveBattery)
                setting("Start at login", $atLogin)
            }
            Divider()
            HStack {
                Button("Quit Dracula") { NSApp.terminate(nil) }.keyboardShortcut("q")
                Spacer()
                if LidGuard.isInstalled { Button("Remove lid helper", action: removeLid).disabled(settingUp) }
            }.buttonStyle(.plain).foregroundStyle(.secondary)
        }
        .padding(16).frame(width: 310).tint(.blood)
        .onAppear { atLogin = LoginItem.isOn; if !choices.contains(where: { $0.0 == keeper.minutes }) { custom = String(keeper.minutes) } }
        .onChange(of: atLogin) { _, on in
            guard on != LoginItem.isOn else { return }
            do { try LoginItem.set(on); problem = nil } catch { problem = error.localizedDescription }
            atLogin = LoginItem.isOn
        }
    }

    @ViewBuilder private var status: some View {
        if let end = keeper.endsAt { Text("Until \(end.formatted(Calendar.current.isDateInToday(end) ? .dateTime.hour().minute() : .dateTime.weekday().hour().minute()))") }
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

    /// The first time, this installs the lid helper, and macOS asks for an admin password.
    private func setLid(_ on: Bool) {
        problem = nil
        guard on, !LidGuard.isInstalled else { return keeper.lid = on }
        settingUp = true
        Task {
            do { try await LidGuard.install(); keeper.lid = true } catch { problem = error.localizedDescription }
            settingUp = false
        }
    }

    private func removeLid() {
        settingUp = true
        Task {
            do { try await LidGuard.remove(); keeper.lid = false } catch { problem = error.localizedDescription }
            settingUp = false
        }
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
