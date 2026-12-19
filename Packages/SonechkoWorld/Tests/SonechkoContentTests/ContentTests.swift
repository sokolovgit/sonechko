import HearthLab
import SonechkoContent
import Testing

@Test func contentHasNoMistakes() {
    #expect(ContentCheck(World.book).problems == [])
}

@Test func theWholeGameCanBeFinished() {
    var player = Player(book: World.book, seed: 5)
    #expect(player.playThrough().finished)
}
