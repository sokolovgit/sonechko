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
    #expect(session.replay(World.book).state == player.engine.state)
    #expect(DiaryReport([session], book: World.book, features: ["shop"]).lines.contains { $0.contains("Never opened: shop") })
}

@Test func aReplayThatDriftsFromThePhoneStopsCounting() {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let opening = Opening(game: "test", phone: "test", time: start, state: Engine(book: World.book, seed: 3, now: start).state)
    let nothingInTheCupboard = Action.unstow(slot: 0, to: nil)
    let entries = [Entry(start + 10, .move(nothingInTheCupboard)), Entry(start + 65, .move(.merge(from: 0, to: 0))), Entry(start + 70, .move(nothingInTheCupboard))]
    let lines = DiaryReport([Session(opening: opening, entries: entries)], book: World.book, features: []).lines
    #expect(lines.contains { $0.contains("replay drifted at 1:05") })
    #expect(lines.contains { $0.hasSuffix("Refused: notPossible 1") }, "the phone never sends a merge that can't be made, so whatever follows was played on another board")
}
