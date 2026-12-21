import HearthCore
import HearthInk
import HearthOuting
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// The end of an afternoon: everybody in front of the wall, a picture of it, and a parcel that's mostly string.
struct GoodbyeView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var isCalm
    let day: Afternoon
    /// Where everybody stands, on the screen.
    let ground: CGFloat
    @State private var flash = 0.0
    @State private var isPrinted = false
    @State private var hasParcel = false

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 14) {
                if isPrinted {
                    WallPostcard(day: .init(guests: day.outing.state.guests, day: store.now), number: day.outing.state.postcards.count, picture: Snapshot(family: store.family, chapter: store.state.chapter), width: 300)
                        .rotationEffect(.degrees(-1.8))
                        .transition(isCalm ? .opacity : .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                }
                if hasParcel {
                    let present = RewardStrip(reward: day.present, size: 28), home = InkButton(title: "Home", icon: .house, kind: .warm, size: 20, cue: .gift) { day.goHome() }
                    // Everything from the tins doesn't fit beside the button.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) { present; home }
                        VStack(spacing: 10) { present; home }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .paper(.paper, radius: 22, weight: 1.8, lift: 3)
                    .padding(.horizontal, 12)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.bottom, 16)
            Color.white.opacity(flash).ignoresSafeArea().allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .task { await takePicture() }
        .onAppear { store.remoteControl = { _ in day.goHome() } }
    }

    private func takePicture() async {
        try? await Task.sleep(for: .seconds(1.5))
        if !isCalm {
            store.fire(.snip)
            flash = 0.85
            withAnimation(.easeOut(duration: 0.5)) { flash = 0 }
        }
        try? await Task.sleep(for: .seconds(0.45))
        store.fire(.page)
        withAnimation(.spring(duration: 0.6, bounce: 0.25)) { isPrinted = true }
        try? await Task.sleep(for: .seconds(0.9))
        store.fire(.parcel)
        store.fx.confetti(store.art.texture(.ornament(.petal), 14), tones: confettiTones, count: isCalm ? 0 : 50)
        withAnimation(.spring(duration: 0.45, bounce: 0.4)) { hasParcel = true }
    }
}

/// The two who came along, in their own clothes, in front of as much wall as there was that day.
struct WallPostcard: View {
    @Environment(GameStore.self) private var store
    let day: Postcard
    /// Which visit it was, counted from 0.
    let number: Int
    let picture: Snapshot, width: CGFloat

    /// How much of the wall was free at the end of it.
    private var step: Int { number == 0 ? 3 : number == 1 ? 5 : 6 }

    var body: some View {
        let inner = width - 22, height = inner * 268 / 402
        VStack(spacing: 5) {
            ZStack(alignment: .topLeading) {
                Art(.wall(.postcard(step, picture.season)), inner)
                ForEach(Array(day.guests.enumerated()), id: \.offset) { i, who in figure(who, i, inner) }
            }
            .frame(width: inner, height: height).clipped()
            .overlay(Rectangle().strokeBorder(Color.ink.opacity(0.6), lineWidth: 1.2))
            VStack(spacing: 0) {
                Text(OldWall.caption(number)).font(.note(24)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
                Text(day.day.formatted(date: .long, time: .omitted)).font(.ui(12, 600)).foregroundStyle(Color.soft)
            }
        }
        .padding(11).padding(.bottom, 1)
        .frame(width: width)
        .paper(Color(0xFFFDF6 as Tone), radius: 6, weight: 1.5, lift: 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A postcard. \(OldWall.caption(number)). \(day.guests.map(picture.family.name).formatted()) in front of the old wall, \(day.day.formatted(date: .long, time: .omitted))")
    }

    /// On both sides of it, so nobody stands in front of what was found.
    private func figure(_ who: PersonID, _ i: Int, _ inner: CGFloat) -> some View {
        let model = picture.family.model(who, .out), box = Crop.whole.box(model), unit = (who == .cat ? 0.86 : 1.1) * inner / 402, h = box.height * unit, w: CGFloat = 74 * unit
        let x = inner * (i == 0 ? 0.17 : 0.74), foot = inner * 268 / 402 * Place.postcardGround
        return ZStack(alignment: .topLeading) {
            Art(.ornament(.shadow), w).offset(x: x - w / 2, y: foot - w * 0.18)
            Still(.somebody(model, .happy, heading: i == 0 ? 12 : -12, .whole, act: i == 0 ? .wave : .cheer), h).offset(x: x - h / 2, y: foot - h - box.minY * unit)
        }
    }
}
