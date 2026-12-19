import CoreGraphics
import HearthInk

/// Everything that can be drawn, with its canvas.
public enum Sprite: Hashable, Sendable {
    case item(String)
    case cat(CatLook, CatAct, Int)
    case person(PersonLook, PersonAct, Int)
    case portrait(PersonLook, Mood, blink: Bool)
    case cover(Int), tissue, mat(ready: Bool), bubble
    /// Wings open from 0 to 10, frame 0 ..< 8.
    case ladybug(open: Int, Int)

    public var canvas: CGSize {
        switch self {
        case .item, .cover, .tissue, .mat, .bubble, .ladybug: CGSize(width: 100, height: 100)
        case .cat: CGSize(width: 120, height: 110)
        case .person: CGSize(width: 150, height: 190)
        case .portrait: CGSize(width: 120, height: 120)
        }
    }

    private var seed: UInt64 {
        switch self {
        case let .item(id): id.utf8.reduce(5381) { ($0 << 5) &+ $0 &+ UInt64($1) }
        case let .cat(_, _, frame), let .person(_, _, frame): UInt64(frame % 3 + 1)
        case .portrait, .tissue, .mat, .bubble: 7
        case let .cover(v): UInt64(v + 40)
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
        case .tissue: pen.tissue()
        case let .mat(ready): pen.mat(ready: ready)
        case .bubble: pen.bubble()
        case let .ladybug(open, frame): pen.moved(50, 54) { pen.ladybug(CGFloat(frame) / 8, open: CGFloat(open) / 10) }
        }
    }

    /// Renders at `points` wide.
    public func image(width points: CGFloat, scale: CGFloat, boil: Int = 0) -> CGImage? {
        let unit = points / canvas.width
        return Raster.image(CGSize(width: points, height: canvas.height * unit), scale: scale, unit: unit) { draw(in: $0, boil: boil) }
    }
}

extension Pen {
    func item(_ id: String) {
        let parts = id.split(separator: ".")
        let tier = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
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
        case "coin", "sun", "gem", "star", "parcel", "joker", "scissors", "glass", "ladybug": special(String(parts[0]), tier)
        default: shape(box(20, 20, 60, 60, 8), Hue.oat)
        }
    }
}
