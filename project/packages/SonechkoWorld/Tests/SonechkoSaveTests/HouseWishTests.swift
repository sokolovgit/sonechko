import Foundation
import HearthCore
import SonechkoArt
import SonechkoContent
@testable import SonechkoSave
import Testing

/// A game in this chapter with this many of its pieces built, and everybody there who should be.
private struct Game {
    var state = SaveFile.fresh().state, progress = StoryProgress()

    init(_ chapter: Int, built: Int) {
        for (i, c) in World.book.chapters.enumerated() where i <= chapter { state.placed += c.projects.prefix(i < chapter ? c.projects.count : built).map(\.id) }
        state.chapter = chapter
        state.chaptersFinished = chapter
        progress.opened = chapter + 1
        progress.finales = chapter
        progress.notes = Set(0..<chapter)
        progress.created = Set(Story.chapters.prefix(chapter + 1).flatMap(\.arrives))
    }

    func next(_ house: House = House()) -> HouseRequest? { HouseRequest.next(state: state, progress: progress, house: house) }

    /// The next piece of the chapter is finished.
    mutating func build() {
        let all = World.book.chapters[state.chapter].projects.map(\.id)
        if let piece = all.first(where: { !state.placed.contains($0) }) { state.placed.append(piece) }
    }
}

/// What she does when she's asked: any new wall, floor or drawing in that room.
private func doing(_ wish: HouseRequest, to house: House) -> House {
    var new = house
    switch wish.kind {
    case .wall: new.walls[wish.room] = Wall(Cloth(.dots, 3, 20))
    case .floor: new.floors[wish.room] = Floor(.tiles, 4, 9)
    case .drawing: new.pictures.append(Picture(id: (house.pictures.map(\.id).max() ?? 0) + 1, drawing: Drawing(), room: wish.room, x: 120, y: 110))
    }
    return new
}

@Suite struct WishesForTheHouse {
    @Test func nobodyAsksBeforeTwoPiecesAreBuilt() {
        #expect(Game(0, built: 1).next() == nil)
        let wish = Game(0, built: 2).next()
        #expect(wish?.id == "wall.0" && wish?.person == .b && wish?.later == false)
    }

    /// First what she has never done anywhere, a wall before a floor before a drawing. Then what she hasn't done in this room yet.
    @Test func aWallFirstThenWhateverSheHasNotDoneYet() {
        var room = Game(0, built: 4)
        room.progress.houseDone = ["wall.0"]
        #expect(room.next()?.id == "floor.0" && room.next()?.person == .a)
        room.progress.houseDone = ["wall.0", "floor.0"]
        #expect(room.next()?.id == "drawing.0" && room.next()?.person == .b)
        room.progress.houseDone = ["wall.0", "floor.0", "drawing.0"]
        #expect(room.next() == nil, "nothing left to ask for here")

        var kitchen = Game(1, built: 2)
        kitchen.progress.houseDone = ["wall.0", "floor.0", "drawing.0"]
        #expect(kitchen.next()?.id == "wall.1")
        kitchen.progress.houseDone = ["wall.0", "drawing.0", "wall.1"]
        #expect(kitchen.next()?.id == "floor.1" && kitchen.next()?.person == .cat, "a floor was never done, and the kitchen's is the cat's")
    }

    @Test func theAtticAsksTheGrandparentWhoHasToLiveThereFirst() {
        var attic = Game(3, built: 2)
        #expect(attic.next()?.person == .gran)
        attic.progress.created.remove(.gran)
        #expect(attic.next() == nil)
    }

    @Test func quietAfterANoteAndNothingForTheGardenOrAFinishedRoom() {
        var room = Game(0, built: 5)
        room.progress.notes.insert(0)
        #expect(room.next() == nil)
        #expect(Game(4, built: 5).next() == nil)
        var finished = Game(1, built: 9)
        finished.state.chaptersFinished = 2
        #expect(finished.next() == nil)
    }

    /// Its paper is chosen when the wallpaper piece is built, so nobody asks for the nursery wall right after.
    @Test func theNurseryWallIsChosenWithItsPiece() {
        var nursery = Game(2, built: 0)
        nursery.state.placed += ["rocker", "changing"]
        #expect(nursery.next()?.id == "floor.2")
        nursery.state.placed.append("wallpaper")
        #expect(nursery.next()?.id == "floor.2")
    }

    @Test func neverTwoOpenAndNotNowLastsUntilTheNextPiece() throws {
        var game = Game(0, built: 2)
        let offered = game.progress.pieceBuilt(game.state, House())
        let asked = try #require(offered)
        game.progress.houseWish?.later = true
        game.build()
        game.build()
        let again = game.progress.pieceBuilt(game.state, House())
        #expect(again == nil, "nothing new while one is open")
        #expect(game.progress.houseWish?.id == asked.id && game.progress.houseWish?.later == false, "back after the next piece")
        #expect(game.progress.houseOffers == [0: 1])
    }

    /// The first after two pieces, the next after two more, three in a chapter at most.
    @Test func twoPiecesApartAndThreeAChapter() throws {
        var game = Game(0, built: 2), house = House(), asked: [String] = []
        for _ in 0..<7 {
            if let wish = game.progress.pieceBuilt(game.state, house) {
                asked.append("\(wish.id) after \(game.state.placed.count)")
                let before = house
                house = doing(wish, to: house)
                let done = game.progress.houseChanged(from: before, to: house)
                game.progress.fulfil(try #require(done))
            }
            game.build()
        }
        #expect(asked == ["wall.0 after 2", "floor.0 after 4", "drawing.0 after 6"])
        #expect(game.progress.houseOffers == [0: 3] && game.progress.houseWish == nil)
    }

    /// Anything she changes counts, as long as it's still changed when she's done.
    @Test func anyChangeCountsAndUndoDoesNot() {
        var house = House()
        let wall = HouseRequest(.wall, in: 1, house: house), floor = HouseRequest(.floor, in: 1, house: house)
        house.walls[1] = Wall(Cloth(.plain, 3), panel: 4)
        #expect(wall.isDone(in: house) && !floor.isDone(in: house))
        house.walls[1] = nil
        #expect(!wall.isDone(in: house), "painted and taken back")
        house.walls[0] = Wall(Cloth(.dots, 3, 9))
        #expect(!wall.isDone(in: house), "that's another room")
        house.floors[1] = Floor(.boards, 4)
        #expect(floor.isDone(in: house))

        house.pictures = [Picture(id: 3, drawing: Drawing(), room: 0, x: 100, y: 100)]
        let drawing = HouseRequest(.drawing, in: 1, house: house)
        house.pictures[0].room = 1
        #expect(!drawing.isDone(in: house), "an old picture moved here isn't a new one")
        house.pictures.append(Picture(id: 4, drawing: Drawing(), room: 2, x: 100, y: 100))
        #expect(!drawing.isDone(in: house))
        house.pictures.append(Picture(id: 5, drawing: Drawing(), room: 1, x: 100, y: 100))
        #expect(drawing.isDone(in: house))
    }

    /// What she does without being asked is remembered too, so nobody asks for it first.
    @Test func whatSheDidHerselfIsRemembered() throws {
        var progress = StoryProgress(), house = House()
        progress.houseWish = HouseRequest(.floor, in: 0, house: house)
        let before = house
        house.walls[1] = Wall(Cloth(.stripes, 2, 5))
        let notYet = progress.houseChanged(from: before, to: house)
        #expect(notYet == nil)
        #expect(progress.houseDone == ["wall.1"] && progress.houseWish != nil)
        house.floors[0] = Floor(.tiles, 1, 2)
        let done = progress.houseChanged(from: before, to: house)
        progress.fulfil(try #require(done))
        #expect(progress.houseWish == nil && progress.houseDone == ["wall.1", "floor.0"])
    }

    @Test func everyoneHasSomethingToSayAboutIt() {
        for room in HouseWishes.rooms {
            for kind in HouseWishes.Kind.allCases {
                for line in 0..<5 {
                    let wish = HouseRequest(kind, in: room, line: line, house: House())
                    #expect(wish.ask.who == wish.person && wish.thanks.who == wish.person)
                    #expect(!wish.ask.text.isEmpty && !wish.thanks.text.isEmpty)
                }
            }
        }
    }

    @Test func anOpenWishIsKept() throws {
        var save = SaveFile.fresh()
        save.house.pictures = [Picture(id: 2, drawing: Drawing(), room: 0, x: 90, y: 100)]
        save.progress.houseWish = HouseRequest(.drawing, in: 0, line: 3, house: save.house)
        save.progress.houseWish?.later = true
        save.progress.houseDone = ["wall.0"]
        save.progress.houseOffers = [0: 2]
        save.progress.houseAskedAt = 4
        #expect(try SaveFile(data: save.data()).progress == save.progress)
    }

    /// A game from version 4, played by the bot before anybody at home could wish for the house itself.
    @Test func aRealSaveFromVersion4Opens() throws {
        let data = try Data(contentsOf: #require(Bundle.module.url(forResource: "v4", withExtension: "json", subdirectory: "Saves")))
        let save = try SaveFile(data: data)
        #expect(save.progress.houseWish == nil && save.progress.houseDone.isEmpty && save.progress.houseOffers.isEmpty && save.progress.houseAskedAt == 0)
        #expect(save.state.placed.count == 21 && save.house.walls[2] != nil)
        #expect(HouseRequest.next(state: save.state, progress: save.progress, house: save.house)?.id == "floor.2", "and somebody there can ask")
    }
}
