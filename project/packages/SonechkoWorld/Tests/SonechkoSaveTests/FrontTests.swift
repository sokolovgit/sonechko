import Foundation
import HearthCore
import SonechkoArt
import SonechkoContent
@testable import SonechkoSave
import Testing

@Suite struct Fronts {
    @Test func aNewHouseHasEverythingButAName() {
        let front = House().front
        #expect(front.name.isEmpty)
        for part in Front.Part.allCases {
            #expect(part.shapes.indices.contains(front[part].shape), "\(part)")
            #expect(Paint.all.indices.contains(front[part].paint), "\(part)")
            #expect(Set(part.shapes).count == part.shapes.count)
        }
    }

    @Test func thereIsEnoughToChooseFrom() {
        let least: [Front.Part: Int] = [.roof: 3, .walls: 3, .door: 4, .shutters: 3, .boxes: 4, .lamp: 3]
        for (part, count) in least { #expect(part.shapes.count >= count, "\(part)") }
    }

    @Test func theFirstTwoShapesAreFreeAndSoIsNone() {
        var house = House()
        for part in Front.Part.allCases {
            #expect(part.shapes.indices.filter { house.owns($0, of: part) } == [0, 1], "\(part)")
            #expect(house.owns(Front.Look.none, of: part))
        }
        house.frontShapes[.door] = [3]
        #expect(house.owns(3, of: .door) && !house.owns(2, of: .door) && !house.owns(3, of: .roof))
    }

    @Test func undoNeverTakesAwayWhatSheBought() {
        let before = House()
        var house = before
        house.front[.roof] = Front.Look(2, 10)
        house.frontShapes[.roof] = [2]
        house.shapes["bed"] = [3]
        house.goBack(to: before)
        #expect(house.front == before.front)
        #expect(house.owns(2, of: .roof) && house.shapes["bed"] == [3])
    }

    @Test func aFrontSurvivesSaving() throws {
        var save = SaveFile.fresh()
        save.house.front[.roof] = Front.Look(2, 10)
        save.house.front[.shutters] = Front.Look(Front.Look.none, 4)
        save.house.front.rename("Тиха хата")
        save.house.frontShapes = [.roof: [2, 3]]
        save.progress.plate = true
        save.progress.room = 2
        let opened = try SaveFile(data: save.data())
        #expect(opened.house == save.house && opened.progress == save.progress)
        #expect(opened.house.front[.shutters].shape == Front.Look.none, "Shutters she took down stay down")
    }

    /// A save from before there was a front gets the one of a new game.
    @Test func anOldSaveGetsAFront() throws {
        var json = try #require(JSONSerialization.jsonObject(with: SaveFile.fresh().data()) as? Upgrade.JSON)
        var house = try #require(json["house"] as? Upgrade.JSON), progress = try #require(json["progress"] as? Upgrade.JSON)
        for field in ["front", "frontShapes"] { house[field] = nil }
        for field in ["plate", "room"] { progress[field] = nil }
        json["house"] = house
        json["progress"] = progress
        let save = try SaveFile(data: JSONSerialization.data(withJSONObject: json))
        #expect(save.house.front == Front() && save.house.frontShapes.isEmpty)
        #expect(!save.progress.plate && save.progress.room == nil)
    }

    /// Every evening in the album keeps a house of its own, and that one may be older than the front too.
    @Test func anEveningFromBeforeTheFrontStillOpens() throws {
        var save = SaveFile.fresh()
        save.progress.evenings[0] = Evening(house: save.house, family: save.family)
        var json = try #require(JSONSerialization.jsonObject(with: save.data()) as? Upgrade.JSON)
        var progress = try #require(json["progress"] as? Upgrade.JSON), evenings = try #require(progress["evenings"] as? Upgrade.JSON)
        var evening = try #require(evenings["0"] as? Upgrade.JSON), house = try #require(evening["house"] as? Upgrade.JSON)
        for field in ["front", "frontShapes"] { house[field] = nil }
        evening["house"] = house
        evenings["0"] = evening
        progress["evenings"] = evenings
        json["progress"] = progress
        #expect(try SaveFile(data: JSONSerialization.data(withJSONObject: json)).progress.evenings == save.progress.evenings)
    }
}

@Suite struct Plates {
    private func name(_ text: String) -> String {
        var front = Front()
        front.rename(text)
        return front.name
    }

    @Test func aNameHasUpToFourteenLetters() {
        #expect(name("Our one room") == "Our one room")
        #expect(name(String(repeating: "W", count: 40)).count == Front.letters)
        #expect(name("Будинок під старою липою") == "Будинок під стар")
        // Spaces don't count.
        #expect(name("The Lemon House") == "The Lemon House")
        #expect(name("The Lemon House").filter { $0 != " " }.count == 13)
    }

    @Test func everyScriptCountsTheSame() {
        for letter in ["Ї", "й", "é", "家", "ش", "👨‍👩‍👧"] { #expect(name(String(repeating: letter, count: 20)).count == 14, "\(letter)") }
    }

    @Test func spacesAndLineBreaksAreTidied() {
        #expect(name("  The \n  Nest  ") == "The Nest")
        #expect(name("   ").isEmpty)
        // While she's still typing, the space after a word has to stay.
        #expect(Front.plate("The ") == "The ")
    }
}

@Suite struct Windows {
    private let everyone = Story.chapters.indices.map { i in Story.chapters.prefix(i + 1).flatMap(\.arrives).reduce(into: [PersonID]()) { if !$0.contains($1) { $0.append($1) } } }

    @Test(arguments: 0...4) func onlyTheFamilyIsBehindThem(stage: Int) {
        var family = Family(), random = SeededRandom(seed: 3)
        family.child.look.build = stage == 4 ? .child : .baby
        let plan = FrontPlan(stage: stage)
        for _ in 0..<300 {
            let seats = family.windows(plan, everyone[stage], using: &random)
            #expect(seats.flatMap(\.self).sorted() == everyone[stage].sorted())
            for (window, who) in zip(plan.windows, seats) {
                #expect(who.count <= (window.glass.width > 110 ? 3 : 1))
                #expect(stage == 4 || who != [.child], "A baby is never alone")
            }
        }
    }

    @Test func anEmptyHouseHasEmptyWindows() {
        var random = SeededRandom(seed: 1)
        #expect(Family().windows(FrontPlan(stage: 0), [], using: &random) == [[]])
    }
}

@Suite struct Plans {
    @Test(arguments: 0...4) func aFingerFindsEveryPart(stage: Int) {
        let plan = FrontPlan(stage: stage)
        func middle(_ r: CGRect) -> CGPoint { CGPoint(x: r.midX, y: r.midY) }
        #expect(plan.part(at: middle(plan.doorFrame)) == .door)
        for lamp in plan.lamps { #expect(plan.part(at: lamp) == .lamp) }
        for w in plan.windows {
            #expect(plan.part(at: middle(w.glass)) == .shutters)
            #expect(plan.part(at: CGPoint(x: w.glass.midX, y: w.glass.maxY + 28)) == .boxes)
            #expect(w.room <= min(stage, 3))
        }
        #expect(plan.part(at: CGPoint(x: 200, y: stage < 2 ? -70 : -500)) == .roof)
        #expect(plan.part(at: CGPoint(x: 10, y: 360)) == .walls)
        #expect(plan.part(at: CGPoint(x: 200, y: 900)) == nil)
    }

    @Test func theWholeHouseFitsOnEveryPhone() {
        for screen in [CGSize(width: 375, height: 667), CGSize(width: 402, height: 874), CGSize(width: 440, height: 956)] {
            for stage in 0...4 {
                let plan = FrontPlan(stage: stage), view = plan.view(on: screen), half = CGSize(width: screen.width * view.scale / 2, height: screen.height * view.scale / 2)
                let seen = CGRect(x: view.centre.x - half.width, y: view.centre.y - half.height, width: half.width * 2, height: half.height * 2)
                #expect(seen.contains(CGRect(x: -48, y: plan.chimney.y, width: stage > 0 ? 896 : 496, height: 464 - plan.chimney.y)), "stage \(stage) on \(screen)")
            }
        }
    }
}

@Suite struct FrontPictures {
    @Test func everyShapeDraws() {
        for part in Front.Part.allCases {
            for shape in part.shapes.indices {
                var front = Front()
                front[part] = Front.Look(shape, shape * 5)
                for piece in FrontPlan(stage: 1).pieces(front, .winter, .night) where piece.part == part { #expect(Sprite.front(piece.art).image(width: 40, scale: 1) != nil) }
                #expect(Sprite.front(.wall(front, stage: 2, .autumn, .evening)).image(width: 60, scale: 1) != nil)
                #expect(Sprite.house(front, stage: 2, .winter, .night).image(width: 60, scale: 1) != nil)
                #expect(Sprite.front(.sample(part, front[part])).image(width: 40, scale: 1) != nil)
            }
        }
    }

    @Test func nobodyStandsBesideTheGlass() {
        for w in (0...4).flatMap({ FrontPlan(stage: $0).windows }) {
            for n in 1...3 {
                let places = (0..<n).map { FrontPlan.stand($0, of: n, in: w.glass).x }
                #expect(Set(places).count == n && places.allSatisfy { 0 < $0 && $0 < w.glass.width })
            }
        }
    }

    @Test func everyStageSeasonAndHourDraws() {
        for stage in 0...4 {
            for season in Season.allCases {
                for light in Daylight.allCases {
                    for art in [FrontArt.wall(Front(), stage: stage, season, light), .yard(stage: stage, season, light), .plate("Тиха хата", width: 200, season, light), .pane(width: 160, height: 172, Inside(), light, .curtains)] { #expect(Sprite.front(art).image(width: 40, scale: 1) != nil) }
                }
            }
        }
    }
}
