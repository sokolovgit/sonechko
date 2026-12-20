import Foundation
import HearthCore

/// The line that holds a broken find together, in the colour she chose.
public enum Seam: Codable, Sendable, Hashable {
    case gold, white
    /// One of her paints, by its number.
    case paint(Int)
}

/// Something she found.
public struct Keepsake: Codable, Sendable, Equatable, Identifiable {
    public let id: ItemID
    public var isClean = false
    public var seam: Seam?
    public init(_ id: ItemID) { self.id = id }
}

/// What's left of an afternoon: who was there, and when.
public struct Postcard: Codable, Sendable, Equatable {
    public let guests: [PersonID]
    public let day: Date
    public init(guests: [PersonID], day: Date) {
        self.guests = guests
        self.day = day
    }
}

extension Outing {
    public struct Cell: Codable, Sendable, Equatable {
        /// Layers of earth that are still on it.
        public var earth: Int
        /// What stands here, or what's hidden as long as there's earth.
        public var piece: Piece?
        public init(earth: Int = 0, piece: Piece? = nil) {
            self.earth = earth
            self.piece = piece
        }
    }

    /// A find that's still in the ground.
    public struct Buried: Codable, Sendable, Equatable, Identifiable {
        public let id: ItemID
        /// Row by row from its top left corner.
        public let cells: [Spot]
        /// Turned by a quarter, so that its columns run down the board.
        public let isOnItsSide: Bool
        public init(_ id: ItemID, _ cells: [Spot], isOnItsSide: Bool = false) {
            self.id = id
            self.cells = cells
            self.isOnItsSide = isOnItsSide
        }
    }

    /// Everything that's remembered about one outing, between visits and in the middle of one.
    public struct State: Codable, Sendable, Equatable {
        public var random = SeededRandom(seed: 0)
        public var nextID = 1

        /// Who came along this time.
        public var guests: [PersonID] = []
        public var pit = 0
        /// Row by row from the top left. Empty while there's no visit.
        public var cells: [Cell] = []
        public var buried: [Buried] = []
        /// Things that had no room on the board.
        public var tray: [Piece] = []
        /// Requests of this pit that aren't met yet. The first few can be seen.
        public var requests: [RequestID] = []
        /// What has come out of the earth this afternoon.
        public var bag: [Keepsake] = []

        /// What she has brought home so far.
        public var kept: [Keepsake] = []
        /// One for each finished visit.
        public var postcards: [Postcard] = []
        public var seen: Set<ItemID> = []
        public init() {}
    }

    /// Everything a player can do.
    public enum Action: Codable, Sendable, Equatable {
        /// Leaves for the afternoon with these two.
        case setOut(with: [PersonID], seed: UInt64)
        /// Only sources give something.
        case tap(Spot)
        case merge(from: Spot, to: Spot)
        case move(from: Spot, to: Spot)
        /// Drops a thing back into the source it came from. There's always more of it.
        case putBack(Spot)
        /// By its place in the tray, counted from 0.
        case takeFromTray(Int)
        /// Hands over what somebody asked for.
        case give(RequestID)
        /// Cleans a find that came out whole.
        case rub(ItemID)
        /// Mends a broken one, or gives it another colour. Both also work at home.
        case mend(ItemID, Seam)
        /// On to the next pit, once this one is done.
        case goOn
        /// The end of the afternoon, once the last pit is done. The day goes on the postcard.
        case goHome(Date)
        /// Takes back the last step on the board.
        case undo
    }

    /// Everything that can happen as a result. Screens, sounds and vibration react to these and nothing else.
    public enum Happening: Sendable, Equatable {
        case refused(Refusal, at: Spot?)
        /// A new pit lies there. Nothing on the board is where it was.
        case pitOpened(Int)
        case spawned(Piece, from: Spot, to: Spot)
        /// `twin` is another one like the new piece, if there is one.
        case merged(Piece, from: Spot, to: Spot, twin: Spot?)
        /// Earth came off. `left` is how many layers there still are.
        case loosened(Spot, left: Int, from: Spot)
        /// Something small was hidden here.
        case turnedUp(Piece, at: Spot)
        case moved(from: Spot, to: Spot)
        case swapped(Spot, Spot)
        /// Made way for the find that comes out next.
        case hopped(from: Spot, to: Spot)
        case wentToTray(Piece, from: Spot)
        case cameOut(Buried)
        case tookFromTray(Piece, to: Spot)
        case putBack(Piece, from: Spot, into: Spot)
        case given(Request, from: [Spot])
        /// Another request can be seen now.
        case asked(Request)
        /// Something she never had before.
        case discovered(ItemID)
        case rubbedClean(ItemID)
        case mended(ItemID, Seam)
        case pitDone(Int)
        /// The finds are hers now. The present is for the board at home, which takes it with `receive`.
        case wentHome(Postcard, present: Reward)
        case undone
    }
}
