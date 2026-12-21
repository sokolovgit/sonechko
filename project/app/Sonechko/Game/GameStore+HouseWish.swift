import CoreGraphics
import HearthCore
import SonechkoContent
import SonechkoSave

/// Now and then somebody at home would like something new for the house itself: a wall, a floor or one of her drawings.
/// Whatever she changes there is right. The rules are in `HouseRequest.next`.
extension GameStore {
    /// The wish that shows on the board and over somebody's head. It keeps out of sight after "Not now", in the quiet after a note,
    /// and once it's done, while the thank-you is on its way.
    var houseWishShown: HouseRequest? {
        guard let wish = progress.houseWish, !wish.later, !progress.notes.contains(state.chapter), !wish.isDone(in: house) else { return nil }
        return wish
    }

    /// A piece has just been built. Whatever was put off comes back, and now and then somebody asks for something new.
    func offerHouseWish() {
        guard let wish = progress.pieceBuilt(state, house) else { return }
        diary.event("house", "asked \(wish.id) \(wish.person.rawValue)")
    }

    /// Straight to the wall or the floor that somebody asked for, or to a clean sheet with that wall behind it.
    func startHouseWish() {
        guard let wish = progress.houseWish else { return }
        go(.home)
        switch wish.kind {
        case .wall: openBrush(.wall(wish.room))
        case .floor: openBrush(.floor(wish.room))
        case .drawing:
            openBrush(.wall(wish.room))
            draw()
        }
    }

    /// "Not now." It waits out of sight until the next piece is built.
    func putOffHouseWish() {
        guard let wish = progress.houseWish, !wish.later else { return }
        progress.houseWish?.later = true
        diary.event("house", "later \(wish.id)")
    }

    /// The house may look different since `before`. A wish that has come true is thanked for as soon as she can see it.
    func houseChanged(since before: House) {
        guard let wish = progress.houseChanged(from: before, to: house) else { return }
        home.thank(for: wish)
    }

    /// The thank-you itself. The coins fly from wherever the one who asked is on the screen.
    func fulfil(_ wish: HouseRequest, from point: CGPoint?) {
        guard progress.houseWish?.id == wish.id else { return }
        progress.fulfil(wish)
        diary.event("house", "done \(wish.id)")
        fire(.wish)
        send(.receive(Reward(coins: HouseWishes.coins), from: "home"), from: point)
    }
}
