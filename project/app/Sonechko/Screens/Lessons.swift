import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

// MARK: A new trick

/// New furniture stands at home, and the board can do something new. One sentence, shown once.
struct LessonView: View {
    @Environment(GameStore.self) private var store
    let trick: Trick
    @State private var shown = false

    var body: some View {
        let lesson = Story.lesson(trick)
        ZStack(alignment: .bottom) {
            Color.black.opacity(shown ? 0.3 : 0).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("New on the board").font(.ui(14, 700)).foregroundStyle(Color.soft)
                Text(lesson.title).font(.ui(26, 800)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                TrickPicture(trick: trick)
                HStack(alignment: .bottom, spacing: 4) {
                    if let who = lesson.line.who { Face(who, Mood(rawValue: lesson.line.mood) ?? .happy, 84) }
                    Text(store.family.fill(lesson.line.text)).font(.ui(16.5, 600)).foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                }
                InkButton(title: "I'll try it", icon: .board, size: 19) { withAnimation { store.finishMoment() } }
            }
            .padding(20)
            .paper(.paper, radius: 28, weight: 2, lift: 4)
            .padding(.horizontal, 12).padding(.bottom, 22)
            .offset(y: shown ? 0 : 420)
        }
        .onAppear {
            store.fire(.learn)
            withAnimation(.spring(duration: 0.55, bounce: 0.25)) { shown = true }
        }
    }
}

/// The trick as a little scene on three cells of the board.
private struct TrickPicture: View {
    let trick: Trick
    @State private var warm = 0

    private struct Cell { var sprite: Sprite?, warms = false, isSunny = false, isLit = false, isMerge = false }

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, cell in
                ZStack {
                    RoundedRectangle(cornerRadius: 15).fill(Color(0xCBD3B4 as Tone))
                    if cell.isSunny { RoundedRectangle(cornerRadius: 15).fill(Color(0xFFE59A as Tone).opacity(0.75)) }
                    if cell.isLit { Art(.extra(.lamplight), 108).frame(width: 70, height: 70) }
                    if let sprite = cell.sprite { Art(sprite, 56) }
                    if cell.warms { Art(.extra(.warmth(warm)), 70) }
                    if cell.isMerge { Art(.ornament(.halo), 70).opacity(warm > 0 ? 0.6 : 0) }
                }
                .frame(width: 72, height: 72)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 21).fill(Color(0xE9C79A as Tone)))
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(warm >= 24 ? 1.1 : 0.45))
                warm = warm >= 24 ? 0 : warm + 8
            }
        }
        .accessibilityHidden(true)
    }

    private var cells: [Cell] {
        switch trick {
        case .sunnyColumn: [Cell(sprite: .item("parcel.1"), warms: true), Cell(sprite: .item("cloth.4"), isSunny: true, isMerge: true), Cell(sprite: .item("parcel.2"), warms: true)]
        case .passesOn: [Cell(sprite: .item("wood.4"), isMerge: true), Cell(sprite: .item("light.4"), isLit: true), Cell(sprite: .item("parcel.2"), warms: true)]
        case .catNap: [Cell(sprite: .item("wood.3"), isMerge: true), Cell(sprite: .item("cloth.5"), warms: true), Cell(sprite: .cat(ArtStore.shared.cat, .sleep, 0))]
        case .rises: [Cell(sprite: .item("oven.4")), Cell(sprite: .item("bake.3"), warms: true), Cell(sprite: .item("bake.4"))]
        case .growsInLight: [Cell(sprite: .item("light.5"), isLit: true), Cell(sprite: .item("green.3"), warms: true), Cell(sprite: .item("green.4"))]
        case .train: [Cell(sprite: .item("toy.6")), Cell(sprite: .item("wood.3")), Cell(sprite: .item("wood.3"))]
        case .fuel: [Cell(sprite: .item("wool.4")), Cell(sprite: .icon(.next)), Cell(sprite: .item("parcel.3"), warms: true)]
        case .strikes: [Cell(sprite: .item("parcel.2"), warms: true), Cell(sprite: .item("curio.7")), Cell(sprite: .item("parcel.1"), warms: true)]
        case .butterflies: [Cell(sprite: .item("bloom.5"), warms: true), Cell(sprite: .extra(.butterfly(0))), Cell(sprite: .item("wood.5"))]
        }
    }
}

// MARK: A moving evening

/// A new part of the story: some families rest, others come out.
struct RecastView: View {
    @Environment(GameStore.self) private var store
    let resting: [ChainID], back: [ChainID]
    @State private var shown = false

    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.3 : 0).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("A moving evening").font(.ui(25, 800)).foregroundStyle(Color.ink)
                row("On the board now", store.book.ordered(store.engine.cast), isOut: true)
                if !store.state.shelf.isEmpty { row("Resting on the shelf", store.state.shelf.flatMap { store.book[$0.item].workshop?.makes ?? [] }.filter { !store.engine.cast.contains($0) }, isOut: false) }
                Text("What rests keeps everything that belongs to it. It all comes back together.").font(.ui(13.5, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                InkButton(title: "Good", icon: .check, size: 19) { withAnimation { store.finishMoment() } }
            }
            .padding(22)
            .paper(.paper, radius: 28, weight: 2, lift: 4)
            .padding(.horizontal, 18)
            .scaleEffect(shown ? 1 : 0.7).opacity(shown ? 1 : 0)
        }
        .onAppear {
            store.fire(.open)
            withAnimation(.spring(duration: 0.5, bounce: 0.3)) { shown = true }
        }
    }

    private func row(_ title: String, _ families: [ChainID], isOut: Bool) -> some View {
        VStack(spacing: 7) {
            Text(title).font(.ui(15, 700)).foregroundStyle(isOut ? Color.ink : Color.soft)
            HStack(spacing: 6) {
                ForEach(families, id: \.self) { family in
                    VStack(spacing: 2) {
                        Art(store.book.chains[family]!.item(isOut ? 5 : 4), isOut ? 50 : 40).opacity(isOut ? 1 : 0.5)
                        Text(store.book.chains[family]!.name).font(.ui(11, 600)).foregroundStyle(isOut ? Color.ink : Color.soft).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: 62)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 17).fill(isOut ? Color(0xDCE8C2 as Tone) : .linen))
        }
    }
}
