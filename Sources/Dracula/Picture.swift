import SwiftUI

/// The header picture. On: the lid swings open, Dracula grows out and his eyes open last (520 ms).
/// Off: the same in reverse (360 ms). With Reduce Motion the two pictures only cross-fade.
struct Picture: View {
    let awake: Bool
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        ZStack {
            layers.id(calm ? awake : false).transition(.opacity)
        }
        .animation(calm ? .linear(duration: 0.15) : nil, value: awake)
        .frame(width: 112, height: 112)
        .accessibilityHidden(true)      // the title next to it says the same
    }

    private var layers: some View {
        ZStack {
            Image(nsImage: Art.box)
                .opacity(awake ? 0 : 1).animation(on(.linear(duration: 0.16).delay(0.2), off: .linear(duration: 0.12).delay(0.08)), value: awake)
            ZStack {
                Image(nsImage: Art.face)
                Image(nsImage: Art.shutEyes)
                    .opacity(awake ? 0 : 1).animation(on(.linear(duration: 0.04).delay(0.4), off: .linear(duration: 0.04).delay(0.06)), value: awake)
                Image(nsImage: Art.openEyes)
                    .scaleEffect(y: awake ? 1 : 0, anchor: UnitPoint(x: 0.5, y: 63 / 112))
                    .animation(on(.easeOut(duration: 0.12).delay(0.4), off: .easeIn(duration: 0.08)), value: awake)
            }
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: awake ? 0 : 28, bottomLeadingRadius: awake ? 0 : 28,
                                              bottomTrailingRadius: awake ? 26 : 28, topTrailingRadius: awake ? 26 : 28))
            .scaleEffect(awake ? 1 : 0.36, anchor: UnitPoint(x: 0.5, y: 62 / 112))
            .animation(on(.timingCurve(0.3, 1.15, 0.5, 1, duration: 0.26).delay(0.14), off: .easeIn(duration: 0.18).delay(0.06)), value: awake)
            Image(nsImage: Art.lid)
                .modifier(Swing(open: awake ? 1 : 0))
                .animation(on(.easeOut(duration: 0.18), off: .easeOut(duration: 0.16).delay(0.2)), value: awake)
                .opacity(awake ? 0 : 1)
                .animation(on(.linear(duration: 0.1).delay(0.2), off: .linear(duration: 0.06).delay(0.14)), value: awake)
        }
    }

    private func on(_ on: Animation, off: Animation) -> Animation? { calm ? nil : awake ? on : off }

    /// Turns the lid on its left edge.
    private struct Swing: GeometryEffect {
        var open: Double
        var animatableData: Double { get { open } set { open = newValue } }
        func effectValue(size: CGSize) -> ProjectionTransform {
            let skew = CGAffineTransform(a: 1, b: tan(-14 * open * .pi / 180), c: 0, d: 1, tx: 0, ty: 0)
            return ProjectionTransform(CGAffineTransform(translationX: -26, y: -60).concatenating(skew)
                .concatenating(CGAffineTransform(scaleX: 1 - 0.86 * open, y: 1)).concatenating(CGAffineTransform(translationX: 26 - 3 * open, y: 60)))
        }
    }
}
