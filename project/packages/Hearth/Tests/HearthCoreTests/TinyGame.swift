import Foundation
@testable import HearthCore

let t0: Date = {
    var c = DateComponents()
    (c.year, c.month, c.day, c.hour) = (2027, 3, 1, 21)
    return Calendar.current.date(from: c)!
}()

/// The same evening's afternoon, when the sun is out.
let noon = t0 - 9 * 3600

/// A tiny game: wool and flowers, a bag and a can that make them, parcels, a gift with a piece in it. 3 rows of 4.
func book(_ start: [StartCell], teaches: [Trick] = [], tune: (inout Balance) -> Void = { _ in }) -> Rulebook {
    var b = Balance()
    b.rows = 3
    b.columns = 4
    b.rowsByChapter = [3]
    b.bubbleChance = 0
    b.starMinTier = 99
    b.slotPrices = [30]
    b.levels = [10, 20]
    b.levelRewards = [Reward(coins: 5, items: ["box.1"]), Reward()]
    b.wishTaps = [2, 6]
    b.ribbons = [.thing("?part"), .booster(.joker)]
    b.doubleUntil = 2
    tune(&b)
    let cells = start + Array(repeating: StartCell.empty, count: 12 - start.count)
    func growing(_ what: ChainID, _ name: String) -> [Chain.Step] {
        [
            .init("String", "", .part(0)), .init("Button", "", .part(1)), .init("Clasp", "", .part(2)),
            .init(name, "", .producer(Workshop(makes: [what], odds: [1]))),
            .init("Good \(name)", "", .producer(Workshop(makes: [what], odds: [0, 1]))),
            .init("Best \(name)", "", .producer(Workshop(makes: [what], odds: [0, 0, 1]))),
        ]
    }
    // The teaching projects are already finished when a test needs a trick.
    let lessons = teaches.enumerated().map { Project(ProjectID("lesson\($0.offset)"), "Lesson", by: "x", needs: ["yarn.1"], reward: Reward(), teaches: $0.element) }
    return Rulebook(
        chains: [
            Chain("yarn", "Yarn", [.init("Fluff"), .init("Ball"), .init("Scarf"), .init("Jumper"), .init("Coat")]),
            Chain("rose", "Roses", [.init("Petal"), .init("Daisy"), .init("Posy"), .init("Bouquet"), .init("Arch")]),
            Chain("bag", "Bag", growing("yarn", "Bag")),
            Chain("can", "Can", growing("rose", "Can")),
            Chain("box", "Box", [.init("Box", "", .parcel(LootTable([(.thing("yarn.1"), 1)]), count: 2, ring: 8))]),
            Chain("parcel", "Parcels", [.init("Small", "", .parcel(LootTable(sure: [.thing("yarn.1")]), count: 1, ring: 2)), .init("Big", "", .parcel(LootTable(sure: [.thing("yarn.2")]), count: 1, ring: 2))]),
            Chain("empty", "Empty box", [.init("Empty box")]),
            Chain("shopping", "Shopping", [.init("Shopping bag", "", .parcel(LootTable(sure: [.thing("yarn.2"), .thing("rose.1"), .thing("rose.2")]), count: 3, ring: 2))]),
            Chain("paper", "Paper", [.init("Pattern", "", .parcel(LootTable(sure: [.thing("sleeve.1"), .thing("sleeve.1")]), count: 2, ring: 1))]),
            Chain("sleeve", "Sleeve", [.init("Piece", "", .keepsake), .init("Shirt", "", .keepsake)]),
            Chain("gift", "Gift", [.init("Gift", "", .parcel(LootTable(sure: [.thing("?part")]), count: 1, ring: 2))]),
        ],
        chapters: [
            Chapter("a", "A", reward: Reward(coins: 7), parts: [
                Part(["yarn"], [Project("rug", "Rug", by: "x", needs: ["yarn.3"], reward: Reward(xp: 10))] + lessons),
                Part(["yarn", "rose"], arrives: ["can.4"], brings: ["paper.1"], [Project("vase", "Vase", by: "x", needs: ["rose.2"], reward: Reward())]),
            ]),
            Chapter("b", "B", reward: Reward(), parts: [Part(["rose"], [Project("bed", "Bed", by: "x", needs: ["rose.4", "rose.2"], reward: Reward())])]),
        ],
        tastes: [Taste("x", from: 0, likes: ["yarn", "rose"], lines: ["Hi"])],
        offers: [Offer("hug", "Hug", "", for: "hug", gives: Reward(energy: 5), perDay: 1)],
        start: cells, balance: b, runGifts: LootTable([(.give(.coins, 3), 1)]), boxes: LootTable([(.thing("?good.2"), 1)]), post: [Reward(coins: 1), Reward(coins: 2)],
        kitchen: Kitchen(vessels: [["yarn.2"], ["yarn.3", "yarn.4"]], tastes: [["rose.1"], ["rose.2"]], table: "rug", bag: "shopping.1", pause: 2, sunshine: 5, sunshineForNew: 8)
    )
}

func game(_ start: [StartCell], knows tricks: [Trick] = [], at now: Date = t0, tune: (inout Balance) -> Void = { _ in }) -> Engine {
    let book = book(start, teaches: tricks, tune: tune), fresh = Engine(book: book, seed: 1, now: now)
    guard !tricks.isEmpty else { return fresh }
    var state = fresh.state
    state.placed = tricks.indices.map { ProjectID("lesson\($0)") }
    return Engine(book: book, state: state)
}

extension Engine {
    func count(_ id: ItemID) -> Int { spots(holding: id).count }
}
