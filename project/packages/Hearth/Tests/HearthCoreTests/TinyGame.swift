import Foundation
import HearthCore

let t0 = Date(timeIntervalSince1970: 1_800_000_000)

/// A tiny game: one chain, one producer family, a parcel, a joker, coins.
func book(_ start: [StartCell], yarnTop: Int? = nil, tune: (inout Balance) -> Void = { _ in }) -> Rulebook {
    var b = Balance()
    b.rows = 3
    b.columns = 4
    b.bubbleChance = 0
    b.starMinTier = 99
    b.slotPrices = [.coins(30)]
    b.levels = [10, 20]
    b.levelRewards = [Reward(coins: 5, items: ["box.1"]), Reward()]
    tune(&b)
    let cells = start + Array(repeating: StartCell.empty, count: 12 - start.count)
    return Rulebook(
        chains: [
            Chain("yarn", "Yarn", top: yarnTop, [.init("Fluff"), .init("Ball"), .init("Scarf"), .init("Jumper")]),
            Chain("bag", "Bag", [
                .init("String"), .init("Pouch"),
                .init("Bag", "", .producer(drops: DropTable([("yarn.1", 1)]), capacity: 2, rest: 60)),
                .init("Big bag", "", .producer(drops: DropTable([("yarn.2", 1)]), capacity: 5, rest: 60)),
            ]),
            Chain("coin", "Coin", special: true, [.init("Coin", "", .currency(.coins, 3))]),
            Chain("box", "Box", special: true, [.init("Box", "", .parcel(drops: DropTable([("yarn.1", 1)]), count: 2, wait: 10))]),
            Chain("joker", "Joker", special: true, [.init("Joker", "", .booster(.joker))]),
        ],
        chapters: [
            Chapter("a", "A", arrives: [], reward: Reward(coins: 7), projects: [Project("rug", "Rug", by: "x", needs: ["yarn.3"], reward: Reward(xp: 10))]),
            Chapter("b", "B", arrives: ["bag.3"], reward: Reward(), projects: [Project("bed", "Bed", by: "x", needs: ["yarn.4"], after: [], reward: Reward())]),
        ],
        tastes: [Taste("x", from: 0, likes: ["yarn"], lines: ["Hi"])],
        offers: [Offer("hug", "Hug", "", price: .promise("hug"), gives: Reward(energy: 5), perDay: 1)],
        start: cells, balance: b, runGifts: DropTable([("coin.1", 1)]), dailyGifts: [Reward(coins: 1)]
    )
}

func game(_ start: [StartCell], tune: (inout Balance) -> Void = { _ in }) -> Engine { Engine(book: book(start, tune: tune), seed: 1, now: t0) }
