import HearthCore
import HearthInk
import HearthOuting
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// "Behind the school" in the album: a place for each of the twelve finds, and the postcards.
struct WallPage: View {
    @Environment(GameStore.self) private var store
    @State private var open: ItemID?

    /// The twelve good things, in the order they lie in the ground.
    private static let places = OldWall.book.visits.flatMap(\.pits).flatMap(\.finds).filter { $0.gift == nil }

    /// What's at home, and what still waits in the bag at the wall.
    private var found: [Keepsake] { store.outings.wall.kept + store.outings.wall.bag.filter(\.isClean) }

    /// The one in the house, where she may have given its line another colour since.
    private func atHome(_ find: ItemID) -> Thing? { store.house.things.first { $0.item == find } }

    var body: some View {
        let cards = store.outings.wall.postcards
        VStack(spacing: 16) {
            VStack(spacing: 0) { ForEach(0..<4, id: \.self) { row in shelf(Array(Self.places[row * 3..<row * 3 + 3])) } }
            if let open, let find = Self.places.first(where: { $0.id == open }), found.contains(where: { $0.id == open }) {
                story(find).id(open).transition(.scale(scale: 0.9).combined(with: .opacity))
            } else {
                Text(found.isEmpty ? "Twelve empty places. The earth behind the school is full of good things." : "Tap one to hear about it.").font(.note(21)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
            }
            ForEach(Array(cards.enumerated()).reversed(), id: \.offset) { i, card in
                WallPostcard(day: card, number: i, picture: store.outings.wallPictures.indices.contains(i) ? store.outings.wallPictures[i] : Snapshot(family: store.family, chapter: store.state.chapter), width: 300)
                    .rotationEffect(.degrees(i.isMultiple(of: 2) ? -1.4 : 1.6)).padding(.top, i == cards.count - 1 ? 8 : 0)
            }
        }
        .frame(maxWidth: .infinity).padding(.top, 2)
        .onAppear { if open == nil { open = found.last?.id } }
    }

    private func shelf(_ finds: [Find]) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(finds) { find in
                    let mine = found.first { $0.id == find.id }
                    Button {
                        store.fire(mine == nil ? .refuse : .page)
                        guard mine != nil else { return }
                        withAnimation(.spring(duration: 0.3, bounce: 0.25)) { open = find.id }
                    } label: {
                        Group { if let mine { Art(atHome(find.id).map { store.house.sprite($0, store.family, store.residents) } ?? mine.sprite, 84) } else { Art(.wall(.keepsake(find.id.rawValue, .clean)), 84).colorMultiply(.black).opacity(0.14) } }
                            .background(alignment: .bottom) { if open == find.id { Ellipse().fill(Color(Hue.honey).opacity(0.4)).frame(width: 92, height: 66).blur(radius: 8) } }
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(mine == nil ? "Something that's still in the earth" : find.name)
                    .accessibilityAddTraits(open == find.id ? .isSelected : [])
                }
            }
            RoundedRectangle(cornerRadius: 3).fill(Color(Hue.wood)).frame(height: 10).overlay(InkEdge(radius: 3, weight: 1.4).fill(Color.ink))
        }
        .padding(.top, 4)
    }

    private func story(_ find: Find) -> some View {
        VStack(spacing: 9) {
            Text(find.name).font(.ui(19, 800)).foregroundStyle(Color.ink)
            Text(find.story).font(.ui(15, 600)).foregroundStyle(Color.ink).lineSpacing(2).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if find.isBroken, let thing = atHome(find.id) {
                Text("Another colour for the line?").font(.ui(13.5, 700)).foregroundStyle(Color.soft).padding(.top, 2)
                SeamPicker(seam: Seam(paint: thing.paint), size: 31) { store.paint(find.id, $0.paint) }
            }
        }
        .padding(14).frame(maxWidth: .infinity)
        .paper(.paper, radius: 18, weight: 1.4, lift: 2)
    }
}
