import HearthCore
import SonechkoArt
import SonechkoContent

/// Somebody at home would like something new for the house itself: a wall, a floor, or one of her drawings in a room.
/// Only one is open at a time. It never runs out, and whatever she changes there is right.
public struct HouseRequest: Codable, Equatable, Sendable {
    /// How it was when it was asked for. Any change from this fulfils it.
    public enum Baseline: Codable, Equatable, Sendable {
        case wall(Wall), floor(Floor)
        /// The highest number any of her drawings had.
        case drawings(Int)
    }

    public let kind: HouseWishes.Kind
    public let room: Int
    public let person: PersonID
    /// Which of their lines it is.
    public let line: Int
    public let baseline: Baseline
    /// She said "Not now". It waits out of sight until the next piece is built.
    public var later = false

    /// "wall.0", as in `StoryProgress.houseDone` and the play diary.
    public var id: String { HouseWishes.id(kind, room) }
    public var ask: Line { Self.pick(HouseWishes.asks(kind, by: person), line) }
    public var thanks: Line { Self.pick(HouseWishes.thanks(kind, by: person), line) }

    /// Asks for it in this room, as the house is now.
    public init(_ kind: HouseWishes.Kind, in room: Int, line: Int = 0, house: House) {
        self.kind = kind
        self.room = room
        person = HouseWishes.asker(kind, in: room)
        self.line = line
        baseline = switch kind {
        case .wall: .wall(house.wall(room))
        case .floor: .floor(house.floor(room))
        case .drawing: .drawings(house.pictures.map(\.id).max() ?? 0)
        }
    }

    /// Whether the house is different now from when it was asked for. A new drawing has to hang in that room.
    public func isDone(in house: House) -> Bool {
        switch baseline {
        case let .wall(wall): house.wall(room) != wall
        case let .floor(floor): house.floor(room) != floor
        case let .drawings(highest): house.pictures.contains { $0.room == room && $0.id > highest }
        }
    }

    private static func pick(_ lines: [Line], _ i: Int) -> Line { lines.isEmpty ? Line(nil, "calm", "") : lines[i % lines.count] }

    // MARK: When somebody asks

    /// The first after this many pieces of a chapter, the next after as many more, and three in a chapter at most.
    public static let firstAfter = 2, apart = 2, most = 3

    /// What's open once a piece has been built: what was open already, back from "Not now", or now and then something new. Nil if nothing is.
    /// Somebody asks first for what she has never done anywhere, a wall before a floor before a drawing, then for what this room hasn't had.
    public static func next(state: GameState, progress: StoryProgress, house: House) -> HouseRequest? {
        if var open = progress.houseWish {
            open.later = false
            return open
        }
        let room = state.chapter
        // Nothing for the garden, for a finished room, or in the quiet after a note.
        guard HouseWishes.rooms.contains(room), state.chaptersFinished <= state.chapter, !progress.notes.contains(state.chapter) else { return nil }
        let built = World.book.chapters[room].projects.count { state.placed.contains($0.id) }
        guard built >= firstAfter, state.placed.count - progress.houseAskedAt >= apart, progress.houseOffers[room, default: 0] < most else { return nil }
        // The nursery's wall is a piece of its own, and its paper is chosen when that piece is built.
        let kinds = HouseWishes.Kind.allCases.filter { $0 != .wall || room != 2 }
        let done = progress.houseDone
        func everDone(_ kind: HouseWishes.Kind) -> Bool { HouseWishes.rooms.contains { done.contains(HouseWishes.id(kind, $0)) } }
        guard let kind = kinds.first(where: { !everDone($0) }) ?? kinds.first(where: { !done.contains(HouseWishes.id($0, room)) }) else { return nil }
        // The first time anybody asks, it's in their plainest words.
        let wish = HouseRequest(kind, in: room, line: progress.houseOffers.values.reduce(0, +), house: house)
        return progress.created.contains(wish.person) ? wish : nil
    }

    /// Walls, floors and drawings that are different in `house` than they were in `before`, as "wall.0".
    public static func changes(from before: House, to house: House) -> Set<String> {
        Set(HouseWishes.rooms.flatMap { room in HouseWishes.Kind.allCases.filter { HouseRequest($0, in: room, house: before).isDone(in: house) }.map { HouseWishes.id($0, room) } })
    }
}

extension StoryProgress {
    /// A piece has been built. Gives back what somebody has only just asked for, if anybody has.
    @discardableResult
    public mutating func pieceBuilt(_ state: GameState, _ house: House) -> HouseRequest? {
        let was = houseWish
        houseWish = HouseRequest.next(state: state, progress: self, house: house)
        guard was == nil, let new = houseWish else { return nil }
        houseOffers[state.chapter, default: 0] += 1
        houseAskedAt = state.placed.count
        return new
    }

    /// The house has changed since `before`. Remembers what she did, and gives back the open wish if that has come true.
    public mutating func houseChanged(from before: House, to house: House) -> HouseRequest? {
        houseDone.formUnion(HouseRequest.changes(from: before, to: house))
        guard let wish = houseWish, wish.isDone(in: house) else { return nil }
        return wish
    }

    /// Whoever asked has said thank you.
    public mutating func fulfil(_ wish: HouseRequest) {
        if houseWish?.id == wish.id { houseWish = nil }
        houseDone.insert(wish.id)
    }
}
