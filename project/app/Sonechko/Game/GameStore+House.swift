import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// What the brush is working on.
enum BrushTarget: Equatable {
    case piece(ProjectID), wall(Int), floor(Int)
    /// One of her own drawings.
    case picture(Int)
    /// Something that moved in.
    case thing(ItemID)
    /// Things that have no place in the house yet.
    case basket
}

/// A wall that's being painted with a finger.
struct WetWall: Equatable {
    let room: Int, wall: Wall
}

extension GameStore {

    /// How a piece of furniture looks, or nil if it isn't there yet.
    func finish(of id: ProjectID) -> Finish? { engine.isPlaced(id) ? Furnishing.byProject[id.rawValue].map(house.finish) : nil }
    func wall(_ room: Int) -> Wall { house.wall(room) }
    func floor(_ room: Int) -> Floor { house.floor(room) }

    // MARK: Changing things

    /// Every change at home can be taken back while the brush is out.
    func change(_ what: String, _ detail: String, _ edit: (inout House) -> Void) {
        var new = house
        edit(&new)
        guard new != house else { return }
        if brush != nil || yard != nil { houseHistory.append(house) }
        house = new
        diary.event(what, detail)
    }

    func restyle(_ id: ProjectID, _ finish: Finish, quietly: Bool = false) {
        change("restyle", id.rawValue) {
            $0.finishes[id] = finish
            // A shape that came with a new piece is hers, whatever it costs otherwise.
            if finish.shape >= House.freeShapes { $0.shapes[id, default: []].insert(finish.shape) }
            if id == "wallpaper" { $0.walls[2] = Wall(finish) }
        }
        guard !quietly else { return }
        remember(.restyled, Story.pieceNames[id] ?? "")
        fire(.restyle)
        home.restyled(id)
    }

    func paint(_ room: Int, _ wall: Wall) {
        change("wall", "\(room)") { $0.walls[room] = wall }
        wetWall = nil
        remember(.painted)
        home.roomChanged(room)
    }

    func lay(_ room: Int, _ floor: Floor) {
        change("floor", "\(room)") { $0.floors[room] = floor }
        fire(.restyle)
        remember(.floor)
        home.roomChanged(room)
    }

    func slide(_ id: ProjectID, _ shift: Shift) {
        change("slide", id.rawValue) { $0.shifts[id] = shift == Shift() ? nil : shift }
        remember(.moved, Story.pieceNames[id] ?? "")
        home.restyled(id)
    }

    func undoDecorating() {
        guard let before = houseHistory.popLast() else { return }
        house.goBack(to: before)
        wetWall = nil
        fire(.undo)
        home.redecorate()
    }

    func openBrush(_ target: BrushTarget) {
        if brush == nil { houseHistory = [] }
        wetWall = nil
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) { brush = target }
        diary.event("open", "brush")
        home.lookAt(target)
        // The buttons beside somebody would move the brush, not answer.
        home.popButtons()
    }

    func closeBrush() {
        if let wet = wetWall { paint(wet.room, wet.wall) }
        let before = houseHistory.first ?? house
        withAnimation(.easeInOut(duration: 0.25)) { brush = nil }
        houseHistory = []
        fire(.close)
        home.focus(on: home.focus)
        houseChanged(since: before)
    }

    // MARK: Shapes for coins

    func buyShape(_ shape: Int, of piece: Furnishing) {
        let price = House.price(piece), id = ProjectID(piece.project)
        guard state.coins >= price else { return fire(.refuse) }
        // The chime comes with the payment.
        send(.pay(price, "shape"))
        house.shapes[id, default: []].insert(shape)
    }

    // MARK: Things move in

    /// The first of its kind stays for good. Answers whether it did.
    @discardableResult
    func moveIn(_ item: ItemID, for person: PersonID?, paint: Int? = nil) -> Bool {
        guard AtHome.fate(item).movesIn, !house.things.contains(where: { $0.item == item }) else { return false }
        house.things.append(Thing(item, place: nil, person: person, since: now, paint: paint))
        let rooms = [home.focus, min(4, state.chapter)] + Array(0...min(4, state.chapter)).reversed()
        let free = rooms.compactMap { freePerch(for: item, in: $0) }
        house.things[house.things.count - 1].place = (free.first { !house.isCovered($0, by: item, built: state.placed) } ?? free.first)?.id
        home.thingsChanged()
        return true
    }

    func place(_ item: ItemID, at perch: Perch?) {
        change("thing", item.rawValue) { house in
            guard let i = house.things.firstIndex(where: { $0.item == item }) else { return }
            house.things[i].place = perch?.id
        }
        home.thingsChanged()
    }

    func paint(_ item: ItemID, _ colour: Int?) {
        change("thing", item.rawValue) { house in
            guard let i = house.things.firstIndex(where: { $0.item == item }) else { return }
            house.things[i].paint = colour
        }
        fire(.restyle)
        home.thingsChanged()
    }

    /// Whether the piece this place belongs to is already in the house.
    func isThere(_ perch: Perch) -> Bool {
        perch.room <= min(4, state.chapter) && perch.project.map { engine.isPlaced(ProjectID($0)) && !progress.unrevealed.contains(ProjectID($0)) } ?? true
    }

    func fits(_ item: ItemID, _ perch: Perch) -> Bool {
        switch (AtHome.fate(item), perch.kind) {
        case (.top, .top), (.floor, .floor), (.hang, .hang): true
        default: false
        }
    }

    func freePerches(for item: ItemID) -> [Perch] {
        let taken = Set(house.things.filter { $0.item != item }.compactMap(\.place))
        return Perch.all.filter { fits(item, $0) && isThere($0) && !taken.contains($0.id) }
    }

    /// The best free place in a room: first where nothing has to step aside, then the one that suits its size.
    func freePerch(for item: ItemID, in room: Int) -> Perch? {
        let w = AtHome.width(item)
        func trouble(_ p: Perch) -> (Int, Double) { ((house.isCovered(p, by: item, built: state.placed) ? 2 : 0) + (p.prop == nil ? 0 : 1), abs(p.width - w)) }
        return freePerches(for: item).filter { $0.room == room }.min { trouble($0) < trouble($1) }
    }

    /// Somebody as they are at home. A baby sleeps under a blanket of the cot's cloth.
    func model(_ who: PersonID, _ occasion: Occasion = .home) -> Model {
        let model = family.model(who, occasion)
        guard case let .baby(look, onesie, _) = model else { return model }
        return .baby(look, onesie, blanket: finish(of: "cot")?.cloth)
    }

    // MARK: Sewing

    /// Everybody who stands on two feet.
    var wearers: [PersonID] { residents.filter { $0 != .cat && family[$0].look.build != .baby } }

    /// The new garment leaves the board and goes on at once. What's left of the cloth goes to the quilt.
    @discardableResult
    func sew(_ clothes: Clothes, for who: PersonID) -> Bool {
        guard let spot = engine.spots(holding: Sewing.garment).first(where: engine.isLoose), let made = Garment.all[clothes.garment] else { return false }
        send(.takeHome(spot))
        family.dress(who, in: clothes)
        house.scraps.append(Scrap(clothes.cloth, garment: clothes.garment, person: who, since: now))
        if house.quilt == nil {
            house.quilt = house.freeWall(in: Array(0...min(3, state.chapter)), built: state.placed, size: Quilt.size(1))
        }
        home.picturesChanged()
        remember(.worn, made.name, for: who)
        diary.event("sew", clothes.garment)
        let n = house.scraps.count
        toast(nil, n == Scrap.quilt ? "The quilt is finished. Every patch is from something you made." : n < Scrap.quilt ? "A scrap for the quilt. \(n) of \(Scrap.quilt)." : "One more patch for the quilt.", picture: .quilt(house.scraps.map(\.cloth)))
        return true
    }

    /// The first of its kind, lying loose: it can go home without anybody asking for it.
    func canTakeHome(_ spot: Spot) -> Bool {
        guard let item = engine.item(at: spot), engine.isLoose(spot), engine.goesHome(item.id), item.id != Sewing.garment else { return false }
        return AtHome.fate(item.id).movesIn && !house.things.contains { $0.item == item.id }
    }

    func moveQuilt(to hook: Hook) {
        change("quilt", "\(hook.room)") { $0.quilt = hook }
        home.picturesChanged()
    }

    /// Something knitted that somebody asked for. Matching jumpers are for everybody.
    func knit(_ item: ItemID, for who: PersonID?) {
        guard let garment = Sewing.knitted(from: item) else { return }
        let lucky = garment == Sewing.forAll ? wearers : [who.flatMap { wearers.contains($0) ? $0 : nil } ?? wearers.first { !family[$0].wardrobe.made.contains(garment) } ?? .a]
        for person in lucky where !family[person].wardrobe.made.contains(garment) { family.dress(person, in: Clothes(garment, Sewing.wool)) }
    }

    // MARK: Her drawings

    /// The pad comes out: a clean sheet, or a drawing that hangs already.
    func draw(on picture: Int? = nil) {
        redrawn = picture
        withAnimation(.easeInOut(duration: 0.3)) { isDrawing = true }
        diary.event("open", "pad")
    }

    /// Puts a new drawing on the wall of the room she's looking at. She can move it from there.
    func hangUp(_ drawing: Drawing?) {
        withAnimation(.easeInOut(duration: 0.3)) { isDrawing = false }
        guard let drawing else { return }
        if let old = redrawn { return changePicture(old) { $0.drawing = drawing } }
        guard house.pictures.count < Picture.most else { return toast(nil, "There's no wall left. Take one down first.") }
        let hook = house.freeWall(in: [min(home.focus, 3, state.chapter)], built: state.placed)
        let picture = Picture(id: (house.pictures.map(\.id).max() ?? 0) + 1, drawing: drawing, room: hook.room, x: hook.x, y: hook.y)
        change("draw", "\(hook.room)") { $0.pictures.append(picture) }
        remember(.drawn)
        fire(.hammer)
        home.picturesChanged(hung: true)
    }

    func changePicture(_ id: Int, _ edit: (inout Picture) -> Void) {
        change("picture", "\(id)") { house in
            guard let i = house.pictures.firstIndex(where: { $0.id == id }) else { return }
            edit(&house.pictures[i])
        }
        home.picturesChanged()
    }

    func takeDown(_ id: Int) {
        change("picture", "down") { $0.pictures.removeAll { $0.id == id } }
        fire(.store)
        home.picturesChanged()
        openBrush(.wall(min(home.focus, 3)))
    }
}
