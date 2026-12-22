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
        let g = game([.item("yarn.1"), .item("yarn.2"), .item("yarn.5"), .item("yarn.5"), .item("bag.4"), .item("bag.4"), .item("bag.2"), .item("bag.2")])
        #expect(!g.canMerge(0, 1))
        #expect(!g.canMerge(2, 3))
        #expect(!g.canMerge(0, 0))
        #expect(!g.canMerge(4, 5), "producers grow, they don't merge")
        #expect(!g.canMerge(6, 7), "neither do their pieces")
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
        let g = game([.item("rose.1"), .item("rose.1"), .item("yarn.1"), .wrapped("yarn.1"), .item("yarn.1"), .item("yarn.1"), .item("yarn.5"), .item("yarn.5"), .wrapped("yarn.2"), .covered("yarn.2")])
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

@Suite struct Parcels {
    @Test func aParcelThatHasGivenSomethingAwayIsNoLongerAWholeOne() {
        var g = game([.item("parcel.1"), .item("parcel.1")])
        #expect(g.canMerge(0, 1))
        g.state.cells[0].piece?.charges -= 1
        #expect(!g.canMerge(0, 1) && !g.canMerge(1, 0))
        #expect(g.perform(.merge(from: 1, to: 0), at: t0) == [.refused(.notPossible, at: 1)])
    }
}

@Suite struct Producers {
    @Test func aTapCostsOneSunshineAndAProducerNeverRests() {
        var g = game([.item("bag.4")]) { $0.energyCap = 11 }
        for _ in 0..<11 { g.perform(.tap(0), at: t0) }
        #expect(g.state.energy == 0 && g.state.stats.taps == 11)
    }

    @Test func itGivesWhatSomebodyIsMissing() {
        var b = Balance()
        (b.rows, b.columns, b.rowsByChapter, b.bubbleChance) = (3, 4, [3], 0)
        let both = Rulebook(
            chains: [Chain("yarn", "Yarn", [.init("Fluff"), .init("Ball"), .init("Scarf")]), Chain("rose", "Roses", [.init("Petal"), .init("Daisy"), .init("Posy")]),
                     Chain("bag", "Bag", [.init("Bag", "", .producer(Workshop(makes: ["yarn", "rose"], odds: [1])))])],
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

    @Test func threeDifferentPiecesBringTheNextLookAndAFewFreeTaps() {
        var g = game([.item("bag.4"), .item("bag.1"), .item("bag.3"), .item("bag.1"), .item("bag.2"), .item("can.1")])
        let log = g.perform(.tick, at: t0)
        #expect(log.filter { if case .grew(0, _, _) = $0 { true } else { false } }.count == 1)
        #expect(g.piece(at: 0)?.item == "bag.5")
        #expect(g.piece(at: 0)?.fed == 0b001, "the second safety pin waited for the next look, which needs all three again")
        #expect(g.count("can.1") == 1, "a piece of another producer stays where it is")
        g.perform(.tap(0), at: t0)
        #expect(g.state.energy == 150 && g.count("yarn.2") == 1)
    }

    @Test func noRoomAndNoSunshineAreRefused() {
        var full = game([.item("bag.4")] + Array(repeating: .item("yarn.5"), count: 11))
        #expect(full.perform(.tap(0), at: t0) == [.refused(.noRoom, at: 0)])
        var empty = game([.item("bag.4")]) { $0.energyCap = 0 }
        #expect(empty.perform(.tap(0), at: t0) == [.refused(.noEnergy, at: 0)])
    }

    @Test func doubleCostsTwoAndGivesOneLevelMore() {
        var g = game([.item("bag.4")]) { $0.doubleFrom = 1; $0.energyCap = 3 }
        g.perform(.setDouble(true), at: t0)
        g.perform(.tap(0), at: t0)
        #expect(g.state.energy == 1 && g.count("yarn.2") == 1)
        #expect(!g.state.isDouble, "it switches itself off when the jar is nearly empty")
    }

    @Test func freeTapsAreFreeAndOneLevelBetter() {
        var g = game([.item("bag.4")]) { $0.freeTaps = 3 }
        g.state.ladybugWaiting = true
        #expect(g.perform(.catchLadybug, at: t0).contains(.freeTapsStarted(3)))
        for _ in 0..<2 { g.perform(.tap(0), at: t0) }
        #expect(g.perform(.tap(0), at: t0).contains(.freeTapsEnded))
        #expect(g.state.energy == 150 && g.count("yarn.2") == 3)
    }

    @Test func piecesTakeTurnsAndNeverComeTwice() {
        var g = game([.item("bag.4"), .item("can.4"), .item("bag.2")]) { $0.ribbons = [] }
        let four = (0..<4).map { i in
            let piece = g.make("?part")
            g.state.cells[6 + i].piece = piece
            return piece.item
        }
        #expect(Set(four[0...1]) == ["bag.1", "can.1"])
        #expect(Set(four) == ["bag.1", "bag.3", "can.1", "can.2"], "one button lies there already")
        #expect(g.make("?part").item == "can.3")
        g.state.cells[11].piece = g.make("can.3")
        #expect(g.book[g.make("?part").item].isGood, "nothing is missing, so it's something nice instead")
    }
}

@Suite struct PiecesGoIn {
    @Test func aPieceFromAParcelGoesStraightIntoItsProducer() {
        var g = game([.item("bag.4"), .item("gift.1")]) { $0.ribbons = [] }
        g.state.cells[1].piece!.isOpen = true
        let log = g.perform(.tap(1), at: t0)
        #expect(log.contains(.fed(0, from: 1)), "it lands where the gift was, then goes in")
        #expect(g.piece(at: 0)?.fed == 0b001 && g.isFree(1))
    }

    @Test func theThirdPieceGivesTheProducerItsNextLook() throws {
        var g = game([.item("bag.4")])
        g.state.cells[0].piece!.fed = 0b011
        g.state.doorstep = [g.make("bag.3")]
        let log = g.perform(.takeFromDoorstep, at: t0)
        #expect(log.contains { if case .grew(0, _, _) = $0 { true } else { false } })
        let grown = try #require(g.piece(at: 0))
        #expect(grown.item == "bag.5" && grown.fed == 0 && grown.free == 10)
        #expect(g.count("bag.3") == 0)
    }

    @Test func aPieceWaitsWhileItsProducerIsInTheCupboard() throws {
        var g = game([.item("bag.4")])
        g.perform(.stow(0, slot: nil), at: t0)
        g.state.doorstep = [g.make("bag.2")]
        g.perform(.takeFromDoorstep, at: t0)
        #expect(g.count("bag.2") == 1, "there's nothing to go into")
        let log = g.perform(.unstow(slot: 0, to: nil), at: t0)
        let back = try #require(g.state.cells.indices.first { g.item(at: $0)?.isProducer == true })
        #expect(log.contains { if case .fed(back, _) = $0 { true } else { false } })
        #expect(g.piece(at: back)?.fed == 0b010 && g.count("bag.2") == 0)
    }

    @Test func aProducerComesOutOfTheCupboardAsItWentInAndGrowsOnTheBoard() throws {
        var g = game([.item("bag.4")])
        g.state.cells[0].piece!.fed = 0b001
        g.perform(.stow(0, slot: nil), at: t0)
        g.state.cells[5].piece = g.make("bag.2")
        g.state.cells[6].piece = g.make("bag.3")
        let log = g.perform(.unstow(slot: 0, to: nil), at: t0)
        let out = try #require(log.compactMap { if case let .unstowed(piece, 0, to) = $0 { (piece, to) } else { nil } }.first)
        #expect(out.0.item == "bag.4" && out.0.fed == 0b001, "the board shows it flying out as it was, and the pieces go in once it's there")
        #expect(log.contains { if case .grew(out.1, _, _) = $0 { true } else { false } })
        #expect(g.piece(at: out.1)?.item == "bag.5")
    }

    @Test func undoTakesTheTapAndTheFeedBackTogether() {
        var g = game([.item("bag.4"), .item("gift.1")]) { $0.ribbons = [] }
        g.state.cells[1].piece!.isOpen = true
        let before = g.state
        g.perform(.tap(1), at: t0)
        #expect(g.piece(at: 0)?.fed == 0b001)
        #expect(g.perform(.undo, at: t0) == [.undone])
        #expect(g.state == before)
    }

    @Test func aPieceThatNoProducerCanUseAnyMoreTurnsIntoAFewCoins() throws {
        var g = game([.item("bag.6"), .item("bag.2"), .item("can.4"), .item("can.2")])
        g.state.cells[2].piece!.fed = 0b010
        let piece = try #require(g.piece(at: 1)), coins = g.state.coins, worth = g.book.balance.pieceCoins
        let log = g.perform(.tick, at: t0)
        #expect(worth > 0 && log.contains(.sold(1, piece, coins: worth)), "the best bag can't get any better")
        #expect(g.isFree(1) && g.state.coins == coins + worth)
        #expect(g.count("can.2") == 1, "the can has this one already, and its next look will need it again")
    }

    @Test func piecesLeftLyingInAnOlderGameGoInWithTheFirstTick() {
        var g = game([.item("yarn.3"), .item("bag.4"), .item("bag.1")])
        g.catchUp()
        #expect(g.count("bag.1") == 1, "opening a game says nothing, so nobody would see it go in")
        #expect(g.waitingPieces == [2])
        #expect(g.perform(.tick, at: t0).contains(.fed(1, from: 2)))
        #expect(g.piece(at: 1)?.fed == 0b001 && g.count("bag.1") == 0 && g.waitingPieces.isEmpty)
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
        g.perform(.tick, at: t0 + 86400)
        #expect(warmth(g, 0) == 5, "time alone warms nothing")
        g.state.cells[4].piece = g.state.cells[5].piece
        g.state.cells[5].piece = nil
        #expect(g.perform(.merge(from: 6, to: 4), at: t0 + 1).contains(.parcelOpened(0)))
        g.perform(.tap(0), at: t0 + 1)
        g.perform(.tap(0), at: t0 + 1)
        #expect(g.count("yarn.1") == 2 && g.count("box.1") == 0)
    }

    @Test func aWarmProducerGivesAFewFreeTapsAndWarmsItsNeighbours() {
        var g = game([.item("bag.4"), .item("yarn.4"), .item("yarn.4"), .empty, .item("box.1")]) { $0.producerRing = 5 }
        let log = g.perform(.merge(from: 2, to: 1), at: t0)
        #expect(log.contains(.warmedUp(0)))
        #expect(warmth(g, 4) == 3 && warmth(g, 0) == 0)
        for _ in 0..<4 { g.perform(.tap(0), at: t0) }
        #expect(g.state.energy == 149)
    }

    @Test func freeTapsDontPileUp() {
        var g = game([.item("bag.4"), .item("yarn.4"), .item("yarn.4")]) { $0.producerRing = 5; $0.mostFreeTaps = 3 }
        g.perform(.merge(from: 2, to: 1), at: t0)
        #expect(g.piece(at: 0)?.free == 3 && g.ring(at: 0) == nil)
    }

    @Test func lampsPassWarmthOnButNotToEachOther() {
        let lamps: [Trick] = [.passesOn("rose", from: 2)]
        var g = game([.item("yarn.2"), .item("rose.3"), .item("box.1"), .item("yarn.2"), .empty, .item("rose.3"), .item("box.1")], knows: lamps)
        g.perform(.merge(from: 3, to: 0), at: t0)
        #expect(warmth(g, 2) == 3)
        #expect(warmth(g, 6) == 0, "a lamp doesn't light another lamp")
    }

    @Test func boxesInLaterChaptersNeedWarmthToo() {
        var g = game([.covered("yarn.2"), .empty, .empty, .empty, .item("yarn.2"), .item("yarn.2")]) { $0.rowsByChapter = [2, 3]; $0.boxRings = [0, 6] }
        #expect(g.state.cells[0].cover == .shut)
        g.perform(.merge(from: 5, to: 4), at: t0)
        #expect(g.state.cells[0].cover == .shut, "the room isn't there yet")
        g.state.chapter = 1
        g.state.cells[0].cover = .covered
        g.state.cells[4].piece = g.make("rose.3")
        g.state.cells[5].piece = g.make("rose.3")
        g.perform(.merge(from: 5, to: 4), at: t0)
        #expect(g.state.cells[0].cover == .covered && g.warmth(at: 0) == 4)
        g.state.cells[5].piece = g.make("rose.4")
        g.perform(.merge(from: 5, to: 4), at: t0)
        #expect(g.state.cells[0].cover == .wrapped)
    }

    @Test func theCatClimbsIntoTheEmptyParcelAndLeavesATwin() {
        var g = game([.item("parcel.2"), .item("yarn.3"), .item("yarn.3"), .item("yarn.1"), .empty, .empty, .item("rose.2")], knows: [.catBox("empty.1")])
        g.perform(.merge(from: 2, to: 1), at: t0)
        g.perform(.tap(0), at: t0)
        #expect(g.piece(at: 0)?.item == "empty.1" && g.count("yarn.2") == 1)
        #expect(g.ring(at: 0) == nil, "the cat needs a free cell to get in")
        g.perform(.move(from: 4, to: 11), at: t0)
        g.state.cells[0].piece!.warmth = 11
        g.state.cells[5].piece = g.make("yarn.4")
        #expect(g.perform(.merge(from: 5, to: 1), at: t0).contains(.napStarted(0)))
        #expect(!g.isLoose(0), "nobody moves a sleeping cat")
        g.state.nap!.mergesLeft = 1
        let spare = g.freeSpots.last!
        g.state.cells[spare].piece = g.make("yarn.1")
        let log = g.perform(.merge(from: spare, to: 3), at: t0)
        #expect(log.contains(.napEnded(0)) && g.count("empty.1") == 0)
        #expect(g.count("rose.2") == 2, "the best lonely thing that isn't too high")
    }

    @Test func smallParcelsLeaveNoBox() {
        var g = game([.item("parcel.1"), .item("parcel.2")], knows: [.catBox("empty.1")])
        for spot in 0..<2 {
            g.state.cells[spot].piece!.isOpen = true
            g.perform(.tap(spot), at: t0)
        }
        #expect(g.count("empty.1") == 1 && g.piece(at: 1)?.item == "empty.1")
    }

    @Test func theClockStrikesForEverybody() {
        var g = game([.item("rose.5"), .empty, .item("box.1"), .empty, .empty, .empty, .empty, .item("box.1")], knows: [.strikes("rose.5")])
        g.state.cells[0].piece!.warmth = 25
        #expect(g.perform(.tick, at: t0).contains(.clockStruck(0)))
        #expect(g.piece(at: 2)!.isOpen && g.piece(at: 7)!.isOpen)
        #expect(g.warmth(at: 0) == 0)
    }

    @Test func theWarmTrainMergesItsRowOneLevelHigherAndStays() {
        var g = game([.item("rose.2"), .item("yarn.1"), .item("yarn.1"), .item("yarn.2"), .item("yarn.1")], knows: [.train("rose.2")])
        #expect(g.perform(.tap(0), at: t0) == [.refused(.stillClosed, at: 0)])
        g.state.cells[0].piece!.warmth = 25
        g.perform(.tap(0), at: t0)
        #expect(g.piece(at: 2)?.item == "yarn.3" && g.piece(at: 1) == nil && g.piece(at: 3)?.item == "yarn.2" && g.piece(at: 4)?.item == "yarn.1")
        #expect(g.piece(at: 0)?.item == "rose.2" && g.warmth(at: 0) < 25)
    }
}

@Suite struct Story {
    @Test func sunshineComesBackWithTimeUpToTheCap() {
        var g = game([.item("bag.4")])
        g.perform(.tap(0), at: t0)
        g.perform(.tap(0), at: t0)
        g.perform(.tick, at: t0 + 61)
        #expect(g.state.energy == 149)
        g.perform(.tick, at: t0 + 86400)
        #expect(g.state.energy == 150)
    }

    @Test func finishingAPartBringsTheNextOneAndTheChapter() {
        var g = game([.item("yarn.3"), .item("bag.4"), .item("rose.2")])
        let log = g.perform(.giveProject("rug"), at: t0)
        #expect(g.isPlaced("rug"))
        #expect(log.contains(.partStarted(chapter: 0, part: 1)))
        #expect(g.count("can.4") == 1, "its producer comes to the house")
        #expect(g.openProjects.map(\.id) == ["vase"])
        #expect(g.state.level == 2 && g.state.doorstep.map(\.item) == ["box.1", "paper.1", "shopping.1"])
        #expect(g.perform(.giveProject("vase"), at: t0).contains(.chapterFinished(0)))
        #expect(g.chapterDone && !g.storyDone)
    }

    @Test func aProjectTakesItsPartsOneAtATime() {
        var g = game([.item("rose.2"), .item("rose.3")])
        (g.state.placed, g.state.chapter, g.state.chaptersFinished) = (["rug", "vase"], 1, 1)
        let bed = g.openProjects[0]
        #expect(g.progress(of: bed) == [.missing, .here] && g.ready(for: bed) == [0] && !g.canFinish(bed))
        #expect(g.perform(.giveProject("bed"), at: t0).contains(.handedIn(bed, ["rose.2"], from: [0])))
        #expect(g.progress(of: bed) == [.missing, .given] && g.needs(of: bed) == ["rose.4"])
        #expect(g.count("rose.2") == 0 && !g.isPlaced("bed"))
        #expect(g.perform(.giveProject("bed"), at: t0) == [.refused(.notPossible, at: nil)], "nothing new for it")
        g.state.cells[1].piece = g.make("rose.4")
        #expect(g.canFinish(bed))
        #expect(g.perform(.giveProject("bed"), at: t0).contains(.projectDone(bed, from: [1])))
        #expect(g.isPlaced("bed") && g.state.handed.isEmpty)
    }

    @Test func theThingDraggedOntoACardIsTheOneThatGoes() {
        var g = game([.item("rose.3"), .item("bag.4"), .item("rose.3")])
        g.state.wishes = [Wish(id: 90, person: "x", line: 0, size: 0, needs: ["rose.3"], reward: Reward(coins: 1))]
        #expect(g.perform(.giveWish(90, from: 2), at: t0).contains { if case .wishGranted(_, from: [2]) = $0 { true } else { false } })
        #expect(g.piece(at: 0)?.item == "rose.3", "its twin stays where it was")
        var h = game([.item("rose.2"), .item("rose.3"), .item("rose.2")])
        (h.state.placed, h.state.chapter, h.state.chaptersFinished) = (["rug", "vase"], 1, 1)
        let bed = h.openProjects[0]
        #expect(h.ready(for: bed) == [0] && h.ready(for: bed, first: 2) == [2])
        #expect(h.perform(.giveProject("bed", from: 2), at: t0).contains(.handedIn(bed, ["rose.2"], from: [2])))
        #expect(h.piece(at: 0)?.item == "rose.2")
    }

    @Test func somebodyWhoGetsAThingGivesBackWhatAProjectIsShortOf() {
        // The rug wants a scarf, the wish is about roses.
        var g = game([.item("rose.3"), .item("bag.4")]) { $0.thanksBelow = 1 }
        g.state.wishes = [Wish(id: 90, person: "x", line: 0, size: 0, needs: ["rose.3"], reward: Reward(coins: 1))]
        #expect(g.thanks(for: g.state.wishes[0]) == "yarn.2", "one level smaller, and never the finished thing")
        let log = g.perform(.giveWish(90), at: t0)
        #expect(g.piece(at: 0)?.item == "yarn.2" && log.contains { if case .thanked(_, by: "x", at: 0) = $0 { true } else { false } })
        // Nothing is missing any more, so nobody gives anything.
        g.state.cells[2].piece = g.make("yarn.3")
        g.state.cells[0].piece = g.make("rose.3")
        g.state.wishes = [Wish(id: 91, person: "x", line: 0, size: 0, needs: ["rose.3"], reward: Reward())]
        #expect(g.thanks(for: g.state.wishes[0]) == nil)
    }

    @Test func nobodyAsksForWhatAProjectIsShortOf() {
        for seed in 0..<30 as Range<UInt64> {
            var g = Engine(book: book([.item("bag.4"), .item("can.4"), .item("yarn.2"), .item("yarn.2"), .item("rose.3")]) { ($0.wishGap, $0.wishTaps) = (2, [1, 2]) }, seed: seed, now: t0)
            g.state.favourites = ["rose"]
            g.state.wishes = []
            g.fillWishes()
            #expect(g.state.wishes.flatMap(\.needs).allSatisfy { g.book[$0].chain == "rose" }, "the rug is short of yarn")
            g.state.cells[6].piece = g.make("yarn.3")
            g.state.wishes = []
            g.fillWishes()
            #expect(!g.state.wishes.isEmpty)
        }
    }

    @Test func familiesThatAreNotNeededRestAndComeBackWithTheirThings() {
        var g = game([.item("yarn.3"), .item("bag.4"), .item("yarn.1"), .item("bag.1"), .item("rose.2")])
        // The bag has this piece already, so the copy waits on the board.
        g.state.cells[1].piece!.fed = 0b001
        g.perform(.giveProject("rug"), at: t0)
        g.perform(.giveProject("vase"), at: t0)
        let log = g.perform(.startNextChapter, at: t0)
        #expect(log.contains(.recast(resting: ["bag"], back: [])))
        #expect(g.count("bag.4") == 0 && g.count("yarn.1") == 0 && g.count("bag.1") == 0 && g.count("can.4") == 1)
        #expect(g.state.wishes.allSatisfy { $0.needs.allSatisfy { g.book[$0].chain == "rose" } })
        g.perform(.setFavourites(["yarn"]), at: t0)
        #expect(g.count("bag.4") == 1 && g.count("yarn.1") == 1 && g.count("bag.1") == 1)
        #expect(g.state.baskets.isEmpty && g.state.shelf.isEmpty)
    }

    @Test func wishesAskOnlyForFamiliesInPlayAndNeverTwiceForTheSame() {
        for seed in 0..<40 as Range<UInt64> {
            let g = Engine(book: book([.item("bag.4")]), seed: seed, now: t0), needs = g.state.wishes.flatMap(\.needs)
            #expect(g.state.wishes.count == 2 && Set(needs).count == needs.count)
            #expect(needs.allSatisfy { g.book[$0].chain == "yarn" && g.book[$0].tier > 1 })
        }
    }

    @Test func wishesAskForWhatNobodyHasBeenGivenYet() {
        var g = game([.item("bag.5"), .item("yarn.3")]) { $0.wishTaps = [4] }
        g.state.placed = ["rug"]
        g.state.given = ["yarn.2", "yarn.4"]
        g.state.cells[1].piece = nil
        g.state.wishes = []
        g.fillWishes()
        #expect(g.state.wishes.map(\.needs) == [["yarn.3"]])
        g.state.cells[1].piece = g.make("yarn.3")
        g.perform(.giveWish(g.state.wishes[0].id), at: t0)
        #expect(g.state.given.contains("yarn.3"))
    }

    @Test func aNewWishAsksForSomethingElseThanWhatWasJustGivenOrGivenBack() {
        for seed in 0..<30 as Range<UInt64> {
            var g = Engine(book: book([.item("bag.4"), .item("can.4")]) { ($0.wishTaps, $0.thanksBelow) = ([4, 8], 1) }, seed: seed, now: t0)
            (g.state.chapter, g.state.chaptersFinished, g.state.favourites) = (1, 1, ["yarn"])
            g.state.wishes = []
            g.fillWishes()
            for round in 0..<12 {
                let wish = g.state.wishes[round % g.state.wishes.count]
                for need in wish.needs { g.state.cells[g.freeSpots[0]].piece = g.make(need) }
                let log = g.perform(.giveWish(wish.id), at: t0)
                let back = log.compactMap { if case let .thanked(piece, _, _) = $0 { piece.item } else { nil } }
                for case let .wishArrived(new) in log {
                    #expect(Set(new.needs).isDisjoint(with: wish.needs + back), "seed \(seed): \(new.needs) right after giving \(wish.needs) and getting \(back)")
                }
                for spot in g.state.cells.indices where g.piece(at: spot).map({ g.book[$0.item].isGood }) ?? false { g.state.cells[spot].piece = nil }
            }
        }
    }

    @Test func aSwappedWishComesBackAsSomethingElse() {
        for seed in 0..<30 as Range<UInt64> {
            var g = Engine(book: book([.item("bag.4"), .item("can.4")]) { $0.wishTaps = [4, 8] }, seed: seed, now: t0)
            (g.state.chapter, g.state.chaptersFinished, g.state.favourites, g.state.coins) = (1, 1, ["yarn"], 1000)
            for _ in 0..<6 {
                let old = g.state.wishes[0]
                let new = g.perform(.swapWish(old.id), at: t0).compactMap { if case let .wishArrived(w) = $0 { w } else { nil } }.first
                #expect(new.map { Set($0.needs).isDisjoint(with: old.needs) } ?? false, "seed \(seed): \(old.needs) became \(new?.needs ?? [])")
            }
        }
    }

    /// As on the phone: the project needs the big ones of a family, and another family is asked for twice already.
    @Test func aWishKeepsItsSizeWhenAFamilyHasOnlyTinyThingsLeftToAskFor() {
        for seed in 0..<30 as Range<UInt64> {
            var g = Engine(book: book([.item("bag.4"), .item("can.4")]) { ($0.wishGap, $0.wishTaps) = (1, [3, 30, 40]) }, seed: seed, now: t0)
            g.state.favourites = ["rose"]
            g.state.wishes = [Wish(id: 900, person: "x", line: 0, size: 0, needs: ["rose.2"], reward: Reward(), ribbon: nil), Wish(id: 901, person: "x", line: 0, size: 2, needs: ["rose.3"], reward: Reward(), ribbon: nil)]
            g.fillWishes()
            let new = g.state.wishes.first { $0.size == 1 }
            #expect(new.map { $0.needs.reduce(0) { $0 + g.taps(for: $1) } >= 0.4 * 0.8 * 30 * 0.68 } ?? false, "seed \(seed): \(new?.needs ?? [])")
        }
    }

    @Test func thereAreFewWishesAtFirst() {
        var g = game([.item("bag.4"), .item("yarn.3")]) { $0.wishesAtFirst = [1] }
        #expect(g.state.wishes.map(\.size) == [0])
        g.perform(.giveProject("rug"), at: t0)
        #expect(g.state.wishes.map(\.size) == [0, 1])
    }

    @Test func theBigWishWearsARibbonAndTheSmallOnesDoNot() {
        var g = game([.item("bag.4")])
        #expect(g.state.wishes[0].ribbon == nil && g.state.wishes[1].ribbon == .thing("bag.1"))
        for need in g.state.wishes[1].needs { g.state.cells[g.freeSpots[0]].piece = g.make(need) }
        g.perform(.giveWish(g.state.wishes[1].id), at: t0)
        #expect(g.state.doorstep.contains { $0.item == "bag.1" })
        #expect(g.state.wishes[1].ribbon == .booster(.joker))
    }

    @Test func aPieceOnTheRibbonIsNotGivenAgainWhileTheWishWaits() {
        var g = game([.item("bag.4")])
        #expect(g.state.wishes[1].ribbon == .thing("bag.1"))
        #expect(g.make("?part").item == "bag.2", "the ribbon brings the first piece, so a parcel brings the next one")
    }

    @Test func aFinishedProjectBringsPost() {
        var g = game([.item("yarn.3"), .item("bag.4")])
        #expect(g.perform(.openPost, at: t0) == [.refused(.notPossible, at: nil)])
        #expect(g.perform(.giveProject("rug"), at: t0).contains(.postArrived))
        let coins = g.state.coins
        #expect(g.perform(.openPost, at: t0).first == .postOpened("rug"))
        #expect(g.state.coins == coins + 1 && g.state.post.isEmpty && g.state.postOpened == 1)
    }

    @Test func theVanBringsBoxesAndLeavesRoom() {
        var g = game([.item("bag.4"), .item("can.4")]) { $0.boxesByPart = [9]; $0.roomKept = 4 }
        g.state.placed = ["rug", "vase"]
        g.state.chaptersFinished = 1
        g.perform(.startNextChapter, at: t0)
        #expect(g.state.cells.count { $0.cover == .covered } == 7 && g.freeSpots.count == 4)
        #expect(g.state.cells.compactMap(\.piece).filter { g.book[$0.item].isGood }.allSatisfy { $0.item == "rose.2" })
    }

    @Test func offersAreLimitedPerDayAndRemembered() {
        var g = game([])
        g.perform(.buyOffer("hug"), at: t0)
        #expect(g.perform(.buyOffer("hug"), at: t0 + 1) == [.refused(.soldOut, at: nil)])
        g.perform(.buyOffer("hug"), at: t0 + 2 * 86400)
        #expect(g.state.promises["hug"] == 2)
    }

    @Test func presentsFromElsewhereComeToTheDoorAndIntoTheCounters() {
        var g = game([.item("yarn.1")])
        g.perform(.move(from: 0, to: 1), at: t0)
        let coins = g.state.coins
        #expect(g.perform(.receive(Reward(coins: 5, items: ["box.1"]), from: "an outing"), at: t0) == [.earned(.coins, 5, from: nil), .doorstepGrew(1)])
        #expect(g.state.coins == coins + 5 && g.state.doorstep.map(\.item) == ["box.1"])
        #expect(!g.canUndo, "a present is final")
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
        #expect(g.perform(.serve(vessel: 0, taste: 1), at: t0) == [.served(dish: 3, isNew: true, from: [0, 1]), .earned(.energy, 8, from: 0)])
        #expect(!g.canServe)
        g.perform(.merge(from: 3, to: 4), at: t0)
        #expect(g.perform(.merge(from: 5, to: 6), at: t0).contains(.supperReady))
        #expect(g.perform(.serve(vessel: 4, taste: 7), at: t0).first == .served(dish: 0, isNew: true, from: [4, 7]))
    }

    @Test func everySupperStartsWithOneShoppingBag() {
        var g = game([.item("yarn.3")])
        func bags(_ g: Engine) -> Int { (g.state.cells.compactMap(\.piece) + g.state.doorstep).count { $0.item == "shopping.1" } }
        g.perform(.tick, at: t0)
        #expect(bags(g) == 0, "no table, no supper")
        #expect(g.perform(.giveProject("rug"), at: t0).contains(.supperReady))
        g.perform(.tick, at: t0)
        g.catchUp()
        #expect(bags(g) == 1)
        g.state.doorstep = []
        g.perform(.tick, at: t0)
        #expect(bags(g) == 0, "it was opened, and the next one comes after supper")
    }

    @Test func whatIsLeftIsEatenUnlessItsFamilyIsOutAnyway() {
        var g = game([.item("bag.4"), .item("yarn.2"), .item("rose.1"), .item("rose.2"), .item("yarn.1")])
        g.state.placed = ["rug"]
        g.state.hasShopped = true
        #expect(g.cast == ["yarn"])
        #expect(g.perform(.serve(vessel: 1, taste: 2), at: t0).first == .served(dish: 0, isNew: true, from: [1, 2, 3]))
        #expect(g.count("yarn.1") == 1 && g.count("rose.2") == 0)
    }

    @Test func theCatLeavesTheShoppingAlone() {
        var g = game([.item("bag.4"), .item("rose.1"), .item("rose.1"), .item("yarn.1"), .item("yarn.1")])
        g.state.placed = ["rug"]
        g.state.hasShopped = true
        #expect(g.nextPawsMerge.map { [$0.from, $0.to] } == [3, 4])
    }

    @Test func openingTheGameAgainLeavesTheSupperWhereItIs() {
        var g = game([.item("can.4"), .item("yarn.2"), .item("rose.1")])
        (g.state.chapter, g.state.chaptersFinished, g.state.placed, g.state.hasShopped) = (1, 1, ["rug", "vase"], true)
        #expect(g.isForSupper(g.book["yarn.2"]))
        g.catchUp()
        g.perform(.tick, at: t0)
        #expect(g.count("yarn.2") == 1 && g.state.baskets.isEmpty && g.state.hasShopped)
        #expect(!g.state.doorstep.contains { $0.item == "shopping.1" })
    }

    @Test func aNewPartPutsTheShoppingAwayAndSendsAnotherBag() {
        var g = game([.item("bag.4"), .item("rose.1"), .item("yarn.2")])
        g.state.placed = ["rug"]
        g.state.hasShopped = true
        g.recast()
        g.perform(.tick, at: t0)
        #expect(g.count("rose.1") == 0 && g.state.doorstep.contains { $0.item == "shopping.1" })
    }
}

@Suite struct Guests {
    @Test func whatIsBeingSewnNeverGoesToRest() {
        var g = game([.item("sleeve.1"), .item("empty.1"), .item("yarn.3")])
        g.perform(.giveProject("rug"), at: t0)
        #expect(g.count("sleeve.1") == 1 && g.count("empty.1") == 1)
    }
}

@Suite struct CatchingUp {
    @Test func aPartCanBringSomethingToTheDoorstep() {
        var g = game([.item("yarn.3"), .item("bag.4")])
        g.perform(.giveProject("rug"), at: t0)
        #expect(g.state.part == 1)
        #expect(g.state.doorstep.contains { $0.item == "paper.1" })
    }

    @Test func keepsakesAreFinishedOnTheBoardAndThenGoHome() {
        var g = game([.item("sleeve.1"), .item("sleeve.1"), .item("sleeve.1")])
        #expect(g.sellPrice("sleeve.1") == nil && g.sellPrice("sleeve.2") == nil)
        #expect(g.perform(.takeHome(0), at: t0).contains(.refused(.notPossible, at: 0)))
        g.perform(.merge(from: 0, to: 1), at: t0)
        let happened = g.perform(.takeHome(1), at: t0)
        #expect(happened.contains { if case let .wentHome(1, piece) = $0 { piece.item == "sleeve.2" } else { false } })
        // Nobody will ever wish for one, so it doesn't count as given.
        #expect(g.piece(at: 1) == nil && !g.state.given.contains("sleeve.2"))
    }

    @Test func aGameThatFitsStaysAsItWas() {
        var g = game([.item("yarn.3"), .item("bag.4"), .item("rose.2"), .covered("yarn.2"), .item("bag.1")])
        g.perform(.giveProject("rug"), at: t0)
        let before = g.state
        g.catchUp()
        #expect(g.state == before)
    }

    @Test func boxesInOpenRowsStayOpenable() {
        var g = game([.covered("yarn.2"), .item("bag.4")]) { $0.rowsByChapter = [2, 3] }
        g.state.cells[0].cover = .covered
        g.catchUp()
        #expect(g.state.cells[0].cover == .covered)
    }

    @Test func missingProducersComeAndTheRightPartIsFound() {
        var g = game([.item("yarn.3"), .item("bag.4")])
        g.state.placed = ["rug", "gone"]
        g.state.part = 0
        g.catchUp()
        #expect(g.state.part == 1 && g.state.placed == ["rug"] && g.count("can.4") == 1)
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
        var g = game([.item("bag.4"), .item("yarn.1")])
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
        var g = game([.item("yarn.1"), .item("yarn.2"), .item("bag.4")])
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
            var g = game([.item("bag.4"), .item("yarn.1")])
            for i in 0..<40 { g.perform(.tap(0), at: t0 + Double(i) * 40) }
            return g.state
        }
        #expect(play() == play())
    }

    @Test func savesComeBackUnchanged() throws {
        var g = game([.item("bag.4"), .covered("yarn.2"), .wrapped("yarn.1"), .item("box.1"), .item("yarn.3")])
        g.state.belt = [.joker: 2, .paws: 1]
        g.perform(.tap(0), at: t0)
        g.perform(.giveProject("rug"), at: t0)
        let data = try JSONEncoder().encode(g.state)
        #expect(try JSONDecoder().decode(GameState.self, from: data) == g.state)
    }
}
