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
    public func owns(_ shape: Int, of piece: Furnishing) -> Bool { shape < Self.freeShapes || shapes[ProjectID(piece.project)]?.contains(shape) == true }

    public func owns(_ shape: Int, of part: Front.Part) -> Bool { shape < Self.freeShapes || frontShapes[part]?.contains(shape) == true }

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
