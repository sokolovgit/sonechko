import Foundation
import HearthCore
import HearthOuting
import SonechkoArt
import SonechkoContent
@testable import SonechkoSave
import Testing

/// The first playtest, with the names changed. Once there's a version after the clean page, add a real game from each one that was on a phone.
private func fromBefore() throws -> Data {
    try Data(contentsOf: #require(Bundle.module.url(forResource: "v1", withExtension: "json", subdirectory: "Saves")))
}

private func played() throws -> Data {
    var save = SaveFile.fresh()
    save.state.level = 9
    return try save.data()
}

private func inEmptyFolder(_ body: (URL) throws -> Void) rethrows {
    let folder = URL.temporaryDirectory.appending(path: "saves-\(UUID())")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

@Suite struct OldSaves {
    /// The game after the first playtest starts everybody from the first box.
    @Test func aHouseFromBeforeTheCleanPageStaysClosed() throws {
        #expect { try SaveFile(data: fromBefore()) } throws: { if case Upgrade.Failure.fromBefore(1) = $0 { true } else { false } }
        var json = try #require(JSONSerialization.jsonObject(with: played()) as? Upgrade.JSON)
        json["version"] = Upgrade.first - 1
        #expect(throws: Upgrade.Failure.self) { try SaveFile(data: JSONSerialization.data(withJSONObject: json)) }
        json["version"] = Upgrade.first
        #expect(try SaveFile(data: JSONSerialization.data(withJSONObject: json)).state.level == 9)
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

    @Test func anOldPostcardGetsTheNewFieldsToo() throws {
        var save = SaveFile.fresh()
        save.outings.wallPictures = [Snapshot(family: save.family, chapter: 1)]
        var json = try #require(JSONSerialization.jsonObject(with: save.data()) as? Upgrade.JSON)
        var outings = try #require(json["outings"] as? Upgrade.JSON)
        outings["wallPictures"] = [["family": ["a": ["name": "Robin"]], "chapter": 1]]
        json["outings"] = outings
        #expect(try SaveFile(data: JSONSerialization.data(withJSONObject: json)).outings.wallPictures == save.outings.wallPictures)
    }

    /// Copies from real phones stay out of the repo. Where there are any, they open, or are known to be older than the clean page.
    @Test func everyCopyFromAPhoneIsUnderstood() throws {
        let root = (0..<6).reduce(URL(filePath: #filePath)) { url, _ in url.deletingLastPathComponent() }
        let files = FileManager.default.enumerator(at: root.appending(path: "private/save-backups"), includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? []
        for file in files where file.pathExtension == "json" {
            do { #expect(try SaveFile(data: Data(contentsOf: file)).version == SaveFile.version) } catch Upgrade.Failure.fromBefore {}
        }
    }

    @Test func savingAndOpeningChangesNothing() throws {
        let save = try SaveFile(data: played())
        #expect(try SaveFile(data: save.data()) == save)
    }

    /// The hand that shows how paper goes on comes once. A house from before it hasn't seen it yet.
    @Test func theHandThatPaintsComesOnce() throws {
        var json = try #require(JSONSerialization.jsonObject(with: played()) as? Upgrade.JSON), progress = try #require(json["progress"] as? Upgrade.JSON)
        progress["paintHintShown"] = nil
        json["progress"] = progress
        #expect(try !SaveFile(data: JSONSerialization.data(withJSONObject: json)).progress.paintHintShown)
        var save = SaveFile.fresh()
        save.progress.paintHintShown = true
        #expect(try SaveFile(data: save.data()).progress.paintHintShown)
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
        for seam in [Seam.gold, .white, .paint(20)] { #expect(Seam(paint: seam.paint) == seam) }
        func look(_ item: ItemID, _ paint: Int?) -> Sprite { House().sprite(Thing(item, place: nil, person: nil, since: .now, paint: paint), Family(), [.a, .b]) }
        #expect(look("find.10", 14) == .wall(.keepsake("find.10", .mended(14))) && look("find.10", nil) == .wall(.keepsake("find.10", .mended(nil))))
        #expect(look("find.1", 14) == .wall(.keepsake("find.1", .clean)), "nothing to mend, nothing to paint")
        #expect(look("clay.6", nil) == .item("clay.6") && look("clay.6", 14) == .painted("clay.6", 14))
    }

    @Test func aSaveFromBeforeTheWallHasBeenNowhere() throws {
        var json = try #require(JSONSerialization.jsonObject(with: SaveFile.fresh().data()) as? Upgrade.JSON)
        json["outings"] = nil
        let save = try SaveFile(data: JSONSerialization.data(withJSONObject: json))
        #expect(save.outings == Outings() && !OldWall.isInvited(save.state))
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

@Suite struct Walls {
    /// A tapestry, the quilt and a picture in one room never lie on top of each other.
    @Test(arguments: 0..<4) func whatHangsKeepsClearOfTheRest(room: Int) throws {
        var house = House()
        let built = World.book.chapters.flatMap(\.projects).map(\.id), hook = try #require(Perch.all.first { $0.room == room && $0.kind == .hang })
        house.things = [Thing("cloth.11", place: hook.id, person: .a, since: .now)]
        let w = hook.width(of: "cloth.11"), tapestry = CGRect(x: hook.x - w / 2, y: hook.y, width: w, height: w)
        #expect(w > 60)
        let at = house.freeWall(in: [0, 1, 2, 3], built: built, size: Quilt.size(1)), size = Quilt.size(1)
        #expect(at.room != room || !CGRect(x: at.x - size.width / 2, y: at.y - size.height / 2, width: size.width, height: size.height).intersects(tapestry))
        house.quilt = Hook(room: room, x: hook.x, y: hook.y + 30)
        #expect(house.isCovered(hook, by: "cloth.12", built: []))
    }
}

@Suite struct Places {
    @Test func theAtticHasRoomForATapestryAndTheNurseryDoesNot() throws {
        let built = World.book.chapters.flatMap(\.projects).map(\.id), house = House()
        func covers(_ room: Int) throws -> Bool { house.isCovered(try #require(Perch.all.first { $0.room == room && $0.kind == .hang }), by: "cloth.11", built: built) }
        #expect(try !covers(3) && covers(2))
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
    @Test func anOldHouseIsPutAsideAndANewOneBegins() throws {
        try inEmptyFolder { url in
            let before = try fromBefore(), folder = SaveFolder(url)
            try before.write(to: url.appending(path: "save.json"))
            try before.write(to: url.appending(path: "save.backup.json"))
            guard case let .fromBefore(copy) = folder.load() else { Issue.record("It should have been put aside"); return }
            folder.write(.fresh())
            folder.write(.fresh())
            #expect(try Data(contentsOf: copy) == before)
            guard case let .save(save) = folder.load() else { Issue.record("The new house didn't open"); return }
            #expect(save.state.placed.isEmpty)
        }
    }

    @Test func aDamagedSaveFallsBackToTheBackup() throws {
        try inEmptyFolder { url in
            try Data("half a fi".utf8).write(to: url.appending(path: "save.json"))
            try played().write(to: url.appending(path: "save.backup.json"))
            guard case let .save(save) = SaveFolder(url).load() else { Issue.record("The backup didn't open"); return }
            #expect(save.state.level == 9)
        }
    }

    @Test func aDamagedSaveIsKeptWhenTheBackupOpens() throws {
        try inEmptyFolder { url in
            let broken = Data("half a fi".utf8)
            try broken.write(to: url.appending(path: "save.json"))
            try played().write(to: url.appending(path: "save.backup.json"))
            guard case .save = SaveFolder(url).load() else { Issue.record("The backup didn't open"); return }
            let kept = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil).filter { $0.lastPathComponent.hasPrefix("unreadable-") }
            #expect(try kept.map { try Data(contentsOf: $0) } == [broken])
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
            try played().write(to: url.appending(path: "save.backup.json"))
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
