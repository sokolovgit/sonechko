import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SwiftUI

/// The first ten seconds: a moving box on a doorstep, held shut by a button and a thread. Two buttons lie on the lid.
struct BoxView: View {
    @Environment(GameStore.self) private var store
    @State private var drag = CGSize.zero
    @State private var isHeld = false
    @State private var merged = false
    @State private var open = false
    @State private var wiggle = false

    private let from = CGPoint(x: -66, y: -34), to = CGPoint(x: 64, y: -40)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(0xF9E3B8 as Tone), Color(0xF4CFA0 as Tone)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            Circle().fill(Color(0xFFF6D8 as Tone)).frame(width: 200).scaleEffect(open ? 6 : 0.1).blur(radius: 40).opacity(open ? 0.9 : 0)
            VStack(spacing: 34) {
                Text(merged ? " " : "Put them together.").font(.ui(24, 800)).foregroundStyle(Color.ink).opacity(isHeld ? 0.4 : 1)
                ZStack {
                    box
                    if merged {
                        Art(.item("cloth.2"), 92).scaleEffect(open ? 1.5 : 1.1).offset(x: open ? 0 : to.x, y: open ? -190 : to.y).opacity(open ? 0 : 1)
                    } else {
                        Art(.item("cloth.1"), 78).offset(x: to.x, y: to.y).scaleEffect(near ? 1.15 : 1)
                        Art(.item("cloth.1"), 78).scaleEffect(isHeld ? 1.22 : 1).shadow(color: Color.ink.opacity(isHeld ? 0.3 : 0), radius: 7, y: 9)
                            .offset(x: from.x + drag.width, y: from.y + drag.height)
                            .gesture(pull)
                            .accessibilityLabel("A button. There's another one beside it.")
                            .accessibilityAction { join() }
                        if !isHeld { Hint(from: from, to: to) }
                    }
                }
                .frame(width: 340, height: 360)
                .rotationEffect(.degrees(wiggle ? 2 : 0))
            }
        }
        .onAppear { store.remoteControl = { _ in join() } }
        .animation(.spring(duration: 0.3, bounce: 0.4), value: near)
    }

    private var box: some View {
        Art(.extra(.movingBox(open ? 2 : merged ? 1 : 0)), 336).offset(y: 34)
    }

    private var near: Bool { hypot(from.x + drag.width - to.x, from.y + drag.height - to.y) < 66 }

    private var pull: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { g in
                if !isHeld { store.fire(.pickUp); withAnimation(.spring(duration: 0.2)) { isHeld = true } }
                drag = g.translation
            }
            .onEnded { _ in
                if near { join() } else { withAnimation(.spring(duration: 0.35, bounce: 0.4)) { drag = .zero; isHeld = false } }
            }
    }

    private func join() {
        guard !merged else { return }
        store.fire(.merge(run: 1, tier: 2))
        withAnimation(.spring(duration: 0.3, bounce: 0.6)) { merged = true }
        store.fx.confetti(store.art.texture(.ornament(.petal), 14), tones: confettiTones)
        store.after(0.45) {
            store.fire(.unwrap)
            withAnimation(.easeInOut(duration: 0.08).repeatCount(5, autoreverses: true)) { wiggle = true }
        }
        store.after(0.9) {
            store.fire(.gift)
            withAnimation(.easeOut(duration: 0.6)) { open = true }
        }
        store.after(1.9) { withAnimation(.easeInOut(duration: 0.5)) { store.finishMoment() } }
    }
}

/// A hand that shows the way, again and again, until she tries.
private struct Hint: View {
    let from: CGPoint, to: CGPoint
    @State private var there = false
    var body: some View {
        Art(.ornament(.hand), 58).offset(x: (there ? to.x : from.x) + 20, y: (there ? to.y : from.y) + 34)
            .onAppear { withAnimation(.easeInOut(duration: 1).delay(0.6).repeatForever(autoreverses: false)) { there = true } }
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}
