import Foundation
import HearthCore
import HearthOuting
import SonechkoArt
import SonechkoContent
@testable import SonechkoSave
import Testing

/// A real game from each version that was ever on a phone, with the names changed. Add one for every release that changes saves.
private func old(_ version: Int) throws -> Data {
    try Data(contentsOf: #require(Bundle.module.url(forResource: "v\(version)", withExtension: "json", subdirectory: "Saves")))
}

private func inEmptyFolder(_ body: (URL) throws -> Void) rethrows {
    let folder = URL.temporaryDirectory.appending(path: "saves-\(UUID())")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

@Suite struct OldSaves {
    @Test func theFirstPlaytestStillOpens() throws {
        let save = try SaveFile(data: old(1))
        #expect(save.state.level == 9)
        #expect(save.state.placed.count == 10 && save.state.placed.last == "sink")
        #expect(save.state.stats.merges == 862 && save.state.stats.ladybugs == 2)
        #expect(save.family.names[.cat] == "Biscuit")
        #expect(save.progress.created == [.a, .b, .cat])
        #expect(save.version == SaveFile.version)
    }

    /// The board from the first playtest: 44 loose things of 16 families, coins and stars in between.
    @Test func itsBoardIsTidyNow() throws {
        let save = try SaveFile(data: old(1)), book = World.book, engine = Engine(book: book, state: save.state)
        #expect(save.state.chapter == 1 && save.state.part == 0)
        #expect(save.state.coins == 1574 + 110 * 10 + 2 + 6 + 15 + 36)
        #expect(save.state.energy == 74 + 5 + 12)
        #expect(save.state.belt == [.scissors: 3])
        let pieces = save.state.cells.compactMap { $0.cover == .open ? $0.piece : nil }
        #expect(pieces.allSatisfy { book[$0.item].isGood ? engine.cast.contains(book[$0.item].chain) : true })
        for producer in ["sew.5", "bench.5", "pot.5", "hutch.4"] as [ItemID] { #expect(engine.spots(holding: producer).count == 1, "\(producer)") }
        #expect(save.state.shelf.map(\.item) == ["can.4"] && Set(save.state.baskets.keys) == ["toy", "wool", "green", "berry", "can"])
        #expect(save.state.doorstep.map(\.item) == ["bench.1", "hutch.1", "pot.1"])
        #expect(save.state.wishes.count == 4)
        var curtains = Furnishing.byProject["curtains"]!.offers[2]
        curtains.shape = 0
        #expect(save.house.finishes["curtains"] == curtains && save.house.finishes.count == 10, "every piece keeps the look it had")
        #expect(save.house.finishes.values.allSatisfy { $0.shape == 0 })
        #expect(engine.freeSpots.count >= book.balance.roomKept)
        // Rows of later rooms are closed, and what lay there was carried down.
        let later = book.balance.columns * (book.balance.rows - book.balance.rowsByChapter[1])
        #expect(save.state.cells.prefix(later).allSatisfy { $0.cover == .shut } && save.state.cells.dropFirst(later).allSatisfy { $0.cover != .shut })
    }

    @Test func missingFieldsGetTheirDefaults() throws {
        var json = try #require(JSONSerialization.jsonObject(with: SaveFile.fresh().data()) as? Upgrade.JSON)
        json["settings"] = ["music": 0.2]
        var state = try #require(json["state"] as? Upgrade.JSON)
        state["storage"] = nil
        state["stats"] = ["merges": 5]
        json["state"] = state
        let save = try SaveFile(data: JSONSerialization.data(withJSONObject: json))
        #expect(save.settings.music == 0.2)
        #expect(save.settings.haptics == GameSettings().haptics)
        #expect(save.state.stats.merges == 5)
        #expect(save.state.stats.taps == 0)
        #expect(!save.state.storage.isEmpty)
    }

    @Test func savingAndOpeningChangesNothing() throws {
        let save = try SaveFile(data: old(1))
        #expect(try SaveFile(data: save.data()) == save)
    }
}

@Suite struct Houses {
    @Test func patternsComeFromTheBoardAndFromTheCat() {
        var state = SaveFile.fresh().state
        #expect(House.patterns(state) == Set(Cloth.Pattern.free))
        state.seen.insert("toy.5")
        state.placed.append("catbed")
        #expect(House.patterns(state) == Set(Cloth.Pattern.free + [.blocks, .paws]))
        #expect(House.pattern(from: "toy.5") == .blocks && House.pattern(from: "toy.4") == nil)
        let families = World.book.goods.filter { World.book.chains[$0]!.top >= House.patternLevel }
        #expect(Set(House.patternOf.keys) == Set(families))
        #expect(Set(House.patternOf.values).union(Cloth.Pattern.free).union([.paws]) == Set(Cloth.Pattern.allCases))
    }

    @Test func aHouseSurvivesSaving() throws {
        var save = SaveFile.fresh()
        save.house.finishes["bed"] = Finish(shape: 2, wood: 9, paint: 4, cloth: Cloth(.keys, 3, 7, size: 2))
        save.house.walls[0] = Wall(Cloth(.stars, 1, 2), mural: .night, panel: 5)
        save.house.floors[0] = Floor(.tiles, 3, 8)
        save.house.shifts["bed"] = Shift(x: 12, y: -4, flipped: true)
        save.house.things = [Thing("clay.6", place: "shelf.0", person: .a, since: Date(timeIntervalSince1970: 1_800_000_000))]
        #expect(try SaveFile(data: save.data()).house == save.house)
    }
}

@Suite struct DaysOut {
    /// An afternoon with a few merges behind it.
    private func afternoon() -> Outing {
        var outing = Outing(book: OldWall.book)
        outing.perform(.setOut(with: [.a, .cat], seed: 5))
        for _ in 0..<5 { for source in [35, 41] { outing.perform(.tap(source)) } }
        while let pair = outing.pairs.first { outing.perform(.merge(from: pair.from, to: pair.to)) }
        return outing
    }

    @Test func theBoardAtTheWallWaitsInTheSave() throws {
        var save = SaveFile.fresh()
        let outing = afternoon()
        #expect(outing.isUnderway && outing.state.cells.contains { $0.earth > 0 && $0.piece != nil })
        save.outings.wall = outing.state
        save.outings.hasReadWallInvitation = true
        let opened = try SaveFile(data: save.data())
        #expect(opened.outings == save.outings)
        #expect(Outing(book: OldWall.book, state: opened.outings.wall).state == outing.state)
    }

    @Test func findsSeamsAndPostcardsAreKept() throws {
        var save = SaveFile.fresh(), jug = Keepsake("find.10")
        jug.seam = .paint(14)
        jug.isClean = true
        save.outings.wall.kept = [Keepsake("find.1"), jug]
        save.outings.wall.postcards = [Postcard(guests: [.b, .gran], day: Date(timeIntervalSince1970: 1_800_000_000))]
        #expect(try SaveFile(data: save.data()).outings == save.outings)
    }

    /// A child grows up, but not on a postcard.
    @Test func postcardsRememberHowEverybodyLooked() throws {
        var save = SaveFile.fresh()
        save.outings.wallPictures = [Snapshot(family: save.family, chapter: 2)]
        save.family.child.look.build = .child
        save.family.a.name = "Somebody else"
        let opened = try SaveFile(data: save.data())
        #expect(opened.outings == save.outings)
        #expect(opened.outings.wallPictures[0].family.child.look.build == .baby && opened.family.child.look.build == .child)
    }

    /// The line on a thing at home has the colour that was chosen at the wall, and gold is what it comes in.
    @Test func theLineOnAFindKeepsItsColour() {
        #expect(Seam.gold.paint == nil && Seam.white.paint == 0 && Seam.paint(20).paint == 20)
        var jug = Thing("find.10", place: nil, person: nil, since: .now, paint: Seam.paint(14).paint)
        #expect(jug.sprite == .wall(.keepsake("find.10", .mended(14))))
        jug.paint = nil
        #expect(jug.sprite == .wall(.keepsake("find.10", .mended(nil))))
        #expect(Thing("clay.6", place: nil, person: nil, since: .now).sprite == .item("clay.6"))
    }

    @Test func nobodyHasBeenAnywhereInAnOldSave() throws {
        let save = try SaveFile(data: old(1))
        #expect(save.outings == Outings() && !OldWall.isInvited(save.state), "that kitchen has a sink and nothing else")
    }

    /// Whatever a later version remembers on top of this, an afternoon that's going on has to open with it.
    @Test func whatAnAfternoonDoesntKnowYetIsFilledIn() throws {
        var save = SaveFile.fresh()
        save.outings.wall = afternoon().state
        var json = try #require(JSONSerialization.jsonObject(with: save.data()) as? Upgrade.JSON), outings = try #require(json["outings"] as? Upgrade.JSON), wall = try #require(outings["wall"] as? Upgrade.JSON)
        (wall["tray"], wall["seen"], outings["hasReadWallInvitation"]) = (nil, nil, nil)
        outings["wall"] = wall
        json["outings"] = outings
        let opened = try SaveFile(data: JSONSerialization.data(withJSONObject: json)).outings
        #expect(opened.wall.cells == save.outings.wall.cells && opened.wall.tray.isEmpty && opened.wall.seen.isEmpty && !opened.hasReadWallInvitation)
    }

    @Test func theCaretakerHasANameAndAFace() {
        var family = Family()
        #expect(family.name(.caretaker) == "The caretaker")
        #expect([family.a, family.b, family.gran].allSatisfy { $0.look != family[.caretaker].look })
        family[.caretaker].name = "Somebody else"
        #expect(family == Family(), "nobody in the family changes")
    }
}

@Suite struct Folder {
    @Test func theFirstUpdateKeepsACopyOfTheOriginal() throws {
        try inEmptyFolder { url in
            try old(1).write(to: url.appending(path: "save.json"))
            guard case let .save(save) = SaveFolder(url).load() else { Issue.record("The save didn't open"); return }
            SaveFolder(url).write(save)
            let names = try FileManager.default.contentsOfDirectory(atPath: url.path)
            #expect(names.contains { $0.hasPrefix("before-update-v1-") })
            guard case .save = SaveFolder(url).load() else { Issue.record("The updated save didn't open"); return }
        }
    }

    @Test func aDamagedSaveFallsBackToTheBackup() throws {
        try inEmptyFolder { url in
            try Data("half a fi".utf8).write(to: url.appending(path: "save.json"))
            try old(1).write(to: url.appending(path: "save.backup.json"))
            guard case let .save(save) = SaveFolder(url).load() else { Issue.record("The backup didn't open"); return }
            #expect(save.state.level == 9)
        }
    }

    @Test func anUnreadableSaveIsNeverOverwritten() throws {
        try inEmptyFolder { url in
            let broken = Data("not a save".utf8), folder = SaveFolder(url)
            try broken.write(to: url.appending(path: "save.json"))
            guard case let .putAside(copy) = folder.load() else { Issue.record("It should have been put aside"); return }
            folder.write(.fresh())
            folder.write(.fresh())
            #expect(try Data(contentsOf: copy) == broken)
        }
    }

    @Test func aBrokenFileNeverReplacesAGoodBackup() throws {
        try inEmptyFolder { url in
            let folder = SaveFolder(url)
            try old(1).write(to: url.appending(path: "save.backup.json"))
            try Data("oops".utf8).write(to: url.appending(path: "save.json"))
            folder.write(.fresh())
            #expect(try SaveFile(data: Data(contentsOf: url.appending(path: "save.backup.json"))).state.level == 9)
        }
    }
}
