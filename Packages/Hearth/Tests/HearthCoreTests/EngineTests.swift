import Foundation
import HearthCore
import Testing

private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

/// A tiny game: one chain, one producer family, a parcel, a joker, coins.
private func book(_ start: [StartCell], tune: (inout Balance) -> Void = { _ in }) -> Rulebook {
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
            Chain("yarn", "Yarn", [.init("Fluff"), .init("Ball"), .init("Scarf"), .init("Jumper")]),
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

private func game(_ start: [StartCell], tune: (inout Balance) -> Void = { _ in }) -> Engine { Engine(book: book(start, tune: tune), seed: 1, now: t0) }

@Suite struct Merging {
    @Test func twoOfAKindBecomeTheNext() {
        var g = game([.item("yarn.1"), .item("yarn.1")])
        g.perform(.merge(from: 0, to: 1), at: t0)
        #expect(g.piece(at: 0) == nil)
        #expect(g.piece(at: 1)?.item == "yarn.2")
        #expect(g.state.seen.contains("yarn.2"))
    }

    @Test func differentOrFinishedItemsDoNotMerge() {
        let g = game([.item("yarn.1"), .item("yarn.2"), .item("yarn.4"), .item("yarn.4")])
        #expect(!g.canMerge(0, 1))
        #expect(!g.canMerge(2, 3))
        #expect(!g.canMerge(0, 0))
    }

    @Test func mergingNextToHiddenCellsOpensThem() {
        var g = game([.item("yarn.1"), .item("yarn.1"), .covered("yarn.3"), .empty, .empty, .covered(nil)])
        let log = g.perform(.merge(from: 0, to: 1), at: t0)
        #expect(log.contains(.uncovered(2)) && log.contains(.uncovered(5)))
        #expect(g.state.cells[2].cover == .wrapped)
        #expect(g.isFree(5))
        #expect(g.piece(at: 2) == nil, "a wrapped item can't be picked up")
    }

    @Test func aMatchFreesAWrappedItem() {
        var g = game([.item("yarn.2"), .wrapped("yarn.2")])
        #expect(!g.canMerge(1, 0))
        let log = g.perform(.merge(from: 0, to: 1), at: t0)
        #expect(log.contains(.unwrapped(1)))
        #expect(g.piece(at: 1)?.item == "yarn.3")
    }

    @Test func quickMergesBuildARunAndSlowOnesDoNot() {
        var g = game([.item("yarn.1"), .item("yarn.1"), .item("yarn.2"), .item("yarn.3")])
        func run(_ log: [Happening]) -> Int? { log.compactMap { if case let .merged(_, _, _, run, _) = $0 { run } else { nil } }.first }
        #expect(run(g.perform(.merge(from: 0, to: 1), at: t0)) == 1)
        #expect(run(g.perform(.merge(from: 1, to: 2), at: t0 + 1)) == 2)
        #expect(run(g.perform(.merge(from: 2, to: 3), at: t0 + 60)) == 1)
    }

    @Test func jokerRaisesAnyItem() {
        var g = game([.item("joker.1"), .item("yarn.2")])
        g.perform(.use(from: 0, on: 1), at: t0)
        #expect(g.piece(at: 1)?.item == "yarn.3")
        #expect(g.piece(at: 0) == nil)
    }
}

@Suite struct Producers {
    @Test func tapsCostEnergyAndRunOut() {
        var g = game([.item("bag.3")])
        g.perform(.tap(0), at: t0)
        let log = g.perform(.tap(0), at: t0)
        #expect(g.state.energy == 98)
        #expect(log.contains(.producerDrained(0)))
        #expect(g.perform(.tap(0), at: t0 + 1) == [.refused(.resting, at: 0)])
        #expect(g.perform(.tick, at: t0 + 61).contains(.producerReady(0)))
    }

    @Test func partsFeedAProducerUntilItGrows() {
        var g = game([.item("bag.3"), .item("bag.2"), .item("bag.2"), .item("bag.1")])
        #expect(g.foodNeeded("bag.3") == 4)
        #expect(g.perform(.use(from: 1, on: 0), at: t0) == [.fed(0, from: 1, progress: 2, needed: 4)])
        g.perform(.use(from: 3, on: 0), at: t0)
        g.perform(.use(from: 2, on: 0), at: t0)
        #expect(g.piece(at: 0)?.item == "bag.4")
        #expect(g.piece(at: 0)?.fed == 0, "the top producer keeps no leftovers")
    }

    @Test func noRoomAndNoEnergyAreRefused() {
        var full = game([.item("bag.3")] + Array(repeating: .item("yarn.4"), count: 11))
        #expect(full.perform(.tap(0), at: t0) == [.refused(.noRoom, at: 0)])
        var empty = game([.item("bag.3")]) { $0.energyCap = 0 }
        #expect(empty.perform(.tap(0), at: t0) == [.refused(.noEnergy, at: 0)])
    }

    @Test func luckyMinuteIsFreeAndOneStepBetter() {
        var g = game([.item("bag.3")])
        g.perform(.catchLadybug, at: t0)
        for _ in 0..<4 { g.perform(.tap(0), at: t0 + 1) }
        #expect(g.state.energy == 100)
        #expect(g.spots(holding: "yarn.2").count == 4)
        #expect(g.perform(.tick, at: t0 + 61).contains(.luckyEnded))
    }

    @Test func luckyMinuteWaitsWhilePaused() {
        var g = game([.item("bag.3")])
        g.perform(.catchLadybug, at: t0)
        g.perform(.pauseLucky, at: t0 + 20)
        #expect(g.isLucky(at: t0 + 500))
        g.perform(.resumeLucky, at: t0 + 500)
        #expect(g.isLucky(at: t0 + 539) && !g.isLucky(at: t0 + 541))
    }
}

@Suite struct Progress {
    @Test func energyComesBackWithTimeUpToTheCap() {
        var g = game([.item("bag.3")])
        g.perform(.tap(0), at: t0)
        g.perform(.tap(0), at: t0)
        g.perform(.tick, at: t0 + g.book.balance.energyEvery + 1)
        #expect(g.state.energy == 99)
        g.perform(.tick, at: t0 + 86400)
        #expect(g.state.energy == 100)
    }

    @Test func parcelsUnwrapThenGiveTheirItems() {
        var g = game([.item("box.1")])
        g.perform(.tap(0), at: t0)
        #expect(g.perform(.tap(0), at: t0 + 1) == [.refused(.resting, at: 0)])
        g.perform(.tap(0), at: t0 + 11)
        g.perform(.tap(0), at: t0 + 11)
        #expect(g.spots(holding: "yarn.1").count == 2)
        #expect(g.spots(holding: "box.1").isEmpty)
    }

    @Test func finishingAProjectGivesXPLevelsAndTheChapter() {
        var g = game([.item("yarn.3")])
        let log = g.perform(.giveProject("rug"), at: t0)
        #expect(g.state.placed["rug"] == 0)
        #expect(log.contains(.chapterFinished(0)))
        #expect(g.state.level == 2 && g.state.xp == 0)
        #expect(g.state.doorstep.map(\.item) == ["box.1"])
        g.perform(.startNextChapter, at: t0)
        #expect(g.openProjects.map(\.id) == ["bed"])
        #expect(g.state.doorstep.last?.item == "bag.3")
    }

    @Test func storageHoldsThingsAndGrows() {
        var g = game([.item("yarn.3")]) { $0.freeSlots = 1 }
        g.perform(.stow(0, slot: nil), at: t0)
        #expect(g.state.storage[0]?.item == "yarn.3" && g.isFree(0))
        g.perform(.buySlot, at: t0)
        #expect(g.state.storage.count == 2 && g.state.coins == 20)
        g.perform(.unstow(slot: 0, to: 5), at: t0)
        #expect(g.piece(at: 5)?.item == "yarn.3")
    }

    @Test func sellingCanBeUndone() {
        var g = game([.item("yarn.4")])
        let before = g.state.coins
        g.perform(.sell(0), at: t0)
        #expect(g.state.coins > before)
        g.perform(.undoSell, at: t0)
        #expect(g.piece(at: 0)?.item == "yarn.4" && g.state.coins == before)
    }

    @Test func offersAreLimitedPerDayAndRemembered() {
        var g = game([])
        g.perform(.buyOffer("hug"), at: t0)
        #expect(g.perform(.buyOffer("hug"), at: t0 + 1) == [.refused(.soldOut, at: nil)])
        g.perform(.buyOffer("hug"), at: t0 + 2 * 86400)
        #expect(g.state.promises["hug"] == 2)
    }
}

@Suite struct Saving {
    @Test func theSameMovesAlwaysGiveTheSameGame() {
        func play() -> GameState {
            var g = game([.item("bag.3"), .item("yarn.1")])
            for i in 0..<40 { g.perform(.tap(0), at: t0 + Double(i) * 40) }
            return g.state
        }
        #expect(play() == play())
    }

    @Test func savesComeBackUnchanged() throws {
        var g = game([.item("bag.3"), .covered("yarn.2"), .wrapped("yarn.1")])
        g.perform(.tap(0), at: t0)
        g.perform(.giveProject("rug"), at: t0)
        let copy = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g.state))
        #expect(copy == g.state)
    }
}
