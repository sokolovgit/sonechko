import Foundation
@testable import HearthCore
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
        let g = game([.item("yarn.1"), .item("yarn.2"), .item("yarn.5"), .item("yarn.5"), .item("bag.3"), .item("bag.3"), .item("bag.2"), .item("bag.2")])
        #expect(!g.canMerge(0, 1))
        #expect(!g.canMerge(2, 3))
        #expect(!g.canMerge(0, 0))
        #expect(!g.canMerge(4, 5), "producers grow, they don't merge")
        #expect(!g.canMerge(6, 7), "two large pieces don't make a second producer")
    }

    @Test func mergingNextToBoxesOpensThem() {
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
        let g = game([.item("bag.1"), .item("bag.1"), .item("yarn.1"), .wrapped("yarn.1"), .item("yarn.1"), .item("yarn.1"), .item("yarn.5"), .item("yarn.5"), .wrapped("yarn.2"), .covered("yarn.2")])
        #expect(g.pairs.map { [$0.from, $0.to] } == [[2, 3], [4, 5], [0, 1]], "yarn is wanted, wrapped things come first, tops and lonely ones don't count")
    }

    @Test func goodMergesAndLongRunsPayStraightIntoTheCounters() {
        var g = game([.item("yarn.1"), .item("yarn.1"), .item("yarn.2"), .item("yarn.3")]) { $0.starMinTier = 4; $0.runGiftAt = 2; $0.levels = [99] }
        g.perform(.merge(from: 0, to: 1), at: t0)
        let coins = g.state.coins, log = g.perform(.merge(from: 1, to: 2), at: t0 + 1)
        #expect(log.contains(.earned(.coins, 3, from: 2)))
        #expect(g.state.coins == coins + 3)
        #expect(g.perform(.merge(from: 2, to: 3), at: t0 + 2).contains(.earned(.xp, 3, from: 3)))
        #expect(g.freeSpots.count == 11)
    }
}

@Suite struct Producers {
    @Test func aTapCostsOneSunshineAndAProducerNeverRests() {
        var g = game([.item("bag.3")]) { $0.energyCap = 11 }
        for _ in 0..<11 { g.perform(.tap(0), at: t0) }
        #expect(g.state.energy == 0 && g.state.stats.taps == 11)
    }

    @Test func itGivesWhatSomebodyIsMissing() {
        var b = Balance()
        (b.rows, b.columns, b.rowsByChapter, b.bubbleChance) = (3, 4, [3], 0)
        let both = Rulebook(
            chains: [Chain("yarn", "Yarn", [.init("Fluff"), .init("Ball"), .init("Scarf")]), Chain("rose", "Roses", [.init("Petal"), .init("Daisy"), .init("Posy")]),
                     Chain("bag", "Bag", [.init("Bag", "", .producer(Workshop(makes: ["yarn", "rose"], odds: [1], growsAt: 0)))])],
            chapters: [Chapter("a", "A", reward: Reward(), parts: [Part(["yarn", "rose"], [Project("vase", "Vase", by: "x", needs: ["rose.3"], reward: Reward())])])],
            tastes: [], start: [.item("bag.1")] + Array(repeating: .empty, count: 11), balance: b, runGifts: LootTable([(.give(.coins, 1), 1)])
        )
        var g = Engine(book: both, seed: 3, now: t0)
        for _ in 0..<8 { g.perform(.tap(0), at: t0) }
        #expect(g.count("rose.1") == 8)
        g.state.placed = ["vase"]
        g.state.cells = g.state.cells.enumerated().map { $0.offset == 0 ? $0.element : CellState(cover: .open) }
        for _ in 0..<11 { g.perform(.tap(0), at: t0) }
        #expect(g.count("rose.1") > 1 && g.count("yarn.1") > 1, "nobody is missing anything, so both come")
    }

    @Test func piecesMakeAProducerGrowAndTheFirstTapsAreFree() {
        var g = game([.item("bag.3"), .item("bag.1"), .item("bag.1"), .item("bag.2"), .item("can.1")])
        #expect(g.perform(.use(from: 1, on: 0), at: t0) == [.fed(0, from: 1, progress: 1, needed: 2)])
        g.perform(.use(from: 2, on: 0), at: t0)
        #expect(g.piece(at: 0)?.item == "bag.4")
        g.perform(.tap(0), at: t0)
        #expect(g.state.energy == 150 && g.count("yarn.2") == 1)
        g.perform(.use(from: 3, on: 0), at: t0)
        #expect(g.piece(at: 0)?.item == "bag.5")
        #expect(!g.canUse(4, on: 0, at: t0), "a piece of another producer")
    }

    @Test func noRoomAndNoSunshineAreRefused() {
        var full = game([.item("bag.3")] + Array(repeating: .item("yarn.5"), count: 11))
        #expect(full.perform(.tap(0), at: t0) == [.refused(.noRoom, at: 0)])
        var empty = game([.item("bag.3")]) { $0.energyCap = 0 }
        #expect(empty.perform(.tap(0), at: t0) == [.refused(.noEnergy, at: 0)])
    }

    @Test func doubleCostsTwoAndGivesOneLevelMore() {
        var g = game([.item("bag.3")]) { $0.doubleFrom = 1; $0.energyCap = 3 }
        g.perform(.setDouble(true), at: t0)
        g.perform(.tap(0), at: t0)
        #expect(g.state.energy == 1 && g.count("yarn.2") == 1)
        #expect(!g.state.isDouble, "it switches itself off when the jar is nearly empty")
    }

    @Test func freeTapsAreFreeAndOneLevelBetter() {
        var g = game([.item("bag.3")]) { $0.freeTaps = 3 }
        g.state.ladybugWaiting = true
        #expect(g.perform(.catchLadybug, at: t0).contains(.freeTapsStarted(3)))
        for _ in 0..<2 { g.perform(.tap(0), at: t0) }
        #expect(g.perform(.tap(0), at: t0).contains(.freeTapsEnded))
        #expect(g.state.energy == 150 && g.count("yarn.2") == 3)
    }

    @Test func aPieceIsForAProducerThatIsOutAndTheyTakeTurns() {
        var g = game([.item("bag.3"), .item("can.3")])
        let four = (0..<4).map { _ in g.make("?part.1").item }
        #expect(Set(four[0...1]) == ["bag.1", "can.1"] && Set(four[2...3]) == ["bag.1", "can.1"])
    }
}

@Suite struct Warm {
    private func warmth(_ g: Engine, _ spot: Spot) -> Int { g.warmth(at: spot) }

    @Test func aMergeWarmsWhatLiesBesideItByTheLevelItMakes() {
        var g = game([.item("box.1"), .item("yarn.2"), .item("yarn.2"), .empty, .item("box.1")])
        let log = g.perform(.merge(from: 2, to: 1), at: t0)
        #expect(log.contains(.warmed(0, total: 3, ring: 8, from: 1)))
        #expect(warmth(g, 0) == 3)
        #expect(warmth(g, 4) == 0, "diagonal cells stay cold")
        #expect(g.perform(.tap(0), at: t0) == [.refused(.stillClosed, at: 0)])
    }

    @Test func aWarmParcelOpensAndGivesItsThings() {
        var g = game([.item("box.1"), .item("yarn.4"), .item("yarn.4"), .empty, .empty, .item("yarn.2"), .item("yarn.2")])
        g.perform(.merge(from: 2, to: 1), at: t0)
        g.perform(.tick, at: t0 + 130)
        #expect(warmth(g, 0) == 7, "rings also fill by one a minute")
        g.state.cells[4].piece = g.state.cells[5].piece
        g.state.cells[5].piece = nil
        #expect(g.perform(.merge(from: 6, to: 4), at: t0 + 131).contains(.parcelOpened(0)))
        g.perform(.tap(0), at: t0 + 131)
        g.perform(.tap(0), at: t0 + 131)
        #expect(g.count("yarn.1") == 2 && g.count("box.1") == 0)
    }

    @Test func aWarmProducerGivesAFewFreeTapsAndWarmsItsNeighbours() {
        var g = game([.item("bag.3"), .item("yarn.4"), .item("yarn.4"), .empty, .item("box.1")]) { $0.producerRing = 5 }
        let log = g.perform(.merge(from: 2, to: 1), at: t0)
        #expect(log.contains(.warmedUp(0)))
        #expect(warmth(g, 4) == 3 && warmth(g, 0) == 0)
        for _ in 0..<4 { g.perform(.tap(0), at: t0) }
        #expect(g.state.energy == 149)
    }

    @Test func freeTapsDontPileUpOverNight() {
        var g = game([.item("bag.3")])
        for hour in 1...12 { g.perform(.tick, at: t0 + Double(hour) * 3600) }
        #expect(g.piece(at: 0)?.free == 10 && g.ring(at: 0, t0) == nil)
    }

    @Test func lampsPassWarmthOnButNotToEachOther() {
        let lamps: [Trick] = [.passesOn("rose", from: 2)]
        var g = game([.item("yarn.2"), .item("rose.3"), .item("box.1"), .item("yarn.2"), .empty, .item("rose.3"), .item("box.1")], knows: lamps)
        g.perform(.merge(from: 3, to: 0), at: t0)
        #expect(warmth(g, 2) == 3)
        #expect(warmth(g, 6) == 0, "a lamp doesn't light another lamp")
    }

    @Test func theSunDoublesAndMovesAndLampsReachFurtherAfterDark() throws {
        let tricks: [Trick] = [.sunnyColumn, .passesOn("rose", from: 2)]
        var day = game([.item("box.1"), .item("yarn.1"), .item("yarn.1")], knows: tricks, at: noon)
        let sun = try #require(day.sunnyColumn(at: noon))
        #expect(sun == 1)
        #expect(day.sunnyColumn(at: noon + 4 * 3600) == 3)
        day.perform(.merge(from: 2, to: 1), at: noon)
        #expect(warmth(day, 0) == 4)
        var night = game([.item("yarn.2"), .item("rose.3"), .item("yarn.2"), .empty, .empty, .empty, .item("box.1")], knows: tricks)
        #expect(night.sunnyColumn(at: t0) == nil)
        night.perform(.merge(from: 2, to: 0), at: t0)
        #expect(warmth(night, 6) == 3)
    }

    @Test func boxesOfLaterRoomsNeedWarmthToo() {
        var g = game([.covered("yarn.2"), .empty, .empty, .empty, .item("yarn.2"), .item("yarn.2")]) { $0.rowsByChapter = [2, 3]; $0.boxRings = [0, 6] }
        #expect(g.state.cells[0].cover == .shut)
        g.perform(.merge(from: 5, to: 4), at: t0)
        #expect(g.state.cells[0].cover == .shut, "the room isn't there yet")
        g.state.cells[0].cover = .covered
        g.state.cells[4].piece = g.make("yarn.2")
        g.state.cells[5].piece = g.make("yarn.2")
        g.perform(.merge(from: 5, to: 4), at: t0)
        #expect(g.state.cells[0].cover == .covered && g.warmth(at: 0) == 3)
        g.state.cells[5].piece = g.make("yarn.3")
        g.perform(.merge(from: 5, to: 4), at: t0)
        #expect(g.state.cells[0].cover == .wrapped)
    }

    @Test func thingsRiseBesideTheirProducerAndGrowInTheLight() {
        var bread = game([.item("bag.3"), .item("yarn.2")], knows: [.rises("yarn", beside: "bag")])
        #expect(bread.ring(at: 1, t0) == 10)
        #expect(bread.perform(.tick, at: t0 + 601).contains { if case .rose(1, let p) = $0 { p.item == "yarn.3" } else { false } })
        bread.perform(.move(from: 1, to: 7), at: t0 + 601)
        #expect(bread.ring(at: 7, t0 + 601) == nil)
        let plant = game([.item("yarn.1"), .item("yarn.1")], knows: [.sunnyColumn, .growsInLight("yarn")], at: noon)
        #expect(plant.ring(at: 0, noon) == nil && plant.ring(at: 1, noon) == 5)
    }

    @Test func theCatNapsAndLeavesATwin() {
        var g = game([.item("rose.4"), .empty, .item("yarn.3"), .empty, .empty, .empty, .empty, .empty, .item("yarn.1"), .item("yarn.1")], knows: [.catNap("rose", from: 3)])
        #expect(g.perform(.tick, at: t0 + 12 * 60 + 1).contains(.napStarted(0)))
        #expect(!g.isLoose(0), "nobody moves a sleeping cat")
        g.state.nap!.mergesLeft = 1
        let log = g.perform(.merge(from: 9, to: 8), at: t0 + 800)
        #expect(log.contains(.napEnded(0)))
        #expect(g.count("yarn.3") == 2 || g.state.cells.contains { $0.piece.map { g.book[$0.item].isPart } ?? false })
        #expect(g.ring(at: 0, t0 + 800) == nil, "and doesn't come back at once")
    }

    @Test func woolWarmsWhateverItIsDroppedOn() {
        var g = game([.item("yarn.2"), .item("box.1"), .item("rose.1")], knows: [.fuel("yarn")])
        #expect(g.canUse(0, on: 1, at: t0) && !g.canUse(0, on: 2, at: t0))
        #expect(g.perform(.use(from: 0, on: 1), at: t0).contains(.parcelOpened(1)))
        #expect(g.piece(at: 0) == nil)
    }

    @Test func theClockStrikesForEverybody() {
        var g = game([.item("rose.5"), .empty, .item("box.1"), .empty, .empty, .empty, .empty, .item("box.1")], knows: [.strikes("rose.5")])
        g.state.cells[0].piece!.warmth = 25
        #expect(g.perform(.tick, at: t0).contains(.clockStruck(0)))
        #expect(g.piece(at: 2)!.isOpen && g.piece(at: 7)!.isOpen)
    }

    @Test func aButterflyRaisesANeighbour() {
        var g = game([.item("rose.4"), .item("yarn.3"), .empty, .empty, .item("yarn.2")], knows: [.butterflies("rose", from: 4)])
        g.state.cells[0].piece!.warmth = 30
        g.perform(.tick, at: t0)
        #expect(g.piece(at: 1)?.item == "yarn.4" && g.piece(at: 4)?.item == "yarn.2")
    }

    @Test func theTrainMergesItsRowOneLevelHigher() {
        var g = game([.item("rose.2"), .item("yarn.1"), .item("yarn.1"), .item("yarn.2"), .item("yarn.1")], knows: [.train("rose.2", becomes: "rose.1")])
        g.perform(.tap(0), at: t0)
        #expect(g.piece(at: 2)?.item == "yarn.3" && g.piece(at: 1) == nil && g.piece(at: 3)?.item == "yarn.2" && g.piece(at: 4)?.item == "yarn.1")
        #expect(g.piece(at: 0)?.item == "rose.1")
    }
}

@Suite struct Story {
    @Test func sunshineComesBackWithTimeUpToTheCap() {
        var g = game([.item("bag.3")])
        g.perform(.tap(0), at: t0)
        g.perform(.tap(0), at: t0)
        g.perform(.tick, at: t0 + 61)
        #expect(g.state.energy == 149)
        g.perform(.tick, at: t0 + 86400)
        #expect(g.state.energy == 150)
    }

    @Test func finishingAPartBringsTheNextOneAndTheChapter() {
        var g = game([.item("yarn.3"), .item("bag.3"), .item("rose.2")])
        let log = g.perform(.giveProject("rug"), at: t0)
        #expect(g.isPlaced("rug"))
        #expect(log.contains(.partStarted(chapter: 0, part: 1)))
        #expect(g.count("can.3") == 1, "its producer comes to the house")
        #expect(g.openProjects.map(\.id) == ["vase"])
        #expect(g.state.level == 2 && g.state.doorstep.map(\.item) == ["box.1"])
        #expect(g.perform(.giveProject("vase"), at: t0).contains(.chapterFinished(0)))
        #expect(g.chapterDone && !g.storyDone)
    }

    @Test func familiesThatAreNotNeededRestAndComeBackWithTheirThings() {
        var g = game([.item("yarn.3"), .item("bag.3"), .item("yarn.1"), .item("bag.1"), .item("rose.2")])
        g.perform(.giveProject("rug"), at: t0)
        g.perform(.giveProject("vase"), at: t0)
        let log = g.perform(.startNextChapter, at: t0)
        #expect(log.contains(.recast(resting: ["bag"], back: [])))
        #expect(g.count("bag.3") == 0 && g.count("yarn.1") == 0 && g.count("bag.1") == 0 && g.count("can.3") == 1)
        #expect(g.state.wishes.allSatisfy { $0.needs.allSatisfy { g.book[$0].chain == "rose" } })
        g.perform(.setFavourites(["yarn"]), at: t0)
        #expect(g.count("bag.3") == 1 && g.count("yarn.1") == 1 && g.count("bag.1") == 1)
        #expect(g.state.baskets.isEmpty && g.state.shelf.isEmpty)
    }

    @Test func wishesAskOnlyForFamiliesInPlayAndNeverTwiceForTheSame() {
        for seed in 0..<40 as Range<UInt64> {
            let g = Engine(book: book([.item("bag.3")]), seed: seed, now: t0), needs = g.state.wishes.flatMap(\.needs)
            #expect(g.state.wishes.count == 2 && Set(needs).count == needs.count)
            #expect(needs.allSatisfy { g.book[$0].chain == "yarn" && g.book[$0].tier > 1 })
        }
    }

    @Test func theBigWishWearsARibbonAndTheSmallOnesDoNot() {
        var g = game([.item("bag.3")])
        #expect(g.state.wishes[0].ribbon == nil && g.state.wishes[1].ribbon == .thing("bag.1"))
        for need in g.state.wishes[1].needs { g.state.cells[g.freeSpots[0]].piece = g.make(need) }
        g.perform(.giveWish(g.state.wishes[1].id), at: t0)
        #expect(g.state.doorstep.contains { $0.item == "bag.1" })
        #expect(g.state.wishes[1].ribbon == .booster(.joker))
    }

    @Test func offersAreLimitedPerDayAndRemembered() {
        var g = game([])
        g.perform(.buyOffer("hug"), at: t0)
        #expect(g.perform(.buyOffer("hug"), at: t0 + 1) == [.refused(.soldOut, at: nil)])
        g.perform(.buyOffer("hug"), at: t0 + 2 * 86400)
        #expect(g.state.promises["hug"] == 2)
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

    @Test func theRoadOfLevelsHasNoEnd() {
        var g = game([])
        g.earn(.xp, 10 + 20 + 20 + 20)
        #expect(g.state.level == 5 && g.state.xp == 0)
    }
}

@Suite struct Supper {
    @Test func itNeedsTheTableAndTwoThingsAndThenAPause() {
        var g = game([.item("yarn.4"), .item("rose.2"), .item("yarn.3"), .item("yarn.1"), .item("yarn.1"), .item("yarn.1"), .item("yarn.1"), .item("rose.1")]) { $0.energyCap = 10 }
        #expect(g.perform(.serve(vessel: 0, taste: 1), at: t0) == [.refused(.notPossible, at: 1)])
        g.perform(.giveProject("rug"), at: t0)
        #expect(g.dish("rose.1", "yarn.2") == nil, "first the vessel")
        #expect(g.perform(.serve(vessel: 0, taste: 1), at: t0) == [.served(dish: 3, isNew: true, from: [0, 1]), .earned(.energy, 12, from: 0)])
        #expect(!g.canServe)
        g.perform(.merge(from: 3, to: 4), at: t0)
        #expect(g.perform(.merge(from: 5, to: 6), at: t0).contains(.supperReady))
        #expect(g.perform(.serve(vessel: 4, taste: 7), at: t0).first == .served(dish: 0, isNew: true, from: [4, 7]))
    }
}

@Suite struct Patterns {
    @Test func aPatternGivesItsPiecesAndLeavesItsPaper() {
        var g = game([.item("paper.1"), .item("yarn.1"), .item("yarn.1")])
        g.perform(.merge(from: 2, to: 1), at: t0)
        g.perform(.tap(0), at: t0)
        g.perform(.tap(0), at: t0)
        #expect(g.count("sleeve.1") == 2 && g.piece(at: 0)?.item == "scrap.1")
    }

    @Test func itsPiecesNeverGoToRest() {
        var g = game([.item("sleeve.1"), .item("scrap.1"), .item("yarn.3")])
        g.perform(.giveProject("rug"), at: t0)
        #expect(g.count("sleeve.1") == 1 && g.count("scrap.1") == 1)
    }

    @Test func patternsNeedRoomForTheirLastPieceToo() {
        var g = game([.item("paper.1")] + Array(repeating: .item("yarn.5"), count: 10))
        g.state.cells[0].piece!.isOpen = true
        g.perform(.tap(0), at: t0)
        #expect(g.perform(.tap(0), at: t0) == [.refused(.noRoom, at: 0)])
    }
}

@Suite struct CatchingUp {
    @Test func aGameThatFitsStaysAsItWas() {
        var g = game([.item("yarn.3"), .item("bag.3"), .item("rose.2"), .covered("yarn.2"), .item("bag.1")])
        g.perform(.giveProject("rug"), at: t0)
        let before = g.state
        g.catchUp()
        #expect(g.state == before)
    }

    @Test func missingProducersComeAndTheRightPartIsFound() {
        var g = game([.item("yarn.3"), .item("bag.3")])
        g.state.placed = ["rug", "gone"]
        g.state.part = 0
        g.catchUp()
        #expect(g.state.part == 1 && g.state.placed == ["rug"] && g.count("can.3") == 1)
    }

    @Test func boxesWithPresentsOpenAtOnce() {
        var g = game([.item("yarn.1"), .item("yarn.1"), .covered("box.1"), .empty, .empty, .covered("yarn.2")])
        g.perform(.merge(from: 0, to: 1), at: t0)
        #expect(g.count("box.1") == 1 && g.state.cells[5].cover == .wrapped)
    }
}

@Suite struct Belt {
    private func game(with booster: Booster, _ start: [StartCell]) -> Engine {
        var g = HearthCoreTests.game(start)
        g.state.belt[booster] = 1
        return g
    }

    @Test func theRainbowThreadRaisesAndTheScissorsCut() {
        var g = game(with: .joker, [.item("yarn.2")])
        g.perform(.useBooster(.joker, on: 0), at: t0)
        #expect(g.piece(at: 0)?.item == "yarn.3" && g.state.belt.isEmpty)
        g.state.belt[.scissors] = 1
        g.perform(.useBooster(.scissors, on: 0), at: t0)
        #expect(g.count("yarn.2") == 2)
        #expect(g.perform(.useBooster(.scissors, on: 0), at: t0) == [.refused(.notPossible, at: 0)])
    }

    @Test func helpingPawsMergeSmallThingsFirstAndLeaveWhatSomebodyWaitsFor() {
        var g = game(with: .paws, [.item("yarn.3"), .item("yarn.3"), .item("yarn.1"), .item("yarn.1"), .item("bag.1"), .item("bag.1")])
        g.state.wishes = []
        let before = g.state
        g.perform(.useBooster(.paws, on: nil), at: t0)
        g.perform(.pawsStep, at: t0)
        #expect(g.count("yarn.2") == 1 && g.count("yarn.3") == 2)
        #expect(g.perform(.pawsStep, at: t0).contains(.pawsStopped), "the rug needs a Scarf, and pieces aren't the cat's business")
        g.perform(.undo, at: t0)
        #expect(g.state == before, "one step takes back the whole walk")
    }
}

@Suite struct Undoing {
    @Test func aMergeComesApartAgain() {
        var g = game([.item("yarn.3"), .item("yarn.3"), .covered("yarn.1"), .empty, .item("box.1")]) { $0.starMinTier = 4; $0.levels = [99] }
        let before = g.state
        g.perform(.merge(from: 0, to: 1), at: t0)
        #expect(g.state.cells[2].cover == .wrapped)
        #expect(g.perform(.undo, at: t0) == [.undone])
        #expect(g.state == before)
        #expect(!g.canUndo)
    }

    @Test func aTapGivesBackTheSunshineButNotAnotherRoll() {
        var g = game([.item("bag.3"), .item("yarn.1")])
        g.perform(.tap(0), at: t0)
        let first = g.state
        g.perform(.undo, at: t0 + 1)
        #expect(g.state.energy == 150 && g.state.stats.taps == 0)
        g.perform(.tap(0), at: t0)
        #expect(g.state.cells == first.cells)
    }

    @Test func tenStepsAtMostAndMovingHomeDoesNotCount() {
        var g = game([.item("yarn.4")])
        for i in 0..<12 { g.perform(.move(from: i % 2, to: 1 - i % 2), at: t0) }
        g.perform(.tick, at: t0 + 2)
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

    @Test func refusedMovesTakeNoStep() {
        var g = game([.item("yarn.1"), .item("yarn.2"), .item("bag.3")])
        g.perform(.tap(2), at: t0)
        g.perform(.merge(from: 0, to: 1), at: t0 + 1)
        #expect(g.undoSteps == 1)
        g.forget()
        #expect(!g.canUndo)
    }
}

@Suite struct Bubbles {
    private func floating() -> Engine {
        var g = game([.item("yarn.3"), .item("yarn.3"), .item("yarn.1"), .item("yarn.1")]) { $0.bubbleChance = 1; $0.bubbleMinTier = 4; $0.startCoins = 500; $0.bubbleLife = 1 }
        g.perform(.merge(from: 0, to: 1), at: t0)
        return g
    }
    private func bubble(_ g: Engine) -> Spot? { g.state.cells.firstIndex { $0.piece?.isBubble == true } }

    @Test func keepingOneCostsCoins() throws {
        var g = floating()
        let spot = try #require(bubble(g)), coins = g.state.coins
        #expect(g.perform(.keepBubble(spot), at: t0) == [.bubbleKept(spot)])
        #expect(g.state.coins == coins - g.bubblePrice("yarn.4") && g.count("yarn.4") == 2)
    }

    @Test func poppingOnePaysALittle() throws {
        var g = floating()
        let spot = try #require(bubble(g)), worth = g.popWorth("yarn.4"), coins = g.state.coins
        #expect(worth > 0 && worth < g.bubblePrice("yarn.4"))
        #expect(g.perform(.popBubble(spot), at: t0) == [.bubblePopped(spot), .earned(.coins, worth, from: spot)])
        g.perform(.undo, at: t0)
        #expect(bubble(g) == spot && g.state.coins == coins)
    }

    @Test func oneThatNobodyTouchesDriftsOffAfterAWhileAndPaysTheSame() throws {
        var g = floating()
        let spot = try #require(bubble(g))
        g.perform(.tick, at: t0 + 3600)
        #expect(bubble(g) == spot, "it waits for merges, not for time")
        #expect(g.perform(.merge(from: 2, to: 3), at: t0 + 3600).contains(.earned(.coins, g.popWorth("yarn.4"), from: spot)))
        #expect(g.isFree(spot))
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
        var g = game([.item("bag.3"), .covered("yarn.2"), .wrapped("yarn.1"), .item("box.1"), .item("yarn.3")])
        g.state.belt = [.joker: 2, .paws: 1]
        g.perform(.tap(0), at: t0)
        g.perform(.giveProject("rug"), at: t0)
        g.perform(.tick, at: t0 + 130)
        let data = try JSONEncoder().encode(g.state)
        #expect(try JSONDecoder().decode(GameState.self, from: data) == g.state)
    }
}
