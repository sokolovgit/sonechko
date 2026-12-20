import CoreGraphics
import HearthCore
import SonechkoArt
import SonechkoContent
import Testing

private let projects = World.book.chapters.flatMap(\.projects)
private let atTheFront: [Line] = Story.naming + [Story.named, Story.namedLater]
private let allLines: [Line] = Story.chapters.flatMap { $0.opening + $0.welcome + $0.finale } + Story.projects.values.flatMap(\.done) + atTheFront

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

/// Somebody is always glad she's back, whoever it is and whatever the hour.
@Test func everybodyHasSomethingToSayWhenSheComesHome() {
    for who in [PersonID.a, .b, .cat, .child, .gran] { for hour in 0...2 { #expect(Story.homecoming(who, hour: hour).contains("{\(who)}")) } }
}

@Test func everySpriteDraws() {
    for id in World.book.items.keys { #expect(Sprite.item(id.rawValue).image(width: 40, scale: 1) != nil) }
    for f in Furnishing.all {
        for shape in 0..<f.shapes {
            for (i, offer) in f.offers.enumerated() {
                var look = offer
                look.shape = shape
                #expect(Sprite.furniture(f.project, look, 0, bare: i * 7).image(width: 60, scale: 1) != nil)
            }
        }
    }
    for pattern in Cloth.Pattern.allCases { #expect(Sprite.swatch(Cloth(pattern, 3, 20)).image(width: 60, scale: 1) != nil) }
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
