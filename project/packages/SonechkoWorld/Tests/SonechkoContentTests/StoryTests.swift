import CoreGraphics
import Foundation
import HearthCore
import SonechkoArt
import SonechkoContent
import Testing

private let projects = World.book.chapters.flatMap(\.projects)
private let atTheFront: [Line] = Story.naming + [Story.named, Story.namedLater]
private let allLines: [Line] = Story.chapters.flatMap { $0.opening + $0.welcome + $0.finale } + Story.projects.values.flatMap(\.done) + atTheFront + HouseWishes.allLines

@Test func everyProjectHasAStoryAndAPlace() {
    for p in projects {
        #expect(Story.projects[p.id]?.done.isEmpty == false, "\(p.id) has no story")
        #expect(Furnishing.byProject[p.id.rawValue]?.room == World.book.chapterIndex(of: p.id), "\(p.id) has no place in its room")
    }
    #expect(Story.projects.count == projects.count)
    #expect(Furnishing.all.count == projects.count)
    #expect(Story.chapters.count == World.book.chapters.count)
}

@Test func everyMoodCanBeDrawn() {
    for line in allLines { #expect(Mood(rawValue: line.mood) != nil, "\(line.mood): \(line.text)") }
}

@Test func namesAreFilledIn() {
    let names: [PersonID: String] = [.a: "Олена", .b: "Max", .cat: "Кіт", .child: "Ї", .gran: "Grandpa"]
    for text in allLines.map(\.text) + Story.projects.values.map(\.ask) {
        let filled = Story.filled(text, names)
        #expect(!filled.contains("{") && !filled.contains("}"), "\(filled)")
    }
}

/// Nobody speaks, and nobody wishes, before they've moved in.
@Test func nobodySpeaksBeforeArriving() {
    var here: Set<PersonID> = []
    for (i, chapter) in Story.chapters.enumerated() {
        for line in chapter.opening { if let who = line.who { #expect(here.contains(who), "\(who) in the opening of chapter \(i + 1)") } }
        here.formUnion(chapter.arrives)
        let later = chapter.welcome + chapter.finale + World.book.chapters[i].projects.flatMap { Story.projects[$0.id]?.done ?? [] }
        for line in later { if let who = line.who { #expect(here.contains(who), "\(who) in chapter \(i + 1): \(line.text)") } }
        for p in World.book.chapters[i].projects { #expect(here.contains(p.person), "\(p.id)") }
    }
    for taste in World.book.tastes {
        let arrival = Story.chapters.firstIndex { $0.arrives.contains(taste.person) }!
        #expect(taste.chapters.lowerBound >= arrival, "\(taste.person) wishes too early")
    }
}

/// The family can be anyone, so lines about them avoid he and she.
@Test func noPronounsForTheFamily() {
    let words = allLines.map(\.text).joined(separator: " ").lowercased().split { !$0.isLetter && $0 != "'" }
    for pronoun in ["he", "she", "him", "her", "his", "hers", "he's", "she's"] { #expect(!words.contains(Substring(pronoun)), "\(pronoun)") }
}

/// Whoever wishes for something for the house lives there by then, isn't the baby, and has something to say about it.
@Test func houseWishesComeFromSomebodyWhoLivesThere() {
    var here: Set<PersonID> = []
    for room in HouseWishes.rooms {
        here.formUnion(Story.chapters[room].arrives)
        for kind in HouseWishes.Kind.allCases {
            let who = HouseWishes.asker(kind, in: room), asks = HouseWishes.asks(kind, by: who), thanks = HouseWishes.thanks(kind, by: who)
            #expect(here.contains(who) && who != .child, "\(kind) in room \(room)")
            #expect(!asks.isEmpty && !thanks.isEmpty, "\(kind) by \(who)")
            #expect((asks + thanks).allSatisfy { $0.who == who }, "\(kind) by \(who)")
        }
    }
}

/// Whatever she picks is right, so nobody names a colour, a pattern, a floor or a piece.
@Test func houseWishesNeverNameAColourAStyleOrAPiece() {
    let colours: [String] = Paint.all.map { $0.name } + Timber.all.map { $0.name }
    let styles: [String] = Cloth.Pattern.allCases.map(\.name) + Floor.Kind.allCases.map(\.name) + Wall.Mural.allCases.map(\.name)
    let names = colours + styles + Array(Story.pieceNames.values)
    for line in HouseWishes.allLines {
        let words = " " + line.text.lowercased().split { !$0.isLetter }.joined(separator: " ") + " "
        for name in names { #expect(!words.contains(" \(name.lowercased()) "), "\(name): \(line.text)") }
    }
}

/// Somebody is always glad she's back, whoever it is and whatever the hour.
@Test func everybodyHasSomethingToSayWhenSheComesHome() {
    for who in [PersonID.a, .b, .cat, .child, .gran] { for hour in 0...2 { #expect(Story.homecoming(who, hour: hour).contains("{\(who)}")) } }
}

/// An empty picture is still a picture, so this looks for paint in it.
@Test func everySpriteDraws() {
    func painted(_ sprite: Sprite) -> Bool { (sprite.image(width: 40, scale: 1)?.dataProvider?.data as Data?)?.contains { $0 > 100 } == true }
    for id in World.book.items.keys { #expect(painted(.item(id.rawValue)), "\(id)") }
    for f in Furnishing.all {
        for shape in 0..<f.shapes {
            for (i, offer) in f.offers.enumerated() {
                var look = offer
                look.shape = shape
                #expect(painted(.furniture(f.project, look, 0, bare: i * 7)), "\(f.project), shape \(shape)")
            }
        }
    }
    for pattern in Cloth.Pattern.allCases { #expect(painted(.swatch(Cloth(pattern, 3, 20)))) }
}

@Test func everybodyInTownHasSomethingToSayAboutEveryPiece() {
    for p in projects {
        #expect(Story.card(p.id).from != Story.card("nothing").from || Story.card(p.id).text != Story.card("nothing").text, "\(p.id) has no card")
        #expect(Story.pieceNames[p.id] != nil, "\(p.id) has no name")
    }
    let texts = projects.map { Story.card($0.id).text }
    #expect(Set(texts).count == texts.count, "two cards say the same")
}

// MARK: Things at home

@Test func everyThingHasAFateAtHome() {
    for family in World.book.goods where !World.book.guests.contains(family) {
        let chain = World.book.chains[family]!
        #expect(AtHome.levels(of: family) == chain.top, "\(family) has \(chain.top) levels")
    }
    let stays = World.book.goods.flatMap { World.book.chains[$0]!.items }.filter { AtHome.fate($0).movesIn }
    for kind in [(Fate.top, Perch.Kind.top), (.floor, .floor), (.hang, .hang)] { #expect(stays.contains { AtHome.fate($0) == kind.0 } && Perch.all.contains { $0.kind == kind.1 }) }
}

@Test func everyPlaceIsInsideItsRoomAndHasItsOwnProp() {
    #expect(Perch.byID.count == Perch.all.count)
    for p in Perch.all {
        #expect(CGRect(origin: .zero, size: Place.size(p.room)).contains(CGPoint(x: p.x, y: p.y)), "\(p.id)")
        if let project = p.project { #expect(Furnishing.byProject[project]?.room == p.room, "\(p.id)") }
    }
    for (project, perches) in Dictionary(grouping: Perch.all.filter { $0.prop != nil }, by: \.project) { #expect(Set(perches.map(\.prop)).count == perches.count, "\(project ?? "?")") }
}

// MARK: Memories

/// Every line with every thing it could be about: short enough for a bubble, and never "the the".
@Test func everyMemoryReadsWell() {
    let names: [PersonID: String] = [.a: "Олена", .b: "Max", .cat: "Biscuit", .child: "Pip", .gran: "Nana"]
    let things = World.book.goods.flatMap { World.book.chains[$0]!.items }.map { (AtHome.fate($0), World.book[$0].name) }
    for kind in Memory.Kind.allCases {
        let abouts: [String] = switch kind {
        case .given: things.filter { $0.0.movesIn }.map(\.1)
        case .eaten: things.filter { $0.0 == .eaten }.map(\.1)
        case .worn: things.filter { $0.0 == .worn }.map(\.1)
        case .nextDoor: things.filter { $0.0 == .nextDoor }.map(\.1)
        case .restyled, .moved: Array(Story.pieceNames.values)
        case .cooked: World.dishes
        case .painted, .floor, .drawn, .dug: [""]
        }
        for who in [PersonID.a, .b, .cat, .child, .gran] {
            for baby in [false, true] {
                for (i, about) in abouts.enumerated() {
                    let memory = Memory(kind, Remembering.inSentence(about), for: i.isMultiple(of: 2) ? who : .gran)
                    for roll in 0..<4 {
                        guard let line = Remembering.line(memory, for: who, isBaby: baby, names: names, roll: roll) else { continue }
                        #expect(!line.contains("{") && !line.lowercased().contains("the the ") && line.count < 130, "\(line)")
                    }
                }
            }
        }
    }
}

@Test func rareMemoriesComeFirstAndNobodyTellsOneThreeTimes() {
    var memories = [Memory(.painted), Memory(.given, "teapot", for: .a), Memory(.given, "bowl", for: .b)]
    #expect(Remembering.pick(memories, for: .a, isBaby: false) == 0)
    memories[0].told = 2
    #expect(Remembering.pick(memories, for: .a, isBaby: false) == 2, "then the newest")
    memories[1].told = 2
    memories[2].told = 2
    #expect(Remembering.pick(memories, for: .a, isBaby: false) == nil)
}

@Test func theLastNoteWaitsForTheFinishedGame() {
    #expect((0..<4).allSatisfy { Story.isOpen(note: $0, version: "0.1.0") })
    #expect(!Story.isOpen(note: 4, version: "0.9.9") && !Story.isOpen(note: 4, version: ""))
    #expect(Story.isOpen(note: 4, version: "1.0.0") && Story.isOpen(note: 4, version: "2.1"))
}

// MARK: Drawings

@Test func aDrawingKeepsItsCornersAndForgetsTheRest() {
    var d = Drawing()
    // A square, drawn with sixty points a side.
    let side = (0...60).map { CGFloat($0) / 60 * 200 }
    d.add(side.map { CGPoint(x: 50 + $0, y: 50) } + side.map { CGPoint(x: 250, y: 50 + $0) } + side.map { CGPoint(x: 250 - $0, y: 250) }, on: 300, colour: 4, width: 1)
    #expect(d.strokes[0].points == [167, 167, 833, 167, 833, 833, 167, 833])
    d.add([CGPoint(x: 150, y: 150)], on: 300, colour: nil, width: 0)
    #expect(d.strokes[1].points.count == 4, "a dot is a very short line")
    for _ in 0..<400 { d.add([.zero, CGPoint(x: 9, y: 9), CGPoint(x: 20, y: 0)], on: 300, colour: nil, width: 0) }
    #expect(d.strokes.count == Drawing.mostStrokes)
}
