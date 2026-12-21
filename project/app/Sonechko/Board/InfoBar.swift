import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// What's selected, what it does, and what can be done with it.
struct InfoBar: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        Group {
            if let spot = store.selected, !store.state.cells[spot].shows {
                message(boxed(spot))
            } else if let spot = store.selected, let piece = store.state.cells[spot].piece {
                details(spot, piece, store.book[piece.item])
            } else {
                message("Tap something to see what it is.")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 68, maxHeight: 68)
        .paper(.paper, radius: 18)
    }

    private func boxed(_ spot: Spot) -> String {
        let chapter = store.engine.chapterOpening(spot)
        guard store.state.cells[spot].cover == .shut else {
            guard let ring = store.engine.ring(at: spot) else { return "Still packed. Merge something next to it to open it." }
            return "Still packed. Merge beside it: \(store.engine.warmth(at: spot)) of \(ring) warm."
        }
        return store.book.chapters.indices.contains(chapter) ? "Packed for later. The label says: \(Story.boxLabels[chapter])." : "Packed for much later. The label only has a heart on it."
    }

    private func message(_ text: String) -> some View {
        Text(text).font(.ui(14, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.center).padding(.horizontal, 12)
    }

    private func details(_ spot: Spot, _ piece: Piece, _ item: Item) -> some View {
        // With two buttons there's no room for its picture. It lies right there on the board anyway.
        let isCrowded = store.state.cells[spot].cover == .open && !piece.isBubble && store.canTakeHome(spot)
        return HStack(spacing: 6) {
            Button { store.fire(.tap); store.sheet = .legend(item.id) } label: {
                HStack(spacing: 6) {
                    if !isCrowded { Art(item.id, 42).overlay(alignment: .bottomTrailing) { Art(.info, 17).offset(x: 3, y: 2) } }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name).font(.ui(15, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                        Text(hint(spot, piece, item)).font(.ui(11.5, 500)).foregroundStyle(Color.soft).lineLimit(3).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Squish(depth: 0.97))
            Spacer(minLength: 0)
            tools(spot, piece, item)
        }
        .padding(.horizontal, 8)
    }

    private func hint(_ spot: Spot, _ piece: Piece, _ item: Item) -> String {
        let engine = store.engine, warmth = engine.ring(at: spot).map { "\(piece.warmth) of \($0) warm" }
        if store.state.cells[spot].cover == .wrapped { return "Wrapped. Drag another \(item.name.lowercased()) here." }
        if let left = piece.bubble { return "A second one, in a bubble! Keep it, or pop it for coins. It drifts off in \(left) merges." }
        if let nap = store.state.nap, nap.on == piece.id { return store.family.fill("{cat} is asleep in it. \(nap.mergesLeft) merges to go.") }
        switch item.role {
        case let .producer(shop):
            if piece.free > 0 { return "Warm! The next \(piece.free) taps are free." }
            let left = Workshop.pieces - piece.fed.nonzeroBitCount
            let grows = item.grown == nil ? "It can't get any better." : left == 1 ? "One more piece, and it gets its next look." : "\(left) more pieces to its next look."
            return "Tap for \(shop.makes.filter(engine.cast.contains).map { store.book.chains[$0]!.name.lowercased() }.joined(separator: " and ")). \(grows)"
        case .parcel: return piece.isOpen ? "Tap! \(piece.charges) things inside." : "Merge beside it to open it: \(warmth ?? "")."
        case .bundle: return engine.bears(item) ? "Tap it for berries. \(piece.charges) left." : "No berries right now. Merge it instead."
        case .keepsake: return item.next == nil ? "Finished! Who is it for?" : "Two of these make the next step. \(item.note)"
        case .part:
            let isProducer = { (piece: Piece) in store.book[piece.item].isProducer && store.book[piece.item].chain == item.chain }
            let producer = engine.look(of: item.chain)?.name.lowercased() ?? "producer"
            if store.state.cells.contains(where: { $0.cover == .open && $0.piece.map(isProducer) == true }) { return "A piece for your \(producer). It hops in by itself." }
            if store.state.storage.contains(where: { $0.map(isProducer) == true }) { return "A piece for your \(producer). It hops in once that's out of the cupboard." }
            return "A piece for your \(producer). It hops in once that's back on the board."
        case .plain: break
        }
        if engine.wanted.contains(item.id) { return "Somebody's waiting for this one!" }
        if store.book.isHeirloom(item.id) { return "An heirloom. Nobody will ever ask for it, it's yours." }
        if let warmth, let does = does(item) { return "\(does) \(warmth.prefix(1).uppercased() + warmth.dropFirst())." }
        if engine.isLamp(spot) { return "Hands the warmth it gets to its other neighbours." }
        return item.next == nil ? "The very best of its kind." : "Level \(item.tier). \(item.note)"
    }

    /// What happens when its ring is full.
    private func does(_ item: Item) -> String? {
        for trick in store.engine.tricks {
            switch trick {
            case .strikes(item.id): return "When it strikes, everything gets warmer."
            case .train(item.id): return store.state.cells.contains { $0.piece?.item == item.id && ($0.piece?.warmth ?? 0) >= 25 } ? "All aboard! Tap it to drive along its row." : "Warm it up, and it drives."
            case .catBox(item.id): return store.family.fill("{cat} is watching it. Keep a cell free beside it.")
            default: continue
            }
        }
        return nil
    }

    @ViewBuilder private func tools(_ spot: Spot, _ piece: Piece, _ item: Item) -> some View {
        if store.state.cells[spot].cover == .open, store.state.nap?.on != piece.id {
            if piece.isBubble {
                SmallButton(icon: .coins, title: "\(store.engine.bubblePrice(item.id))", caption: "Keep") { store.send(.keepBubble(spot)) }
                SmallButton(icon: .coins, title: "+\(store.engine.popWorth(item.id))", caption: "Pop") {
                    store.send(.popBubble(spot))
                    store.selected = nil
                }
            } else if item.id == Sewing.garment {
                InkButton(title: "Who is it for?", size: 14) { store.sheet = .sewing }
            } else if store.engine.canChoose(spot) {
                FamilySwitch(spot: spot, piece: piece, item: item)
            } else if !item.isProducer, let coins = store.engine.sellPrice(item.id) {
                if store.canTakeHome(spot) {
                    SmallButton(icon: .house, title: "", caption: "Home", label: "Take it home") {
                        store.send(.takeHome(spot))
                        store.selected = nil
                    }
                }
                SmallButton(icon: .coins, title: "+\(coins)", caption: "Sell") {
                    store.send(.sell(spot))
                    store.selected = nil
                }
            }
        }
    }
}

/// Which of its two families a producer makes: one, the other, or whatever is needed.
private struct FamilySwitch: View {
    @Environment(GameStore.self) private var store
    let spot: Spot, piece: Piece, item: Item
    var body: some View {
        let made = item.workshop!.makes.filter(store.engine.cast.contains)
        HStack(spacing: 4) {
            ForEach(made, id: \.self) { family in choice(Art(store.book.chains[family]!.item(3), 28), family, store.book.chains[family]!.name) }
            choice(HStack(spacing: -9) { ForEach(made, id: \.self) { Art(store.book.chains[$0]!.item(3), 22) } }, nil, "Both, whatever is needed")
        }
        .fixedSize()
    }

    private func choice(_ picture: some View, _ family: ChainID?, _ label: String) -> some View {
        let on = piece.only == family
        return Button {
            store.fire(.tap)
            store.send(.choose(spot, family))
        } label: {
            picture.frame(width: 37, height: 42).paper(on ? Color(0xFFD982 as Tone) : .linen, radius: 11, weight: on ? 1.8 : 1.1, lift: on ? 0 : 1)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
