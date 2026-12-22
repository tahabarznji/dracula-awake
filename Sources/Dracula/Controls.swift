import SwiftUI

/// Gives a button style its hover state and dims it when disabled.
private struct Hover<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content
    @State private var over = false
    @Environment(\.isEnabled) private var enabled
    var body: some View { content(over && enabled).opacity(enabled ? 1 : 0.42).onHover { over = $0 } }
}

/// A time. Selected is filled while awake and outlined while asleep, always with a tick.
struct TimeButton: ButtonStyle {
    let selected: Bool, awake: Bool

    func makeBody(configuration: Configuration) -> some View {
        Hover { over in
            let shape = RoundedRectangle(cornerRadius: 9), filled = selected && awake
            HStack(spacing: 4) {
                if selected { Image(nsImage: Art.tick) }
                configuration.label.fontWeight(selected ? .bold : .medium)
            }
            .lineLimit(1).foregroundStyle(filled ? .white : selected ? Theme.accentText : Theme.text)
            .frame(maxWidth: .infinity).frame(height: 32)
            .background(filled ? (configuration.isPressed ? Theme.accentPress : over ? Theme.accentHover : Theme.accent)
                        : configuration.isPressed ? Theme.controlPress : over ? Theme.controlHover : selected ? .clear : Theme.control, in: shape)
            .overlay { if selected, !awake { shape.strokeBorder(Theme.accentText, lineWidth: 1.5) } }
            .contentShape([.interaction, .focusEffect], shape)
        }
    }
}

struct SoftButton: ButtonStyle {
    var link = false

    func makeBody(configuration: Configuration) -> some View {
        Hover { over in
            let shape = RoundedRectangle(cornerRadius: link ? 7 : 8)
            configuration.label.font(link ? .callout.weight(.medium) : .body.weight(.semibold))
                .foregroundStyle(link && !over && !configuration.isPressed ? Theme.text2 : Theme.text)
                .padding(.horizontal, link ? 7 : 0).frame(width: link ? nil : 58, height: link ? 26 : 30)
                .background(configuration.isPressed ? Theme.controlPress : over ? (link ? Theme.control : Theme.controlHover) : link ? .clear : Theme.control, in: shape)
                .contentShape([.interaction, .focusEffect], shape)
        }
    }
}

/// Both switches of the design. The big one also says On or Off.
struct DraculaSwitch: ToggleStyle {
    var big = false

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: { configuration.label }
            .buttonStyle(Track(on: configuration.isOn, big: big))
            .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }

    private struct Track: ButtonStyle {
        let on: Bool, big: Bool
        @Environment(\.accessibilityReduceMotion) private var calm

        func makeBody(configuration: Configuration) -> some View {
            Hover { over in
                let knob = big ? 28.0 : 16.0, inset = big ? 3.0 : 2.0
                Capsule().fill(big ? (on ? Theme.bigOn : Theme.bigOff) : on ? Theme.accent : Theme.track)
                    .frame(width: big ? 76 : 34, height: big ? 34 : 20)
                    .overlay { if big, on { ZStack { Capsule().fill(.white.opacity(0.38)); Capsule().fill(Theme.bigOn).padding(1) } } }   // a stroked capsule draws stray lines
                    .overlay(alignment: on ? .leading : .trailing) {
                        if big { Text(on ? "On" : "Off").font(.body.bold()).foregroundStyle(.white).padding(.horizontal, 13) }
                    }
                    .overlay(alignment: on ? .trailing : .leading) {
                        Circle().fill(.white).shadow(color: .black.opacity(0.3), radius: 1, y: 1).frame(width: knob, height: knob)
                            .scaleEffect(big && configuration.isPressed ? 0.92 : 1).padding(inset)
                            .animation(calm ? nil : big ? .timingCurve(0.3, 1.2, 0.5, 1, duration: 0.22) : .easeInOut(duration: 0.18), value: on)
                    }
                    .brightness(configuration.isPressed ? -0.14 : over ? -0.06 : 0)
                    .contentShape([.interaction, .focusEffect], Capsule())
            }
        }
    }
}
