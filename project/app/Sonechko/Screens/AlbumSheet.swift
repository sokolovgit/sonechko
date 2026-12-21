import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// One book for everything worth keeping. It shows; there's nothing to claim in it and nothing to count.
struct AlbumSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var page = Page.things

    enum Page: String, CaseIterable {
        case things, patterns, suppers, evenings, finds, notes
        var icon: Sprite {
            switch self {
            case .things: .item("wood.5")
            case .patterns: .swatch(Cloth(.flowers, 12))
            case .suppers: .item("clay.6")
            case .evenings: .item("light.12")
            case .finds: .wall(.keepsake("find.1", .clean))
            case .notes: .icon(.letter)
            }
        }
        var title: String { self == .finds ? "Behind the school" : rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
    }

    /// Nobody needs a page for a place they haven't heard of.
    private var pages: [Page] { Page.allCases.filter { $0 != .finds || store.knowsTheWall } }

    var body: some View {
        Sheet(title: page.title, icon: .album, onClose: onClose) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(pages, id: \.self) { p in
                        Button { store.fire(.page); withAnimation(.snappy(duration: 0.2)) { page = p } } label: {
                            Art(p.icon, 36).frame(maxWidth: .infinity).frame(height: 52)
                                .paper(p == page ? Color(0xFFE5A6 as Tone) : .linen, radius: 15, weight: p == page ? 2 : 1.3, lift: p == page ? 0 : 2)
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(p.title)
                        .accessibilityAddTraits(p == page ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
                ScrollView {
                    Group {
                        switch page {
                        case .things: things
                        case .patterns: patterns
                        case .suppers: suppers
                        case .evenings: evenings
                        case .finds: WallPage()
                        case .notes: notes
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 40).padding(.top, 4)
                }
                .scrollIndicators(.hidden)
                .id(page)
            }
            .onAppear { store.remoteControl = { words in if let i = Int(words.last ?? ""), pages.indices.contains(i) { page = pages[i] } } }
        }
    }

    // MARK: Things

    private var things: some View {
        VStack(spacing: 10) {
            InkButton(title: "The family", icon: .people, kind: .warm, size: 16) { store.sheet = .family }
            ForEach(store.book.chainOrder.filter { (store.book.goods.contains($0) && !store.book.guests.contains($0)) || store.book.producers.contains($0) }, id: \.self) { c in chainRow(store.book.chains[c]!) }
        }
    }

    private func chainRow(_ chain: Chain) -> some View {
        let seen = chain.items.filter { store.state.seen.contains($0) }
        return Button { store.fire(.page); store.sheet = .legend(seen.last ?? chain.item(1)) } label: {
            HStack(spacing: 10) {
                Silhouette(id: seen.last ?? chain.item(chain.top), seen: !seen.isEmpty, size: 52)
                VStack(alignment: .leading, spacing: 5) {
                    Text(seen.isEmpty ? "???" : chain.name).font(.ui(17, 700)).foregroundStyle(Color.ink)
                    HStack(spacing: 3) {
                        ForEach(chain.items, id: \.self) { i in
                            Capsule().fill(store.state.seen.contains(i) ? Color(store.book.producers.contains(chain.id) ? Hue.honey : Hue.leaf) : .linen).frame(height: 8).overlay(Capsule().strokeBorder(Color.ink.opacity(0.45), lineWidth: 0.8))
                        }
                    }
                    .frame(width: 190)
                }
                Spacer()
            }
            .padding(.horizontal, 12).padding(.vertical, 8).frame(maxWidth: .infinity)
            .paper(.paper, radius: 18, weight: 1.4, lift: 2)
        }
        .buttonStyle(Squish(depth: 0.98))
    }

    // MARK: Patterns

    private var patterns: some View {
        let owned = House.patterns(store.state)
        return VStack(spacing: 14) {
            Text("For cloth, walls and whatever else you can think of.").font(.ui(14, 600)).foregroundStyle(Color.soft)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 14) {
                ForEach(Array(Cloth.Pattern.allCases.enumerated()), id: \.element) { i, p in
                    VStack(spacing: 4) {
                        if owned.contains(p) {
                            Art(.swatch(Cloth(p, 8 + (i * 5) % 8, i.isMultiple(of: 3) ? 0 : (i * 3) % 8, size: 1)), 74)
                            Text(p.name).font(.ui(12, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                        } else {
                            let item = House.patternOf.first { $0.value == p }.map { ItemID("\($0.key).\(House.patternLevel)") }
                            RoundedRectangle(cornerRadius: 15).strokeBorder(Color.ink.opacity(0.28), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])).frame(width: 66, height: 66).frame(width: 74, height: 74)
                                .overlay { if let item { Silhouette(id: item, seen: false, size: 46) } else { Art(.cat(store.family.cat.look, .sit, 0), 50).colorMultiply(.black).opacity(0.13) } }
                            Text("…").font(.ui(12, 700)).foregroundStyle(Color.soft)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(owned.contains(p) ? p.name : "A pattern that isn't here yet")
                }
            }
        }
    }

    // MARK: Suppers

    /// Vessels from top to bottom, what goes into them from left to right.
    private var suppers: some View {
        let kitchen = store.book.kitchen!, cooked = Set(store.state.dishes)
        return VStack(spacing: 10) {
            if cooked.isEmpty { Text(store.engine.hasKitchen ? "The first shopping bag is on its way." : "Nobody can have supper without a table.").font(.note(22)).foregroundStyle(Color.soft).padding(.vertical, 10) }
            HStack(spacing: 8) {
                ForEach(kitchen.tastes.indices, id: \.self) { t in
                    let taste = taste(t), met = store.state.seen.contains(taste)
                    Silhouette(id: taste, seen: met, size: 34).frame(maxWidth: .infinity).accessibilityLabel(met ? store.book[taste].name : "Something you haven't tasted yet")
                }
            }
            ForEach(kitchen.vessels.indices, id: \.self) { v in
                HStack(spacing: 8) {
                    ForEach(kitchen.tastes.indices, id: \.self) { t in
                        let dish = v * kitchen.tastes.count + t
                        Plate(vessel: kitchen.vessels[v][0], taste: taste(t), name: World.dishes[dish], cooked: cooked.contains(dish))
                    }
                }
            }
        }
    }

    /// One thing that stands for a taste: the first she has met, or simply the first.
    private func taste(_ t: Int) -> ItemID {
        let all = store.book.kitchen!.tastes[t]
        return all.first(where: store.state.seen.contains) ?? all[0]
    }

    // MARK: Evenings and notes

    private var evenings: some View {
        VStack(spacing: 22) {
            ForEach(0..<5, id: \.self) { i in
                if store.progress.finales > i {
                    ChapterPicture(chapter: i, width: 300).rotationEffect(.degrees(i.isMultiple(of: 2) ? -1.6 : 1.4))
                } else {
                    EmptyPage(text: i == store.progress.finales ? "The next evening goes here." : "…")
                }
            }
        }
        .frame(maxWidth: .infinity).padding(.top, 8)
    }

    private var notes: some View {
        let read = store.progress.notes.sorted()
        return VStack(spacing: 26) {
            if read.isEmpty { EmptyPage(text: "Nothing here yet. But something keeps flying past the window.") }
            ForEach(read, id: \.self) { i in NotePaper(chapter: i) }
        }
        .frame(maxWidth: .infinity).padding(.top, 16)
    }
}

/// A dish she has served, or the outline of one she hasn't.
private struct Plate: View {
    @Environment(GameStore.self) private var store
    let vessel: ItemID, taste: ItemID, name: String, cooked: Bool
    var body: some View {
        Button {
            store.fire(cooked ? .tap : .refuse)
            store.toast(nil, cooked ? name : "Not cooked yet. \(store.book[vessel].name) and…?")
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    if cooked {
                        Art(vessel, 44).offset(x: -5, y: 5)
                        Art(taste, 27).offset(x: 14, y: -11)
                    } else {
                        Art(vessel, 44).colorMultiply(.black).opacity(0.12)
                    }
                }
                .frame(height: 50)
                Text(cooked ? name : " ").font(.ui(9.5, 600)).foregroundStyle(Color.ink).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7).frame(height: 25)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 13).fill(cooked ? Color(0xFFF1CF as Tone) : .linen))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(cooked ? name : "A dish that hasn't been cooked yet")
    }
}

private struct EmptyPage: View {
    let text: String
    var body: some View {
        Text(text).font(.note(22)).foregroundStyle(Color.soft).multilineTextAlignment(.center).padding(24)
            .frame(width: 300, height: 120)
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.ink.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6])))
    }
}
