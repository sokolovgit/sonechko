import CoreGraphics
import HearthFigure
import HearthInk

/// Shirts, aprons and jackets made from paper patterns.
extension Garment {
    private static let linen: Tone = 0xFFFAEE

    // MARK: A shirt with cross-stitch, as it has been sewn in Ukraine for longer than anybody remembers

    /// Two colours that can be told from the linen and from each other, the clearer one most. Classically that's red and black,
    /// and that's what a cloth too pale to be seen on linen gets.
    private static func threads(_ c: Unrolled) -> [Character: Tone] {
        let chosen = ([c.tone] + (c.fabric.map { [$0.accent] } ?? [])).filter { $0.apart(from: linen) > 0.3 }.sorted { $0.apart(from: linen) > $1.apart(from: linen) }
        guard let first = chosen.first else { return ["r": 0xA9513F, "k": 0x4B3B3B] }
        func dark(_ t: Tone) -> Tone { t.apart(from: linen) < 0.62 ? t.deep : t }
        let one = dark(first), two = chosen.count > 1 ? dark(chosen[1]) : one.deep
        return ["r": one, "k": one.apart(from: two) < 0.2 ? one.deep : two]
    }
    /// The star of eight petals, with a little cross between two of them.
    private static let star = [
        "..rr...rr.......",
        "..rrr.rrr....k..",
        "rr.rr.rr.rr.....",
        "rrr.r.r.rrr.k.k.",
        ".rrr.k.rrr.k.r.k",
        "....kkk.....rrr.",
        ".rrr.k.rrr.k.r.k",
        "rrr.r.r.rrr.k.k.",
        "rr.rr.rr.rr.....",
        "..rrr.rrr....k..",
        "..rr...rr.......",
    ]
    /// Rhombs for a good harvest, one above the other.
    private static let rhombs = [
        "k...r...k",
        "k..rrr..k",
        "k.rr.rr.k",
        "krr.k.rrk",
        "k.rr.rr.k",
        "k..rrr..k",
        "k...r...k",
        "k.k...k.k",
        "k..k.k..k",
        "k.k...k.k",
    ]
    private static let wave = ["r...r...", ".r.r.r.r", "..r...r.", "k...k..."]
    private static let border = ["kkkkkkkk", "........", "r.r.r.r."]

    public static let embroidered = Garment("Vyshyvanka", .top, body: Body(widths: [V2(9.5, 67.5), V2(16.4, 63.5), V2(21, 47), V2(22.6, 32), V2(23, 20.5)], base: linen) { pen, c in
        let t = threads(c), s: CGFloat = 0.92
        for k in [-1, 1] as [CGFloat] { pen.stitches((0..<4).flatMap { _ in rhombs }, k * 5.3 - 4.5 * s, 3, s, t) }
        pen.line([(0, 2), (0, 25)], 0.55, Hue.sand.deep)
        pen.stitches(["..r..", ".rkr.", "rk.kr", ".rkr.", "..r.."], -2.5 * s, 27, s, t)
        pen.stitches(border.reversed() + wave, round: c, c.row(26.5), s, t)
    }, trims: [Body(widths: [V2(11.5, 69), V2(15.4, 65.6), V2(16.4, 61.8)], shade: 0, base: linen, pen: 1.3) { pen, c in
        pen.stitches(wave, round: c, c.height - 4.4, 0.92, threads(c))
        pen.line([(0, 0), (0, c.height)], 0.9)
    }], sleeve: Tube(wide: V2(6.2, 5.2), tone: linen, middle: 7.8) { pen, c in
        let t = threads(c), s: CGFloat = 0.92
        pen.stitches(border, round: c, 4.4, s, t)
        pen.stitches(star, round: c, 7.6, s, t)
        pen.stitches(border.reversed(), round: c, 18.2, s, t)
        pen.stitches(wave, round: c, c.height - 5, s, t)
        pen.folds(c, 22.5, 2.6, every: 4, Hue.sand.deep)
    }, ends: [-1, 1].map { (s: Float) in
        // The cords that close it, with tassels.
        Strand(path: [V3(s * 1.2, 61, 15.6), V3(s * 2.8, 54, 18.4), V3(s * 3.4, 47, 19), V3(s * 3.4, 44, 19.2)], wide: [0.55, 0.55, 0.7, 1.9])
    })

    // MARK: Others

    public static let smock = Garment("Smock", .top, body: Body(widths: [V2(10, 67.8), V2(17, 63.5), V2(22.8, 48), V2(26, 32), V2(28, 17)], sway: 0.4) { pen, c in
        pen.round(c, c.row(53.5), 0.55)
        pen.folds(c, c.row(53.5) + 0.6, 10, every: 6)
        pen.folds(c, c.height, 9, every: 9, up: true)
        let pocket = c.at(11, 33)
        pen.line([(pocket.0 - 1.6, pocket.1 + 2), (pocket.0 - 3, pocket.1 - 6.4)], 1.1, Hue.bark)
        pen.shape(pen.blob([(pocket.0 - 4.2, pocket.1 - 6), (pocket.0 - 2.2, pocket.1 - 6.6), (pocket.0 - 3.6, pocket.1 - 10.4)], tension: 0.6), Hue.teal, shade: 0, line: 0.45)
        pen.pocket(pocket, 11.5, 11, c.tone.light)
        splashes(pen, c, [(-6.4, 21, 3.2, 0), (-13, 36, 4, 1), (3, 26, 2.2, 2), (-4.4, 42, 2.8, 3), (18, 24, 2.6, 0), (5, 46, 2.2, 1), (-18, 24, 2.4, 2)])
        splashes(pen, c, [(-8, 28, 3.2, 2), (9, 38, 3.8, 0), (4, 21, 2.2, 3)], back: true)
    }, trims: [Body(widths: [V2(10, 68.6), V2(16.6, 65.6), V2(19.4, 58.5)], shade: 0, base: Hue.white, pen: 1.4) { pen, c in pen.line([(0, 0), (0, c.height)], 0.8) }], sleeve: Tube(wide: V2(6.6, 5.4), middle: 8.2) { pen, c in
        pen.round(c, c.height * 0.8, 0.6)
        pen.folds(c, c.height * 0.79, 5, every: 5, up: true)
        for (x, y, r, k) in [(-7, 12, 3, 1), (8, 16, 2.2, 3), (1, 8, 2, 0)] as [(CGFloat, CGFloat, CGFloat, Int)] { splash(pen, x, y, r, k) }
    }, ends: bow(at: V3(0, 58.5, 16.6), wide: 8.4, tall: 6.6, long: 9, tone: Hue.terracotta))

    private static let paints: [Tone] = [Hue.sunshine, Hue.sea, Hue.brick, Hue.leaf]
    private static func splash(_ pen: Pen, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ k: Int) {
        pen.paint(pen.blob((0..<9).map { i in let a = CGFloat(i) / 9 * 2 * .pi, far = r * [1, 0.78, 1.15, 0.84, 1.06, 0.75, 1.2, 0.8, 0.95][i]; return (x + cos(a) * far, y + sin(a) * far * 0.9) }, tension: 0.9), paints[k])
        pen.dot(x + r * 1.5, y + r * 0.9, r * 0.26, paints[k])
    }
    private static func splashes(_ pen: Pen, _ c: Unrolled, _ all: [(CGFloat, CGFloat, CGFloat, Int)], back: Bool = false) {
        for (x, y, r, k) in all { let p = c.at(x, y, back: back); splash(pen, p.0, p.1, r, k) }
    }

    /// Over a shirt or a jumper, with a ruffle on each shoulder.
    public static let pinafore = Garment("Pinafore", .dress, body: Body(widths: [V2(19.6, 47), V2(21.8, 39), V2(26.4, 25), V2(29.4, 15.5)], sway: 0.8, shade: 5) { pen, c in
        pen.folds(c, 3.6, 9, every: 6)
        for s in [-1, 1] as [CGFloat] { pen.pocket(c.at(s * 12.5, 12), 10.5, 10, c.tone.light) }
    }, trims: [
        frill([V2(28.6, 18), V2(30.6, 10.5)], waves: 20, sway: 0.8, tone: Hue.white, under: true),
        Body(widths: [V2(0.9, 68), V2(0.9, 44)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
            let front = [c.at(-9.4, 11), c.at(0, 12.2), c.at(9.4, 11), c.at(12.4, 21.5), c.at(-12.4, 21.5)]
            for s in [-1, 1] as [CGFloat] {
                pen.strap(c, s, to: (8, 13), wide: 4.2)
                pen.strap(c, s, to: (-4, 22), wide: 4.2, back: true)
            }
            c.cover(pen.blob(front, tension: 0.16), pen)
            pen.outline(pen.blob(front, tension: 0.16), 0.8)
            for s in [-1, 1] as [CGFloat] { pen.button(c.at(s * 7.4, 13.6), 1.5, Hue.white) }
        },
        Body(widths: [V2(1.2, 48.6), V2(1.3, 44)], shade: 0, pen: 1.3, hugs: true),
    ], sleeve: Tube(wide: V2(6.4, 9.4), reach: 0.3) { pen, c in pen.folds(c, c.height, c.height * 0.7, every: 5, up: true) }, ends: bow(at: V3(0, 46, -16), wide: 11, tall: 9, long: 15))

    public static let waistcoat = Garment("Waistcoat", .coat, body: Body(
        widths: [V2(10, 67.6), V2(16.6, 63.5), V2(21.9, 47), V2(23.6, 34), V2(23.8, 24)], base: .sheer,
        edge: [V2(-180, 31), V2(-120, 31), V2(-60, 30), V2(-26, 27.5), V2(-13, 25), V2(-3, 30.5), V2(0, 31.4), V2(3, 30.5), V2(13, 25), V2(26, 27.5), V2(60, 30), V2(120, 31)]
    ) { pen, c in
        let neck = [c.at(8.6, -2), c.at(7.6, 8), c.at(4.2, 16), c.at(0, 21.5)]
        pen.open(c, neck)
        pen.open(c, neck, line: true)
        pen.line([c.at(0, 21.5), c.at(0, 40)], 0.75)
        for y in [23.6, 28.2, 32.8] as [CGFloat] { pen.button(c.at(2.3, y), 1.45, Hue.brass) }
        let hole = c.at(2.3, 28.2), pocket = c.at(11.6, 31)
        pen.line([c.at(-15, 30.4), c.at(-8.6, 31.4)], 1.3, c.tone.deep)
        // The watch is nearly in its pocket.
        pen.shape(pen.oval(pocket.0 + 1, pocket.1 - 1.8, 3, 3), Hue.brass, shade: 0.15, line: 0.5)
        pen.paint(pen.oval(pocket.0 + 1, pocket.1 - 1.8, 1.9, 1.9), Hue.white)
        pen.line([(pocket.0 + 1, pocket.1 - 3), (pocket.0 + 1, pocket.1 - 1.8), (pocket.0 + 1.9, pocket.1 - 1.4)], 0.35, smooth: false)
        pen.shape(pen.poly([(pocket.0 - 4, pocket.1 - 1.4), (pocket.0 + 5, pocket.1 - 2.2), (pocket.0 + 5, pocket.1 + 1), (pocket.0 - 4, pocket.1 + 1.8)]), c.tone.light, shade: 0, line: 0.5)
        pen.line([hole, (hole.0 + 2.4, hole.1 + 4.6), (pocket.0 - 2.4, pocket.1 + 2.4), (pocket.0 + 0.4, pocket.1 - 1)], 1.25, Hue.brass.deep)
        pen.line([hole, (hole.0 + 2.4, hole.1 + 4.6), (pocket.0 - 2.4, pocket.1 + 2.4), (pocket.0 + 0.4, pocket.1 - 1)], 0.65, Hue.sunshine)
        for s in [-1, 1] as [CGFloat] { pen.line([c.at(s * 14, 27, back: true), c.at(s * 2.4, 28.4, back: true)], 1.2, c.tone.deep) }
        let buckle = c.at(0, 28.4, back: true)
        pen.outline(pen.box(buckle.0 - 2, buckle.1 - 1.8, 4, 3.6, 0.8), 0.8, Hue.brass.deep)
    })

    /// Every row of down holds a little winter off.
    public static let jacket = Garment("Quilted jacket", .coat, body: Body(widths: [
        V2(11, 68), V2(18.6, 64.4), V2(22.2, 60.4), V2(20.6, 56.4), V2(24.6, 52), V2(22.4, 47.8), V2(25.6, 43.4), V2(23.2, 39.2), V2(26, 34.8), V2(23.4, 30.6), V2(25.6, 26.2), V2(21.4, 22), V2(20.4, 18.6),
    ], rows: 25) { pen, c in
        for y in [56.4, 47.8, 39.2, 30.6, 22] as [Float] {
            pen.round(c, c.row(y), 0.75)
            pen.folds(c, c.row(y) + 0.5, 2.4, every: 8)
        }
        pen.ribs(c, c.row(21.4), c.height, every: 4)
        for s in [-1, 1] as [CGFloat] { pen.line([c.at(s * 1.1, 0), c.at(s * 1.1, 50)], 0.45, c.tone.deep) }
        pen.line([c.at(0, 0), c.at(0, 50)], 1.1, Hue.cream)
        let pull = c.at(0, 12)
        pen.shape(pen.box(pull.0 - 1, pull.1, 2, 4.4, 1), Hue.brass, shade: 0, line: 0.4)
        for s in [-1, 1] as [CGFloat] { pen.line([c.at(s * 10, 30), c.at(s * 15.4, 36.4)], 1.5, c.tone.deep) }
    }, trims: [Body(widths: [V2(13, 71), V2(17.6, 68.6), V2(18.4, 64.6), V2(15, 61.4)], depth: 0.92, shade: 2) { pen, c in
        c.cover(pen)
        pen.round(c, c.height * 0.5, 0.6)
        pen.band(c, 0, 2, c.second.alpha(0.8))
    }], sleeve: Tube(wide: V2(6.8, 6.4), middle: 7.2, waves: 4) { pen, c in for k in 1...3 { pen.round(c, c.height * (0.125 + 0.75 * CGFloat(k) / 4), 0.7) } })
}
