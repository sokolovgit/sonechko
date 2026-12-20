import CoreGraphics
import HearthFigure
import HearthInk
import HearthPuppet

/// One piece of clothing somebody has: which one, and the cloth it's made of.
public struct Clothes: Codable, Hashable, Sendable {
    public var garment: String, cloth: Cloth

    public init(_ garment: String, _ cloth: Cloth) {
        self.garment = garment
        self.cloth = cloth
    }

    /// Ready to be put on. Nil if there's no such garment any more.
    public var made: Garment? {
        guard var g = Garment.all[garment] else { return nil }
        g.fabric = cloth.fabric
        return g
    }
    public var slot: Garment.Slot? { Garment.all[garment]?.slot }

    /// Everything somebody has on, ready for the figure. Nobody goes without something round the middle.
    public static func outfit(_ clothes: [Clothes]) -> [Garment] {
        let made = clothes.compactMap(\.made)
        return made.contains { $0.covers } ? made : made + [.blouse]
    }

    /// Puts something on and takes off what it can't be worn with.
    public static func putOn(_ new: Clothes, over old: [Clothes]) -> [Clothes] {
        guard let g = Garment.all[new.garment] else { return old }
        return old.filter { c in
            guard let o = Garment.all[c.garment], o.slot != g.slot else { return false }
            // A whole dress and a jumper are one thing too many.
            return !(g.isWhole && o.slot == .top || g.slot == .top && o.isWhole)
        } + [new]
    }
}

extension Garment {
    /// A dress from the shoulders down, and not only a skirt.
    public var isWhole: Bool { slot == .dress && (body?.widths.first?.y ?? 0) > 60 }
    var covers: Bool { slot == .top || isWhole || slot == .coat && body != nil }

    /// Everything there is, by the name it has in the save file. These names must never change.
    public static let all: [String: Garment] = Dictionary((basic + sewn + knitted).map { ($0.id, $0.garment) }) { a, _ in a }

    /// Hangs in every wardrobe from the start.
    public static let basic: [(id: String, garment: Garment)] = [
        ("jumper", .jumper), ("stripes", .stripes), ("hoodie", .hoodie), ("blouse", .blouse), ("dungarees", .dungarees), ("pyjamas", .pyjamas),
        ("trousers", .trousers), ("dress", .dress), ("skirt", .pleatedSkirt), ("cardigan", .cardigan), ("coat", .coat),
        ("beanie", .beanie), ("scarf", .scarf), ("boots", .boots), ("shoes", .shoes),
    ]
    /// Made from a paper pattern.
    public static let sewn: [(id: String, garment: Garment)] = [("raincoat", .raincoat)]
    /// Knitted on the board and given to somebody.
    public static let knitted: [(id: String, garment: Garment)] = []

    public static let trousers = Garment("Trousers", .bottom, leg: Tube(wide: V2(6.8, 6.5)))
    public static let boots = Garment("Boots", .shoes, shoe: Hue.walnut)
    public static let shoes = Garment("Shoes", .shoes, shoe: Hue.brick)

    public static let pyjamas = Garment("Pyjamas", .top, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(20.5, 47), V2(22, 30), V2(22.5, 20)]) { pen, c in
        pen.line([c.at(0, 6), c.at(0, 48)], 0.6, c.tone.deep)
        for y in [16, 26, 36] as [CGFloat] { let p = c.at(2.8, y); pen.dot(p.0, p.1, 1.2, Hue.cream) }
        let pocket = c.at(7, 18)
        pen.shape(pen.box(pocket.0, pocket.1, 9, 8, 2), c.tone.light, shade: 0, line: 0.5)
    }, trims: [Body(widths: [V2(10, 68), V2(15, 65), V2(16.5, 61)], shade: 0, pen: 1.2)], sleeve: Tube(wide: V2(5.8, 5.6)))

    public static let coat = Garment("Winter coat", .coat, body: Body(widths: [V2(10, 68), V2(17.5, 63.5), V2(22.5, 47), V2(25, 30), V2(27, 15), V2(26, 12)], sway: 0.25) { pen, c in
        pen.line([c.at(0, 0), c.at(0, 30), c.at(0, 56)], 0.7)
        for y in [15, 26, 37] as [CGFloat] { let p = c.at(3.6, y); pen.shape(pen.oval(p.0, p.1, 1.9, 1.4), Hue.walnut, shade: 0, line: 0.4) }
        for s in [-1, 1] as [CGFloat] { let p = c.at(s * 13 - 5, 36); pen.shape(pen.box(p.0, p.1, 10, 8, 2), c.tone.light, shade: 0, line: 0.55) }
    }, trims: [Body(widths: [V2(12, 70), V2(18.5, 66), V2(19, 61), V2(15, 57.5)], depth: 0.9, shade: 2, base: Hue.cream)], sleeve: Tube(wide: V2(6.4, 6.2)))
}

/// Clothes with nobody in them, for choosing.
public final class Mannequin: Puppet {
    private let life: PersonLife, legs: Bool
    public var cutouts: [Cutout] { life.cutouts }
    public var size: Float { life.size }
    public var place: V2 { life.place }
    public var height: Float { 0 }
    public var joints: [V3] { life.joints }

    public init(_ clothes: [Clothes]) {
        let wearing = clothes.compactMap(\.made)
        // Hair without tails, because what hangs from clothes is kept.
        life = PersonLife(PersonLook(hair: 8), wearing: wearing)
        legs = wearing.contains { $0.leg != nil }
        life.settle(at: .zero, heading: 14)
        for _ in 0..<30 { _ = life.live(1 / 60) }
    }

    public func live(_ dt: Float) -> [Solid] { life.live(dt).filter { PersonDrawing.isCloth($0.id) && (legs || !PersonDrawing.isLeg($0.id)) } }

    /// Where to look to see only this piece, in figure units.
    public static func box(_ slot: Garment.Slot) -> CGRect {
        switch slot {
        case .bottom: CGRect(x: -26, y: -8, width: 52, height: 52)
        case .shoes: CGRect(x: -24, y: -18, width: 48, height: 48)
        case .top: CGRect(x: -37, y: 8, width: 74, height: 74)
        case .dress: CGRect(x: -38, y: 4, width: 76, height: 76)
        case .coat: CGRect(x: -38, y: 6, width: 76, height: 76)
        case .hat, .glasses: CGRect(x: -42, y: 66, width: 84, height: 84)
        case .accessory: CGRect(x: -30, y: 18, width: 60, height: 60)
        }
    }
}
