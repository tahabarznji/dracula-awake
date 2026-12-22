import SwiftUI

struct Panel: View {
    @Bindable var keeper: Keeper
    @State var settingUp = false
    @State var problem: String?
    @State private var atLogin = LoginItem.isOn
    @State private var custom = "90"        // text, so Set works without pressing Return first
    @State private var helper = LidGuard.isInstalled

    private let choices = [(60, "1 hour"), (120, "2 hours"), (240, "4 hours"), (480, "8 hours"), (1440, "24 hours"), (0, "No limit")]
    private var isCustom: Bool { !choices.contains { $0.0 == keeper.selected } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if keeper.isOn, keeper.lid || settingUp { LidMessage(ready: keeper.lidReady) }
            if let problem { Message(art: Art.problem, text: problem, bad: true) }
            else if let n = keeper.notice { Message(art: n.art, text: n.text, bad: n.isProblem) }
            times
            settings
            footer
        }
        .padding(12).frame(width: 310).font(.body).foregroundStyle(Theme.text).background(Theme.panel)
        .onAppear {
            atLogin = LoginItem.isOn; helper = LidGuard.isInstalled
            if isCustom { custom = String(keeper.selected) }
        }
        .onChange(of: atLogin) { _, on in
            guard on != LoginItem.isOn else { return }
            do { try LoginItem.set(on); problem = nil } catch { problem = error.localizedDescription }
            atLogin = LoginItem.isOn
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 14) {
            Picture(awake: keeper.isOn)
            VStack(alignment: .leading, spacing: 0) {
                Text(keeper.isOn ? "Dracula is awake" : "Dracula is asleep").font(.system(size: 16, weight: .bold)).accessibilityAddTraits(.isHeader)
                Text(status).font(.callout).foregroundStyle(keeper.isOn ? Theme.nightText2 : Theme.dayText2).padding(.top, 1).padding(.bottom, 10)
                Toggle("Keep this Mac awake", isOn: Binding(get: { keeper.isOn }, set: { problem = nil; $0 ? keeper.start() : keeper.stop() }))
                    .toggleStyle(DraculaSwitch(big: true))
            }
            .lineLimit(1).foregroundStyle(keeper.isOn ? .white : Theme.text)
            Spacer(minLength: 0)
        }
        .frame(height: 112)
        .background {
            Theme.day.overlay { ZStack { Theme.night; Image(nsImage: Art.sky) }.opacity(keeper.isOn ? 1 : 0).animation(.linear(duration: 0.1), value: keeper.isOn) }
        }
        .clipShape(.rect(cornerRadius: 12))
    }

    private var status: String {
        guard keeper.isOn else { return "Your Mac can sleep" }
        guard let end = keeper.endsAt else { return "Until you turn it off" }
        return "Until " + end.formatted(Calendar.current.isDateInToday(end) ? .dateTime.hour().minute() : .dateTime.weekday().hour().minute())
    }

    // MARK: Times

    private var times: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Stay awake for").font(.callout.weight(.semibold)).foregroundStyle(Theme.text2).accessibilityAddTraits(.isHeader)
            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                GridRow { ForEach(choices[..<3], id: \.0, content: choice) }
                GridRow { ForEach(choices[3...], id: \.0, content: choice) }
            }
            HStack(spacing: 8) {
                TextField("Custom time in minutes", text: $custom).labelsHidden().textFieldStyle(.plain).monospacedDigit().fontWeight(isCustom ? .bold : .regular)
                    .padding(.horizontal, 9).frame(width: 64, height: 30)
                    .background(Theme.field, in: .rect(cornerRadius: 8))
                    .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(isCustom ? Theme.accentText : Theme.edge, lineWidth: isCustom ? 2 : 1) }
                    .onSubmit(useCustom)
                Text("minutes")
                Spacer()
                Button("Set", action: useCustom).buttonStyle(SoftButton())
            }
        }
    }

    private func choice(_ c: (Int, String)) -> some View {
        let selected = keeper.selected == c.0
        return Button(c.1) { pick(c.0) }.buttonStyle(TimeButton(selected: selected, awake: keeper.isOn)).accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func useCustom() {
        guard let typed = Int(custom.trimmingCharacters(in: .whitespaces)) else { return NSSound.beep() }
        let minutes = min(max(typed, 1), 7 * 24 * 60)
        custom = String(minutes)
        pick(minutes)
    }

    /// Choosing a time also turns it on.
    private func pick(_ minutes: Int) {
        problem = nil
        keeper.minutes = minutes
        if !keeper.isOn { keeper.start() }
    }

    // MARK: Settings

    private var settings: some View {
        VStack(spacing: 0) {
            row("Stay awake with the lid closed", Binding(get: { keeper.lid }, set: setLid), busy: settingUp)
            row("Keep the screen on too", $keeper.screenOn)
            row("Turn off at \(Keeper.batteryLimit)% battery", $keeper.saveBattery)
            row("Start at login", $atLogin)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .top) { Theme.line.frame(height: 1) }
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }

    private func row(_ title: String, _ on: Binding<Bool>, busy: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(title).foregroundStyle(busy ? Theme.text2 : Theme.text).accessibilityHidden(true)
            Spacer(minLength: 0)
            if busy { ProgressView().controlSize(.small) }
            Toggle(title, isOn: on).toggleStyle(DraculaSwitch()).disabled(busy)
        }
        .padding(.horizontal, 1).frame(height: 30).contentShape(.rect)
        .onTapGesture { if !busy { on.wrappedValue.toggle() } }
    }

    private var footer: some View {
        HStack {
            Button("Quit Dracula") { NSApp.terminate(nil) }.keyboardShortcut("q")
            Spacer()
            if helper { Button("Remove lid helper") { changeHelper(LidGuard.remove, lid: false) }.disabled(settingUp) }
        }
        .buttonStyle(SoftButton(link: true)).padding(.horizontal, -1).padding(.top, -5).padding(.bottom, -4)
    }

    /// The first time, this installs the lid helper, and macOS asks for an admin password.
    private func setLid(_ on: Bool) {
        problem = nil
        if on, !LidGuard.isInstalled { changeHelper(LidGuard.install, lid: true) } else { keeper.lid = on }
    }

    private func changeHelper(_ work: @escaping () async throws -> Void, lid: Bool) {
        problem = nil; settingUp = true
        Task {
            do { try await work(); keeper.lid = lid } catch { problem = error.localizedDescription }
            helper = LidGuard.isInstalled; settingUp = false
        }
    }
}

// MARK: Messages

/// Closing the lid too early stops the user's work, so the two states differ in colour, border, picture and words.
private struct LidMessage: View {
    let ready: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        HStack(spacing: 12) {
            Image(nsImage: ready ? Art.lidReady : Art.lidWait).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(ready ? "Ready." : "Not ready yet.").font(.system(size: 14, weight: .bold))
                Text(ready ? "You can close the lid." : "Keep the lid open.")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).frame(minHeight: 60).foregroundStyle(ready ? .white : Theme.waitText)
        .background(ready ? Theme.readyBack : Theme.waitBack, in: shape)
        .overlay { if !ready { shape.strokeBorder(Theme.waitLine, style: .init(lineWidth: 1.5, dash: [5, 4])) } }
        .accessibilityElement(children: .combine)
    }
}

private struct Message: View {
    let art: NSImage, text: String, bad: Bool
    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: art).foregroundStyle(bad ? Theme.accentText : Theme.text).accessibilityHidden(true)
            Text(text).font(.callout.weight(.medium)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.vertical, 8).frame(minHeight: 36)
        .background(bad ? Theme.accentSoft : Theme.control, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}

private extension Keeper.Notice {
    var art: NSImage {
        switch self { case .timeUp: Art.clock; case .battery: Art.battery; case .hot: Art.heat; case .refused: Art.problem }
    }
    var isProblem: Bool { self == .refused }
}
