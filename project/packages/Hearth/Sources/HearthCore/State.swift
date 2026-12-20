import Foundation

/// Index of a cell, row by row from the top left.
public typealias Spot = Int

public struct Piece: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public var item: ItemID
    /// Taps left before a producer rests, or items left in a bundle or an opened parcel.
    public var charges: Int
    /// How far a producer has been fed towards its next tier.
    public var fed = 0
    /// When a resting producer wakes up or a parcel is unwrapped.
    public var readyAt: Date?
    /// Set while the piece floats in a soap bubble.
    public var bubbleUntil: Date?

    public init(id: Int, item: ItemID, charges: Int) {
        self.id = id
        self.item = item
        self.charges = charges
    }

    public var isBubble: Bool { bubbleUntil != nil }
    public func isWaiting(at now: Date) -> Bool { readyAt.map { $0 > now } ?? false }
}

public struct CellState: Codable, Sendable, Equatable {
    public enum Cover: String, Codable, Sendable { case open, wrapped, covered }
    public var cover: Cover
    public var piece: Piece?
    public init(cover: Cover, piece: Piece?) {
        self.cover = cover
        self.piece = piece
    }
}

public struct Wish: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public let person: PersonID
    public let line: Int
    /// Index into `Balance.wishSizes`.
    public let size: Int
    public let needs: [ItemID]
    public let reward: Reward
}

public struct MarketDeal: Codable, Sendable, Equatable {
    public let item: ItemID
    public let coins: Int
    public var left: Int
}

public struct Stats: Codable, Sendable, Equatable {
    public var taps = 0, merges = 0, wishes = 0, bestRun = 0, energySpent = 0, luckyMinutes = 0, parcels = 0
}

public struct GameState: Codable, Sendable, Equatable {
    public static let version = 1
    public var version = GameState.version
    public var random: SeededRandom
    public var nextID = 1

    public var cells: [CellState]
    public var storage: [Piece?]
    /// Rewards waiting to be put on the board, oldest first.
    public var doorstep: [Piece] = []

    public var energy: Int
    public var energyDate: Date
    public var coins: Int
    public var gems: Int
    public var xp = 0
    public var level = 1

    public var chapter = 0
    /// Style index of every finished project.
    public var placed: [ProjectID: Int] = [:]
    public var chaptersFinished = 0
    /// Decor the player owns, and what's showing in each slot.
    public var ownedDecor: Set<String> = []
    public var shownDecor: [String: String] = [:]
    public var wishes: [Wish] = []

    public var seen: Set<ItemID> = []
    public var claimed: Set<ItemID> = []

    public var run = 0
    public var lastMerge = Date.distantPast
    public var luckyUntil: Date?
    public var luckyPaused: TimeInterval?
    public var ladybugWaiting = false
    public var mergesToLadybug: Int

    public var market: [MarketDeal] = []
    public var marketDate = Date.distantPast
    /// When today ends and daily things reset.
    public var dayEnds = Date.distantPast
    public var boughtToday: [String: Int] = [:]
    public var refillsToday = 0
    public var dailyClaims = 0
    public var dailyClaimedToday = false
    /// What has been promised at the hug counter and how often.
    public var promises: [String: Int] = [:]
    public var lastSold: Sold?
    public var stats = Stats()

    public struct Sold: Codable, Sendable, Equatable {
        public let piece: Piece
        public let spot: Spot
        public let coins: Int
    }
}

/// Everything a player can do.
public enum Action: Codable, Sendable, Equatable {
    case tap(Spot)
    case merge(from: Spot, to: Spot)
    case move(from: Spot, to: Spot)
    /// Drag a booster onto a piece, or a part onto its producer.
    case use(from: Spot, on: Spot)
    case sell(Spot)
    case undoSell
    case stow(Spot, slot: Int?)
    case unstow(slot: Int, to: Spot?)
    case buySlot
    case takeFromDoorstep
    case popBubble(Spot)
    case skipWait(Spot)
    case giveWish(Int)
    case swapWish(Int)
    case giveProject(ProjectID)
    case setStyle(ProjectID, Int)
    /// Buys the decor if needed, then shows it.
    case useDecor(String)
    case startNextChapter
    case claimDiscovery(ItemID)
    case claimDaily
    case buyEnergy
    case buyOffer(String)
    case buyDeal(Int)
    case catchLadybug
    case pauseLucky
    case resumeLucky
    case tick
}

public enum Refusal: String, Codable, Sendable { case noRoom, noEnergy, resting, cantAfford, notPossible, soldOut, storageFull }

/// Everything that can happen as a result. Screens, sounds and vibration react to these and nothing else.
public enum Happening: Sendable, Equatable {
    case refused(Refusal, at: Spot?)
    case spawned(Piece, from: Spot, to: Spot)
    case producerDrained(Spot)
    case producerReady(Spot)
    case merged(Piece, from: Spot, to: Spot, run: Int, twin: Spot?)
    case unwrapped(Spot)
    case uncovered(Spot)
    case moved(from: Spot, to: Spot)
    case swapped(Spot, Spot)
    case split(Spot, into: Spot)
    case fed(Spot, from: Spot, progress: Int, needed: Int)
    case grew(Spot, from: Spot, Piece)
    case appeared(Piece, at: Spot)
    case bubbled(Piece, at: Spot)
    case bubblePopped(Spot)
    case bubbleBurst(Spot, into: Piece)
    case unwrapping(Spot, until: Date)
    case parcelReady(Spot)
    case vanished(Spot, Piece)
    case collected(Currency, Int, from: Spot?)
    case sold(Spot, Piece, coins: Int)
    case unsold(Spot)
    case stowed(Spot, slot: Int)
    case unstowed(slot: Int, to: Spot)
    case slotBought
    case doorstepGrew(Int)
    case tookFromDoorstep(Piece, to: Spot)
    case wishGranted(Wish, from: [Spot])
    case wishArrived(Wish)
    case projectDone(Project, from: [Spot])
    case styled(ProjectID, Int)
    case decorated(slot: String, id: String)
    case chapterFinished(Int)
    case chapterStarted(Int)
    case leveledUp(Int, Reward)
    case discovered(ItemID)
    case ladybugArrived
    case luckyStarted
    case luckyEnded
    case marketChanged
    case bought(String)
}
