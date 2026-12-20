import Foundation
import HearthCore
import HearthLab
import HearthOuting
import SonechkoArt
import SonechkoContent
import Testing

private let book = OldWall.book
private let pits = book.visits.flatMap(\.pits)
private let everybody: [PersonID] = [.a, .b, .cat, .child, .gran]

/// The wall on the given visit, with everything from the visits before already at home.
private func wall(visit: Int, with guests: [PersonID] = [.a, .b]) -> Outing {
    var state = Outing.State()
    state.postcards = Array(repeating: Postcard(guests: guests, day: .now), count: visit)
    state.kept = book.visits.prefix(visit).flatMap(\.pits).flatMap(\.finds).filter { $0.gift == nil }.map { Keepsake($0.id) }
    var outing = Outing(book: book, state: state)
    outing.perform(.setOut(with: guests, seed: 4))
    return outing
}

/// Everything anybody can say there, in every company and at every age of the child.
private var talks: [Line] {
    (0..<3).flatMap { visit in
        everybody.flatMap { first in
            everybody.filter { $0 != first }.flatMap { second in
                [1, 4].flatMap { chapter in
                    let guests = [first, second]
                    return (0...book.visits[visit].pits.count).flatMap { OldWall.talk(visit: visit, stage: $0, with: guests, chapter: chapter) }
                }
            }
        }
    }
}
private var asks: [String] { pits.flatMap(\.requests).flatMap { request in everybody.flatMap { who in [1, 4].map { OldWall.line(request, by: request.asker == .host ? nil : who, chapter: $0) } } } }
private var allTexts: [String] {
    let finds = pits.flatMap(\.finds).flatMap { [$0.name, $0.note, $0.story] }, things = book.chains.values.flatMap(\.steps).flatMap { [$0.name, $0.note] }
    return talks.map(\.text) + asks + finds + things + pits.map(\.title) + [OldWall.title, OldWall.invitation.text] + (0..<12).map(OldWall.caption)
}
private func words(_ text: String) -> [String] { text.lowercased().split { !$0.isLetter && $0 != "'" && $0 != "’" }.map(String.init) }

@Suite struct OldWallContent {
    @Test func twoFamiliesOfSevenAndTwoSourcesInTheCorners() {
        #expect((book.rules.columns, book.rules.rows) == (7, 6))
        #expect(book.chains["tool"]?.top == 7 && book.chains["sherd"]?.top == 7)
        #expect(Set(book.sources.keys) == [35, 41], "the corners nearest to her thumb")
        for item in book.items.values { #expect(!item.note.isEmpty && item.name.count <= 22, "\(item.id)") }
        for source in book.sources.values { #expect((book[source].workshop?.odds.count ?? 0) == 2, "level 1, sometimes level 2") }
    }

    @Test func threePitsAndThenTwoDeeperOnes() {
        #expect(book.visits.map(\.pits.count) == [3, 2, 2])
        for pit in pits {
            #expect(pit.earth.count == 4 && pit.earth == pit.earth.sorted() && pit.earth.allSatisfy { (1...5).contains($0) }, "two rows are free, and it gets deeper")
            #expect(pit.asks == 4)
        }
        func depth(_ visit: Int) -> Double { let pits = book.visits[visit].pits; return Double(pits.flatMap(\.earth).reduce(0, +)) / Double(pits.count) }
        #expect(depth(1) > depth(0))
        #expect(book.visits[0].pits.last?.requests.last?.needs == ["sherd.7"], "the great jar comes last")
    }

    @Test func twelveFindsFourOfThemBroken() {
        let finds = book.visits.prefix(2).map { $0.pits.map(\.finds) }, all = finds.flatMap(\.self).flatMap(\.self)
        #expect(finds[0].map(\.count) == [2, 2, 3] && finds[1].flatMap(\.self).count == 5)
        #expect(Set(all.map(\.id)).count == 12 && Set(all.map(\.name)).count == 12 && all.count(where: \.isBroken) == 4)
        for find in all {
            #expect((2...6).contains(find.columns * find.rows) && find.gift == nil)
            #expect(!find.note.isEmpty && !find.story.isEmpty && find.name.count <= 22, "\(find.name)")
        }
    }

    @Test func laterThereAreSmallPresents() {
        let tins = book.visits[2].pits.flatMap(\.finds)
        #expect(tins.allSatisfy { $0.gift != nil && !$0.isBroken && !$0.note.isEmpty })
        #expect(Set(tins.map(\.id)).count == tins.count)
        for item in (tins.compactMap(\.gift) + book.visits.map(\.present)).flatMap(\.items) { #expect(World.book.items[item]?.isParcel == true, "\(item)") }
        #expect(book.visits[0].present.items == ["parcel.4"] && book.visits[1].present.items == ["parcel.4"])
        #expect(Set(wall(visit: 2).state.buried.map(\.id)).isSubset(of: tins.map(\.id)))
    }

    @Test func everybodyWhoIsThereAsksForSomething() {
        for visit in book.visits {
            for pit in visit.pits where pit.asks == pit.requests.count { #expect(Set(pit.requests.map(\.asker)) == [.guest(0), .guest(1), .host], "\(pit.title)") }
            for pit in visit.pits { #expect(Set(pit.requests.map(\.id)).count == pit.requests.count) }
        }
        #expect(asks.allSatisfy { !$0.isEmpty })
        for request in pits.flatMap(\.requests) where request.asker != .host {
            let said = everybody.map { OldWall.line(request, by: $0, chapter: 4) } + [OldWall.line(request, by: .child, chapter: 2)]
            #expect(Set(said).count == 6, "\(request.id): everybody has their own words, and the baby has others than the child")
        }
        let ids = Dictionary(grouping: pits.flatMap(\.requests), by: \.id)
        #expect(ids.values.allSatisfy { Set($0.map(\.needs)).count == 1 }, "the same words always ask for the same things")
    }

    @Test func theCaretakerAndBothGuestsSpeakOnArrivingAndOnLeaving() {
        for visit in 0..<2 {
            for stage in [0, book.visits[visit].pits.count] {
                let lines = OldWall.talk(visit: visit, stage: stage, with: [.cat, .gran], chapter: 3)
                #expect(Set(lines.compactMap(\.who)) == [.cat, .gran, .caretaker], "visit \(visit + 1), stage \(stage)")
            }
        }
        #expect(talks.allSatisfy { Mood(rawValue: $0.mood) != nil && !$0.text.isEmpty })
        #expect(OldWall.talk(visit: 0, stage: 3, with: [], chapter: 1).compactMap(\.who) == [.caretaker, .caretaker], "after everybody has gone home only the caretaker is left")
        #expect(OldWall.talk(visit: 7, stage: 0, with: [.a, .b], chapter: 1).isEmpty && OldWall.talk(visit: 0, stage: 9, with: [.a, .b], chapter: 1).isEmpty)
        #expect(Set(talks.compactMap(\.who)) == Set(everybody + [.caretaker]))
    }

    @Test func namesAreFilledInAndNobodyIsMentionedBeforeTheyArrive() {
        let names: [PersonID: String] = [.a: "Олена", .b: "Max", .cat: "Кіт", .child: "Ї", .gran: "Grandpa"]
        for text in allTexts {
            let filled = Story.filled(text, names)
            #expect(!filled.contains("{") && !filled.contains("}"), "\(text)")
            #expect(!text.contains("{gran}"), "\(text)")
        }
        // The first visit can be in the summer before there's a child.
        for visit in 0..<3 {
            for stage in 0...2 { for line in OldWall.talk(visit: visit, stage: stage, with: [.a, .b], chapter: 1) { #expect(!line.text.contains("{child}"), "\(line.text)") } }
        }
    }

    @Test func noPronounsForTheFamily() {
        let said = Set(allTexts.flatMap(words))
        for pronoun in ["he", "she", "him", "her", "his", "hers", "he's", "she's"] { #expect(!said.contains(pronoun), "\(pronoun)") }
    }

    /// The old kitchen is for eating and drinking from. Nothing in it can be read, and nobody asks whose it was.
    @Test func nothingThereIsWritten() {
        let said = Set(allTexts.flatMap(words))
        for word in ["letter", "letters", "diary", "note", "notes", "message", "secret", "secrets", "wrote", "written", "writing", "write", "read", "signed", "initials", "stranger", "ladybug", "ghost", "owner"] { #expect(!said.contains(word), "\(word)") }
    }

    @Test func everyPostcardHasACaptionAndTheLaterOnesTakeTurns() {
        let captions = (0..<12).map(OldWall.caption)
        #expect(captions.allSatisfy { !$0.isEmpty && $0.count <= 40 } && zip(captions, captions.dropFirst()).allSatisfy { $0 != $1 })
        #expect(!captions.dropFirst(2).contains(captions[0]) && !captions.dropFirst(2).contains(captions[1]), "the first two days were special")
    }

    @Test func theInvitationComesWithTheThirdProjectOfTheKitchen() {
        var state = Engine(book: World.book, seed: 1, now: .now).state
        state.placed = World.book.chapters[0].projects.map(\.id) + ["sink", "catbed"]
        #expect(!OldWall.isInvited(state))
        state.placed.append("cooker")
        #expect(OldWall.isInvited(state))
        #expect(OldWall.invitation.from == "The school caretaker" && OldWall.invitation.text.count < 190)
    }
}

@Suite struct OldWallGames {
    /// The same bot as in `studio wall`, over all three kinds of visit.
    @Test(arguments: [Digger.Habits.careful, .careless, .hoarder, .careful.regretful, .careless.regretful, .hoarder.regretful]) func everybodyGetsHome(habits: Digger.Habits) {
        for seed in 0..<40 as Range<UInt64> {
            var digger = Digger(Outing(book: book), habits: habits, seed: seed)
            for visit in 0..<3 {
                let report = digger.visit(with: [.b, .cat])
                #expect(report.finished && report.pits.count == book.visits[visit].pits.count, "game \(seed), visit \(visit + 1)")
                #expect(report.pits.allSatisfy { $0.putBack == 0 }, "nobody ever has to give something up")
            }
            #expect(digger.outing.state.kept.count == 12 && digger.outing.state.kept.allSatisfy(\.isClean))
            #expect(digger.outing.state.kept.count { $0.seam != nil } == 4 && digger.outing.state.postcards.count == 3)
        }
    }

    /// Somebody very small has had the phone. Whatever is left, nothing is lost and the afternoon can be finished.
    @Test func afterAnyMessThereIsStillAWayHome() {
        for seed in 0..<60 as Range<UInt64> {
            var random = SeededRandom(seed: seed), outing = wall(visit: Int(seed % 3))
            func loose() -> Int { outing.state.cells.count { $0.earth == 0 && $0.piece != nil } + outing.state.tray.count }
            for _ in 0..<700 {
                let a = Int(random.next() % 43), b = Int(random.next() % 43), before = loose(), earth = outing.state.cells.map(\.earth).reduce(0, +), buried = outing.state.buried.count
                let action: Outing.Action = switch random.next() % 16 {
                case 0...5: .tap(a.isMultiple(of: 2) ? 35 : 41)
                case 6...9: outing.pairs.isEmpty ? .merge(from: a, to: b) : random.pick(outing.pairs).map { .merge(from: $0.from, to: $0.to) }!
                case 10...11: .move(from: a, to: b)
                case 12: .putBack(a)
                case 13: .takeFromTray(a % 7)
                case 14: random.pick(outing.state.requests).map { .give($0) } ?? .goOn
                default: .undo
                }
                let log = outing.perform(action)
                if log.contains(.undone) { continue }
                let change = log.reduce(0) { sum, h in
                    switch h {
                    case .spawned, .turnedUp: sum + 1
                    case .merged, .putBack: sum - 1
                    case let .given(request, _): sum - request.needs.count
                    default: sum
                    }
                }
                let opened = log.contains { if case .pitOpened = $0 { true } else { false } }
                #expect(opened || loose() == before + change, "\(action)")
                #expect(opened || (outing.state.cells.map(\.earth).reduce(0, +) <= earth && outing.state.buried.count <= buried), "\(action)")
                #expect(outing.item(at: 35)?.id == "roll.1" && outing.item(at: 41)?.id == "sieve.1")
            }
            let visit = outing.visitNumber
            var digger = Digger(outing, habits: .careless, seed: seed)
            #expect(digger.visit(with: [.a, .b]).finished, "\(digger.snapshot)")
            #expect(digger.outing.state.kept.count == [7, 12, 12][visit])
        }
    }

    @Test func theFirstVisitTakesAboutAQuarterOfAnHour() {
        for habits in [Digger.Habits.careful, .careless] {
            let actions = (0..<100 as Range<UInt64>).map { seed in
                var digger = Digger(Outing(book: book), habits: habits, seed: seed)
                return digger.visit(with: [.a, .b]).actions
            }
            #expect((13.0...16).contains(Double(actions.sorted()[50]) / 25), "at 25 actions a minute")
        }
    }
}
