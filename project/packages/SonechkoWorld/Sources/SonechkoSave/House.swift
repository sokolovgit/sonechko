import Foundation
import HearthCore
import SonechkoArt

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

    /// The emptiest bit of wall in a room, at about the height of somebody's eyes.
    public func freeWall(in room: Int, built: [ProjectID]) -> CGPoint {
        let w = CGFloat(Picture.width), size = Place.size(room)
        var taken: [CGRect] = pictures.filter { $0.room == room }.map { CGRect(x: $0.x - Picture.width / 2, y: $0.y - Picture.width / 2, width: Picture.width, height: Picture.width) }
        taken += Place.gaps(room)
        for f in Furnishing.all where f.room == room && f.project != "wallpaper" && built.contains(ProjectID(f.project)) {
            let at: CGPoint = spot(f)
            taken.append(CGRect(x: at.x - f.size.width / 2, y: at.y - f.size.height, width: f.size.width, height: f.size.height))
        }
        func cost(_ x: CGFloat, _ y: CGFloat) -> CGFloat {
            let mine = CGRect(x: x - w / 2 - 4, y: y - w / 2 - 4, width: w + 8, height: w + 8)
            var covered: CGFloat = 0
            for r in taken {
                let o = r.intersection(mine)
                if !o.isNull { covered += o.width * o.height }
            }
            return covered + abs(y - 112) * 2 + abs(x - size.width / 2) * 0.3
        }
        var best = CGPoint(x: size.width / 2, y: 110), least = cost(best.x, best.y)
        for y in stride(from: CGFloat(62), through: 190, by: 16) {
            for x in stride(from: CGFloat(44), through: size.width - 44, by: 14) where cost(x, y) < least { (best, least) = (CGPoint(x: x, y: y), cost(x, y)) }
        }
        return best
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
