import Foundation
import HearthCore
import SonechkoArt
import SonechkoContent
import Testing

private let projects = World.book.chapters.flatMap(\.projects)
private let allLines = Story.chapters.flatMap { $0.opening + $0.welcome + $0.finale } + Story.projects.values.flatMap(\.done)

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
        #expect(taste.from >= arrival, "\(taste.person) wishes too early")
    }
}

/// The family can be anyone, so lines about them avoid he and she.
@Test func noPronounsForTheFamily() {
    let words = allLines.map(\.text).joined(separator: " ").lowercased().split { !$0.isLetter && $0 != "'" }
    for pronoun in ["he", "she", "him", "her", "his", "hers", "he's", "she's"] { #expect(!words.contains(Substring(pronoun)), "\(pronoun)") }
}

/// An empty picture is still a picture, so this looks for paint in it.
@Test func everySpriteDraws() {
    func painted(_ sprite: Sprite) -> Bool { (sprite.image(width: 40, scale: 1)?.dataProvider?.data as Data?)?.contains { $0 > 100 } == true }
    for id in World.book.items.keys { #expect(painted(.item(id.rawValue)), "\(id)") }
    for f in Furnishing.all { for style in 0..<3 { #expect(painted(.furniture(f.project, style: style, 0)), "\(f.project), style \(style)") } }
}
