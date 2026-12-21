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

/// Every little scene at home goes into the diary, so the report can say which ones she saw and which she asked for.
@Test func theReportCountsTheScenesAtHome() {
    let start = Date(timeIntervalSince1970: 1_800_000_000), opening = Opening(game: "test", phone: "bot", time: start, state: Engine(book: World.book, seed: 3, now: start).state)
    let seen = [("dance", 5), ("tea", 9), ("dance asked", 30), ("dance asked", 70)].map { Entry(start.addingTimeInterval(Double($0.1)), .event("scene", $0.0)) }
    #expect(DiaryReport([Session(opening: opening, entries: seen)], book: World.book, features: []).lines.contains("  Scenes at home: dance asked 2, dance 1, tea 1"))
    #expect(DiaryReport([Session(opening: opening, entries: [])], book: World.book, features: []).lines.contains("  Scenes at home: none in the diary"))
}
