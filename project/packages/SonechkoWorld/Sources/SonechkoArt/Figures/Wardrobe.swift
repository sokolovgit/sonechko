import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet

/// The colours a garment is made in, and the unrolled cloth it's drawn on.
public struct Unrolled: Sendable {
    public let tone: Tone
    /// The colour of the print. Plain cloth has none, so there it's a deeper shade.
    public let second: Tone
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
    /// The cloth is narrower at the neck than at the hips. What should stay round there has to be drawn this much wider.
    public func stretch(_ y: CGFloat) -> CGFloat { around / (2 * .pi) / max(1, CGFloat(profile.wide(profile.rows[0].y - Float(y)))) }
    /// The same for a line of the drawing, as far down as it's drawn.
    func spread(_ y: CGFloat) -> CGFloat {
        let i = min(profile.rows.count - 1, max(0, Int((y / height * CGFloat(profile.rows.count - 1)).rounded())))
        return around / (2 * .pi) / max(1, CGFloat(profile.rows[i].wide))
    }
    /// How far below the shoulder it gets as wide as this.
    func below(_ x: CGFloat) -> CGFloat { CGFloat(stride(from: Float(0), to: 20, by: 0.25).first { CGFloat(profile.wide(profile.rows[0].y - $0)) >= x } ?? 0) }
    /// How far down a height above the floor lies on the cloth.
    public func row(_ y: Float) -> CGFloat { CGFloat(profile.row(y)) * height }
    /// Degrees from the front, and a height above the floor.
    public func spot(_ degrees: Float, _ y: Float) -> (CGFloat, CGFloat) { (CGFloat(degrees) / 360 * around, row(y)) }
    /// A line that keeps its distance from a border, once round and a little further.
    func along(_ border: [V2], _ far: CGFloat) -> [(CGFloat, CGFloat)] {
        let n = border.count * 3
        func at(_ i: Int) -> (CGFloat, CGFloat) {
            func corner(_ k: Int) -> V2 { border[(k + border.count) % border.count] + V2(k < 0 ? -360 : k >= border.count ? 360 : 0, 0) }
            let k = i < 0 ? -1 : i / 3, p = curve(corner(k - 1), corner(k), corner(k + 1), corner(k + 2), Float(i - k * 3) / 3)
            return spot(p.x, p.y)
        }
        return (-1...(n + 1)).map { i in
            let p = at(i), a = at(i - 1), b = at(i + 1), x = b.0 - a.0, y = b.1 - a.1, l = max(0.01, hypot(x, y))
            return (p.0 + y / l * far, p.1 - x / l * far)
        }
    }

    /// Covers a part of it with the cloth the garment is made of.
    public func cover(_ path: CGPath, _ pen: Pen) {
        pen.paint(path, tone)
        guard fabric != nil else { return }
        pen.clipped(path) { weave(pen) }
    }
    /// And all of it.
    func cover(_ pen: Pen) {
        pen.c.setFillColor(tone.cg)
        pen.c.fill(CGRect(x: -around / 2, y: -1, width: around, height: height + 2))
        weave(pen)
    }
    /// The pattern all over.
    func weave(_ pen: Pen) {
        guard let fabric else { return }
        pen.weave(CGRect(x: -around / 2, y: 0, width: around, height: height), fabric, scale: 0.62)
    }
}

extension Tone {
    /// No cloth at all. What's worn under it can be seen.
    static let sheer = Tone(0xFFFBF1, 0)
}

/// One piece of clothing. It's only data: a row of half widths, one unrolled drawing, and sleeves or legs.
/// The figure puts it round the body, so it works from every side, in every activity and on every build.
public struct Garment: Sendable {
    /// What can be worn together. Higher ones go over lower ones.
    public enum Slot: Int, Sendable, CaseIterable { case bottom, shoes, top, dress, coat, hat, glasses, accessory }
    public typealias Drawing = @Sendable (Pen, Unrolled) -> Void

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
        /// Where it ends, if that isn't the same all round: degrees, beginning at the back with -180, and the height there.
        public var edge: [V2] = []
        /// Lies on whatever is worn under it, and the widths count from there.
        public var hugs = false
        /// Whether it ends with a line. Not where it goes on into the legs, or where the drawing has a hem of its own.
        public var hem = true
        /// Peeps out from under the garment, like lace.
        public var under = false
        /// Nothing means as many as its height needs.
        public var rows: Int?
        /// Draws on the unrolled cloth: x is 0 in front and runs round to the back on both sides, y is 0 at the shoulder.
        public var draw: Drawing = { _, _ in }
    }
    /// Along a limb, with half its width at the start and at the end, and how far it reaches: 1 is the wrist or the ankle.
    public struct Tube: Sendable {
        public var wide: V2, reach: Float = 1
        public var tone: Tone?
        /// Half its width in between, if it's puffed.
        public var middle: Float?
        /// How often it's quilted on its way.
        public var waves = 0
        /// How loosely its end swings.
        public var sway: Float = 0
        public var draw: Drawing?
    }

    /// Something hollow on the head: a hat, a hood. Like hair, it has half widths by height from the middle of the head, and a border.
    /// It presses down the hair under it.
    public struct Shell: Sendable {
        public var mass: [V2]
        public var depth: Float = 0.96, back: Float = 1.5
        /// Once round from the back: degrees, height, and how tightly it lies on the head. It covers everything above.
        public var edge: [V3]
        public var tone: Tone?
        /// How far it's pulled down in front, and over our right ear, in degrees.
        public var tilt = V2.zero
        public var draw: Drawing = { _, _ in }
        /// A ball on top: how high its middle is, and how big.
        public var bobble: V2?
        public var brim: Body?
    }

    /// A flower on the hair: degrees round the head from the front, height from its middle, and size. Without a heart it's a sprig of leaves.
    public struct Bloom: Sendable {
        public var round: Float, up: Float, size: Float
        public var tone: Tone
        public var heart: Tone?
        public var petals = 5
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
    /// The rest of a boot or a sock, up from the ankle: 1 is the knee.
    public var shaft: Tube?
    /// Drawn on the unrolled shoe. The toe is in the middle and the sole at the bottom.
    public var toe: Drawing?
    /// How tall the ears are that stick up from every shoe.
    public var ears: Float = 0
    /// The colour of the hands, for mittens. A string round the neck holds them together.
    public var hand: Tone?
    public var shell: Shell?
    /// In the colours of the cloth: what it's dyed in, and the print.
    public var blooms: (@Sendable (Tone, Tone) -> [Bloom])?
    /// Parts that hang from the body and swing. Heights are from the floor.
    public var ends: [Strand] = []
    /// The same from the head. Heights are from its middle.
    public var ribbons: [Strand] = []
    /// It lies over the arms, too, down to this height.
    public var drapes: Float?
    /// Which way a mannequin has to look to show it, if not as usual.
    public var turn: Float?

    public init(
        _ name: String, _ slot: Slot, body: Body? = nil, trims: [Body] = [], sleeve: Tube? = nil, leg: Tube? = nil, shoe: Tone? = nil, shaft: Tube? = nil, toe: Drawing? = nil, ears: Float = 0,
        hand: Tone? = nil, shell: Shell? = nil, blooms: (@Sendable (Tone, Tone) -> [Bloom])? = nil, ends: [Strand] = [], ribbons: [Strand] = [], drapes: Float? = nil, turn: Float? = nil
    ) {
        self.name = name
        self.slot = slot
        self.body = body
        self.trims = trims
        self.sleeve = sleeve
        self.leg = leg
        self.shoe = shoe
        self.shaft = shaft
        self.toe = toe
        self.ears = ears
        self.hand = hand
        self.shell = shell
        self.blooms = blooms
        self.ends = ends
        self.ribbons = ribbons
        self.drapes = drapes
        self.turn = turn
    }
}

extension Garment {
    /// What somebody with this look wears.
    public static func outfit(_ look: PersonLook) -> [Garment] {
        let trousers = Clothes("trousers", Cloth(.plain, look.legsPaint)).made!
        switch look.outfit {
        case 1: return [boots, dungarees]
        case 2: return [shoes, dress]
        case 3: return [trousers, boots, vest, cardigan]
        case 4: return [trousers, boots, stripes]
        case 5: return [trousers, boots, hoodie]
        default: return [trousers, boots, jumper]
        }
    }

    /// Goes under whatever stands open.
    static let vest = Garment("Vest", .top, body: Body(widths: [V2(9, 67), V2(15, 63.5), V2(19.5, 47), V2(20.5, 30), V2(18, 21)], base: Hue.cream) { pen, c in
        for y in [13, 21, 29] as [CGFloat] { let p = c.at(0, y); pen.dot(p.0, p.1, 1.1, Hue.sand.deep) }
    }, sleeve: Tube(wide: V2(5, 4.6), tone: Hue.cream))

    public static let jumper = Garment("Jumper", .top, body: Body(widths: [V2(9, 67.5), V2(16, 63.5), V2(21.5, 47), V2(23, 27), V2(19, 20.5), V2(14, 18.6)]) { pen, c in
        pen.ribs(c, c.row(24.5), c.height + 1, every: 5)
        pen.round(c, c.row(25.4), 0.45, c.tone.deep)
    }, trims: [Body(widths: [V2(10, 68), V2(13, 66), V2(14, 63.4), V2(12.6, 61.6)], shade: 0, pen: 1.2) { pen, c in pen.ribs(c, 0, c.height, every: 4) }], sleeve: Tube(wide: V2(5.4, 5)) { pen, c in
        pen.round(c, c.height * 0.72, 0.45, c.tone.deep)
        pen.ribs(c, c.height * 0.73, c.height, every: 3.4)
    })

    /// A striped shirt and the dungarees over it are one thing.
    public static let dungarees = Garment("Dungarees", .top, body: Body(widths: [V2(9, 67.5), V2(15.5, 63.5), V2(20.5, 47), V2(22, 35), V2(21.6, 28), V2(17.6, 20)], base: Hue.cream, hem: false) { pen, c in
        let half = c.around / 2, hem = c.height + 4, low = c.row(36), high = c.row(44), seam = CGPath(rect: CGRect(x: -half, y: -1, width: 2 * half, height: hem + 1), transform: nil)
        // The shirt ends at the back seam like the cloth over it, or its stripes would come out on the cloth beyond the seam.
        pen.clipped(seam) { for y in stride(from: CGFloat(8), to: 30, by: 7) { pen.paint(pen.box(-half, c.at(0, y).1, c.around, 2.7, 0), Hue.terracotta.alpha(0.55)) } }
        // The straps run up to the top, over the shoulders.
        for s in [-1, 1] as [CGFloat] {
            for line in [[c.at(s * 10.5, 19), c.at(s * 12.5, 3), c.at(s * 7, 0)], [c.at(s * 7, 24, back: true), c.at(-s * 11, 3, back: true), c.at(-s * 7, 0, back: true)]] {
                pen.line(line, 2.3)
                pen.line(line, 1.5, c.tone.light)
            }
        }
        // The bib in front, lower at the sides, up again at the back where the straps cross. The two lines meet at the sides; the others go on into the legs.
        let front = [(-half + 22, low), c.at(-20, 31), c.at(-13, 17), c.at(13, 17), c.at(20, 31), (half - 22, low)]
        let back = [(half - 28, low), (half - 21, low), (half - 10, high), (half + 10, high), (half + 21, low), (half + 28, low)]
        // Its round corners would bulge past the back seam and show there as a patch without the pattern.
        pen.clipped(seam) {
            c.cover(pen.blob([(-half - 0.4, high), (-half + 10, high)] + front + [(half - 10, high), (half + 0.4, high), (half + 0.4, hem), (-half - 0.4, hem)], tension: 0.35), pen)
        }
        pen.outline(pen.blob(front, closed: false, tension: 0.35))
        pen.pocket(c.at(0, 21.5), 12.5, 8.5, c.tone.light)
        for s in [-1, 1] as [CGFloat] {
            pen.button(c.at(s * 10.3, 19.4), 1.7, Hue.brass)
            pen.line([c.at(s * 12, 33), c.at(s * 14.5, 37), c.at(s * 20, 38.6)], 0.6, c.tone.deep)
        }
        pen.round(c, c.row(34.6), 0.4, c.tone.deep)
        pen.line([c.at(0, 35), c.at(0.4, 41), c.at(0, 47.5)], 0.7)
        pen.outline(pen.blob(back, closed: false, tension: 0.35))
    }, sleeve: Tube(wide: V2(5.4, 5), tone: Hue.cream), leg: Tube(wide: V2(8.8, 8.2)) { pen, c in
        pen.band(c, c.height * 0.72, c.height, c.tone.light)
        pen.round(c, c.height * 0.72, 0.8)
    })

    public static let dress = Garment("Dress", .dress, body: Body(widths: [V2(8, 67.5), V2(14, 63.5), V2(17, 47.5), V2(23, 32), V2(30, 16), V2(27, 10.5)], sway: 0.8) { pen, c in
        if c.fabric == nil {
            for (row, y) in stride(from: CGFloat(9), to: c.height, by: 9).enumerated() {
                for x in stride(from: -c.around / 2 + (row.isMultiple(of: 2) ? 4 : 11), to: c.around / 2, by: 14) { pen.dot(x, y, 1.8, c.tone.clearest([Hue.cream, Hue.terracotta]).alpha(0.9)) }
            }
        }
        pen.round(c, c.row(46), 0.7)
        pen.folds(c, c.row(46) + 1, 7, every: 9)
    }, trims: [Body(widths: [V2(10.5, 68), V2(14.6, 65), V2(16, 60.6)], shade: 0, base: Hue.white, pen: 1.2) { pen, c in pen.line([(0, 0), (0, c.height)], 0.7) }], sleeve: Tube(wide: V2(5.4, 5)) { pen, c in
        pen.band(c, c.height * 0.8, c.height, Hue.white)
        pen.round(c, c.height * 0.8, 0.6)
    })

    public static let cardigan = Garment("Cardigan", .coat, body: Body(widths: [V2(9.4, 67.5), V2(16.4, 63.5), V2(21.9, 47), V2(23.4, 27), V2(20.4, 20.5), V2(15.4, 18.6)], base: .sheer) { pen, c in
        let gap = [c.at(4.5, -2), c.at(5.5, 12), c.at(6, 24), c.at(4.6, 40), c.at(3.6, 50)]
        pen.open(c, gap)
        pen.ribs(c, c.row(24.5), c.height + 1, every: 5)
        pen.open(c, gap, line: true)
        for y in [20, 28.5, 37] as [CGFloat] { let p = c.at(-8.4, y); pen.button(p, 1.7, c.tone.clearest([Hue.walnut, Hue.cream])) }
        for s in [-1, 1] as [CGFloat] { pen.pocket(c.at(s * 14.5, 31), 8.5, 7.5, c.tone.light) }
    }, sleeve: Tube(wide: V2(5.6, 5.3)) { pen, c in pen.ribs(c, c.height * 0.76, c.height, every: 3.4) })

    public static let stripes = Garment("Stripes", .top, body: Body(widths: jumper.body!.widths, base: Hue.cream) { pen, c in
        for y in stride(from: CGFloat(7), to: c.height, by: 8) { c.cover(pen.box(-c.around / 2, y, c.around, 3.8, 0), pen) }
    }, sleeve: Tube(wide: V2(5.4, 5), tone: Hue.cream) { pen, c in
        for y in stride(from: CGFloat(5), to: c.height, by: 7.4) { c.cover(pen.box(-c.around / 2, y, c.around, 3.4, 0), pen) }
    })

    public static let hoodie = Garment("Hoodie", .top, body: Body(widths: jumper.body!.widths) { pen, c in
        let pocket = pen.blob([c.at(-9.5, 31), c.at(9.5, 31), c.at(14, 43), c.at(-14, 43)], tension: 0.3)
        pen.shape(pocket, c.tone.light, shade: 0, line: 0.6)
        pen.ribs(c, c.row(22.5), c.height + 1, every: 5)
        // The hood lies on the back.
        let hood = pen.blob([c.at(-15, 0, back: true), c.at(-14, 13, back: true), c.at(0, 21, back: true), c.at(14, 13, back: true), c.at(15, 0, back: true)], tension: 0.6)
        c.cover(hood, pen)
        pen.shape(hood, c.tone.shade.alpha(0.35), shade: 0)
    }, trims: [Body(widths: [V2(12, 69.5), V2(17, 66.6), V2(18, 63), V2(14.5, 59.8)], depth: 0.9, shade: 2) { pen, c in
        c.cover(pen)
        pen.line([(-1.5, c.height), (0, c.height * 0.4), (1.5, c.height)], 0.6)
    }], sleeve: Tube(wide: V2(5.6, 5.3)) { pen, c in pen.ribs(c, c.height * 0.76, c.height, every: 3.4) }, ends: [-1, 1].map { (s: Float) in
        Strand(path: [V3(s * 4, 60, 15), V3(s * 4.6, 53, 17.4), V3(s * 4.8, 46, 18)], wide: [0.8, 0.8, 1.1], tone: Hue.cream)
    })

    public static let blouse = Garment("Blouse", .top, body: Body(widths: [V2(9, 67.5), V2(15.5, 63.5), V2(19.5, 47), V2(20.5, 34), V2(20, 24)]) { pen, c in
        pen.line([c.at(0, 4), c.at(0, 43)], 0.5, c.tone.deep)
        for y in [13, 21, 29, 37] as [CGFloat] { pen.button(c.at(0, y), 1.3, Hue.white) }
        for s in [-1, 1] as [CGFloat] { for x in [5, 7.4] as [CGFloat] { pen.line([c.at(s * x, 11), c.at(s * x, 25)], 0.4, c.tone.deep) } }
    }, trims: [Body(widths: [V2(10, 68), V2(15, 65), V2(16.5, 60.5)], shade: 0, base: Hue.white, pen: 1.2) { pen, c in pen.line([(0, 0), (0, c.height)], 0.7) }], sleeve: Tube(wide: V2(5.8, 4.9), middle: 6.6) { pen, c in
        pen.band(c, c.height * 0.78, c.height, Hue.white)
        pen.round(c, c.height * 0.78, 0.6)
    })

    public static let pleatedSkirt = Garment("Pleated skirt", .dress, body: Body(widths: [V2(19.5, 43), V2(22, 33), V2(27, 21), V2(30, 12.5)], sway: 1, shade: 5) { pen, c in
        for (i, x) in stride(from: -c.around / 2, to: c.around / 2, by: c.around / 22).enumerated() {
            if i.isMultiple(of: 2) { pen.paint(pen.poly([(x, 4), (x + c.around / 22, 4), (x + c.around / 22, c.height), (x, c.height)]), c.tone.shade.alpha(0.55)) }
            pen.line([(x, 3), (x, c.height)], 0.45, c.tone.deep)
        }
        pen.band(c, 0, 4, c.tone.deep)
    })

    public static let raincoat = Garment("Raincoat", .coat, body: Body(widths: [V2(10, 68), V2(17.5, 63.5), V2(22, 47), V2(25, 30), V2(29, 13), V2(28, 10.5)], sway: 0.35) { pen, c in
        // A flap over the buttons, and more of them on the pockets, against the rain.
        pen.shape(pen.poly([c.at(-3.6, -1), c.at(-3.4, 30), c.at(-3.6, 60), c.at(4.4, 60), c.at(4, 30), c.at(3.6, -1)]), c.tone.light, shade: 0, line: 0.6)
        for y in [15, 26, 37, 48] as [CGFloat] { pen.button(c.at(0.2, y), 1.6, c.tone.deep) }
        for s in [-1, 1] as [CGFloat] { pen.pocket(c.at(s * 14, 33), 10.5, 9.5, c.tone.light, flap: true) }
        pen.round(c, c.row(14), 0.45, c.tone.deep)
        let cape = [c.at(-19, 17, back: true), c.at(-9, 19.5, back: true), c.at(0, 18.5, back: true), c.at(9, 19.5, back: true), c.at(19, 17, back: true)]
        pen.line(cape, 0.7)
    }, sleeve: Tube(wide: V2(6.2, 6.4)) { pen, c in
        pen.band(c, c.height * 0.76, c.height, c.tone.light)
        pen.round(c, c.height * 0.76, 0.6)
    }, shell: Shell(
        mass: [V2(0, 39), V2(22, 34.5), V2(35.5, 14), V2(37.5, -7), V2(34, -23), V2(20, -31), V2(0, -33)], back: 3,
        edge: zip(hood, [0, 0, 0, 0.2, 0.4, 0.5, 0.5, 0.5, 0.4, 0.2, 0, 0]).map { V3($0.x, $0.y, $1) },
        draw: { pen, c in pen.line(c.along(hood, 5), 0.5, c.tone.deep) }
    ), ends: [-1, 1].map { (s: Float) in
        Strand(path: [V3(s * 5, 60, 15.5), V3(s * 6.4, 52, 18), V3(s * 6.8, 45, 19), V3(s * 6.8, 42, 19.4)], wide: [0.8, 0.8, 0.9, 1.9], tone: Hue.cream)
    })
    private static let hood = [V2(-180, -32), V2(-110, -31), V2(-80, -27), V2(-62, -14), V2(-56, 4), V2(-38, 20), V2(0, 27), V2(38, 20), V2(56, 4), V2(62, -14), V2(80, -27), V2(110, -31)]

    public static let scarf = Garment("Scarf", .accessory, trims: [Body(widths: [V2(14, 70), V2(19, 66), V2(19.5, 61), V2(15, 57)], depth: 0.92, shade: 3) { pen, c in
        c.cover(pen)
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 9) { pen.line([(x, 0), (x + 4, c.height)], 0.5, c.tone.deep) }
    }], ends: [Strand(path: [V3(9, 60, 17), V3(12, 48, 20), V3(13, 35, 21), V3(13, 22, 21)], wide: [4.4, 5.2, 5.6, 5.8], depth: 0.35, draw: fringed)])

    public static let beanie = Garment("Beanie", .hat, shell: Shell(
        mass: [V2(0, 38), V2(19, 34), V2(31.5, 19), V2(35, 7), V2(34.5, -3), V2(18, -20), V2(0, -24)], back: 1.5,
        edge: [V3(-180, 0, 0.5), V3(-135, 1, 0.5), V3(-90, 4, 0.6), V3(-45, 8.5, 1), V3(0, 10.5, 1), V3(45, 8.5, 1), V3(90, 4, 0.6), V3(135, 1, 0.5)], draw: { pen, c in
        pen.ribs(c, c.row(34), c.row(14), every: 7)
        pen.round(c, c.row(15))
    }, bobble: V2(43, 8)))

    /// The loose threads at the end of a scarf.
    static let fringed: Drawing = { pen, c in
        pen.band(c, c.height * 0.9, c.height, c.tone.light)
        pen.round(c, c.height * 0.89, 0.7, c.tone.deep)
        for x in stride(from: -c.around / 2, to: c.around / 2, by: 1.9) { pen.line([(x, c.height * 0.9), (x, c.height)], 0.5, c.tone.deep) }
    }
}
