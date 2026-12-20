import Foundation

public typealias ItemID = ID<Item>
public typealias ChainID = ID<Chain>
public typealias ProjectID = ID<Project>
public typealias ChapterID = ID<Chapter>
public typealias PersonID = ID<Person>
public enum Person {}

public enum Currency: String, Codable, Sendable, CaseIterable { case coins, gems, energy, xp }

/// A weighted list of items, used for producer drops and parcel contents.
public struct DropTable: Codable, Sendable, Equatable {
    public struct Entry: Codable, Sendable, Equatable {
        public let item: ItemID
        public let weight: Double
    }
    public let entries: [Entry]
    public init(_ pairs: [(ItemID, Double)]) { entries = pairs.map { Entry(item: $0.0, weight: $0.1) } }
    public var total: Double { entries.reduce(0) { $0 + $1.weight } }

    public func pick(_ random: inout SeededRandom) -> ItemID {
        var roll = random.unit() * total
        for entry in entries {
            roll -= entry.weight
            if roll < 0 { return entry.item }
        }
        return entries[entries.count - 1].item
    }
}

public enum Booster: String, Codable, Sendable, CaseIterable {
    /// Merges with any one item.
    case joker
    /// Splits an item into two of the tier below.
    case scissors
    /// Finishes every timer on the board.
    case hourglass
    /// Starts the lucky minute.
    case luckyJar
}

public enum Role: Sendable, Equatable {
    case plain
    /// Tapped for new items, `capacity` times before it rests. Merging two makes a better one.
    case producer(drops: DropTable, capacity: Int, rest: TimeInterval, energy: Int = 1)
    /// Tapped a limited number of times without energy, then it turns into `leaves` or disappears.
    case bundle(drops: DropTable, count: Int, leaves: ItemID?)
    /// Unwraps for a while, then gives `count` items.
    case parcel(drops: DropTable, count: Int, wait: TimeInterval)
    /// Tapped to collect.
    case currency(Currency, Int)
    case booster(Booster)
}

public final class Item: Sendable, Equatable, Identifiable {
    public let id: ItemID
    public let chain: ChainID
    public let tier: Int
    public let name: String
    public let note: String
    public let role: Role
    /// Energy it costs on average to make one.
    public let cost: Double
    public let next: ItemID?
    /// Position in the whole rulebook. Used for a stable order that never depends on names.
    public let rank: Int

    init(id: ItemID, chain: ChainID, tier: Int, step: Chain.Step, cost: Double, next: ItemID?, rank: Int) {
        self.id = id
        self.chain = chain
        self.tier = tier
        name = step.name
        note = step.note
        role = step.role
        self.cost = cost
        self.next = next
        self.rank = rank
    }

    public static func == (a: Item, b: Item) -> Bool { a.id == b.id }

    public var isProducer: Bool { if case .producer = role { true } else { false } }
    public var isPlain: Bool { role == .plain }
    /// Something to tap and enjoy: currencies and parcels.
    public var isTreat: Bool { switch role { case .currency, .parcel: true; default: false } }
}

public struct Chain: Sendable, Identifiable {
    public struct Step: Sendable {
        public let name: String
        public let note: String
        public let role: Role
        public init(_ name: String, _ note: String = "", _ role: Role = .plain) {
            self.name = name
            self.note = note
            self.role = role
        }
    }
    public let id: ChainID
    public let name: String
    public let steps: [Step]
    /// Special chains (currencies, parcels, boosters) don't count towards the album or wishes.
    public let isSpecial: Bool
    /// Every level, also those the game doesn't lead to yet.
    public let items: [ItemID]
    /// The highest level that can be made today. The ones above are ready and wait for their rules.
    public let top: Int

    public init(_ id: ChainID, _ name: String, special: Bool = false, top: Int? = nil, _ steps: [Step]) {
        self.id = id
        self.name = name
        self.steps = steps
        isSpecial = special
        items = steps.indices.map { ItemID("\(id).\($0 + 1)") }
        self.top = top ?? steps.count
    }

    public func item(_ tier: Int) -> ItemID { items[tier - 1] }
    /// The levels that can be made today.
    public var inPlay: ArraySlice<ItemID> { items.prefix(top) }
}

public struct Reward: Codable, Sendable, Equatable {
    public var coins: Int
    public var gems: Int
    public var energy: Int
    public var xp: Int
    public var items: [ItemID]
    public init(coins: Int = 0, gems: Int = 0, energy: Int = 0, xp: Int = 0, items: [ItemID] = []) {
        self.coins = coins
        self.gems = gems
        self.energy = energy
        self.xp = xp
        self.items = items
    }
}

/// Something to furnish: give the items, pick a style, see it placed.
public struct Project: Sendable, Equatable, Identifiable {
    public let id: ProjectID
    public let title: String
    public let person: PersonID
    public let needs: [ItemID]
    public let after: [ProjectID]
    public let reward: Reward
    public let styles: Int
    public init(_ id: ProjectID, _ title: String, by person: PersonID, needs: [ItemID], after: [ProjectID] = [], reward: Reward, styles: Int = 3) {
        self.id = id
        self.title = title
        self.person = person
        self.needs = needs
        self.after = after
        self.reward = reward
        self.styles = styles
    }
}

public struct Chapter: Sendable, Identifiable {
    public let id: ChapterID
    public let title: String
    public let projects: [Project]
    /// Producers put on the board when the chapter starts.
    public let arrives: [ItemID]
    public let reward: Reward
    public init(_ id: ChapterID, _ title: String, arrives: [ItemID], reward: Reward, projects: [Project]) {
        self.id = id
        self.title = title
        self.arrives = arrives
        self.reward = reward
        self.projects = projects
    }
}

/// What someone in the family may ask for between projects.
public struct Taste: Sendable {
    public let person: PersonID
    public let chains: [ChainID]
    public let lines: [String]
    /// The chapter index from which this person can make wishes.
    public let from: Int
    public init(_ person: PersonID, from: Int, likes chains: [ChainID], lines: [String]) {
        self.person = person
        self.from = from
        self.chains = chains
        self.lines = lines
    }
}

public struct Offer: Sendable, Identifiable {
    public enum Price: Sendable, Equatable { case coins(Int), gems(Int), promise(String) }
    public let id: String
    public let title: String
    public let blurb: String
    public let price: Price
    public let reward: Reward
    public let perDay: Int
    public init(_ id: String, _ title: String, _ blurb: String, price: Price, gives reward: Reward, perDay: Int) {
        self.id = id
        self.title = title
        self.blurb = blurb
        self.price = price
        self.reward = reward
        self.perDay = perDay
    }
}

/// Something bought with coins to dress up a place. Choosing between owned ones is free.
public struct Decor: Sendable, Identifiable {
    public let id: String
    /// What it dresses, for example `wall.one`. One choice per slot is shown at a time.
    public let slot: String
    public let title: String
    public let coins: Int
    /// The chapter from which it can be bought.
    public let from: Int
    public init(_ slot: String, _ index: Int, _ title: String, coins: Int, from: Int) {
        id = "\(slot).\(index)"
        self.slot = slot
        self.title = title
        self.coins = coins
        self.from = from
    }
}

/// Every number that sets the pace, in one place.
public struct Balance: Sendable {
    public var columns = 7
    public var rows = 9
    public var energyCap = 100
    public var energyEvery: TimeInterval = 120
    public var startCoins = 50
    public var startGems = 10
    public var runWindow: TimeInterval = 2.2
    /// A run this long leaves a small present behind, and again every time it grows by `runGiftStep`.
    public var runGiftAt = 5
    public var runGiftStep = 3
    /// Merging up to this tier or higher throws off a star worth experience.
    public var starMinTier = 5
    public var bubbleChance = 0.07
    public var bubbleMinTier = 4
    public var bubbleLife: TimeInterval = 90
    public var undoSteps = 10
    public var luckySeconds: TimeInterval = 60
    public var luckyEveryMerges = 650
    /// Food a producer needs to grow out of each tier. Empty means the same as merging two.
    public var feeding: [Int: Int] = [:]
    public var freeSlots = 5
    public var slotPrices: [Offer.Price] = []
    /// Size of each wish in the row compared with a typical one: one easy, two medium, one hard.
    public var wishSizes = [0.5, 1.0, 1.25, 2.6]
    /// XP needed to go from level n to n + 1 is `levels[n - 1]`.
    public var levels: [Int] = []
    public var levelRewards: [Reward] = []
    /// Typical energy value of a wish at level 1, and how it grows per level.
    public var wishBase = 15.0
    public var wishGrowth = 1.085
    public var wishMax = 110.0
    public var skipSecondsPerGem = 120.0
    public var energyGems = [8, 14, 22, 32]
    public var marketSlots = 6
    public var marketEvery: TimeInterval = 4 * 3600
    public init() {}
}

/// One cell of the starting board.
public enum StartCell: Sendable, Equatable {
    case empty
    case item(ItemID)
    /// Visible but wrapped: merge a matching item into it to free it.
    case wrapped(ItemID)
    /// Hidden. Opens into a wrapped item when something is merged next to it.
    case covered(ItemID?)
}

/// All content of one game, indexed and checked.
public final class Rulebook: Sendable {
    public let chains: [ChainID: Chain]
    public let chainOrder: [ChainID]
    public let items: [ItemID: Item]
    public let chapters: [Chapter]
    public let projects: [ProjectID: Project]
    public let tastes: [Taste]
    public let offers: [Offer]
    public let decor: [Decor]
    public let start: [StartCell]
    public let balance: Balance
    public let coinItems: [ItemID]
    public let runGifts: DropTable
    public let starItems: [ItemID]
    public let dailyGifts: [Reward]
    public let producerOf: [ChainID: [ItemID]]
    /// Chains that grow into a producer.
    public let families: Set<ChainID>
    public let specialChains: Set<ChainID>

    public init(
        chains list: [Chain], chapters: [Chapter], tastes: [Taste], offers: [Offer], decor: [Decor] = [], start: [StartCell],
        balance: Balance, runGifts: DropTable, dailyGifts: [Reward]
    ) {
        func build(_ base: [ChainID: Double]) -> [ItemID: Item] {
            var items: [ItemID: Item] = [:]
            for chain in list {
                for (i, step) in chain.steps.enumerated() {
                    items[chain.item(i + 1)] = Item(
                        id: chain.item(i + 1), chain: chain.id, tier: i + 1, step: step, cost: (base[chain.id] ?? 1) * pow(2, Double(i)),
                        next: i + 1 < chain.top ? chain.item(i + 2) : nil, rank: items.count
                    )
                }
            }
            return items
        }
        let items = build(Self.unitCosts(build([:])))
        chains = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        chainOrder = list.map(\.id)
        self.chapters = chapters
        projects = Dictionary(uniqueKeysWithValues: chapters.flatMap(\.projects).map { ($0.id, $0) })
        self.tastes = tastes
        self.offers = offers
        self.decor = decor
        self.start = start
        self.balance = balance
        self.runGifts = runGifts
        self.dailyGifts = dailyGifts
        func currency(_ kind: Currency) -> [ItemID] {
            list.flatMap(\.items).filter { if case .currency(kind, _)? = items[$0]?.role { true } else { false } }
        }
        coinItems = currency(.coins)
        starItems = currency(.xp)

        families = Set(list.filter { $0.items.contains { items[$0]!.isProducer } }.map(\.id))
        specialChains = Set(list.filter(\.isSpecial).map(\.id))
        var makers: [ChainID: [ItemID]] = [:]
        for id in list.flatMap(\.items) {
            let drops: DropTable? = switch items[id]!.role {
            case let .producer(drops, _, _, _): drops
            case let .bundle(drops, _, _): drops
            default: nil
            }
            for entry in drops?.entries ?? [] {
                guard let chain = items[entry.item]?.chain, chain != items[id]!.chain, makers[chain]?.contains(id) != true else { continue }
                makers[chain, default: []].append(id)
            }
        }
        producerOf = makers
        self.items = items
    }

    /// Energy per tier-1 item of each chain, doubled for every tier. Everything a tap can drop counts as useful.
    private static func unitCosts(_ source: [ItemID: Item]) -> [ChainID: Double] {
        func worth(_ drops: DropTable) -> Double {
            drops.entries.reduce(0) { $0 + $1.weight * pow(2, Double((source[$1.item]?.tier ?? 1) - 1)) } / drops.total
        }
        func targets(_ drops: DropTable) -> Set<ChainID> { Set(drops.entries.compactMap { source[$0.item]?.chain }) }

        var base: [ChainID: Double] = [:]
        for item in source.values {
            // The simplest producer of a chain sets its value; better ones make it cheaper to get.
            guard case let .producer(drops, _, _, energy) = item.role else { continue }
            for chain in targets(drops) { base[chain] = max(base[chain] ?? 0, Double(energy) / worth(drops)) }
        }
        let tapped = Set(base.keys)
        for _ in 0..<3 { // bundles can come from other bundles
            for item in source.values {
                guard case let .bundle(drops, count, _) = item.role, let own = base[item.chain] else { continue }
                let unit = own * pow(2, Double(item.tier - 1)) / (Double(count) * worth(drops))
                for chain in targets(drops) where !tapped.contains(chain) { base[chain] = min(base[chain] ?? .infinity, unit) }
            }
        }
        return base
    }

    /// Chains in rulebook order.
    public func ordered(_ ids: Set<ChainID>) -> [ChainID] { chainOrder.filter(ids.contains) }

    public subscript(id: ItemID) -> Item {
        guard let item = items[id] else { preconditionFailure("Unknown item \(id)") }
        return item
    }

    public func chapterIndex(of project: ProjectID) -> Int {
        chapters.firstIndex { $0.projects.contains { $0.id == project } } ?? 0
    }
}
