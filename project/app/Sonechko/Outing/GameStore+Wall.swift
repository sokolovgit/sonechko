import HearthCore
import HearthOuting
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// The way behind the school and back.
extension GameStore {
    /// The caretaker's card lies in the postbox until she has read it.
    var hasWallCard: Bool { OldWall.isInvited(state) && !outings.hasReadWallInvitation }
    var postCount: Int { state.post.count + (hasWallCard ? 1 : 0) }
    /// From then on a signpost stands by the path.
    var knowsTheWall: Bool { outings.hasReadWallInvitation }
    /// Somebody is waiting beside an open pit.
    var isAtTheWall: Bool { !outings.wall.cells.isEmpty }

    /// Made anew whenever another game has been loaded.
    var wall: Afternoon {
        if let afternoon, afternoon.outing.state == outings.wall { return afternoon }
        let new = Afternoon(store: self)
        afternoon = new
        return new
    }

    func readWallCard() {
        guard hasWallCard else { return }
        outings.hasReadWallInvitation = true
        diary.event("seen", "invitation")
        home.postChanged()
        home.signpostChanged()
    }

    func goToWall() {
        sheet = nil
        go(.wall)
    }

    /// Things from the board have their name in the rules, finds have theirs at the wall.
    func name(of item: ItemID) -> String { book.items[item]?.name ?? OldWall.book.finds[item]?.name ?? "" }

    /// The afternoon is over: everything she found comes home with her, and so does the present. All at once, so nothing can get lost on the way.
    func comeHome(from outing: Outing, with finds: [Keepsake], present: Reward) {
        outings.wall = outing.state
        outings.wallPictures.append(Snapshot(family: family, chapter: state.chapter))
        for find in finds { moveIn(find.id, for: nil, paint: find.seam?.paint) }
        send(.receive(present, from: "wall"))
        remember(.dug)
        home.signpostChanged()
        go(.home)
        save()
        if !finds.isEmpty { after(1.2) { self.toast(finds.last?.id, self.house.things.contains { $0.place == nil } ? "It's all at home now. What had no room is with the brush." : "It's all at home now. Look at the shelves and the window sills.") } }
    }

    /// Another colour for a line that has long been dry. The thing on the shelf changes with it.
    func repaint(_ find: ItemID, _ seam: Seam) {
        var outing = Outing(book: OldWall.book, state: outings.wall)
        outing.perform(.mend(find, seam))
        outings.wall = outing.state
        guard let i = house.things.firstIndex(where: { $0.item == find }) else { return }
        house.things[i].paint = seam.paint
        home.repaint(find)
    }
}

extension Sprite {
    /// What the board with the earth on it needs.
    init(_ picture: DigPicture) {
        self = switch picture {
        case let .pit(columns, rows, look): .wall(.pit(columns: columns, rows: rows, Season.allCases[look % Season.allCases.count]))
        case let .earth(layers, variant, crumbs, hole): .wall(.earth(layers, variant: variant, crumbs: crumbs, hole: hole))
        case let .buried(id): .wall(.find(id.rawValue, .buried))
        case let .dirty(id): .wall(.find(id.rawValue, .dirty))
        case let .clod(i): .wall(.clod(i))
        case .dust: .ornament(.dust)
        case .worm: .wall(.worm)
        }
    }
}

extension DigShape {
    static let wall = DigShape(
        margin: WallArt.pitMargin, earth: WallArt.earthSize, rise: WallArt.earthRise, variants: WallArt.earthVariants, tones: WallArt.earthTones.map { UIColor(cgColor: $0.cg) },
        hasWorm: { WallArt.hasWorm($0, variant: $1) }
    )
}

extension Snapshot {
    /// The same seasons as at home.
    var season: Season { [.spring, .summer, .autumn, .winter, .spring][min(4, chapter)] }
}
