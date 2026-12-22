import Foundation

public typealias ItemID = ID<Item>
public typealias ChainID = ID<Chain>
public typealias ProjectID = ID<Project>
public typealias ChapterID = ID<Chapter>
public typealias PersonID = ID<Person>
public enum Person {}

public enum Currency: String, Codable, Sendable, CaseIterable { case coins, energy, xp }

/// Help that waits on the belt until it's used.
public enum Booster: String, Codable, Sendable, CaseIterable, CodingKeyRepresentable {
    /// Raises any one thing by a level.
    case joker
    /// Cuts a thing into two of the level below.
    case scissors
    /// The cat walks over the board and merges what it can.
    case paws
    /// A handful of free taps, everything one level higher.
    case jar
}

/// Anything a parcel, a long run or a ribbon can give. Only things take a place on the board.
public enum Loot: Codable, Sendable, Equatable {
    case thing(ItemID)
    case give(Currency, Int)
    case booster(Booster)
}

public struct LootTable: Sendable, Equatable {
    /// What always comes, before luck decides about the rest.
    public let sure: [Loot]
    public let entries: [(loot: Loot, weight: Double)]
    public init(sure: [Loot] = [], _ entries: [(Loot, Double)] = []) {
        self.sure = sure
        self.entries = entries.map { (loot: $0.0, weight: $0.1) }
    }
    public static func == (a: Self, b: Self) -> Bool { a.sure == b.sure && a.entries.elementsEqual(b.entries) { $0.loot == $1.loot && $0.weight == $1.weight } }

    public var isEmpty: Bool { sure.isEmpty && entries.isEmpty }

    /// The thing that comes after `taken` others.
    public func pick(_ random: inout SeededRandom, after taken: Int = .max) -> Loot {
        sure.indices.contains(taken) || entries.isEmpty ? sure[taken % sure.count] : entries[random.index(entries.map(\.weight))].loot
    }
}

/// What a producer makes and how well.
public struct Workshop: Sendable, Equatable {
    public let makes: [ChainID]
    /// Weight of each level that can fall out, from level 1 up.
    public let odds: [Double]
    /// A look is finished with this many different pieces.
    public static let pieces = 3

    public init(makes: [ChainID], odds: [Double]) {
        self.makes = makes
        self.odds = odds
    }

    /// What a tap is worth on average, in things of level 1.
    public var worth: Double { odds.enumerated().reduce(0) { $0 + $1.element * pow(2, Double($1.offset)) } / odds.reduce(0, +) }
}

public enum Role: Sendable, Equatable {
    case plain
    /// Tapped for new things. There's one of each kind, and it gets its next look when all three pieces are in.
    case producer(Workshop)
    /// One of the three different pieces a producer needs, counted from 0.
    case part(Int)
    /// Made for somebody in particular. Nobody wishes for it or buys it, and the last of its family goes home.
    case keepsake
    /// Tapped a limited number of times without sunshine, then it turns into `leaves`.
    case bundle(drops: [ItemID], count: Int, leaves: ItemID)
    /// Opens once it's warm, then gives `count` things.
    case parcel(LootTable, count: Int, ring: Int)
}

public final class Item: Sendable, Equatable, Identifiable {
    public let id: ItemID
    public let chain: ChainID
    public let tier: Int
    public let name: String
    public let note: String
    public let role: Role
    /// How many things of level 1 went into it.
    public let cost: Double
    /// What two of these make.
    public let next: ItemID?
    /// What a producer becomes when it grows.
    public let grown: ItemID?
    /// Position in the whole rulebook. Used for a stable order that never depends on names.
    public let rank: Int

    init(id: ItemID, chain: ChainID, tier: Int, step: Chain.Step, cost: Double, next: ItemID?, grown: ItemID?, rank: Int) {
        self.id = id
        self.chain = chain
        self.tier = tier
        name = step.name
        note = step.note
        role = step.role
        self.cost = cost
        self.next = next
        self.grown = grown
        self.rank = rank
    }

    public static func == (a: Item, b: Item) -> Bool { a.id == b.id }

    public var workshop: Workshop? { if case let .producer(w) = role { w } else { nil } }
    public var isProducer: Bool { workshop != nil }
    public var isPart: Bool { if case .part = role { true } else { false } }
    public var isParcel: Bool { if case .parcel = role { true } else { false } }
    /// Something the family can use: not a tool, a piece or a parcel.
    public var isGood: Bool { switch role { case .plain, .bundle: true; default: false } }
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
    public let items: [ItemID]

    public init(_ id: ChainID, _ name: String, _ steps: [Step]) {
        self.id = id
        self.name = name
        self.steps = steps
        items = steps.indices.map { ItemID("\(id).\($0 + 1)") }
    }

    public func item(_ tier: Int) -> ItemID { items[min(max(tier, 1), items.count) - 1] }
    public var top: Int { steps.count }

    /// The things themselves, for a board with a simpler book than the one at home. `rank` is the first one's place in that book.
    public func things(from rank: Int = 0) -> [Item] {
        steps.indices.map { i in
            Item(id: items[i], chain: id, tier: i + 1, step: steps[i], cost: pow(2, Double(i)), next: i + 1 < top ? items[i + 1] : nil, grown: nil, rank: rank + i)
        }
    }
}

public struct Reward: Codable, Sendable, Equatable {
    public var coins: Int
    public var energy: Int
    public var xp: Int
    public var items: [ItemID]
    public var boosters: [Booster]
    public init(coins: Int = 0, energy: Int = 0, xp: Int = 0, items: [ItemID] = [], boosters: [Booster] = []) {
        self.coins = coins
        self.energy = energy
        self.xp = xp
        self.items = items
        self.boosters = boosters
    }

    public static func + (a: Reward, b: Reward) -> Reward {
        Reward(coins: a.coins + b.coins, energy: a.energy + b.energy, xp: a.xp + b.xp, items: a.items + b.items, boosters: a.boosters + b.boosters)
    }
}

/// Something to furnish: give the things, choose how it looks, see it placed.
public struct Project: Sendable, Equatable, Identifiable {
    public let id: ProjectID
    public let title: String
    public let person: PersonID
    public let needs: [ItemID]
    public let after: [ProjectID]
    public let reward: Reward
    /// What the board learns once this stands at home.
    public let teaches: Trick?
    public init(_ id: ProjectID, _ title: String, by person: PersonID, needs: [ItemID], after: [ProjectID] = [], reward: Reward, teaches: Trick? = nil) {
        self.id = id
        self.title = title
        self.person = person
        self.needs = needs
        self.after = after
        self.reward = reward
        self.teaches = teaches
    }
}

/// A stretch of a chapter with its own small cast of families. All others rest meanwhile.
public struct Part: Sendable {
    public let families: [ChainID]
    /// Producers that come to the house when it starts.
    public let arrives: [ItemID]
    /// What's on the doorstep then.
    public let brings: [ItemID]
    public let projects: [Project]
    public init(_ families: [ChainID], arrives: [ItemID] = [], brings: [ItemID] = [], _ projects: [Project]) {
        self.families = families
        self.arrives = arrives
        self.brings = brings
        self.projects = projects
    }
}

public struct Chapter: Sendable, Identifiable {
    public let id: ChapterID
    public let title: String
    public let parts: [Part]
    public let projects: [Project]
    public let reward: Reward
    public init(_ id: ChapterID, _ title: String, reward: Reward, parts: [Part]) {
        self.id = id
        self.title = title
        self.parts = parts
        self.reward = reward
        projects = parts.flatMap(\.projects)
    }
}

/// What someone in the family may ask for between projects.
public struct Taste: Sendable {
    public let person: PersonID
    public let chains: [ChainID]
    public let lines: [String]
    /// The chapters in which this person can make wishes like these. Children grow up.
    public let chapters: Range<Int>
    public init(_ person: PersonID, from: Int, until: Int = .max, likes chains: [ChainID], lines: [String]) {
        self.person = person
        chapters = from..<until
        self.chains = chains
        self.lines = lines
    }
}

/// Something to drink or eat from and something to put into it, served to the whole family.
public struct Kitchen: Sendable {
    /// Each kind of vessel and each taste, with the things that count as one.
    public let vessels: [[ItemID]], tastes: [[ItemID]]
    /// The piece of furniture everybody sits down at.
    public let table: ProjectID
    /// Comes to the door when it's time, with everything for one supper.
    public let bag: ItemID
    /// Merges until the next supper.
    public let pause: Int
    /// Sunshine from a supper, and a little more from one that was never cooked before.
    public let sunshine: Int, sunshineForNew: Int
    public init(vessels: [[ItemID]], tastes: [[ItemID]], table: ProjectID, bag: ItemID, pause: Int, sunshine: Int, sunshineForNew: Int) {
        self.vessels = vessels
        self.tastes = tastes
        self.table = table
        self.bag = bag
        self.pause = pause
        self.sunshine = sunshine
        self.sunshineForNew = sunshineForNew
    }
    public var dishes: Int { vessels.count * tastes.count }
    public func uses(_ item: Item) -> Bool { (vessels + tastes).contains { $0.contains { $0.rawValue.hasPrefix(item.chain.rawValue + ".") } } }
}

/// Paid for with a promise to a real person, never with money.
public struct Offer: Sendable, Identifiable {
    public let id: String
    public let title: String
    public let blurb: String
    public let promise: String
    public let reward: Reward
    public let perDay: Int
    public init(_ id: String, _ title: String, _ blurb: String, for promise: String, gives reward: Reward, perDay: Int) {
        self.id = id
        self.title = title
        self.blurb = blurb
        self.promise = promise
        self.reward = reward
        self.perDay = perDay
    }
}

/// Every number that sets the pace, in one place.
public struct Balance: Sendable {
    public var columns = 7
    public var rows = 9
    /// How many rows are open for unpacking in each chapter, counted from the bottom.
    public var rowsByChapter = [9]
    /// The van fills the board up to this many boxes when a part of a later chapter starts, and leaves at least `roomKept` cells free.
    public var boxesByPart = [0]
    public var roomKept = 16

    public var energyCap = 150
    public var energyEvery: TimeInterval = 60
    public var startCoins = 50

    public var runWindow: TimeInterval = 2.2
    /// A run this long throws off a small present, and again every time it grows by `runGiftStep`.
    public var runGiftAt = 5
    public var runGiftStep = 3
    /// Merging into this level or higher is worth experience, more for every two levels.
    public var starMinTier = 5
    public var stars = [3, 8, 20, 50]

    public var bubbleChance = 0.07
    public var bubbleMinTier = 4
    /// Merges until a bubble drifts off.
    public var bubbleLife = 40
    public var undoSteps = 10

    /// Merges until the ladybug comes by, and the free taps she brings.
    public var ladybugEvery = 500
    public var freeTaps = 40
    /// From this look on, a producer of two families can be told which one to make.
    public var switchFrom = 3
    /// Free taps right after a producer has grown.
    public var tapsAfterGrowing = 10
    /// The level from which a tap can cost double and give one level more. It switches itself off when the jar gets low.
    public var doubleFrom = 5
    public var doubleUntil = 40
    /// Merges the cat makes with one pair of helping paws.
    public var pawsMerges = 40

    /// Warmth that earns a producer some free taps. It never saves up more than `mostFreeTaps`.
    public var producerRing = 30
    public var tapsWhenWarm = 3
    public var mostFreeTaps = 10
    /// Warmth that opens a box in each chapter. A box with none opens at the first merge beside it.
    public var boxRings = [0]
    public var freeSlots = 5
    /// Coins for each further shelf in the cupboard.
    public var slotPrices: [Int] = []

    /// Taps with today's producers that each of the four wishes should take.
    public var wishTaps = [9.0, 20, 26, 55]
    /// How many wishes there are in each of the first parts of the story. After that, all of them.
    public var wishesAtFirst: [Int] = []
    /// Wishes never ask for anything above this level.
    public var wishTop = 9
    /// While a project waits for something, wishes for the same family stay this many levels below it.
    public var wishGap = 0
    /// Whoever gets something gives something back that a project still needs, this many levels smaller. With 0 nobody does.
    public var thanksBelow = 0
    /// Coins for each tap a wish takes.
    public var wishCoins = 0.7
    /// The first thing of this level in a family brings a piece for a producer.
    public var pieceAtTier = 10
    /// A piece that no producer can use any more turns into this many coins.
    public var pieceCoins = 10
    /// The most sunshine each of the four wishes brings, and how much of its taps it may pay back.
    public var wishSunshine = [0, 0, 0, 0]
    public var wishSunshineShare = 1.0
    /// What hangs on the big wish, one after another.
    public var ribbons: [Loot] = []

    /// XP needed to go from level n to n + 1 is `levels[n - 1]`.
    public var levels: [Int] = []
    public var levelRewards: [Reward] = []

    public var marketSlots = 6
    /// Wishes until there are new things at the market.
    public var marketEvery = 10
    public init() {}
}

/// One cell of the starting board.
public enum StartCell: Sendable, Equatable {
    case empty
    case item(ItemID)
    /// Visible but wrapped: merge a matching item into it to free it.
    case wrapped(ItemID)
    /// Hidden in a box. Opens into a wrapped item when something is merged next to it.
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
    public let start: [StartCell]
    public let balance: Balance
    public let runGifts: LootTable
    /// What the van brings in its boxes.
    public let boxes: LootTable
    /// Something comes by post for every finished project, in this order and then from the start again.
    public let post: [Reward]
    public let kitchen: Kitchen?
    /// The chain of the producer that makes each family.
    public let makerOf: [ChainID: ChainID]
    /// Families that come out of something other than a producer, with that thing.
    public let bundleOf: [ChainID: ItemID]
    public let producers: Set<ChainID>
    /// Families of things that people want, in order.
    public let goods: [ChainID]
    /// Goods that neither fall out of a producer nor out of another thing, like a garment being sewn. They come and go as they like.
    public let guests: Set<ChainID>

    public init(
        chains list: [Chain], chapters: [Chapter], tastes: [Taste], offers: [Offer] = [], start: [StartCell],
        balance: Balance, runGifts: LootTable, boxes: LootTable = LootTable(), post: [Reward] = [], kitchen: Kitchen? = nil
    ) {
        var makers: [ChainID: ChainID] = [:], bundles: [ChainID: ItemID] = [:]
        for chain in list {
            for (i, step) in chain.steps.enumerated() {
                switch step.role {
                case let .producer(w): for made in w.makes { makers[made] = chain.id }
                case let .bundle(drops, _, _): for family in Set(drops.map { ChainID(String($0.rawValue.prefix { $0 != "." })) }) { bundles[family] = chain.item(i + 1) }
                default: break
                }
            }
        }
        // A family that only comes out of a bundle costs its share of the bundle.
        var unit: [ChainID: Double] = [:]
        for (family, source) in bundles {
            let chain = list.first { $0.items.contains(source) }!, tier = chain.items.firstIndex(of: source)!
            guard case let .bundle(drops, count, _) = chain.steps[tier].role else { continue }
            let worth = drops.reduce(0.0) { $0 + pow(2, Double((Int($1.rawValue.split(separator: ".").last ?? "1") ?? 1) - 1)) } / Double(drops.count)
            unit[family] = pow(2, Double(tier)) / (Double(count) * worth)
        }
        var items: [ItemID: Item] = [:]
        for chain in list {
            for (i, step) in chain.steps.enumerated() {
                let after = i + 1 < chain.steps.count ? chain.items[i + 1] : nil
                let next = i + 1 < chain.steps.count ? chain.steps[i + 1] : nil
                var isProducer = false, leadsToProducer = false
                if case .producer = step.role { isProducer = true }
                // Pieces aren't merged either: each one has its own place.
                if case .part = step.role { leadsToProducer = true }
                items[chain.items[i]] = Item(
                    id: chain.items[i], chain: chain.id, tier: i + 1, step: step, cost: (unit[chain.id] ?? 1) * pow(2, Double(i)),
                    next: isProducer || leadsToProducer ? nil : after, grown: isProducer ? after : nil, rank: items.count
                )
            }
        }
        self.items = items
        chains = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        chainOrder = list.map(\.id)
        self.chapters = chapters
        projects = Dictionary(uniqueKeysWithValues: chapters.flatMap(\.projects).map { ($0.id, $0) })
        self.tastes = tastes
        self.offers = offers
        self.start = start
        self.balance = balance
        self.runGifts = runGifts
        self.boxes = boxes
        self.post = post
        self.kitchen = kitchen
        makerOf = makers
        bundleOf = bundles
        producers = Set(list.filter { $0.items.contains { items[$0]!.isProducer } }.map(\.id))
        goods = list.filter { $0.items.allSatisfy { items[$0]!.isGood } }.map(\.id)
        guests = Set(goods).subtracting(makers.keys).subtracting(bundles.keys)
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

    /// From this length on, a family's last thing is an heirloom: nobody ever asks for it.
    public static let longFamily = 8
    public func isHeirloom(_ id: ItemID) -> Bool { self[id].isGood && self[id].next == nil && self[id].tier >= Rulebook.longFamily }

    /// 1 for a producer's first working look, then up.
    public func lookNumber(_ item: Item) -> Int { item.isProducer ? item.tier - (firstLook(of: item.chain)?.tier ?? 1) + 1 : 0 }

    /// The smallest working version of a producer.
    public func firstLook(of producer: ChainID) -> Item? { chains[producer]?.items.lazy.map { self[$0] }.first(where: \.isProducer) }
}
