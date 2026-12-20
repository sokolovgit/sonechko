import Foundation
import HearthCore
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
        #expect(save.music == .init())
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
        #expect(save.settings.pace == .nowAndThen)
        #expect(save.state.stats.merges == 5)
        #expect(save.state.stats.taps == 0)
        #expect(!save.state.storage.isEmpty)
    }

    /// Every evening in the album keeps a house and a family of its own, and those may be older than anything new.
    @Test func anOldEveningGetsTheNewFieldsToo() throws {
        var save = SaveFile.fresh()
        save.progress.evenings[1] = Evening(house: save.house, family: save.family)
        var json = try #require(JSONSerialization.jsonObject(with: save.data()) as? Upgrade.JSON)
        var progress = try #require(json["progress"] as? Upgrade.JSON)
        progress["evenings"] = ["1": ["house": Upgrade.JSON(), "family": ["a": ["name": "Robin"]]]]
        json["progress"] = progress
        #expect(try SaveFile(data: JSONSerialization.data(withJSONObject: json)).progress.evenings == save.progress.evenings)
    }

    /// Copies from real phones stay out of the repo. Where there are any, they have to open.
    @Test func everyCopyFromAPhoneOpens() throws {
        let root = (0..<6).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        let files = FileManager.default.enumerator(at: root.appending(path: "private/save-backups"), includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? []
        for file in files where file.pathExtension == "json" {
            let save = try SaveFile(data: Data(contentsOf: file))
            #expect(save.version == SaveFile.version && !save.state.placed.isEmpty, "\(file.deletingLastPathComponent().lastPathComponent)")
        }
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

@Suite struct Habits {
    @Test func everybodyHasThreeToPickFrom() {
        let poses = Set(PersonAct.allCases.map(\.rawValue)), cat = Set(CatAct.allCases.map(\.rawValue))
        #expect(Set(Habit.all.keys) == [.a, .b, .cat, .child, .gran])
        for (who, habits) in Habit.all {
            #expect(habits.count == 3 && Set(habits.map(\.id)).count == 3)
            for habit in habits {
                #expect(habit.lines.count >= 3 && habit.text.count < 48, "\(habit.id)")
                #expect(habit.acts.allSatisfy { $0 == Habit.runs || (who == .cat ? cat : poses).contains($0) }, "\(habit.id)")
            }
        }
    }

    @Test func aHabitStaysAndBabiesHaveNone() throws {
        var save = SaveFile.fresh()
        save.family.pick(Habit.all[.b]![1], for: .b)
        save.family.pick(Habit.all[.cat]![0], for: .cat)
        save.family.pick(Habit.all[.child]![0], for: .child)
        let opened = try SaveFile(data: save.data())
        #expect(opened.family.habit(.b)?.id == "plants" && opened.family.habit(.cat)?.id == "loaf" && opened.family.habit(.a) == nil)
        #expect(opened.family.habit(.child) == nil, "still a baby")
    }
}

@Suite struct Sewn {
    @Test func somethingNewGoesOnForTheRightOccasion() {
        var family = Family()
        family.dress(.a, in: Clothes("raincoat", Cloth(.dots, 10, 0)))
        #expect(family.a.wardrobe.made == ["raincoat"])
        #expect(family.a.clothes(.out).contains { $0.garment == "raincoat" } && !family.a.clothes(.home).contains { $0.garment == "raincoat" })
    }

    @Test func knittedGiftsBecomeClothesOnceTheyAreDrawn() {
        for (item, garment) in Sewing.knitted { #expect(World.book.items[item] != nil && (Sewing.knitted(from: item) == nil || Garment.all[garment] != nil)) }
    }

    @Test func aPageShowsWhatSomebodyDoesNotHaveYet() {
        var wardrobe = Wardrobe()
        let all = Garment.sewn.map(\.id)
        #expect(Set(Sewing.page(0, for: wardrobe)).count == min(3, all.count))
        wardrobe.made = [all[0]]
        if all.count > 3 { #expect(!(0..<9).flatMap { Sewing.page($0, for: wardrobe) }.contains(all[0])) }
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

@Suite struct HerDrawings {
    @Test(arguments: 0...3) func newOnesHangOnAFreeBitOfWall(room: Int) {
        var house = House()
        // The kitchen has cupboards everywhere, and room for two.
        for id in 1...(room == 1 ? 2 : 3) {
            let spot = house.freeWall(in: [room], built: World.book.chapters.flatMap(\.projects).map(\.id)), w = Picture.width
            let frame = CGRect(x: spot.x - w / 2, y: spot.y - w / 2, width: w, height: w)
            for gap in Place.gaps(room) + house.pictures.map({ CGRect(x: $0.x - w / 2, y: $0.y - w / 2, width: w, height: w) }) {
                let over = frame.intersection(gap)
                #expect(over.isNull || over.width * over.height < w * w * 0.12, "picture \(id) in room \(room) hangs over \(gap)")
            }
            house.pictures.append(Picture(id: id, drawing: Drawing(), room: room, x: spot.x, y: spot.y))
        }
    }

    @Test func clothesFromOldSavesKeepTheirColours() {
        for color in 0..<PersonLook.cloths.count {
            for outfit in 0..<PersonLook.outfitNames.count {
                let who = Family.Member(name: "Robin", look: PersonLook(outfit: outfit, color: color)), tones = Garment.outfit(who.look).map(\.name)
                #expect(Set(Clothes.outfit(who.clothes(.home)).map(\.name)) == Set(tones))
                #expect(who.clothes(.home).last?.cloth.fabric.base == who.look.cloth)
            }
        }
    }

    @Test func nobodyGoesOutWithoutClothes() {
        #expect(Clothes.outfit([]).contains { $0.slot == .top })
        #expect(Clothes.outfit([Clothes("skirt", Cloth(.plain, 3))]).contains { $0.slot == .top })
        #expect(!Clothes.outfit([Clothes("dress", Cloth(.plain, 3))]).contains { $0.slot == .top })
        let dressed = Clothes.putOn(Clothes("dress", Cloth(.plain, 3)), over: [Clothes("jumper", Cloth(.plain, 1)), Clothes("boots", Cloth(.plain, 2))])
        #expect(dressed.map(\.garment) == ["boots", "dress"])
        #expect(Clothes.putOn(Clothes("jumper", Cloth(.plain, 3)), over: dressed).map(\.garment) == ["boots", "jumper"])
        #expect(Clothes.putOn(Clothes("jumper", Cloth(.plain, 3)), over: [Clothes("skirt", Cloth(.plain, 1))]).count == 2)
    }
}
