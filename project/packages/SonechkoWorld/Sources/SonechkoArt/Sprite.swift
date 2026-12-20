import CoreGraphics
import Foundation
import HearthInk

/// Everything that can be drawn, with its canvas.
public enum Sprite: Hashable, Sendable {
    case item(String)
    /// A producer that is closed for now: lid down, fire out, shutters shut.
    case resting(String)
    case cat(CatLook, CatAct, Int)
    case person(PersonLook, PersonAct, Int)
    case portrait(PersonLook, Mood, blink: Bool)
    /// A finished project. Some have three frames of movement.
    case furniture(String, Finish, Int, bare: Int = 0)
    /// A square of cloth.
    case swatch(Cloth)
    case room(Int, Wall, Floor, Season, Daylight)
    case shabby(Int, stage: Int)
    case garden(Season, Daylight, stage: Int)
    case house(Front, stage: Int, Season, Daylight), beams(stage: Int), outdoors(Season, Daylight)
    /// The closed front of the house.
    case front(FrontArt)
    case icon(Icon), ornament(Ornament)
    case cover(Int), tissue, bubble, doily
    /// Takes the producer's item id. The rug lies on the floor: its rim shows what comes out, its edge the level.
    case mat(String, ready: Bool)
    /// Wings open from 0 to 10, frame 0 ..< 8.
    case ladybug(open: Int, Int)
    case extra(Extra)
    /// Something she drew, on its sheet or in its frame.
    case drawing(Drawing, framed: Bool)
    /// One patch from everything she sewed, with places for the next ones.
    case quilt([Cloth])
    /// A thing in a colour from her paint box.
    case painted(String, Int)
    /// A thing that shows who lives here.
    case likeness(String, Likeness, paint: Int?)
    /// Everything for an afternoon at the old wall.
    case wall(WallArt)

    public var canvas: CGSize {
        switch self {
        case .item, .resting, .painted, .likeness, .cover, .tissue, .doily, .bubble, .ladybug, .icon, .swatch, .drawing: CGSize(width: 100, height: 100)
        case .mat: CGSize(width: 100, height: 40)
        case let .quilt(cloths): Quilt.canvas(cloths.count)
        case let .ornament(o): o.canvas
        case let .extra(e): e.canvas
        case let .wall(w): w.canvas
        case .cat: CGSize(width: 120, height: 110)
        case let .furniture(id, _, _, _): Furnishing.byProject[id.replacingOccurrences(of: "+", with: "")]?.canvas ?? CGSize(width: 100, height: 100)
        case .person: CGSize(width: 150, height: 190)
        case .room, .shabby: Place.roomSize
        case .garden: Place.gardenSize
        case .house, .beams: Place.houseFrame.size
        case .outdoors: CGSize(width: 1400, height: 1700)
        case let .front(art): art.canvas
        case .portrait: CGSize(width: 120, height: 120)
        }
    }

    private var seed: UInt64 {
        switch self {
        case let .item(id), let .resting(id), let .painted(id, _), let .likeness(id, _, _): id.utf8.reduce(5381) { ($0 << 5) &+ $0 &+ UInt64($1) }
        // One line for every frame. A fresh one each time makes the whole figure flicker.
        case .cat, .person: 2
        case .portrait, .tissue, .mat, .doily, .bubble, .icon, .ornament, .extra, .swatch, .drawing, .quilt, .wall: 7
        case .room, .shabby, .garden, .house, .beams, .outdoors, .front: 5
        case let .cover(v): UInt64(v + 40)
        case let .furniture(id, _, _, _): id.utf8.filter { $0 != 43 }.reduce(99) { $0 &* 33 &+ UInt64($1) }
        case let .ladybug(_, frame): UInt64(frame % 3 + 1)
        }
    }

    public func draw(in context: CGContext, boil: Int = 0, ink: Tone = Hue.ink) {
        let pen = Pen(context, ink: ink, seed: seed, boil: boil)
        switch self {
        case let .item(id): pen.item(id)
        case let .resting(id): pen.item(id, rests: true)
        case let .painted(id, colour): pen.ownColour = Paint.tone(colour); pen.item(id)
        case let .likeness(id, home, colour):
            pen.ownColour = colour.map(Paint.tone)
            if id == "cloth.11" { pen.tapestry(of: home) } else { pen.dollsHouse(of: home) }
        case let .cat(look, act, frame): pen.cat(look, act, CGFloat(frame) / CGFloat(act.frames))
        case let .person(look, act, frame): pen.person(look, act, CGFloat(frame) / CGFloat(act.frames))
        case let .portrait(look, mood, blink): pen.portrait(look, mood, blink: blink)
        case let .cover(v): pen.cover(v)
        case let .furniture(id, finish, frame, bare): pen.weight = 1.7; let b = Furnishing.byProject[id.replacingOccurrences(of: "+", with: "")]?.bleed ?? 0; pen.moved(b, b) { pen.furniture(id, finish, frame: frame, bare: bare) }
        case let .quilt(cloths): pen.weight = 1.5; pen.quilt(cloths)
        case let .swatch(cloth): pen.cloth(pen.box(6, 6, 88, 88, 14), cloth.fabric, scale: 1.9, shade: 0.06, line: 1.5)
        case let .room(i, wall, floor, season, light): pen.room(i, wall, floor, season: season, light: light)
        case let .shabby(i, stage): pen.shabby(i, stage: stage)
        case let .garden(season, light, stage): pen.garden(season: season, light: light, stage: stage)
        case let .house(front, stage, season, light): pen.weight = 2.4; pen.house(front, stage: stage, season, light)
        case let .beams(stage): pen.weight = 2.2; pen.beams(stage: stage)
        case let .outdoors(season, light): pen.weight = 2.6; pen.outdoors(season: season, light: light)
        case let .front(art): pen.front(art)
        case let .icon(i): pen.icon(i)
        case let .ornament(o): pen.ornament(o)
        case .tissue: pen.tissue()
        case let .mat(producer, ready): pen.mat(producer, ready: ready)
        case .doily: pen.doily()
        case .bubble: pen.bubble()
        case let .extra(e): pen.extra(e)
        case let .wall(w): pen.wall(w)
        case let .drawing(d, framed): pen.weight = framed ? 1.9 : 1.5; if framed { pen.framed(d) } else { pen.sheet(d) }
        case let .ladybug(open, frame): pen.moved(50, 54) { pen.ladybug(CGFloat(frame) / 8, open: CGFloat(open) / 10) }
        }
    }

    /// Tinted or see-through shapes get no paper grain.
    private var isFlat: Bool {
        switch self { case .ornament(.shadow), .ornament(.spark), .ornament(.petal), .ornament(.ring), .ornament(.cloud), .ornament(.dust), .ornament(.leafFall), .ornament(.snow), .ornament(.halo): true; case let .extra(e): e.isFlat; case let .wall(w): w.isFlat; case let .front(art): art.isFlat; default: false }
    }

    /// Renders at `points` wide.
    public func image(width points: CGFloat, scale: CGFloat, boil: Int = 0) -> CGImage? {
        let unit = points / canvas.width
        return Raster.image(CGSize(width: points, height: canvas.height * unit), scale: scale, unit: unit, grain: isFlat ? 0 : 1) { draw(in: $0, boil: boil) }
    }
}

extension Pen {
    func item(_ id: String, rests: Bool = false) {
        let parts = id.split(separator: ".")
        let tier = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
        switch parts[0] {
        case "cloth": clothItem(tier)
        case "wood": woodItem(tier)
        case "light": lightItem(tier)
        case "green": greenItem(tier)
        case "clay": clayItem(tier)
        case "bake": bakeItem(tier)
        case "wool": woolItem(tier)
        case "toy": toyItem(tier)
        case "paper": paperItem(tier)
        case "curio": curioItem(tier)
        case "bloom": bloomItem(tier)
        case "party": partyItem(tier)
        case "berry": berryItem(tier)
        case "sew", "bench", "pot", "hutch", "oven", "can", "trunk", "fun": producer(String(parts[0]), tier, rests: rests)
        case "pattern": patternItem()
        case "cut": cutItem(tier)
        case "box": emptyBox()
        case "bag": shoppingBag()
        case "tool", "roll", "sherd", "sieve", "find", "tin": wallThing(String(parts[0]), tier)
        case "coin", "sun", "gem", "star", "parcel", "joker", "scissors", "glass", "ladybug": special(String(parts[0]), tier)
        default: shape(box(20, 20, 60, 60, 8), Hue.oat)
        }
    }
}
