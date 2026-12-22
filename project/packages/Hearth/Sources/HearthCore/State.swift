import Foundation

/// Index of a cell, row by row from the top left.
public typealias Spot = Int

public struct Piece: Sendable, Equatable, Identifiable {
    public let id: Int
    public var item: ItemID
    /// Things left in a bundle or an open parcel.
    public var charges: Int
    /// The pieces a producer already has for its next look, one bit for each.
    public var fed = 0
    /// Taps that cost nothing, after growing or getting warm.
    public var free = 0
    /// Warmth collected so far, for things with a ring.
    public var warmth = 0
    /// A parcel that has been opened.
    public var isOpen = false
    /// Merges until the bubble around it drifts off.
    public var bubble: Int?
    /// The family a producer of two makes now, or nil for both.
    public var only: ChainID?

    public init(id: Int, item: ItemID, charges: Int = 0) {
        self.id = id
        self.item = item
        self.charges = charges
    }

    public var isBubble: Bool { bubble != nil }
}

/// Written out by hand so that a plain thing stays small in the save and new fields never break an old one.
extension Piece: Codable {
    private enum CodingKeys: String, CodingKey { case id, item, charges, fed, free, warmth, isOpen = "open", bubble, only }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(id: try c.decode(Int.self, forKey: .id), item: try c.decode(ItemID.self, forKey: .item), charges: try c.decodeIfPresent(Int.self, forKey: .charges) ?? 0)
        fed = try c.decodeIfPresent(Int.self, forKey: .fed) ?? 0
        free = try c.decodeIfPresent(Int.self, forKey: .free) ?? 0
        warmth = try c.decodeIfPresent(Int.self, forKey: .warmth) ?? 0
        isOpen = try c.decodeIfPresent(Bool.self, forKey: .isOpen) ?? false
        bubble = try c.decodeIfPresent(Int.self, forKey: .bubble)
        only = try c.decodeIfPresent(ChainID.self, forKey: .only)
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(item, forKey: .item)
        for (value, key) in [(charges, CodingKeys.charges), (fed, .fed), (free, .free), (warmth, .warmth)] where value != 0 { try c.encode(value, forKey: key) }
        if isOpen { try c.encode(true, forKey: .isOpen) }
        try c.encodeIfPresent(bubble, forKey: .bubble)
        try c.encodeIfPresent(only, forKey: .only)
    }
}

public struct CellState: Sendable, Equatable {
    public enum Cover: String, Codable, Sendable {
        case open, wrapped
        /// In a box. Opens when it's warm enough, or at the first merge beside it.
        case covered
        /// In a box that belongs to a room that isn't built yet.
        case shut
    }
    public var cover: Cover
    public var piece: Piece?
    /// Warmth a box has collected.
    public var warmth: Int
    public init(cover: Cover, piece: Piece? = nil, warmth: Int = 0) {
        self.cover = cover
        self.piece = piece
        self.warmth = warmth
    }
    /// Whether what's in it can be seen.
    public var shows: Bool { cover == .open || cover == .wrapped }
}

extension CellState: Codable {
    private enum CodingKeys: String, CodingKey { case cover, piece, warmth }
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(cover: try c.decode(Cover.self, forKey: .cover), piece: try c.decodeIfPresent(Piece.self, forKey: .piece), warmth: try c.decodeIfPresent(Int.self, forKey: .warmth) ?? 0)
    }
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(cover, forKey: .cover)
        try c.encodeIfPresent(piece, forKey: .piece)
        if warmth != 0 { try c.encode(warmth, forKey: .warmth) }
    }
}

public struct Wish: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public let person: PersonID
    public let line: Int
    /// Index into `Balance.wishTaps`.
    public let size: Int
    public let needs: [ItemID]
    public let reward: Reward
    /// What hangs on it, for the big one.
    public var ribbon: Loot?
}

public struct MarketDeal: Codable, Sendable, Equatable {
    public let item: ItemID
    public let coins: Int
    public var left: Int
}

/// The cat, asleep on something on the board.
public struct Nap: Codable, Sendable, Equatable {
    /// The piece the cat lies on.
    public let on: Int
    public var mergesLeft: Int
}

public struct Stats: Codable, Sendable, Equatable {
    public var taps = 0, merges = 0, wishes = 0, bestRun = 0, energySpent = 0, ladybugs = 0, parcels = 0
}

public struct GameState: Codable, Sendable, Equatable {
    public var random: SeededRandom
    public var nextID = 1

    public var cells: [CellState]
    public var storage: [Piece?]
    /// Things waiting to be put on the board, oldest first.
    public var doorstep: [Piece] = []
    public var belt: [Booster: Int] = [:]

    public var energy: Int
    public var energyDate: Date
    public var coins: Int
    public var xp = 0
    public var level = 1

    public var chapter = 0
    public var part = 0
    /// Finished projects, in the order they were finished.
    public var placed: [ProjectID] = []
    /// What open projects have been given so far.
    public var handed: [ProjectID: [ItemID]] = [:]
    public var chaptersFinished = 0
    public var wishes: [Wish] = []

    /// Producers that aren't needed right now, and the things of every resting family.
    public var shelf: [Piece] = []
    public var baskets: [ChainID: [Piece]] = [:]
    /// Families she keeps out although the story doesn't need them, or all of them once the story is over.
    public var favourites: [ChainID] = []

    /// How many ribbons have been given, and which producers still get a piece before anyone gets a second one.
    public var ribbons = 0
    public var pieceBag: [ChainID] = []

    /// Things somebody has been given before. Wishes ask for others first.
    public var given: Set<ItemID> = []
    /// What the last wishes asked for, and the last thank-yous. A new wish asks for something else.
    public var lately: [ItemID] = []
    public var thanked: [ItemID] = []
    public var seen: Set<ItemID> = []

    public var run = 0
    public var lastMerge = Date.distantPast
    /// Taps cost two and give one level more.
    public var isDouble = false
    public var freeTaps = 0
    public var ladybugWaiting = false
    public var mergesToLadybug: Int
    public var pawsLeft = 0
    public var nap: Nap?
    /// Every dish that was served, in order.
    public var dishes: [Int] = []
    public var mergesToSupper = 0
    /// The shopping bag for the next supper has come.
    public var hasShopped = false

    public var market: [MarketDeal] = []
    public var wishesToMarket = 0
    /// When today ends and daily things come back.
    public var dayEnds = Date.distantPast
    public var boughtToday: [String: Int] = [:]
    /// Cards in the postbox, each about a finished project, and how many have been opened so far.
    public var post: [ProjectID] = []
    public var postOpened = 0
    /// What has been promised at the hug counter and how often.
    public var promises: [String: Int] = [:]
    public var stats = Stats()
}

/// Everything a player can do.
public enum Action: Codable, Sendable, Equatable {
    case tap(Spot)
    case merge(from: Spot, to: Spot)
    case move(from: Spot, to: Spot)
    /// Drag a piece onto its producer, or something warm onto a ring.
    case use(from: Spot, on: Spot)
    case useBooster(Booster, on: Spot?)
    /// One merge by the cat. The app asks for them one by one, so they can be watched.
    case pawsStep
    case stopPaws
    case sell(Spot)
    /// Takes a thing home without anybody asking for it.
    case takeHome(Spot)
    /// Puts something from the kitchen and something to eat or drink on the table at home.
    case serve(vessel: Spot, taste: Spot)
    /// Takes back the last step on the board.
    case undo
    case stow(Spot, slot: Int?)
    case unstow(slot: Int, to: Spot?)
    case buySlot
    case takeFromDoorstep
    /// Pays to keep what's inside.
    case keepBubble(Spot)
    /// Lets it go for a few coins.
    case popBubble(Spot)
    /// Which family a producer of two makes. Nil for both.
    case choose(Spot, ChainID?)
    case setDouble(Bool)
    /// `from` is the piece she dragged onto the card. It goes before its twins.
    case giveWish(Int, from: Spot? = nil)
    case swapWish(Int)
    case giveProject(ProjectID, from: Spot? = nil)
    case startNextChapter
    case setFavourites([ChainID])
    case openPost
    case buyOffer(String)
    case buyDeal(Int)
    /// Coins for something the rules don't know about, like a new shape for a chair.
    case pay(Int, String)
    /// A present from somewhere the rules don't know about, like an afternoon out.
    case receive(Reward, from: String)
    case catchLadybug
    case tick
}

public enum Refusal: String, Codable, Sendable { case noRoom, noEnergy, stillClosed, cantAfford, notPossible, soldOut, storageFull }

/// Everything that can happen as a result. Screens, sounds and vibration react to these and nothing else.
public enum Happening: Sendable, Equatable {
    case refused(Refusal, at: Spot?)
    case spawned(Piece, from: Spot, to: Spot)
    /// A producer got warm enough for a few free taps.
    case warmedUp(Spot)
    case merged(Piece, from: Spot, to: Spot, run: Int, twin: Spot?)
    case unwrapped(Spot)
    case uncovered(Spot)
    case moved(from: Spot, to: Spot)
    case swapped(Spot, Spot)
    case split(Spot, into: Spot)
    case raised(Spot, Piece)
    case fed(Spot, from: Spot)
    case grew(Spot, from: Spot, Piece)
    case appeared(Piece, at: Spot)
    /// Warmth arrived. `total` is what the ring holds now.
    case warmed(Spot, total: Int, ring: Int, from: Spot)
    case parcelOpened(Spot)
    case clockStruck(Spot)
    case napStarted(Spot)
    case napEnded(Spot?)
    case trainLeft(Spot, row: Int)
    case pawsStarted, pawsStopped
    case bubbled(Piece, at: Spot)
    case bubbleKept(Spot)
    case bubblePopped(Spot)
    case vanished(Spot, Piece)
    /// Coins, sunshine or stars that go straight to their counters.
    case earned(Currency, Int, from: Spot?)
    case gotBooster(Booster, from: Spot?)
    case usedBooster(Booster)
    case sold(Spot, Piece, coins: Int)
    case wentHome(Spot, Piece)
    case served(dish: Int, isNew: Bool, from: [Spot])
    case supperReady
    case undone
    case stowed(Spot, slot: Int)
    /// As it was put away. Pieces that wait for it go in after this.
    case unstowed(Piece, slot: Int, to: Spot)
    case slotBought
    case doorstepGrew(Int)
    case tookFromDoorstep(Piece, to: Spot)
    case wishGranted(Wish, from: [Spot])
    /// Somebody gave something back. It lies where the first thing was.
    case thanked(Piece, by: PersonID, at: Spot)
    case wishArrived(Wish)
    /// Some of what a project needs went home. The rest is still missing.
    case handedIn(Project, [ItemID], from: [Spot])
    case projectDone(Project, from: [Spot])
    case learned(Trick)
    case partStarted(chapter: Int, part: Int)
    /// These producers went to the shelf, and these came back.
    case recast(resting: [ChainID], back: [ChainID])
    case chapterFinished(Int)
    case chapterStarted(Int)
    case leveledUp(Int, Reward)
    case discovered(ItemID)
    case ladybugArrived
    case freeTapsStarted(Int)
    case freeTapsEnded
    case marketChanged
    case postArrived
    case postOpened(ProjectID)
    case bought(String)
}
