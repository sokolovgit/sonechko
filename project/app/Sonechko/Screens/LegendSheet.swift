import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Everything about one family of items: each level, where it comes from, what it makes, who wants it.
struct LegendSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var id: ItemID

    init(start: ItemID, onClose: @escaping () -> Void) {
        self.onClose = onClose
        _id = State(initialValue: start)
    }

    private var item: Item { store.book[id] }
    private var chain: Chain { store.book.chains[item.chain]! }
    private func seen(_ i: ItemID) -> Bool { store.state.seen.contains(i) || !isFamily }
    private var isFamily: Bool { store.book.goods.contains(chain.id) || store.book.producers.contains(chain.id) }

    var body: some View {
        Sheet(title: chain.name, onClose: onClose) {
            ScrollView {
                VStack(spacing: 18) {
                    hero
                    ladder
                    if let maker { found(maker) }
                    if let shop = item.workshop { makes(shop) }
                    wantedBy
                }
                .padding(.horizontal, 16).padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var hero: some View {
        HStack(spacing: 14) {
            Silhouette(id: id, seen: seen(id), size: 92)
                .frame(width: 108, height: 108).paper(.linen, radius: 24, weight: 1.6, lift: 0)
            VStack(alignment: .leading, spacing: 4) {
                Text(seen(id) ? item.name : "Not found yet").font(.ui(21, 800)).foregroundStyle(Color.ink)
                Text("Level \(item.tier) of \(chain.top)").font(.ui(14, 600)).foregroundStyle(Color.soft)
                Text(seen(id) ? item.note : "Keep merging to find out.").font(.note(21)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .animation(.spring(duration: 0.3), value: id)
    }

    private var ladder: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 10) {
            ForEach(chain.items, id: \.self) { step in
                let tier = store.book[step].tier
                Button {
                    store.fire(.tap)
                    id = step
                } label: {
                    VStack(spacing: 2) {
                        Silhouette(id: step, seen: seen(step), size: 58)
                        Text("\(tier)").font(.ui(12, 700)).foregroundStyle(Color.soft)
                    }
                    .padding(.vertical, 6).frame(maxWidth: .infinity)
                    .paper(step == id ? Color(0xFFE5A6 as Tone) : seen(step) ? .paper : .linen, radius: 16, weight: step == id ? 2.2 : 1.3, lift: step == id ? 0 : 2)
                    .overlay(alignment: .topTrailing) { if store.book.isHeirloom(step) { Art(.star, 20).offset(x: 4, y: -5) } }
                    .overlay(alignment: .topLeading) { if store.engine.wanted.contains(step) { Art(.heart, 19).offset(x: -4, y: -5) } }
                }
                .buttonStyle(Squish())
                .accessibilityLabel(seen(step) ? store.book[step].name : "Level \(tier), not found yet")
            }
        }
    }

    private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.ui(16, 800)).foregroundStyle(Color.ink)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The producer it comes from as it is now, or the thing it's picked from.
    private var maker: ItemID? {
        if let source = store.book.bundleOf[chain.id] { return source }
        return store.book.makerOf[chain.id].flatMap { (store.engine.look(of: $0) ?? store.book.firstLook(of: $0))?.id }
    }

    private func found(_ maker: ItemID) -> some View {
        section("Comes from") {
            Button { store.fire(.tap); id = maker } label: {
                HStack(spacing: 10) {
                    Silhouette(id: maker, seen: store.state.seen.contains(maker), size: 54)
                    Text(store.state.seen.contains(maker) ? store.book[maker].name : "Something that hasn't arrived yet").font(.ui(16, 700)).foregroundStyle(Color.ink)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12).padding(.vertical, 6).paper(.linen, radius: 16, weight: 1.3, lift: 1)
            }
            .buttonStyle(Squish(depth: 0.98))
        }
    }

    private func hasPiece(_ piece: ItemID) -> Bool {
        guard case let .part(slot) = store.book[piece].role, let producer = store.engine.standing(chain.id), producer.item == item.id else { return false }
        return store.engine.has(slot, producer)
    }

    private func makes(_ shop: Workshop) -> some View {
        VStack(spacing: 14) {
            if item.grown != nil {
                section("For its next look") {
                    HStack(spacing: 10) {
                        ForEach(chain.items.filter { store.book[$0].isPart }, id: \.self) { piece in
                            let isIn = hasPiece(piece)
                            ZStack {
                                RoundedRectangle(cornerRadius: 14).fill(isIn ? Color(0xFFE7A8 as Tone) : .linen).frame(width: 62, height: 62)
                                if !isIn { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.soft.opacity(0.6), style: StrokeStyle(lineWidth: 1.6, dash: [5, 4])).frame(width: 62, height: 62) }
                                Silhouette(id: piece, seen: isIn, size: 46)
                            }
                            .overlay(alignment: .topTrailing) { if isIn { Art(.ornament(.tick), 22).offset(x: 6, y: -6) } }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(store.book[piece].name)\(isIn ? ", already in" : "")")
                        }
                        Text("One of each. They come in big parcels, on the lane home and with ribbons.").font(.ui(13, 500)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            section("Gives") {
                let total = shop.odds.reduce(0, +)
                VStack(spacing: 6) {
                    ForEach(shop.makes, id: \.self) { family in
                        HStack(spacing: 6) {
                            ForEach(shop.odds.indices.filter { shop.odds[$0] > 0 }, id: \.self) { i in
                                let thing = store.book.chains[family]!.item(i + 1)
                                Button { store.fire(.tap); id = thing } label: {
                                    VStack(spacing: 0) {
                                        Silhouette(id: thing, seen: store.state.seen.contains(thing), size: 44)
                                        Text("\(Int((shop.odds[i] / total * 100).rounded()))%").font(.ui(12, 600)).foregroundStyle(Color.soft)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 4).background(RoundedRectangle(cornerRadius: 12).fill(Color.linen))
                                }
                                .buttonStyle(Squish())
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var wantedBy: some View {
        let wishes = store.state.wishes.filter { $0.needs.contains(id) }, projects = store.engine.openProjects.filter { store.engine.needs(of: $0).contains(id) }
        if !wishes.isEmpty || !projects.isEmpty {
            section("Wanted by") {
                ForEach(projects) { p in row(p.person, p.title) }
                ForEach(wishes) { w in row(w.person, store.family.fill(store.engine.line(of: w))) }
            }
        }
    }

    private func row(_ who: PersonID, _ text: String) -> some View {
        HStack(spacing: 8) {
            Face(who, .happy, 46)
            VStack(alignment: .leading, spacing: 0) {
                Text(store.family.name(who)).font(.ui(13, 700)).foregroundStyle(Color.soft)
                Text(text).font(.ui(15, 600)).foregroundStyle(Color.ink)
            }
        }
    }
}

/// The item, or its shadow with a question mark until it's been found.
struct Silhouette: View {
    let id: ItemID, seen: Bool, size: CGFloat
    var body: some View {
        if seen {
            Art(id, size)
        } else {
            Art(id, size).colorMultiply(.black).opacity(0.13)
                .overlay { Text("?").font(.ui(size * 0.44, 800)).foregroundStyle(Color.soft) }
        }
    }
}

struct Tabs: View {
    @Environment(GameStore.self) private var store
    let titles: [String]
    @Binding var selection: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(titles.indices, id: \.self) { i in
                Button { store.fire(.tap); withAnimation(.snappy(duration: 0.2)) { selection = i } } label: {
                    Text(titles[i]).font(.ui(15, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .paper(i == selection ? Color(0xFFE5A6 as Tone) : .linen, radius: 14, weight: 1.4, lift: i == selection ? 0 : 2)
                }
                .buttonStyle(Squish())
                .accessibilityAddTraits(i == selection ? .isSelected : [])
            }
        }
    }
}
