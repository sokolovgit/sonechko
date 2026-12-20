import CoreGraphics
import Foundation
import HearthCore
import SonechkoArt
import SonechkoContent

/// How her house looks. All of it is hers to change, and none of it matters to the rules.
public struct House: Codable, Equatable, Sendable {
    /// How each piece of furniture looks.
    public var finishes: [ProjectID: Finish] = [:]
    /// Shapes she has bought, by piece. The first two are always hers.
    public var shapes: [ProjectID: Set<Int>] = [:]
    /// Walls and floors by room. Rooms are numbered in the order they were built, and a later chapter can come back to one.
    public var walls: [Int: Wall] = [:]
    public var floors: [Int: Floor] = [:]
    /// How far she slid each piece from its first place.
    public var shifts: [ProjectID: Shift] = [:]
    /// Everything that has moved in, in the order it came.
    public var things: [Thing] = []
    /// The house from outside, and the shapes she has bought for it.
    public var front = Front()
    public var frontShapes: [Front.Part: Set<Int>] = [:]
    /// Her own drawings. They hang wherever she puts them.
    public var pictures: [Picture] = []
    /// What was left of everything she sewed, for the quilt, and where that hangs.
    public var scraps: [Scrap] = []
    public var quilt: Hook?
    public init() {}

    public func finish(_ piece: Furnishing) -> Finish { finishes[ProjectID(piece.project)] ?? piece.offers[0] }
    public func wall(_ room: Int) -> Wall { walls[room] ?? .first(in: room) }
    public func floor(_ room: Int) -> Floor { floors[room] ?? .first }
    /// Where a piece stands now, in the coordinates of its room.
    public func spot(_ piece: Furnishing) -> CGPoint {
        let s = shifts[ProjectID(piece.project)] ?? Shift()
        return CGPoint(x: piece.x + s.x, y: piece.y + s.y)
    }

    /// Where a place is now that its piece may have been moved or turned around.
    public func spot(_ perch: Perch) -> CGPoint {
        guard let f = perch.project.flatMap({ Furnishing.byProject[$0] }) else { return CGPoint(x: perch.x, y: perch.y) }
        let at = spot(f), flipped = shifts[ProjectID(f.project)]?.flipped == true
        return CGPoint(x: at.x + (flipped ? f.x - perch.x : perch.x - f.x), y: at.y + perch.y - f.y)
    }

    /// Props of this piece that have stepped aside for her own things.
    public func bare(_ f: Furnishing) -> Int { things.compactMap(\.perch).filter { $0.project == f.project }.compactMap(\.prop).reduce(0) { $0 | 1 << $1 } }

    public static let freeShapes = 2
    /// Coins for one more shape. Later rooms cost more, because by then there's more to spend.
    public static func price(_ piece: Furnishing) -> Int { 150 + piece.room * 75 }
    public func owns(_ shape: Int, of piece: Furnishing) -> Bool { shape < Self.freeShapes || shapes[ProjectID(piece.project)]?.contains(shape) == true }

    public func owns(_ shape: Int, of part: Front.Part) -> Bool { shape < Self.freeShapes || frontShapes[part]?.contains(shape) == true }

    /// Back to how it looked before. What she has bought since then stays hers.
    public mutating func goBack(to before: House) {
        let bought = (shapes, frontShapes)
        self = before
        (shapes, frontShapes) = bought
    }

    /// The emptiest bit of wall in these rooms, at about the height of somebody's eyes.
    public func freeWall(in rooms: [Int], built: [ProjectID], size: CGSize = CGSize(width: Picture.width, height: Picture.width)) -> Hook {
        var best = Hook(room: rooms.first ?? 0, x: 200, y: 110), least = CGFloat.infinity
        for room in rooms {
            let taken = hung(in: room) + furnished(room, built)
            let wide = Place.size(room).width, half = size.width / 2, tall = size.height / 2
            for y in stride(from: tall + 26, through: 222 - tall, by: 12) {
                for x in stride(from: half + 12, through: wide - half - 12, by: 12) {
                    let mine = CGRect(x: x - half - 4, y: y - tall - 4, width: size.width + 8, height: size.height + 8)
                    let covered = taken.map { $0.intersection(mine) }.reduce(0) { $0 + ($1.isNull ? 0 : $1.width * $1.height) }
                    let cost = covered + abs(y - 112) * 2 + abs(x - wide / 2) * 0.3
                    if cost < least { (best, least) = (Hook(room: room, x: x, y: y), cost) }
                }
            }
        }
        return best
    }

    /// Windows, and whatever furniture is there by now.
    private func furnished(_ room: Int, _ built: [ProjectID]) -> [CGRect] {
        Place.gaps(room) + Furnishing.all.filter { $0.room == room && $0.project != "wallpaper" && built.contains(ProjectID($0.project)) }.map { f in
            let at: CGPoint = spot(f)
            return CGRect(x: at.x - f.size.width / 2, y: at.y - f.size.height, width: f.size.width, height: f.size.height)
        }
    }

    /// Her pictures, the quilt, and whatever hangs from the ceiling.
    private func hung(in room: Int) -> [CGRect] {
        func frame(_ x: Double, _ y: Double, _ size: CGSize) -> CGRect { CGRect(x: x - size.width / 2, y: y - size.height / 2, width: size.width, height: size.height) }
        let square = CGSize(width: Picture.width, height: Picture.width)
        var all = pictures.filter { $0.room == room }.map { frame($0.x, $0.y, square) }
        if let quilt, quilt.room == room { all.append(frame(quilt.x, quilt.y, Quilt.size(scraps.count))) }
        for thing in things {
            guard let perch = thing.perch, perch.room == room, perch.kind == .hang else { continue }
            let w = perch.width(of: thing.item)
            all.append(CGRect(x: perch.x - w / 2, y: perch.y, width: w, height: w))
        }
        return all
    }

    // MARK: Patterns

    /// Every family of things brings a pattern for cloth and walls, with the first thing of level 5.
    public static let patternLevel = 5
    public static let patternOf: [ChainID: Cloth.Pattern] = [
        "cloth": .patchwork, "wood": .herringbone, "light": .stars, "clay": .scallops, "bake": .lattice, "green": .leaves, "berry": .berries,
        "wool": .knit, "toy": .blocks, "curio": .keys, "paper": .lined, "bloom": .roses, "party": .confetti,
    ]
    /// The cat brings the paws, together with the bed.
    public static let cats: ProjectID = "catbed"

    public static func pattern(from item: ItemID) -> Cloth.Pattern? {
        let parts = item.rawValue.split(separator: ".")
        return parts.last == "\(patternLevel)" ? patternOf[ChainID(String(parts[0]))] : nil
    }

    public static func patterns(_ state: GameState) -> Set<Cloth.Pattern> {
        var all = Set(Cloth.Pattern.free)
        for (chain, pattern) in patternOf where state.seen.contains(ItemID("\(chain).\(patternLevel)")) { all.insert(pattern) }
        if state.placed.contains(cats) { all.insert(.paws) }
        return all
    }
}

public struct Shift: Codable, Equatable, Sendable {
    public var x = 0.0, y = 0.0, flipped = false
    public init(x: Double = 0, y: Double = 0, flipped: Bool = false) {
        self.x = x
        self.y = y
        self.flipped = flipped
    }
}

/// One of her drawings in its frame.
public struct Picture: Codable, Equatable, Identifiable, Sendable {
    public let id: Int
    public var drawing: Drawing
    public var room: Int
    /// The middle of the frame, in the coordinates of its room.
    public var x: Double, y: Double
    public init(id: Int, drawing: Drawing, room: Int, x: Double, y: Double) {
        self.id = id
        self.drawing = drawing
        self.room = room
        self.x = x
        self.y = y
    }

    public static let width = 58.0
    /// More than this and nobody sees the walls any more.
    public static let most = 24
}

/// A bit of cloth from something she sewed for somebody.
public struct Scrap: Codable, Equatable, Sendable {
    public var cloth: Cloth, garment: String, person: PersonID, since: Date
    public init(_ cloth: Cloth, garment: String, person: PersonID, since: Date) {
        (self.cloth, self.garment, self.person, self.since) = (cloth, garment, person, since)
    }
    /// From this many on it's a quilt. It grows by a row after that.
    public static let quilt = 8
}

/// A place on a wall, in the coordinates of its room.
public struct Hook: Codable, Equatable, Sendable {
    public var room: Int, x: Double, y: Double
    public init(room: Int, x: Double, y: Double) { (self.room, self.x, self.y) = (room, x, y) }
}

/// Something she made that lives in the house now. The first of its kind moves in for good; nobody moves it but her.
public struct Thing: Codable, Equatable, Identifiable, Sendable {
    public let item: ItemID
    /// Where it stands, or nil while it waits in the basket.
    public var place: String?
    /// Whose wish it was, or nil if she simply took it home.
    public var person: PersonID?
    public var since: Date
    /// Her own colour for it. Without one it keeps the colours it was made in.
    public var paint: Int?
    public var id: ItemID { item }
    public var perch: Perch? { place.flatMap { Perch.byID[$0] } }

    public init(_ item: ItemID, place: String?, person: PersonID?, since: Date, paint: Int? = nil) {
        self.item = item
        self.place = place
        self.person = person
        self.since = since
        self.paint = paint
    }
}

extension Perch {
    /// How wide a thing is here. There's more room under a ceiling than on a shelf.
    public func width(of item: ItemID) -> Double { min(width * (kind == .hang ? 2.2 : 1.1), AtHome.width(item)) }
}

extension House {
    /// Whether something would hang in front of a window, a picture or a lamp there.
    public func isCovered(_ perch: Perch, by item: ItemID, built: [ProjectID]) -> Bool {
        guard perch.kind == .hang else { return false }
        // Nothing fills its square to the edges.
        let w = perch.width(of: item), mine = CGRect(x: perch.x - w * 0.36, y: perch.y + w * 0.06, width: w * 0.72, height: w * 0.8)
        return (hung(in: perch.room) + furnished(perch.room, built)).contains { !$0.intersection(mine).isEmpty }
    }

    /// A thing as it looks in this house. Some of them show who lives there.
    public func sprite(_ thing: Thing, _ family: Family, _ residents: [PersonID]) -> Sprite {
        let id = thing.item.rawValue
        // A find has its own colours. Her paint is the line that holds it together.
        if let relic = Relic[id] { return .wall(.keepsake(id, relic.isBroken ? .mended(thing.paint) : .clean)) }
        guard Likeness.things.contains(id) else { return thing.paint.map { .painted(id, $0) } ?? .item(id) }
        let people = residents.filter { $0 != .cat }.map { Likeness.Figure(family[$0].look, family[$0].clothes(.home)) }
        return .likeness(id, Likeness(people: people, cat: residents.contains(.cat) ? family.cat.look : nil, rooms: (0..<4).map(wall)), paint: thing.paint)
    }
}
