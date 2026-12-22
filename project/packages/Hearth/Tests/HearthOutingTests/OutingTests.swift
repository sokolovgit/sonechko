import Foundation
import HearthCore
@testable import HearthOuting
import Testing

@Suite struct Earth {
    @Test func aMergeLoosensOneLayerInTheFourCellsBesideIt() {
        var g = dig("""
        2 2 2 2
        2 1 2 2
        tool.1 tool.1 . .
        """)
        let log = g.perform(.merge(from: 8, to: 9))
        #expect(g.earth == [2, 2, 2, 2, 2, 0, 2, 2, 0, 0, 0, 0])
        #expect(log.contains(.loosened(5, left: 0, from: 9)))
        #expect(g.piece(at: 9)?.item == "tool.2" && g.isFree(8) && g.isFree(5))
    }

    @Test(arguments: [4, 5]) func aMergeIntoLevelFourOrFiveReachesAllEight(level: Int) {
        var g = dig("""
        2 2 2 2
        tool.\(level - 1) tool.\(level - 1) 2 2
        """)
        g.perform(.merge(from: 4, to: 5))
        #expect(g.earth == [1, 1, 1, 2, 0, 0, 1, 2])
    }

    @Test(arguments: [6, 7]) func fromLevelSixOnTwoLayersComeOff(level: Int) {
        var g = dig("""
        3 2 1 3
        sherd.\(level - 1) sherd.\(level - 1) 4 3
        """)
        let log = g.perform(.merge(from: 4, to: 5))
        #expect(g.earth == [1, 0, 0, 3, 0, 0, 2, 3])
        #expect(log.contains(.loosened(2, left: 0, from: 5)))
    }

    @Test func somethingHiddenTurnsUpWithTheLastLayer() {
        var g = dig("""
        1:sherd.2 2:sherd.1
        tool.1 tool.1
        """)
        #expect(g.piece(at: 0) == nil && !g.isFree(0), "nobody can see it yet")
        g.perform(.merge(from: 2, to: 3))
        #expect(g.piece(at: 1) == nil)
        g = dig("""
        1:sherd.2 2:sherd.1
        tool.1 tool.1
        """)
        let sherd = g.state.cells[0].piece!
        #expect(g.perform(.merge(from: 3, to: 2)).contains(.turnedUp(sherd, at: 0)))
        #expect(g.piece(at: 0)?.item == "sherd.2")
    }

    @Test func nothingCanBePutOnEarth() {
        var g = dig("1 tool.1 .")
        #expect(g.perform(.move(from: 1, to: 0)) == [.refused(.stillClosed, at: 1)])
        #expect(g.piece(at: 1)?.item == "tool.1")
    }

    @Test func crumbsLieAboveAFindAndRightBesideIt() {
        var g = dig("""
        1 1 1 1 1
        1 1 1 1 .
        1 1 1 1 1
        """, finds: ["cup": [7, 8]])
        #expect(g.state.cells.indices.filter(g.hasCrumbs) == [2, 3, 6, 7, 8, 12, 13], "not across a corner, and not where the earth is gone")
        g.state.buried = []
        #expect(!g.state.cells.indices.contains(where: g.hasCrumbs))
    }

    @Test func itGetsDeeperAwayFromHerThumb() {
        let g = visit([Pit("One", earth: [1, 3], finds: [cup], requests: [])])
        #expect(g.earth == [3, 3, 3, 3, 3, 1, 1, 1, 1, 1] + Array(repeating: 0, count: 10))
    }

    @Test func oneCellInThreeHidesSomethingSmallButNeverAboveAFind() {
        var hidden: [ItemID: Int] = [:], cells = 0
        for seed in 0..<300 as Range<UInt64> {
            let g = visit([Pit("One", earth: [1, 1], finds: [jar], requests: [])], seed: seed)
            let above = Set(g.state.buried.flatMap(\.cells))
            for spot in 0..<10 {
                guard let item = g.state.cells[spot].piece?.item else { continue }
                #expect(!above.contains(spot))
                hidden[item, default: 0] += 1
            }
            cells += 10 - above.count
        }
        let share = Double(hidden.values.reduce(0, +)) / Double(cells)
        #expect((0.28...0.38).contains(share))
        #expect(Set(hidden.keys) == ["sherd.1", "sherd.2", "sherd.3"] && hidden["sherd.1"]! > hidden["sherd.2"]! && hidden["sherd.2"]! > hidden["sherd.3"]!)
    }
}

@Suite struct Finds {
    @Test func aClearCellAboveAFindIsACellLikeAnyOther() {
        var g = dig("""
        . 1
        tool.1 .
        """, finds: ["cup": [0, 1]])
        #expect(g.isFree(0))
        g.perform(.move(from: 2, to: 0))
        #expect(g.piece(at: 0)?.item == "tool.1")
    }

    @Test func itComesOutOnceEveryCellIsClearAndWhatStoodThereHopsAside() {
        var g = dig("""
        sherd.2 1 .
        tool.1 tool.1 .
        """, finds: ["cup": [0, 1]], requests: [Request("top", .host, "tool.7")])
        let find = g.state.buried[0], log = g.perform(.merge(from: 3, to: 4))
        #expect(log.suffix(2) == [.hopped(from: 0, to: 3), .cameOut(find)])
        #expect(g.isFree(0) && g.isFree(1) && g.piece(at: 3)?.item == "sherd.2")
        #expect(g.state.buried.isEmpty && g.state.bag == [Keepsake("cup")])
    }

    @Test func itStaysInTheGroundWhileAnyOfItsCellsHasEarth() {
        var g = dig("""
        1 2 .
        tool.1 tool.1 .
        """, finds: ["cup": [0, 1]])
        g.perform(.merge(from: 3, to: 4))
        #expect(g.state.buried.count == 1 && g.state.bag.isEmpty)
    }

    @Test func withoutAFreeCellTheyWaitInTheTray() {
        var g = dig("""
        sherd.2 sherd.3 1
        sherd.4 tool.1 tool.1
        """, finds: ["spoon": [0, 1, 2]])
        let second = g.state.cells[1].piece!, log = g.perform(.merge(from: 4, to: 5))
        #expect(log.contains(.hopped(from: 0, to: 4)) && log.contains(.wentToTray(second, from: 1)))
        #expect(g.state.tray == [second] && g.freeSpots == [0, 1, 2])
    }

    @Test func aFullTrayLosesNothing() {
        var g = dig("""
        sherd.2 sherd.3 tool.5 1
        sherd.4 sherd.5 tool.1 tool.1
        """, finds: ["plank": [0, 1, 2, 3]]) { $0.tray = 1 }
        g.perform(.merge(from: 6, to: 7))
        #expect(g.state.bag.map(\.id) == ["plank"], "the find comes out all the same")
        #expect(g.state.tray.map(\.item) == ["sherd.3"] && g.piece(at: 2)?.item == "tool.5", "what fits nowhere stays where it was")
        #expect(g.loose == ["sherd.2", "sherd.3", "sherd.4", "sherd.5", "tool.2", "tool.5"])
    }

    @Test func twoAtOnceDontSendThingsToEachOther() {
        var g = dig("""
        tool.6 sherd.2 1 1 tool.5
        . . tool.3 tool.3 .
        """, finds: ["cup": [1, 2], "tin": [3]])
        let log = g.perform(.merge(from: 8, to: 7))
        #expect(Set(g.state.bag.map(\.id)) == ["cup", "tin"])
        #expect(log.contains(.hopped(from: 1, to: 6)), "not onto the cell of the tin, which is just as near")
    }

    @Test func theTrayGivesThingsBack() {
        var g = dig("""
        tool.1 .
        tool.2 tool.3
        """)
        g.state.tray = [Piece(id: 90, item: "sherd.1"), Piece(id: 91, item: "sherd.4")]
        #expect(g.perform(.takeFromTray(1)) == [.tookFromTray(Piece(id: 91, item: "sherd.4"), to: 1)])
        #expect(g.state.tray.map(\.item) == ["sherd.1"])
        #expect(g.perform(.takeFromTray(0)) == [.refused(.noRoom, at: nil)])
        #expect(g.perform(.takeFromTray(5)) == [.refused(.notPossible, at: nil)])
    }

    @Test func brokenOnesGetASeamAndTheOthersAreRubbedClean() {
        var g = dig(".")
        g.state.bag = [Keepsake("jar"), Keepsake("cup")]
        #expect(g.perform(.rub("jar")) == [.refused(.notPossible, at: nil)])
        #expect(g.perform(.mend("cup", .gold)) == [.refused(.notPossible, at: nil)])
        #expect(g.perform(.mend("jar", .gold)) == [.mended("jar", .gold)] && g.perform(.rub("cup")) == [.rubbedClean("cup")])
        #expect(g.state.bag.allSatisfy(\.isClean) && g.state.bag[0].seam == .gold)
        #expect(g.perform(.rub("spoon")) == [.refused(.notPossible, at: nil)], "she hasn't found that one")
    }

    @Test func aSeamCanChangeItsColourAtHome() {
        var g = Outing(book: dig(".").book)
        g.state.kept = [Keepsake("jar")]
        g.perform(.mend("jar", .paint(12)))
        g.perform(.mend("jar", .white))
        #expect(g.state.kept[0].seam == .white)
    }

    /// With every size that's in the game, in every pit that can come up.
    @Test func theyLieInTheEarthAndNeverOnEachOther() {
        let big = Find("big", "Big", 3, 2)
        var onTheirSide: [ItemID: Int] = [:]
        for seed in 0..<300 as Range<UInt64> {
            let g = visit([Pit("One", earth: [1, 1, 2], finds: [tin, cup, spoon, big], requests: [])], seed: seed), buried = g.state.buried
            #expect(buried.map(\.cells.count).sorted() == [1, 2, 3, 6])
            let cells = buried.flatMap(\.cells)
            #expect(Set(cells).count == 12 && cells.allSatisfy { (0..<15).contains($0) })
            for b in buried {
                let columns = Set(b.cells.map { $0 % 5 }).count, rows = Set(b.cells.map { $0 / 5 }).count, find = g.book.finds[b.id]!
                #expect(b.isOnItsSide ? (columns, rows) == (find.rows, find.columns) : (columns, rows) == (find.columns, find.rows))
                if b.isOnItsSide { onTheirSide[b.id, default: 0] += 1 }
            }
        }
        #expect(["cup", "spoon", "big"].allSatisfy { (30...270).contains(onTheirSide[$0] ?? 0) } && onTheirSide["tin"] == nil, "some lie one way, some the other")
    }

    @Test func theSmallestReachesToTheEdgeSoTheFirstOneNeverTakesLong() {
        var deep = 0
        for seed in 0..<200 as Range<UInt64> {
            let buried = visit([Pit("One", earth: [1, 2, 3], finds: [jar, cup, spoon], requests: [])], seed: seed).state.buried
            #expect(buried.first { $0.id == "cup" }!.cells.contains { $0 / 5 == 2 })
            deep += buried.count { !$0.cells.contains { $0 / 5 == 2 } }
        }
        #expect(deep > 40, "the others lie anywhere")
    }
}

@Suite struct Sources {
    @Test func tapsAreFreeAndNeverEnd() {
        var g = visit([Pit("One", earth: [1, 1], finds: [cup], requests: [])]), tools: [ItemID: Int] = [:]
        for _ in 0..<200 {
            let log = g.perform(.tap(15))
            guard case let .spawned(piece, from, to)? = log.first else { Issue.record("\(log)"); return }
            #expect(from == 15 && g.piece(at: to) == piece)
            tools[piece.item, default: 0] += 1
            g.state.cells[to].piece = nil
        }
        #expect(Set(tools.keys) == ["tool.1", "tool.2"] && tools.values.allSatisfy { $0 > 70 }, "by the odds of the roll, and nothing else")
        g.perform(.tap(19))
        #expect(g.count("sherd.1") == 1, "the sieve gives sherds")
        #expect(g.piece(at: 18)?.item == "sherd.1" || g.piece(at: 14)?.item == "sherd.1", "right beside it")
    }

    @Test func withoutRoomThereIsNothing() {
        var g = dig("roll.1 tool.1 1")
        #expect(g.perform(.tap(0)) == [.refused(.noRoom, at: 0)])
        #expect(g.perform(.tap(1)) == [], "only sources give things")
    }

    @Test func theyStayInTheirCorners() {
        var g = dig("roll.1 roll.1 tool.1 .")
        #expect(!g.canMerge(0, 1) && !g.isLoose(0))
        #expect(g.perform(.move(from: 0, to: 3)) == [.refused(.notPossible, at: 0)])
        #expect(g.perform(.move(from: 2, to: 0)) == [.refused(.notPossible, at: 2)])
    }

    @Test func thingsCanGoBackWhereTheyCameFrom() {
        var g = dig("roll.1 sieve.1 tool.4 sherd.2")
        let tool = g.piece(at: 2)!, sherd = g.piece(at: 3)!
        #expect(g.perform(.putBack(2)) == [.putBack(tool, from: 2, into: 0)])
        #expect(g.perform(.putBack(3)) == [.putBack(sherd, from: 3, into: 1)])
        #expect(g.perform(.putBack(0)) == [.refused(.notPossible, at: 0)])
        #expect(g.loose.isEmpty)
    }
}

@Suite struct Moving {
    @Test func pairsMergeLikeAtHome() {
        var g = dig("tool.1 tool.2 sherd.1 tool.7 tool.7 tool.1")
        #expect(!g.canMerge(0, 1) && !g.canMerge(0, 2) && !g.canMerge(3, 4) && !g.canMerge(0, 0))
        #expect(g.pairs.map { [$0.from, $0.to] } == [[0, 5]])
        #expect(g.perform(.merge(from: 0, to: 1)) == [.refused(.notPossible, at: 0)])
        let log = g.perform(.merge(from: 0, to: 5))
        #expect(log.first == .merged(g.piece(at: 5)!, from: 0, to: 5, twin: 1), "there's another one like it")
        #expect(log.contains(.discovered("tool.2")))
    }

    @Test func thingsMoveAndSwap() {
        var g = dig("tool.1 sherd.1 .")
        #expect(g.perform(.move(from: 0, to: 2)) == [.moved(from: 0, to: 2)])
        #expect(g.perform(.move(from: 2, to: 1)) == [.swapped(2, 1)])
        #expect(g.piece(at: 1)?.item == "tool.1" && g.piece(at: 2)?.item == "sherd.1")
        #expect(g.perform(.move(from: 0, to: 1)) == [.refused(.notPossible, at: 0)])
        #expect(g.perform(.move(from: 1, to: 9)) == [.refused(.notPossible, at: 1)])
    }

    @Test func usefulPairsComeFirstThenTheHighestAndLastWhatSomebodyAlreadyWaitsFor() {
        let board = "tool.1 tool.1 tool.5 tool.5 sherd.2 sherd.2"
        #expect(dig(board).pairs.map(\.from) == [2, 4, 0])
        #expect(dig(board, requests: [Request("cup", .host, "sherd.4")]).pairs.map(\.from) == [4, 2, 0])
        let g = dig(board, requests: [Request("barrow", .host, "tool.5"), Request("jar", .host, "sherd.7")])
        #expect(g.pairs.map(\.from) == [4, 0, 2] && g.wanted == ["tool.5", "sherd.7"])
    }
}

@Suite struct Requests {
    private let four = [Request("brush", .guest(0), "tool.1"), Request("trowel", .guest(1), "tool.2"), Request("two", .host, "sherd.2", "sherd.2"), Request("rim", .guest(0), "sherd.3")]

    @Test func twoCanBeSeenAndTheNextOneComesWhenOneIsMet() {
        var g = dig("tool.1 tool.1 sherd.3 .", requests: four)
        #expect(g.requests.map(\.id) == ["brush", "trowel"])
        #expect(g.perform(.give("rim")) == [.refused(.notPossible, at: nil)], "nobody has asked for that yet")
        #expect(g.perform(.give("trowel")) == [.refused(.notPossible, at: nil)], "she doesn't have it")
        #expect(g.perform(.give("brush")) == [.given(four[0], from: [0]), .asked(four[2])])
        #expect(g.requests.map(\.id) == ["trowel", "two"] && g.count("tool.1") == 1)
    }

    @Test func twoOfAKindNeedTwo() {
        var g = dig("sherd.2 . .", requests: [four[2]])
        #expect(g.readiness(["sherd.2", "sherd.2"]) == [true, false] && g.spots(for: ["sherd.2", "sherd.2"]) == nil)
        g.state.cells[2].piece = Piece(id: 50, item: "sherd.2")
        #expect(g.spots(for: ["sherd.2", "sherd.2"]) == [0, 2])
        g.perform(.give("two"))
        #expect(g.loose.isEmpty)
    }

    @Test func theyComeFromWhoeverIsThere() {
        let g = dig(".", requests: four)
        #expect(four.map(g.guest) == ["a", "b", nil, "a"])
    }

    @Test func aPitIsDoneWhenNothingIsLeftInItAndNobodyAsks() {
        var g = dig("""
        1 sherd.1 .
        tool.1 tool.1 .
        """, finds: ["tin": [0]], requests: [Request("crumb", .host, "sherd.1")])
        #expect(!g.perform(.give("crumb")).contains(.pitDone(0)) && !g.isPitDone)
        #expect(g.perform(.goOn) == [.refused(.notPossible, at: nil)])
        #expect(g.perform(.merge(from: 4, to: 3)).last == .pitDone(0))
        #expect(g.isPitDone && !g.isLastPit)
    }
}

@Suite struct Visits {
    private let pits = [Pit("One", earth: [1], finds: [cup], requests: []), Pit("Two", earth: [2, 2], finds: [jar, tin], requests: [Request("jar", .host, "sherd.7")])]

    @Test func twoComeAlongAndTheSourcesStandInTheCorners() {
        var g = Outing(book: visit(pits).book)
        #expect(!g.isUnderway && g.pit == nil && g.perform(.tap(15)) == [] && g.perform(.move(from: 0, to: 1)) == [.refused(.notPossible, at: 0)])
        #expect(g.perform(.setOut(with: ["a"], seed: 4)) == [.refused(.notPossible, at: nil)])
        #expect(g.perform(.setOut(with: ["a", "a"], seed: 4)) == [.refused(.notPossible, at: nil)])
        #expect(g.perform(.setOut(with: ["cat", "b"], seed: 4)) == [.pitOpened(0)])
        #expect(g.isUnderway && g.state.guests == ["cat", "b"] && g.pit?.title == "One")
        #expect(g.piece(at: 15)?.item == "roll.1" && g.piece(at: 19)?.item == "sieve.1" && g.freeSpots == Array(5..<15) + [16, 17, 18])
        #expect(g.perform(.setOut(with: ["a", "b"], seed: 4)) == [.refused(.notPossible, at: nil)], "one afternoon at a time")
    }

    @Test func theBestThingsComeAlongToTheNextPit() {
        var g = visit(pits) { $0.carry = 3; $0.tray = 2 }
        g.clearEverything()
        for (spot, id) in zip(0..<7, ["tool.1", "sherd.6", "tool.3", "sherd.1", "tool.5", "sherd.4", "tool.2"] as [ItemID]) { g.state.cells[spot].piece = Piece(id: 100 + spot, item: id) }
        #expect(g.perform(.goOn) == [.pitOpened(1)])
        #expect(g.state.cells.filter { $0.earth == 0 }.compactMap(\.piece?.item).filter { !g.book[$0].isProducer }.sorted() == ["sherd.4", "sherd.6", "tool.5"])
        #expect(g.state.tray.map(\.item) == ["tool.3", "tool.2"], "the next best wait in the tray, and the crumbs go back")
        #expect(g.earth.prefix(10).allSatisfy { $0 == 2 } && g.state.buried.count == 2 && g.isLastPit)
    }

    @Test func goingHomeBringsTheFindsAPostcardAndAPresent() {
        var g = visit(pits, present: Reward(coins: 20, items: ["parcel.4"]))
        #expect(g.perform(.goHome(someday)) == [.refused(.notPossible, at: nil)])
        g.clearEverything()
        g.state.bag = [Keepsake("cup")]
        g.perform(.goOn)
        #expect(g.isLastPit && g.perform(.goHome(someday)) == [.refused(.notPossible, at: nil)], "there's still something in the ground")
        g.clearEverything()
        g.state.bag += [Keepsake("tin"), Keepsake("jar")]
        g.perform(.mend("jar", .white))
        #expect(g.perform(.goOn) == [.refused(.notPossible, at: nil)], "that was the last one")
        let card = Postcard(guests: ["a", "b"], day: someday)
        #expect(g.perform(.goHome(someday)) == [.wentHome(card, present: Reward(coins: 25, items: ["parcel.4"]))], "what's in the tin goes home too")
        #expect(g.state.kept.map(\.id) == ["cup", "jar"] && g.state.kept[1].seam == .white && g.state.bag.isEmpty)
        var home = Outing.State()
        (home.kept, home.postcards, home.random, home.nextID, home.seen) = (g.state.kept, [card], g.state.random, g.state.nextID, g.state.seen)
        #expect(!g.isUnderway && g.state == home, "nothing else is left of the afternoon")
    }

    @Test func everyVisitHasItsOwnPitsAndTheLastOneComesAgain() {
        let book = book(columns: 5, rows: 4, [cup, jar, tin].map { Visit([Pit($0.name, earth: [1, 1], finds: [$0], requests: [])], present: Reward()) })
        var g = Outing(book: book)
        for (title, number) in [("Cup", 0), ("Jar", 1), ("Tin", 2), ("Tin", 2)] {
            #expect(g.visitNumber == number)
            g.perform(.setOut(with: ["a", "b"], seed: 3))
            #expect(g.pit?.title == title && g.visitNumber == number && g.state.buried.count == 1)
            g.clearEverything()
            g.perform(.goHome(someday))
        }
        #expect(g.state.postcards.count == 4)
    }

    @Test func luckPicksWhereThereIsMoreThanNeeded() {
        let requests = ["f", "e", "d", "c", "b", "a"].enumerated().map { Request(RequestID($0.element), .host, ItemID("tool.\($0.offset + 1)")) }
        var finds: Set<ItemID> = [], asked: Set<[RequestID]> = []
        for seed in 0..<60 as Range<UInt64> {
            let g = visit([Pit("One", earth: [1, 1], finds: [cup, tin, box], hides: 2, requests: requests, asks: 4)], seed: seed)
            #expect(g.state.buried.count == 2 && g.state.requests.count == 4 && g.state.requests == g.state.requests.sorted(by: >), "in the order of the list")
            finds.formUnion(g.state.buried.map(\.id))
            asked.insert(g.state.requests)
        }
        #expect(finds == ["cup", "tin", "box"] && asked.count > 8)
    }
}

@Suite struct Undoing {
    @Test func aMergeComesApartAndTheEarthLiesBack() {
        var g = dig("""
        1:sherd.1 1
        tool.1 tool.1
        """, finds: ["tin": [1]])
        let before = g.state
        g.perform(.merge(from: 3, to: 2))
        g.perform(.merge(from: 2, to: 3))
        #expect(g.perform(.undo) == [.undone])
        #expect(g.state == before)
        #expect(g.perform(.undo) == [.refused(.notPossible, at: nil)])
    }

    @Test func theSameTapGivesTheSameThingAgain() {
        var g = visit([Pit("One", earth: [1, 1], finds: [cup], requests: [])])
        g.perform(.tap(15))
        let first = g.state
        g.perform(.undo)
        g.perform(.tap(15))
        #expect(g.state == first)
    }

    @Test func tenStepsAtMostAndOnlyWhatChangedSomething() {
        var g = dig("tool.1 . roll.1 1")
        for i in 0..<12 { g.perform(.move(from: i % 2, to: 1 - i % 2)) }
        #expect(g.undoSteps == 10)
        g = dig("tool.1 . roll.1 1")
        g.perform(.move(from: 0, to: 3))
        g.perform(.tap(0))
        #expect(g.undoSteps == 0)
    }

    @Test func whatWasGivenStaysGivenAndASeamStaysASeam() {
        var g = dig("tool.1 . sherd.1", requests: [Request("brush", .host, "tool.1")])
        g.perform(.move(from: 2, to: 1))
        g.perform(.give("brush"))
        #expect(g.undoSteps == 0)
        g.state.bag = [Keepsake("jar")]
        g.perform(.move(from: 1, to: 2))
        g.perform(.mend("jar", .gold))
        #expect(g.undoSteps == 0)
    }
}

@Suite struct Waiting {
    @Test func theBoardWaitsAsItWas() throws {
        var g = visit([Pit("One", earth: [2, 3], finds: [cup, jar], requests: [Request("bucket", .guest(1), "tool.3")])], seed: 8)
        for _ in 0..<5 { g.perform(.tap(15)); g.perform(.tap(19)) }
        while let pair = g.pairs.first { g.perform(.merge(from: pair.from, to: pair.to)) }
        g.state.tray = [Piece(id: 70, item: "sherd.2")]
        g.state.kept = [Keepsake("spoon")]
        g.perform(.mend("jar", .paint(4)))
        let saved = try JSONDecoder().decode(Outing.State.self, from: JSONEncoder().encode(g.state))
        #expect(saved == g.state && Outing(book: g.book, state: saved).state == g.state)
    }

    @Test func theSameMovesAlwaysGiveTheSameAfternoon() {
        func play() -> Outing.State {
            var g = visit([Pit("One", earth: [1, 2], finds: [cup], requests: [])], seed: 12)
            for i in 0..<60 {
                g.perform(.tap(i.isMultiple(of: 2) ? 15 : 19))
                if let pair = g.pairs.first { g.perform(.merge(from: pair.from, to: pair.to)) }
            }
            return g.state
        }
        #expect(play() == play())
    }

    /// An update may change the pits while somebody is in the middle of one.
    @Test func aBoardThatNoLongerFitsIsLaidOutAgain() {
        let pit = Pit("One", earth: [2, 3], finds: [cup, jar], requests: [Request("bucket", .host, "tool.3")])
        let g = visit([pit, pit])
        func reopened(_ change: (inout Outing.State) -> Void) -> Outing {
            var state = g.state
            change(&state)
            return Outing(book: g.book, state: state)
        }
        let broken: [(inout Outing.State) -> Void] = [
            { $0.requests = ["bucket", "gone"] }, { $0.pit = 5 }, { $0.cells.removeLast() }, { $0.cells[12].piece = Piece(id: 60, item: "gone.3") }, { $0.buried = [.init("gone", [0])] }, { $0.tray = [Piece(id: 60, item: "gone.1")] },
        ]
        for change in broken {
            let again = reopened(change)
            #expect(again.isUnderway && again.state.cells.count == 20 && again.state.requests == ["bucket"] && again.state.buried.count == 2 && again.state.tray.isEmpty && again.state.guests == ["a", "b"])
        }
        let found = reopened { $0.requests = ["gone"]; $0.bag = [Keepsake("cup")] }
        #expect(found.state.buried.map(\.id) == ["jar"] && found.state.bag.map(\.id) == ["cup"], "nobody finds the same thing twice")
    }
}
