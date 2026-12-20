import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet

/// The colours a garment is made in, and the unrolled cloth it's drawn on.
public struct Unrolled: Sendable {
    public let tone: Tone
    /// Once round the body, in figure units.
    public let around: CGFloat
    public let height: CGFloat
    let profile: Profile
    /// The pattern on it, if it has one.
    var fabric: Fabric?

    /// A point given as it looks from the front: x from the middle, y down from the shoulder. `back` counts from the middle of the back.
    public func at(_ x: CGFloat, _ y: CGFloat, back: Bool = false) -> (CGFloat, CGFloat) {
        let top = CGFloat(profile.rows[0].y), p = profile.spot(Float(x), Float(top - y))
        return (CGFloat(p.x) / (2 * .pi) * around + (back ? around / 2 : 0), CGFloat(p.y) * height)
    }
    /// How far down a height above the floor lies on the cloth.
    public func row(_ y: Float) -> CGFloat { CGFloat(profile.row(y)) * height }

    /// Covers a part of it with the cloth the garment is made of.
    public func cover(_ path: CGPath, _ pen: Pen) {
        pen.paint(path, tone)
        guard fabric != nil else { return }
        pen.clipped(path) { weave(pen) }
    }
    /// The pattern all over.
    func weave(_ pen: Pen) {
        guard let fabric, fabric.pattern != .plain else { return }
        pen.weave(CGRect(x: -around / 2, y: 0, width: around, height: height), fabric, scale: 0.62)
    }
}

/// One piece of clothing. It's only data: a row of half widths, one unrolled drawing, and sleeves or legs.
/// The figure puts it round the body, so it works from every side, in every activity and on every build.
public struct Garment: Sendable {
    /// What can be worn together. Higher ones go over lower ones.
    public enum Slot: Int, Sendable, CaseIterable { case bottom, shoes, top, dress, coat, hat, glasses, accessory }

    /// The part round the body.
    public struct Body: Sendable {
        /// Half width and height above the floor, from the shoulder to the hem. Five to seven are enough.
        public var widths: [V2]
        public var depth: Float = 0.8
        /// How loosely the hem swings, 0 to 1. Everything below the hips swings with it, more towards the hem.
        public var sway: Float = 0
        public var shade: Float = 6
        /// The cloth under the drawing. Nothing means the colour the player chose, or a lighter one for trims.
        public var base: Tone?
        public var pen: Float = 1.9
        /// Draws on the unrolled cloth: x is 0 in front and runs round to the back on both sides, y is 0 at the shoulder.
        public var draw: @Sendable (Pen, Unrolled) -> Void = { _, _ in }
    }
    /// Along a limb, with half its width at the start and at the end, and how far it reaches: 1 is the wrist or the ankle.
    public struct Tube: Sendable {
        public var wide: V2, reach: Float = 1
        public var tone: Tone?
        public var draw: (@Sendable (Pen, Unrolled) -> Void)?
    }

    /// Something hollow on the head: a hat, a hood. Like hair, it has half widths by height from the middle of the head, and a border.
    /// Hair ends 34 above and to the side of the middle, so it has to be a little wider than that.
    public struct Shell: Sendable {
        public var mass: [V2]
        public var depth: Float = 0.96, back: Float = 1.5
        /// Once round from the back: degrees, height, and how tightly it lies on the head. It covers everything above.
        public var edge: [V3]
        public var tone: Tone?
        public var draw: @Sendable (Pen, Unrolled) -> Void = { _, _ in }
        /// A ball on top: how high its middle is, and how big.
        public var bobble: V2?
    }

    public var name: String
    public var slot: Slot
    /// What it's made of. Nothing means plain cloth in the colour of the player's choice.
    public var fabric: Fabric?
    public var body: Body?
    /// More that lies round the body, over it: a collar, a belt, a scarf.
    public var trims: [Body] = []
    public var sleeve: Tube?
    public var leg: Tube?
    public var shoe: Tone?
    public var shell: Shell?
    /// Parts that hang from the body and swing. Heights are from the floor.
    public var ends: [Strand] = []

    public init(_ name: String, _ slot: Slot, body: Body? = nil, trims: [Body] = [], sleeve: Tube? = nil, leg: Tube? = nil, shoe: Tone? = nil, shell: Shell? = nil, ends: [Strand] = []) {
        self.name = name
        self.slot = slot
        self.body = body
        self.trims = trims
        self.sleeve = sleeve
        self.leg = leg
        self.shoe = shoe
        self.shell = shell
        self.ends = ends
    }
}

extension Garment {
    /// Something for the legs and the feet, for trying on the rest.
    public static let basics = [Garment("Trousers", .bottom, leg: Tube(wide: V2(6.8, 6.5), tone: 0x7F95AE)), Garment("Boots", .shoes, shoe: Hue.walnut)]

    /// What somebody with this look wears.
    static func outfit(_ look: PersonLook) -> [Garment] {
        let plain: Tone = [0x7F95AE, 0xA67A55, 0xB9A18A, 0x8A7F88][look.color % 4]
        let trousers = Garment("Trousers", .bottom, leg: Tube(wide: V2(6.8, 6.5), tone: plain)), boots = Garment("Boots", .shoes, shoe: Hue.walnut)
        switch look.outfit {
        case 1: return [Garment("Trousers", .bottom, leg: Tube(wide: V2(6.8, 6.5))), boots, dungarees]
        case 2: return [Garment("Shoes", .shoes, shoe: Hue.brick), dress]
        case 3: return [trousers, boots, cardigan]
        case 4: return [trousers, boots, stripes]
        case 5: return [trousers, boots, hoodie]
        default: return [trousers, boots, jumper]
        }
    }

    public static let jumper = Garment("Jumper", .top, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(21.5, 47), V2(23, 27), V2(19, 20.5), V2(14, 18.6)]) { pen, c in
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 6) { pen.line([(x, c.row(25)), (x, c.height + 1)], 0.4, c.tone.deep) }
    }, trims: [Body(widths: [V2(10, 68), V2(13, 66), V2(14, 63.4), V2(12.6, 61.6)], shade: 0, pen: 1.2)], sleeve: Tube(wide: V2(5.4, 5)))

    public static let dungarees = Garment("Dungarees", .top, body: Body(widths: [V2(9, 67.5), V2(15.5, 63.5), V2(20.5, 47), V2(21.5, 35), V2(23.6, 25), V2(24.4, 19.6)], base: Hue.cream) { pen, c in
        for y in stride(from: CGFloat(8), to: 30, by: 7) { pen.paint(pen.box(-c.around / 2, c.at(0, y).1, c.around, 2.7, 0), Hue.terracotta.alpha(0.55)) }
        // The bib in front, lower at the sides, up again at the back where the straps cross.
        let half = c.around / 2, hem = c.height + 4
        let top = [(-half - 14, c.row(42)), (-half + 10, c.row(42)), (-half + 22, c.row(33))] + [c.at(-20, 34), c.at(-13, 20), c.at(13, 20), c.at(20, 34)] + [(half - 22, c.row(33)), (half - 10, c.row(42)), (half + 14, c.row(42))]
        for s in [-1, 1] as [CGFloat] {
            pen.line([c.at(s * 12, 21), c.at(s * 13.8, 5)], 1.5, c.tone.deep)
            pen.line([c.at(s * 9, 27, back: true), c.at(0, 16, back: true), c.at(-s * 11, 4, back: true)], 1.5, c.tone.deep)
        }
        // Only the upper edge gets a line. The others meet on the back or end at the hem.
        c.cover(pen.blob(top + [(half + 14, hem), (-half - 14, hem)], tension: 0.35), pen)
        pen.outline(pen.blob(top, closed: false, tension: 0.35))
        let pocket = c.at(-7, 27)
        pen.shape(pen.box(pocket.0, pocket.1, 14, 10, 3), c.tone.light, shade: 0, line: 0.6)
    }, sleeve: Tube(wide: V2(5.4, 5), tone: Hue.cream))

    public static let dress = Garment("Dress", .dress, body: Body(widths: [V2(8, 67.5), V2(14, 63.5), V2(17, 47.5), V2(23, 32), V2(30, 16), V2(27, 10.5)], sway: 0.8) { pen, c in
        for (row, y) in stride(from: CGFloat(9), to: c.height, by: 9).enumerated() {
            for x in stride(from: -c.around / 2 + (row.isMultiple(of: 2) ? 4 : 11), to: c.around / 2, by: 14) { pen.dot(x, y, 1.8, Hue.cream.alpha(0.9)) }
        }
        pen.line(stride(from: -c.around / 2, through: c.around / 2, by: 10).map { ($0, c.row(46)) }, 0.7)
    }, sleeve: Tube(wide: V2(5.4, 5)))

    public static let cardigan = Garment("Cardigan", .coat, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(21.5, 47), V2(23, 27), V2(20, 20.5), V2(15, 18.6)]) { pen, c in
        let gap = pen.blob([c.at(-4, 0), c.at(-6, 24), c.at(-4, 49), c.at(4, 49), c.at(6, 24), c.at(4, 0)], tension: 0.4)
        pen.shape(gap, Hue.cream, shade: 0)
        for y in [27, 36] as [CGFloat] { let p = c.at(-8, y); pen.dot(p.0, p.1, 1.5, c.tone.deep) }
    }, sleeve: Tube(wide: V2(5.5, 5.1)))

    public static let stripes = Garment("Stripes", .top, body: Body(widths: jumper.body!.widths, base: Hue.cream) { pen, c in
        for y in stride(from: CGFloat(7), to: c.height, by: 8) { c.cover(pen.box(-c.around / 2, y, c.around, 3.8, 0), pen) }
    }, sleeve: Tube(wide: V2(5.4, 5), tone: Hue.cream))

    public static let hoodie = Garment("Hoodie", .top, body: Body(widths: jumper.body!.widths) { pen, c in
        pen.shape(pen.blob([c.at(-11, 33), c.at(11, 33), c.at(14, 44), c.at(-14, 44)], tension: 0.35), c.tone.light, shade: 0, line: 0.6)
        pen.line([c.at(-4, 5), c.at(-5, 15)], 0.6, Hue.cream); pen.line([c.at(4, 5), c.at(5, 14)], 0.6, Hue.cream)
        // The hood lies on the back.
        pen.shape(pen.blob([c.at(-15, 0, back: true), c.at(-13, 12, back: true), c.at(0, 19, back: true), c.at(13, 12, back: true), c.at(15, 0, back: true)], tension: 0.6), c.tone.shade, shade: 0)
    }, sleeve: Tube(wide: V2(5.5, 5.1)))

    // MARK: For the wardrobe to come

    public static let blouse = Garment("Blouse", .top, body: Body(widths: [V2(9, 67.5), V2(15.5, 63.5), V2(19.5, 47), V2(20.5, 34), V2(20, 26)], base: Hue.cream) { pen, c in
        for y in [13, 21, 29] as [CGFloat] { let p = c.at(0, y); pen.dot(p.0, p.1, 1.1, Hue.sand.deep) }
    }, trims: [Body(widths: [V2(10, 68), V2(15, 65), V2(16.5, 60.5)], shade: 0, base: Hue.white, pen: 1.2)], sleeve: Tube(wide: V2(6.4, 5), tone: Hue.cream))

    public static let pleatedSkirt = Garment("Pleated skirt", .dress, body: Body(widths: [V2(19.5, 42), V2(22, 33), V2(27, 21), V2(30, 12.5)], sway: 1, shade: 5) { pen, c in
        for (i, x) in stride(from: -c.around / 2, to: c.around / 2, by: c.around / 22).enumerated() {
            if i.isMultiple(of: 2) { pen.paint(pen.poly([(x, 4), (x + c.around / 22, 4), (x + c.around / 22, c.height), (x, c.height)]), c.tone.shade.alpha(0.55)) }
            pen.line([(x, 3), (x, c.height)], 0.45, c.tone.deep)
        }
        pen.paint(pen.box(-c.around, 0, c.around * 2, 4, 0), c.tone.deep.alpha(0.7))
    })

    public static let raincoat = Garment("Raincoat", .coat, body: Body(widths: [V2(10, 68), V2(17.5, 63.5), V2(22, 47), V2(25, 30), V2(29, 13), V2(28, 10.5)], sway: 0.35) { pen, c in
        pen.line([c.at(0, 0), c.at(0, 30), c.at(0, 58)], 0.7)
        for y in [14, 25, 36] as [CGFloat] { let p = c.at(3.6, y); pen.dot(p.0, p.1, 1.6, c.tone.deep) }
        for s in [-1, 1] as [CGFloat] { let p = c.at(s * 13 - 4, 34); pen.shape(pen.box(p.0, p.1, 9, 3.4, 1.2), c.tone.light, shade: 0, line: 0.55) }
    }, sleeve: Tube(wide: V2(6.2, 6.4)), shell: Shell(
        mass: [V2(0, 39), V2(22, 34.5), V2(35.5, 14), V2(37.5, -7), V2(34, -23), V2(20, -31), V2(0, -33)], back: 3,
        edge: [V3(-180, -32, 0), V3(-110, -31, 0), V3(-80, -27, 0), V3(-62, -14, 0.2), V3(-56, 4, 0.4), V3(-38, 20, 0.5), V3(0, 27, 0.5), V3(38, 20, 0.5), V3(56, 4, 0.4), V3(62, -14, 0.2), V3(80, -27, 0), V3(110, -31, 0)]
    ))

    public static let scarf = Garment("Scarf", .accessory, trims: [Body(widths: [V2(14, 70), V2(19, 66), V2(19.5, 61), V2(15, 57)], depth: 0.92, shade: 3, base: Hue.terracotta) { pen, c in
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 9) { pen.line([(x, 0), (x + 4, c.height)], 0.5, Hue.terracotta.deep) }
    }], ends: [Strand(path: [V3(9, 60, 17), V3(12, 48, 20), V3(13, 35, 21), V3(13, 22, 21)], wide: [4.4, 5.2, 5.6, 5.8], depth: 0.35, tone: Hue.terracotta)])

    public static let beanie = Garment("Beanie", .hat, shell: Shell(
        mass: [V2(0, 38), V2(19, 34), V2(31.5, 19), V2(35, 7), V2(34.5, -3), V2(18, -20), V2(0, -24)], back: 1.5,
        edge: [V3(-180, 0, 0.5), V3(-135, 1, 0.5), V3(-90, 4, 0.6), V3(-45, 8.5, 1), V3(0, 10.5, 1), V3(45, 8.5, 1), V3(90, 4, 0.6), V3(135, 1, 0.5)], draw: { pen, c in
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 7) { pen.line([(x, c.row(34)), (x, c.row(14))], 0.45, c.tone.deep) }
        pen.line(stride(from: -c.around / 2, through: c.around / 2, by: 12).map { ($0, c.row(15)) }, 0.6)
    }, bobble: V2(43, 8)))
}
