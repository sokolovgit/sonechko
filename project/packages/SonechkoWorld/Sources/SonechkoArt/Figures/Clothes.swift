import CoreGraphics
import HearthFigure
import HearthInk
import HearthPuppet
import simd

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
        return made.contains { $0.covers } ? made : made + [.vest]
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
    /// A dress from the chest down, and not only a skirt.
    public var isWhole: Bool { slot == .dress && (body?.widths.first?.y ?? 0) > 50 }
    /// Whether it's enough on its own. What stands open in front isn't.
    var covers: Bool { slot == .top || isWhole || slot == .coat && drapes == nil && body != nil && body?.base != .sheer }

    /// Everything there is, by the name it has in the save file. These names must never change.
    public static let all: [String: Garment] = Dictionary((basic + sewn + knitted).map { ($0.id, $0.garment) }) { a, _ in a }

    /// Hangs in every wardrobe from the start.
    public static let basic: [(id: String, garment: Garment)] = [
        ("jumper", .jumper), ("stripes", .stripes), ("hoodie", .hoodie), ("blouse", .blouse), ("dungarees", .dungarees), ("pyjamas", .pyjamas),
        ("trousers", .trousers), ("dress", .dress), ("skirt", .pleatedSkirt), ("cardigan", .cardigan), ("coat", .coat),
        ("beanie", .beanie), ("scarf", .scarf), ("boots", .boots), ("shoes", .shoes),
        ("tshirt", .tshirt), ("shorts", .shorts), ("slippers", .slippers), ("nightgown", .nightgown), ("beads", .beads),
    ]
    /// Made from a paper pattern.
    public static let sewn: [(id: String, garment: Garment)] = [
        ("raincoat", .raincoat), ("embroidered", .embroidered), ("pinafore", .pinafore), ("waistcoat", .waistcoat), ("sundress", .sundress), ("longskirt", .longSkirt), ("cape", .cape),
        ("dressinggown", .dressingGown), ("smock", .smock), ("wideleg", .wideTrousers), ("partydress", .partyDress), ("jacket", .jacket), ("apron", .apron),
        ("strawhat", .strawHat), ("beret", .beret), ("headscarf", .headscarf), ("shawl", .shawl), ("bowtie", .bowTie), ("wreath", .wreath), ("satchel", .satchel), ("wellies", .wellies),
    ]
    /// Knitted on the board and given to somebody.
    public static let knitted: [(id: String, garment: Garment)] = [
        ("booties", .booties), ("mittens", .mittens), ("longscarf", .longScarf), ("cablejumper", .cableJumper), ("cablecardigan", .cableCardigan), ("matching", .matchingJumper),
    ]

    /// What trousers have between waist and legs. Mostly it's under something.
    static func seat(_ wide: Float = 19) -> Body {
        Body(widths: [V2(wide - 2.6, 43), V2(wide - 0.4, 37), V2(wide, 30), V2(wide - 0.8, 25), V2(wide - 2.4, 20)], hem: false) { pen, c in
            pen.band(c, 0, 3.4, c.tone.light)
            pen.round(c, 3.4, 0.5, c.tone.deep)
            pen.button(c.at(0, 1.8), 1.4, Hue.brass)
            pen.line([c.at(0, 4), c.at(0.4, 14), c.at(0, 23)], 0.7)
            for s in [-1, 1] as [CGFloat] { pen.line([c.at(s * 10, 3.6), c.at(s * 12, 8), c.at(s * 17, 10)], 0.5, c.tone.deep) }
        }
    }
    public static let trousers = Garment("Trousers", .bottom, body: seat(), leg: Tube(wide: V2(7.6, 6.5), middle: 6.8) { pen, c in pen.round(c, c.height * 0.84, 0.45, c.tone.deep) })
    public static let boots = Garment("Boots", .shoes, shoe: Hue.walnut, shaft: Tube(wide: V2(7.4, 6.8), reach: 0.5) { pen, c in
        pen.band(c, 0, c.height * 0.5, c.tone.light)
        pen.round(c, c.height * 0.5, 0.6)
    }, toe: { pen, c in
        pen.band(c, c.height * 0.76, c.height, c.tone.deep)
        for y in [4.6, 6.8] as [CGFloat] { pen.line([(-3.6, y), (3.6, y)], 0.6, c.tone.light) }
    })
    /// Low ones, with a strap over a white sock.
    public static let shoes = Garment("Shoes", .shoes, shoe: Hue.brick, toe: { pen, c in
        let opening = pen.blob([(-30, -2), (-11, 5), (0, 8.4), (11, 5), (30, -2)], tension: 0.5)
        pen.shape(opening, Hue.white, shade: 0, line: 0.5)
        pen.line([(-11, 6), (0, 4.6), (11, 6)], 1.5, c.tone.deep)
        pen.dot(7, 5, 1, Hue.brass)
        pen.band(c, c.height * 0.82, c.height, c.tone.deep)
    })

    public static let pyjamas = Garment("Pyjamas", .top, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(20.5, 47), V2(22, 30), V2(22.5, 20)]) { pen, c in
        pen.line([c.at(0, 6), c.at(0, 48)], 1.1, c.tone.clearest([c.second, Hue.white]))
        for y in [16, 26, 36] as [CGFloat] { pen.button(c.at(2.8, y), 1.4, Hue.white) }
        pen.pocket(c.at(10.5, 17), 8.5, 8, c.tone.light)
        pen.band(c, c.height - 2.6, 1.4, c.tone.clearest([c.second, Hue.white]))
    }, trims: [Body(widths: [V2(10, 68), V2(15, 65), V2(16.5, 61)], shade: 0, pen: 1.2) { pen, c in pen.line([(0, 0), (0, c.height)], 0.7) }], sleeve: Tube(wide: V2(5.8, 5.6)) { pen, c in
        pen.band(c, c.height * 0.76, 1.6, c.tone.clearest([c.second, Hue.white]))
    })

    public static let coat = Garment("Winter coat", .coat, body: Body(widths: [V2(10, 68), V2(17.5, 63.5), V2(22.5, 47), V2(25, 30), V2(27, 15), V2(26, 12)], sway: 0.25) { pen, c in
        pen.line([c.at(0, 0), c.at(0, 30), c.at(0, 56)], 0.7)
        for y in [16, 26, 36] as [CGFloat] {
            let p = c.at(0, y)
            pen.line([(p.0 - 6.4, p.1), (p.0 + 6.4, p.1)], 0.8, Hue.cream)
            pen.shape(pen.box(p.0 - 2.9, p.1 - 1.3, 5.8, 2.6, 1.3), Hue.walnut, shade: 0, line: 0.4)
        }
        for s in [-1, 1] as [CGFloat] { pen.pocket(c.at(s * 14.5, 36), 10, 9, c.tone.light, flap: true) }
    }, trims: [Body(widths: [V2(12, 70), V2(18.5, 66), V2(19, 61), V2(15, 57.5)], depth: 0.9, shade: 2, base: Hue.cream) { pen, c in
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 7) { pen.line([(x, 3), (x + 1.4, 5), (x + 2.8, 3.4)], 0.4, Hue.sand.deep); pen.line([(x + 3.4, 8), (x + 4.8, 10), (x + 6.2, 8.4)], 0.4, Hue.sand.deep) }
    }], sleeve: Tube(wide: V2(6.4, 6.2)) { pen, c in
        pen.band(c, c.height * 0.78, c.height, Hue.cream)
        pen.round(c, c.height * 0.78, 0.6)
    })
}

/// Clothes with nobody in them, for choosing.
public final class Mannequin: Puppet {
    private let life: PersonLife
    public var cutouts: [Cutout] { life.cutouts }
    public var size: Float { life.size }
    public var place: V2 { life.place }
    public var height: Float { 0 }
    public var joints: [V3] { life.joints }
    /// Where to look to see all of it, in figure units.
    public private(set) var box = CGRect.zero

    public init(_ clothes: [Clothes]) {
        // Hair without tails, because what hangs from clothes is kept.
        life = PersonLife(PersonLook(hair: 8), wearing: clothes.compactMap(\.made))
        // From the front a pair of shoes looks like two cups.
        let wearing = life.figure.wearing, heading = wearing.lazy.compactMap(\.turn).first ?? (wearing.allSatisfy { $0.slot == .shoes } ? 55 : 14)
        life.settle(at: .zero, heading: heading)
        // The head looks where the body does, so that a hat can be shown from behind.
        life.interest = .point(V3(sin(heading.radians) * 1000, 90, cos(heading.radians) * 1000))
        for _ in 0..<30 { _ = life.live(1 / 60) }
        box = Self.frame(live(0))
    }

    public func live(_ dt: Float) -> [Solid] {
        let flat = life.figure.wearing.contains { $0.body?.hugs == true }
        return life.live(dt).filter { PersonDrawing.isCloth($0.id) }.flatMap { s -> [Solid] in
            var s = s
            // Mittens on a string hang closer together than hands.
            if life.figure.wearing.allSatisfy({ $0.hand != nil }) {
                let middle = s.rings[s.rings.count / 2].at.x
                for i in s.rings.indices { s.rings[i].at.x -= (s.form == .line ? s.rings[i].at.x : middle) * 0.45 }
            }
            // What only lies on somebody is flat without them, like an apron on its hook. Round, it was a bag.
            if flat { s.rings = s.rings.map { Ring(V3($0.at.x, $0.at.y, $0.at.z * 0.4), side: $0.side * V3(1, 1, 0.4), front: $0.front * V3(1, 1, 0.4)) } }
            // No foot and no shoe makes the end of a trouser leg round.
            if PersonDrawing.isLeg(s.id) { s.ends.y = 0 }
            guard s.open else { return [s] }
            // Nobody is in the way, so the inside of the back can be seen.
            var back = s
            (back.id, back.order, back.shade) = (PersonDrawing.back(s.id), s.order - 0.5, nil)
            if let lining = life.figure.lining(s.id) {
                (back.open, back.wrap, back.fill) = (false, nil, lining)
            } else if PersonDrawing.isTrim(s.id), s.ink == nil {
                // Straps and fringes go all the way round.
                back.inside = true
            } else { return [s] }
            return [back, s]
        }
    }

    /// A square round everything. Small things stay a little smaller than big ones.
    private static func frame(_ solids: [Solid]) -> CGRect {
        let view = Frame.rotation(0, nod: 12)
        var low = V2(repeating: .infinity), high = -low
        for ring in solids.flatMap(\.rings) {
            let at = (view * ring.at).xy, s = (view * ring.side).xy, f = (view * ring.front).xy, far = V2((s.x * s.x + f.x * f.x).squareRoot(), (s.y * s.y + f.y * f.y).squareRoot())
            (low, high) = (simd_min(low, at - far), simd_max(high, at + far))
        }
        guard low.x < high.x else { return CGRect(x: -38, y: 4, width: 76, height: 76) }
        let middle = (low + high) / 2, wide = max(40, max(high.x - low.x, high.y - low.y) * 1.08 + 4)
        return CGRect(x: CGFloat(middle.x - wide / 2), y: CGFloat(middle.y - wide / 2), width: CGFloat(wide), height: CGFloat(wide))
    }
}
