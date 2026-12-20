import HearthCore
import HearthLab
import SonechkoContent
import Testing

@Test func contentHasNoMistakes() {
    #expect(ContentCheck(World.book).problems == [])
}

@Test func checkFindsLevelsThatNothingLeadsTo() {
    let book = Rulebook(
        chains: [Chain("yarn", "Yarn", top: 1, [.init("Fluff"), .init("Ball")])],
        chapters: [Chapter("a", "A", arrives: [], reward: Reward(), projects: [Project("rug", "Rug", by: "x", needs: ["yarn.2"], reward: Reward())])],
        tastes: [], offers: [], start: [], balance: Balance(), runGifts: DropTable([("yarn.1", 1)]), dailyGifts: []
    )
    #expect(ContentCheck(book).problems.contains("project rug uses yarn.2, and nothing leads there yet"))
}

@Test func theWholeGameCanBeFinished() {
    var player = Player(book: World.book, seed: 5)
    #expect(player.playThrough().finished)
}
