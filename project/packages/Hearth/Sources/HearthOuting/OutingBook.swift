import HearthCore

public typealias RequestID = ID<Request>

/// Something that lies in the earth until every cell above it is clear.
public struct Find: Sendable, Equatable, Identifiable {
    public let id: ItemID
    public let name: String
    /// One line for the moment it comes out.
    public let note: String
    /// What it was when it was new.
    public let story: String
    /// The cells it takes standing up. In the earth it may also lie on its side.
    public let columns: Int, rows: Int
    /// Broken ones are mended with a seam, the others are only rubbed clean.
    public let isBroken: Bool
    /// What's inside, if it's a present for the board at home and nothing to keep.
    public let gift: Reward?

    public init(_ id: ItemID, _ name: String, _ columns: Int, _ rows: Int, note: String = "", story: String = "", isBroken: Bool = false, gift: Reward? = nil) {
        self.id = id
        self.name = name
        self.note = note
        self.story = story
        self.columns = columns
        self.rows = rows
        self.isBroken = isBroken
        self.gift = gift
    }
}

/// What somebody asks for during the afternoon.
public struct Request: Sendable, Equatable, Identifiable {
    public enum Asker: Sendable, Hashable {
        /// One of those who came along, counted from 0.
        case guest(Int)
        /// Whoever invited everybody.
        case host
    }
    public let id: RequestID
    public let asker: Asker
    public let needs: [ItemID]
    public init(_ id: RequestID, _ asker: Asker, _ needs: ItemID...) {
        self.id = id
        self.asker = asker
        self.needs = needs
    }
}

/// One board of a visit. It's done when everything has come out of the earth and nobody asks for anything any more.
public struct Pit: Sendable {
    public let title: String
    /// Layers of earth in each row, from the one beside the free rows to the farthest.
    public let earth: [Int]
    public let finds: [Find]
    public let requests: [Request]
    /// How many of the finds lie here and how many of the requests are made. Where the lists hold more, luck picks.
    public let hides: Int, asks: Int

    public init(_ title: String, earth: [Int], finds: [Find], hides: Int? = nil, requests: [Request], asks: Int? = nil) {
        self.title = title
        self.earth = earth
        self.finds = finds
        self.hides = min(hides ?? finds.count, finds.count)
        self.requests = requests
        self.asks = min(asks ?? requests.count, requests.count)
    }
}

public struct Visit: Sendable {
    public let pits: [Pit]
    /// For the board at home, at the end of the afternoon.
    public let present: Reward
    public init(_ pits: [Pit], present: Reward) {
        self.pits = pits
        self.present = present
    }
}

/// What a merge does to the earth around it, from this level up.
public struct Reach: Sendable, Equatable {
    public let from: Int
    /// All eight cells around it, or only the four that share a side with it.
    public let corners: Bool
    public let layers: Int
    public init(from: Int, corners: Bool, layers: Int) {
        self.from = from
        self.corners = corners
        self.layers = layers
    }
}

/// Every number of an outing, in one place.
public struct OutingRules: Sendable {
    public var columns = 7
    public var rows = 6
    /// From low levels to high ones.
    public var reach = [Reach(from: 1, corners: false, layers: 1), Reach(from: 4, corners: true, layers: 1), Reach(from: 6, corners: true, layers: 2)]
    /// How many of the cells without a find hide something small, and how often it's of level 1, 2 and so on.
    public var hiding = 1.0 / 3
    public var hidden = [0.5, 0.35, 0.15]
    /// Things the tray can hold.
    public var tray = 6
    /// Things that come along to the next pit.
    public var carry = 8
    /// Requests that can be seen at a time.
    public var shown = 2
    public var undoSteps = 10
    public init() {}
}

/// All content of one outing.
public struct OutingBook: Sendable {
    public let chains: [ChainID: Chain]
    public let items: [ItemID: Item]
    public let finds: [ItemID: Find]
    /// Tapped for new things, as often as she likes. Each stands on its own cell and stays there.
    public let sources: [Spot: ItemID]
    /// The family that lies in the earth in small pieces.
    public let buries: ChainID
    /// The first time, the second time and so on. The last one is for every time after that.
    public let visits: [Visit]
    public let rules: OutingRules

    public init(chains list: [Chain], sources: [Spot: ItemID], buries: ChainID, visits: [Visit], rules: OutingRules = OutingRules()) {
        chains = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        var items: [ItemID: Item] = [:]
        for chain in list { for item in chain.things(from: items.count) { items[item.id] = item } }
        self.items = items
        finds = Dictionary(visits.flatMap(\.pits).flatMap(\.finds).map { ($0.id, $0) }) { first, _ in first }
        self.sources = sources
        self.buries = buries
        self.visits = visits
        self.rules = rules
    }

    public subscript(id: ItemID) -> Item {
        guard let item = items[id] else { preconditionFailure("Unknown item \(id)") }
        return item
    }
}
