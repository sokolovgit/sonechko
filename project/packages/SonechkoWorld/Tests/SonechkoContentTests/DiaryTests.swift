import Foundation
import HearthCore
import HearthDiary
import HearthLab
import SonechkoContent
import Testing

@Test func aWholeBotGameCanBePlayedAgain() {
    var habits = Player.Habits()
    habits.maxDays = 4
    var player = Player(book: World.book, seed: 17, habits: habits)
    player.keepsDiary = true
    let opening = Opening(game: "test", phone: "bot", time: player.now, state: player.engine.state)
    _ = player.playThrough()
    let session = Session(opening: opening, entries: player.diary)
    #expect(session.entries.count > 3000)
    #expect(session.entries.contains { if case .event(Fingerprint.event, _) = $0.what { true } else { false } })
    #expect(session.replay(World.book).state == player.engine.state)
    let lines = DiaryReport([session], book: World.book, features: ["shop"]).lines
    #expect(lines.contains { $0.contains("Never opened: shop") })
    #expect(!lines.contains { $0.contains("drifted") }, "every fingerprint matches")
}

private let start = Date(timeIntervalSince1970: 1_800_000_000)
private let fresh = Engine(book: World.book, seed: 3, now: start)

private func report(_ entries: [Entry], version: String? = nil) -> [String] {
    DiaryReport([Session(opening: Opening(game: "0.0.1", phone: "test", time: start, state: fresh.state), entries: entries)], book: World.book, features: [], version: version).lines
}

@Test func aReplayThatDriftsFromThePhoneStopsCounting() {
    let nothingThere = Action.stow(fresh.state.cells.indices.first { fresh.isFree($0) }!, slot: nil)
    for allowed: Action in [.merge(from: 0, to: 0), .sell(0), .giveWish(-1), .popBubble(0), .unstow(slot: 0, to: nil)] {
        let lines = report([Entry(start + 10, .move(nothingThere)), Entry(start + 65, .move(allowed)), Entry(start + 70, .move(nothingThere))])
        #expect(lines.contains { $0.contains("replay drifted at 1:05: the phone allowed a move that these rules refuse") }, "\(allowed)")
        #expect(lines.contains { $0.hasSuffix("Refused: notPossible 1") }, "the phone never sends \(allowed) when it can't be done, so whatever follows was played on another board")
    }
}

@Test func aReplayStopsCountingAfterTheLastFingerprintOfThePhonesBoardThatItMatches() {
    var engine = fresh
    engine.perform(.tick, at: start + 10)
    let nothingThere = Action.stow(engine.state.cells.indices.first { engine.isFree($0) }!, slot: nil)
    let entries = [
        Entry(start + 10, .move(.tick)), Entry(start + 10, .event(Fingerprint.event, Fingerprint.of(engine.state))),
        Entry(start + 20, .move(nothingThere)), Entry(start + 40, .move(nothingThere)), Entry(start + 40, .event(Fingerprint.event, "0123456789abcdef")),
        Entry(start + 50, .move(nothingThere)),
    ]
    let lines = report(entries)
    #expect(lines.contains { $0.contains("replay drifted at 0:20: the board on the phone looked different") })
    #expect(!lines.contains { $0.contains("Refused") }, "nobody knows on which board those came")
}

@Test func theReportSaysWhenASessionWasRecordedByAnotherVersion() {
    #expect(report([Entry(start + 10, .move(.tick))], version: "0.0.2").contains { $0.contains("Recorded by version 0.0.1, but these rules are 0.0.2") })
    #expect(!report([Entry(start + 10, .move(.tick))], version: "0.0.1").contains { $0.contains("Recorded by") })
}

/// Every little scene at home goes into the diary, so the report can say which ones she saw and which she asked for.
@Test func theReportCountsTheScenesAtHome() {
    let start = Date(timeIntervalSince1970: 1_800_000_000), opening = Opening(game: "test", phone: "bot", time: start, state: Engine(book: World.book, seed: 3, now: start).state)
    let seen = [("dance", 5), ("tea", 9), ("dance asked", 30), ("dance asked", 70)].map { Entry(start.addingTimeInterval(Double($0.1)), .event("scene", $0.0)) }
    #expect(DiaryReport([Session(opening: opening, entries: seen)], book: World.book, features: []).lines.contains("  Scenes at home: dance asked 2, dance 1, tea 1"))
    #expect(DiaryReport([Session(opening: opening, entries: [])], book: World.book, features: []).lines.contains("  Scenes at home: none in the diary"))
}
