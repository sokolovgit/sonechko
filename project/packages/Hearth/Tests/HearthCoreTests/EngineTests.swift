import Foundation
import HearthCore
import Testing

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

    @Test func pairsCountEveryPieceOnceAndPutWantedOnesFirst() {
        let g = game([.item("bag.1"), .item("bag.1"), .item("yarn.1"), .wrapped("yarn.1"), .item("yarn.1"), .item("yarn.1"), .item("yarn.4"), .item("yarn.4"), .wrapped("yarn.2"), .covered("yarn.2")])
        let pairs = g.pairs.map { [$0.from, $0.to] }
        #expect(pairs == [[2, 3], [4, 5], [0, 1]], "wool is wanted, wrapped things come first, tops and lonely ones don't count")
    }

    @Test func jokerRaisesAnyItem() {
        var g = game([.item("joker.1"), .item("yarn.2")])
        g.perform(.use(from: 0, on: 1), at: t0)
        #expect(g.piece(at: 1)?.item == "yarn.3")
        #expect(g.piece(at: 0) == nil)
    }
}

/// Levels that are drawn and named before the game leads to them.
@Suite struct LevelsToCome {
    private func today(_ start: [StartCell], tune: (inout Balance) -> Void = { _ in }) -> Engine { Engine(book: book(start, yarnTop: 3, tune: tune), seed: 1, now: t0) }

    @Test func nothingGrowsIntoThem() {
        var g = today([.item("yarn.3"), .item("yarn.3"), .item("joker.1"), .item("yarn.2"), .item("yarn.2")])
        #expect(g.book["yarn.4"].name == "Jumper")
        #expect(!g.canMerge(0, 1) && !g.canUse(2, on: 0))
        g.perform(.merge(from: 3, to: 4), at: t0)
        #expect(g.piece(at: 4)?.item == "yarn.3")
    }

    @Test func nobodyAsksForThemSellsThemOrGivesThemAway() {
        var g = today([.item("bag.3"), .item("yarn.3")]) {
            $0.startCoins = 1_000_000
            $0.wishBase = 5000
            $0.wishMax = 5000
            $0.levelRewards = [Reward(items: ["?plain.4"])]
        }
        for i in 0..<40 {
            #expect(g.state.wishes.flatMap(\.needs).allSatisfy { g.book[$0].tier <= 3 })
            #expect(g.state.market.allSatisfy { g.book[$0.item].tier < 3 })
            g.perform(.swapWish(g.state.wishes[i % g.state.wishes.count].id), at: t0 + Double(i) * g.book.balance.marketEvery)
        }
        g.perform(.giveProject("rug"), at: t0)
        #expect(g.state.doorstep.map(\.item) == ["yarn.3"])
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

@Suite struct Undoing {
    @Test func aMergeComesApartAgain() {
        var g = game([.item("yarn.3"), .item("yarn.3"), .covered("yarn.1")]) { $0.starMinTier = 4 }
        let before = g.state
        g.perform(.merge(from: 0, to: 1), at: t0)
        #expect(g.state.cells[2].cover == .wrapped)
        #expect(g.perform(.undo, at: t0) == [.undone])
        #expect(g.state == before)
        #expect(!g.canUndo)
    }

    @Test func aTapGivesBackTheEnergyButNotAnotherRoll() {
        var g = game([.item("bag.4"), .item("yarn.1")])
        g.perform(.tap(0), at: t0)
        let first = g.state
        g.perform(.undo, at: t0 + 1)
        #expect(g.state.energy == 100 && g.state.stats.taps == 0)
        g.perform(.tap(0), at: t0)
        #expect(g.state.cells == first.cells)
    }

    @Test func salesStorageAndBoostersComeBackToo() {
        var g = game([.item("yarn.4"), .item("yarn.3"), .item("joker.1"), .item("yarn.2")])
        let before = g.state
        g.perform(.sell(0), at: t0)
        g.perform(.stow(1, slot: nil), at: t0)
        g.perform(.use(from: 2, on: 3), at: t0)
        for _ in 0..<3 { g.perform(.undo, at: t0) }
        #expect(g.state == before)
    }

    @Test func tenStepsAtMost() {
        var g = game([.item("yarn.4")])
        for i in 0..<12 { g.perform(.move(from: i % 2, to: 1 - i % 2), at: t0) }
        #expect(g.undoSteps == 10)
        for _ in 0..<10 { g.perform(.undo, at: t0) }
        #expect(g.perform(.undo, at: t0) == [.refused(.notPossible, at: nil)])
    }

    @Test func whatWasGivenAwayStaysGiven() {
        var g = game([.item("yarn.3"), .item("yarn.4")])
        g.perform(.move(from: 1, to: 2), at: t0)
        g.perform(.giveProject("rug"), at: t0)
        #expect(!g.canUndo)
    }

    @Test func refusedMovesAndPassingTimeTakeNoStep() {
        var g = game([.item("yarn.1"), .item("yarn.2"), .item("bag.3")])
        g.perform(.tap(2), at: t0)
        g.perform(.merge(from: 0, to: 1), at: t0 + 1)
        g.perform(.tick, at: t0 + 2)
        #expect(g.undoSteps == 1)
        let every = g.book.balance.energyEvery
        g.perform(.undo, at: t0 + every + 3)
        #expect(g.state.energy == 100)
        g.perform(.tap(2), at: t0 + every + 3)
        #expect(g.state.energy == 99)
    }

    @Test func aLookAtTheHouseKeepsTheStepsButALuckyMinuteDoesNot() {
        var g = game([.item("yarn.1")])
        g.perform(.move(from: 0, to: 2), at: t0)
        g.perform(.pauseLucky, at: t0 + 1)
        g.perform(.resumeLucky, at: t0 + 2)
        #expect(g.undoSteps == 1)
        g.perform(.catchLadybug, at: t0 + 3)
        #expect(!g.canUndo)
    }

    @Test func leavingForgetsTheSteps() {
        var g = game([.item("yarn.1")])
        g.perform(.move(from: 0, to: 1), at: t0)
        g.forget()
        #expect(!g.canUndo)
    }
}

@Suite struct Bubbles {
    private func floating() -> Engine {
        var g = game([.item("yarn.3"), .item("yarn.3")]) { $0.bubbleChance = 1; $0.bubbleMinTier = 4; $0.startCoins = 500 }
        // The top of a chain doesn't merge on, but it still floats up as a copy.
        g.perform(.merge(from: 0, to: 1), at: t0)
        return g
    }
    private func bubble(_ g: Engine) -> Spot? { g.state.cells.firstIndex { $0.piece?.isBubble == true } }

    @Test func keepingOneCostsCoins() throws {
        var g = floating()
        let spot = try #require(bubble(g)), price = g.bubblePrice("yarn.4")
        #expect(g.perform(.keepBubble(spot), at: t0) == [.bubbleKept(spot)])
        #expect(g.state.coins == 500 - price)
        #expect(g.spots(holding: "yarn.4").count == 2)
    }

    @Test func poppingOnePaysALittle() throws {
        var g = floating()
        let spot = try #require(bubble(g)), worth = g.popWorth("yarn.4")
        #expect(worth > 0 && worth < g.bubblePrice("yarn.4"))
        #expect(g.perform(.popBubble(spot), at: t0) == [.bubblePopped(spot), .collected(.coins, worth, from: spot)])
        #expect(g.state.coins == 500 + worth && g.isFree(spot))
        g.perform(.undo, at: t0)
        #expect(bubble(g) == spot && g.state.coins == 500)
    }

    @Test func oneThatNobodyTouchesPaysTheSameAndLeavesNothingBehind() throws {
        var g = floating()
        let spot = try #require(bubble(g))
        g.perform(.tick, at: t0 + g.book.balance.bubbleLife + 1)
        #expect(g.isFree(spot) && g.state.coins == 500 + g.popWorth("yarn.4"))
    }
}
