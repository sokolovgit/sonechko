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
