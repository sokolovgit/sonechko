import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet

/// The colours a garment is made in, and the unrolled cloth it's drawn on.
public struct Cloth: Sendable {
    public let tone: Tone
    /// Once round the body, in figure units.
    public let around: CGFloat
    public let height: CGFloat
    let profile: Profile

    /// A point given as it looks from the front: x from the middle, y down from the shoulder. `back` counts from the middle of the back.
    public func at(_ x: CGFloat, _ y: CGFloat, back: Bool = false) -> (CGFloat, CGFloat) {
        let top = CGFloat(profile.rows[0].y), p = profile.spot(Float(x), Float(top - y))
        return (CGFloat(p.x) / (2 * .pi) * around + (back ? around / 2 : 0), CGFloat(p.y) * height)
    }
    /// How far down a height above the floor lies on the cloth.
    public func row(_ y: Float) -> CGFloat { CGFloat(profile.row(y)) * height }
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
        public var draw: @Sendable (Pen, Cloth) -> Void = { _, _ in }
    }
    /// Along a limb, with half its width at the start and at the end, and how far it reaches: 1 is the wrist or the ankle.
    public struct Tube: Sendable {
        public var wide: V2, reach: Float = 1
        public var tone: Tone?
        public var draw: (@Sendable (Pen, Cloth) -> Void)?
    }

    public var name: String
    public var slot: Slot
    public var body: Body?
    /// More that lies round the body, over it: a collar, a belt, a scarf.
    public var trims: [Body] = []
    public var sleeve: Tube?
    public var leg: Tube?
    public var shoe: Tone?

    public init(_ name: String, _ slot: Slot, body: Body? = nil, trims: [Body] = [], sleeve: Tube? = nil, leg: Tube? = nil, shoe: Tone? = nil) {
        self.name = name
        self.slot = slot
        self.body = body
        self.trims = trims
        self.sleeve = sleeve
        self.leg = leg
        self.shoe = shoe
    }
}

extension Garment {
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

    static let jumper = Garment("Jumper", .top, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(21.5, 47), V2(23, 27), V2(19, 20.5), V2(14, 18.6)]) { pen, c in
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 6) { pen.line([(x, c.row(25)), (x, c.height + 1)], 0.4, c.tone.deep) }
    }, trims: [Body(widths: [V2(10, 68), V2(13, 66), V2(14, 63.4), V2(12.6, 61.6)], shade: 0, pen: 1.2)], sleeve: Tube(wide: V2(5.4, 5)))

    static let dungarees = Garment("Dungarees", .top, body: Body(widths: [V2(9, 67.5), V2(15.5, 63.5), V2(20.5, 47), V2(21.5, 35), V2(23.6, 25), V2(24.4, 19.6)], base: Hue.cream) { pen, c in
        for y in stride(from: CGFloat(8), to: 30, by: 7) { pen.paint(pen.box(-c.around / 2, c.at(0, y).1, c.around, 2.7, 0), Hue.terracotta.alpha(0.55)) }
        // The bib in front, lower at the sides, up again at the back where the straps cross.
        let half = c.around / 2, hem = c.height + 4
        let top = [(-half - 14, c.row(42)), (-half + 10, c.row(42)), (-half + 22, c.row(33))] + [c.at(-20, 34), c.at(-13, 20), c.at(13, 20), c.at(20, 34)] + [(half - 22, c.row(33)), (half - 10, c.row(42)), (half + 14, c.row(42))]
        for s in [-1, 1] as [CGFloat] {
            pen.line([c.at(s * 12, 21), c.at(s * 13.8, 5)], 1.5, c.tone.deep)
            pen.line([c.at(s * 9, 27, back: true), c.at(0, 16, back: true), c.at(-s * 11, 4, back: true)], 1.5, c.tone.deep)
        }
        // Only the upper edge gets a line. The others meet on the back or end at the hem.
        pen.paint(pen.blob(top + [(half + 14, hem), (-half - 14, hem)], tension: 0.35), c.tone)
        pen.outline(pen.blob(top, closed: false, tension: 0.35))
        let pocket = c.at(-7, 27)
        pen.shape(pen.box(pocket.0, pocket.1, 14, 10, 3), c.tone.light, shade: 0, line: 0.6)
    }, sleeve: Tube(wide: V2(5.4, 5), tone: Hue.cream))

    static let dress = Garment("Dress", .dress, body: Body(widths: [V2(8, 67.5), V2(14, 63.5), V2(17, 47.5), V2(23, 32), V2(30, 16), V2(27, 10.5)], sway: 0.8) { pen, c in
        for (row, y) in stride(from: CGFloat(9), to: c.height, by: 9).enumerated() {
            for x in stride(from: -c.around / 2 + (row.isMultiple(of: 2) ? 4 : 11), to: c.around / 2, by: 14) { pen.dot(x, y, 1.8, Hue.cream.alpha(0.9)) }
        }
        pen.line(stride(from: -c.around / 2, through: c.around / 2, by: 10).map { ($0, c.row(46)) }, 0.7)
    }, sleeve: Tube(wide: V2(5.4, 5)))

    static let cardigan = Garment("Cardigan", .coat, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(21.5, 47), V2(23, 27), V2(20, 20.5), V2(15, 18.6)]) { pen, c in
        let gap = pen.blob([c.at(-4, 0), c.at(-6, 24), c.at(-4, 49), c.at(4, 49), c.at(6, 24), c.at(4, 0)], tension: 0.4)
        pen.shape(gap, Hue.cream, shade: 0)
        for y in [27, 36] as [CGFloat] { let p = c.at(-8, y); pen.dot(p.0, p.1, 1.5, c.tone.deep) }
    }, sleeve: Tube(wide: V2(5.5, 5.1)))

    static let stripes = Garment("Stripes", .top, body: Body(widths: jumper.body!.widths, base: Hue.cream) { pen, c in
        for y in stride(from: CGFloat(7), to: c.height, by: 8) { pen.paint(pen.box(-c.around / 2, y, c.around, 3.8, 0), c.tone) }
    }, sleeve: Tube(wide: V2(5.4, 5), tone: Hue.cream))

    static let hoodie = Garment("Hoodie", .top, body: Body(widths: jumper.body!.widths) { pen, c in
        pen.shape(pen.blob([c.at(-11, 33), c.at(11, 33), c.at(14, 44), c.at(-14, 44)], tension: 0.35), c.tone.light, shade: 0, line: 0.6)
        pen.line([c.at(-4, 5), c.at(-5, 15)], 0.6, Hue.cream); pen.line([c.at(4, 5), c.at(5, 14)], 0.6, Hue.cream)
        // The hood lies on the back.
        pen.shape(pen.blob([c.at(-15, 0, back: true), c.at(-13, 12, back: true), c.at(0, 19, back: true), c.at(13, 12, back: true), c.at(15, 0, back: true)], tension: 0.6), c.tone.shade, shade: 0)
    }, sleeve: Tube(wide: V2(5.5, 5.1)))
}
