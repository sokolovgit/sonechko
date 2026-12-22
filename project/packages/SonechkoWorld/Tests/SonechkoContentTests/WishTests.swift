import Foundation
import HearthCore
import HearthLab
import SonechkoContent
import Testing

/// Gives the small wish what it asks for, again and again, from where the bot got to, and counts what the next small wishes ask for.
private func smallWishes(chapter: Int, part: Int, seed: UInt64, rounds: Int = 30) -> (asked: [ItemID], tiny: Int) {
    var player = Player(book: World.book, seed: seed)
    player.goal = (chapter, part)
    _ = player.playThrough()
    var engine = player.engine, now = player.now, asked: [ItemID] = [], tiny = 0
    for _ in 0..<rounds {
        guard let wish = engine.state.wishes.first(where: { $0.size == 0 }) else { break }
        var state = engine.state
        for need in wish.needs {
            guard let spot = state.cells.indices.first(where: { state.cells[$0].cover == .open && state.cells[$0].piece == nil }) else { break }
            state.cells[spot].piece = Piece(id: state.nextID, item: need)
            state.nextID += 1
        }
        engine = Engine(book: World.book, state: state)
        now += 30
        let log = engine.perform(.giveWish(wish.id), at: now)
        state = engine.state
        for case let .thanked(_, _, at: spot) in log { state.cells[spot].piece = nil }
        engine = Engine(book: World.book, state: state)
        for case let .wishArrived(new) in log where new.size == 0 {
            asked += new.needs
            if new.needs.reduce(0, { $0 + engine.taps(for: $1) }) < World.book.balance.wishTaps[0] * 0.4 { tiny += 1 }
        }
    }
    return (asked, tiny)
}

/// On the phone the projects of the first chapter's last part needed the big wood and the big light, and the small wish kept asking for buttons and candles.
@Test(arguments: [5, 6, 7] as [UInt64])
func theSmallWishKeepsToItsSizeWhenProjectsNeedTheBigThings(seed: UInt64) {
    let (asked, tiny) = smallWishes(chapter: 0, part: 2, seed: seed)
    #expect(asked.count >= 20)
    #expect(tiny * 5 <= asked.count, "\(tiny) of \(asked.count) small wishes were tiny: \(asked.map(\.rawValue))")
    #expect(zip(asked, asked.dropFirst()).allSatisfy { $0 != $1 }, "the same thing twice in a row: \(asked.map(\.rawValue))")
}
