import CoreGraphics
import Foundation
import HearthInk

/// Everything that can be drawn, with its canvas.
public enum Sprite: Hashable, Sendable {
    case item(String)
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
    case house(stage: Int, Season), beams(stage: Int), outdoors(Season, Daylight, garden: Bool)
    case icon(Icon), ornament(Ornament)
    case cover(Int), tissue, mat(ready: Bool), bubble
    /// Wings open from 0 to 10, frame 0 ..< 8.
    case ladybug(open: Int, Int)
    case extra(Extra)
    /// Something she drew, on its sheet or in its frame.
    case drawing(Drawing, framed: Bool)
    case wall(WallArt)

    public var canvas: CGSize {
        switch self {
        case .item, .cover, .tissue, .mat, .bubble, .ladybug, .icon, .swatch, .drawing: CGSize(width: 100, height: 100)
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
        case .portrait: CGSize(width: 120, height: 120)
        }
    }

    private var seed: UInt64 {
        switch self {
        case let .item(id): id.utf8.reduce(5381) { ($0 << 5) &+ $0 &+ UInt64($1) }
        // One line for every frame. A fresh one each time makes the whole figure flicker.
        case .cat, .person: 2
        case .portrait, .tissue, .mat, .bubble, .icon, .ornament, .extra, .swatch, .drawing, .wall: 7
        case .room, .shabby, .garden, .house, .beams, .outdoors: 5
        case let .cover(v): UInt64(v + 40)
        case let .furniture(id, _, _, _): id.utf8.filter { $0 != 43 }.reduce(99) { $0 &* 33 &+ UInt64($1) }
        case let .ladybug(_, frame): UInt64(frame % 3 + 1)
        }
    }

    public func draw(in context: CGContext, boil: Int = 0) {
        let pen = Pen(context, ink: Hue.ink, seed: seed, boil: boil)
        switch self {
        case let .item(id): pen.item(id)
        case let .cat(look, act, frame): pen.cat(look, act, CGFloat(frame) / CGFloat(act.frames))
        case let .person(look, act, frame): pen.person(look, act, CGFloat(frame) / CGFloat(act.frames))
        case let .portrait(look, mood, blink): pen.portrait(look, mood, blink: blink)
        case let .cover(v): pen.cover(v)
        case let .furniture(id, finish, frame, bare): pen.weight = 1.7; let b = Furnishing.byProject[id.replacingOccurrences(of: "+", with: "")]?.bleed ?? 0; pen.moved(b, b) { pen.furniture(id, finish, frame: frame, bare: bare) }
        case let .swatch(cloth): pen.cloth(pen.box(6, 6, 88, 88, 14), cloth.fabric, scale: 1.9, shade: 0.06, line: 1.5)
        case let .room(i, wall, floor, season, light): pen.room(i, wall, floor, season: season, light: light)
        case let .shabby(i, stage): pen.shabby(i, stage: stage)
        case let .garden(season, light, stage): pen.garden(season: season, light: light, stage: stage)
        case let .house(stage, season): pen.weight = 2.4; pen.house(stage: stage, season: season)
        case let .beams(stage): pen.weight = 2.2; pen.beams(stage: stage)
        case let .outdoors(season, light, garden): pen.weight = 2.6; pen.outdoors(season: season, light: light, garden: garden)
        case let .icon(i): pen.icon(i)
        case let .ornament(o): pen.ornament(o)
        case .tissue: pen.tissue()
        case let .mat(ready): pen.mat(ready: ready)
        case .bubble: pen.bubble()
        case let .extra(e): pen.extra(e)
        case let .wall(w): pen.wall(w)
        case let .drawing(d, framed): pen.weight = framed ? 1.9 : 1.5; if framed { pen.framed(d) } else { pen.sheet(d) }
        case let .ladybug(open, frame): pen.moved(50, 54) { pen.ladybug(CGFloat(frame) / 8, open: CGFloat(open) / 10) }
        }
    }

    /// Tinted or see-through shapes get no paper grain.
    private var isFlat: Bool {
        switch self { case .ornament(.shadow), .ornament(.spark), .ornament(.petal), .ornament(.ring), .ornament(.cloud), .ornament(.dust), .ornament(.leafFall), .ornament(.snow), .ornament(.halo): true; case let .extra(e): e.isFlat; case let .wall(w): w.isFlat; default: false }
    }

    /// Renders at `points` wide.
    public func image(width points: CGFloat, scale: CGFloat, boil: Int = 0) -> CGImage? {
        let unit = points / canvas.width
        return Raster.image(CGSize(width: points, height: canvas.height * unit), scale: scale, unit: unit, grain: isFlat ? 0 : 1) { draw(in: $0, boil: boil) }
    }
}

extension Pen {
    func item(_ id: String) {
        let parts = id.split(separator: ".")
        let tier = min(parts.count > 1 ? Int(parts[1]) ?? 1 : 1, ["sew", "bench", "pot", "hutch", "oven", "can", "trunk", "fun"].contains(parts[0]) ? 8 : .max)
        switch parts[0] {
        case "cloth": clothItem(tier)
        case "sew": sewProducer(tier)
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
        case "bench": benchProducer(tier)
        case "pot": potProducer(tier)
        case "hutch": hutchProducer(tier)
        case "oven": ovenProducer(tier)
        case "can": canProducer(tier)
        case "trunk": trunkProducer(tier)
        case "fun": funProducer(tier)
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
