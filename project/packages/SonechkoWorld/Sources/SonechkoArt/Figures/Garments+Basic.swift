import CoreGraphics
import HearthFigure
import HearthInk

/// More for every wardrobe.
extension Garment {
    public static let tshirt = Garment("T-shirt", .top, body: Body(widths: [V2(9.5, 67), V2(16, 63.5), V2(20.5, 47), V2(21.6, 32), V2(21.6, 21.5)]) { pen, c in
        pen.round(c, c.row(23.6), 0.45, c.tone.deep)
        guard c.fabric == nil else { return }
        // Plain ones have a little sun on them.
        let sun = c.at(0, 24), tone = c.tone.clearest([Hue.sunshine, Hue.terracotta])
        for k in 0..<9 {
            let a = CGFloat(k) / 9 * 2 * .pi
            pen.line([(sun.0 + cos(a) * 6, sun.1 + sin(a) * 6), (sun.0 + cos(a) * 8.4, sun.1 + sin(a) * 8.4)], 0.85, tone)
        }
        pen.shape(pen.oval(sun.0, sun.1, 4.8, 4.8), tone, shade: 0.12, line: 0.5)
        for s in [-1, 1] as [CGFloat] { pen.dot(sun.0 + s * 1.6, sun.1 - 0.5, 0.55) }
        pen.line([(sun.0 - 1.4, sun.1 + 1.2), (sun.0, sun.1 + 2), (sun.0 + 1.4, sun.1 + 1.2)], 0.4)
    }, trims: [Body(widths: [V2(10.4, 68), V2(13.6, 65.8), V2(14, 63.2)], shade: 0, pen: 1.2)], sleeve: Tube(wide: V2(6.2, 7), reach: 0.5) { pen, c in pen.round(c, c.height * 0.8, 0.5, c.tone.deep) })

    /// Above the knee. Any longer, and under a jumper they're only trousers.
    public static let shorts = Garment("Shorts", .bottom, body: seat(), leg: Tube(wide: V2(7.8, 8.6), reach: 0.45) { pen, c in
        pen.band(c, c.height * 0.72, c.height, c.tone.light)
        pen.round(c, c.height * 0.72, 0.7)
    })

    public static let slippers = Garment("Slippers", .shoes, shoe: Hue.rose, toe: { pen, c in
        pen.shape(pen.blob([(-40, -4), (-9, 2.6), (0, 4), (9, 2.6), (40, -4)], tension: 0.6), c.tone.light, shade: 0, line: 0.5)
        for s in [-1, 1] as [CGFloat] {
            pen.dot(s * 3.6, 10, 0.95)
            pen.paint(pen.oval(s * 6.4, 12.4, 1.8, 1.1), Hue.rose.alpha(0.7))
        }
        pen.shape(pen.oval(0, 12, 1.3, 0.9), c.tone.clearest([Hue.terracotta, Hue.white]), shade: 0, line: 0.35)
        pen.band(c, c.height * 0.84, c.height, c.tone.deep.alpha(0.6))
    }, ears: 8)

    public static let nightgown = Garment("Nightgown", .dress, body: Body(widths: [V2(9.5, 67), V2(16, 63.5), V2(18.6, 52), V2(22, 36), V2(26.6, 17), V2(27.4, 11.5)], sway: 0.7) { pen, c in
        pen.round(c, c.row(51), 0.6)
        pen.folds(c, c.row(51) + 0.6, 11, every: 6)
        for y in [6, 10.5] as [CGFloat] { pen.button(c.at(0, y), 1.2, Hue.white) }
        // A little bow where the gathers begin.
        let p = c.at(0, 16), tone = c.tone.clearest([Hue.white, c.second])
        for s in [-1, 1] as [CGFloat] {
            pen.line([(p.0, p.1), (p.0 + s * 2, p.1 + 5)], 0.7, tone.deep)
            pen.shape(pen.blob([(p.0, p.1), (p.0 + s * 4, p.1 - 2.4), (p.0 + s * 4.4, p.1 + 1.6)], tension: 0.7), tone, shade: 0, line: 0.45)
        }
    }, trims: [
        frill([V2(26.6, 15), V2(28, 7)], waves: 22, sway: 0.7, tone: Hue.white, under: true),
        Body(widths: [V2(10.6, 68), V2(15.6, 65), V2(17.4, 60)], shade: 0, base: Hue.white, pen: 1.2) { pen, c in pen.line([(0, 0), (0, c.height)], 0.7) },
    ], sleeve: Tube(wide: V2(5.8, 6.2), reach: 0.9, middle: 7.2) { pen, c in
        pen.band(c, c.height * 0.8, c.height, Hue.white)
        pen.round(c, c.height * 0.8, 0.6)
    })

    /// Three strings of them, and a coin for luck.
    public static let beads = Garment("Beads", .accessory, trims: [Body(widths: [V2(0.8, 69), V2(0.8, 34)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
        // Apart enough to be three strings, and not a bib.
        for (low, wide, top) in [(12, 10.6, 2.6), (18.8, 12, 3.4), (25.8, 13.2, 4.2)] as [(CGFloat, CGFloat, CGFloat)] {
            // Side by side from the middle up, smaller and smaller.
            var a: CGFloat = 0, string: [(a: CGFloat, r: CGFloat)] = []
            while a < 1.45 {
                let r = 2.05 - 0.45 * a
                string.append((a, r))
                a += 1.8 * r / hypot(cos(a) * wide, sin(a) * hypot(low - top, wide * 0.8))
            }
            for (a, r) in string.reversed() {
                for s in a == 0 ? [1] : [-1, 1] as [CGFloat] {
                    let y = top + (low - top) * cos(a), p = c.at(s * sin(a) * wide, y), w = r * c.stretch(y)
                    pen.shape(pen.oval(p.0, p.1, w, r), c.tone, shade: 0.24, line: 0.4)
                    pen.paint(pen.oval(p.0 - w * 0.3, p.1 - r * 0.35, w * 0.24, r * 0.24), Hue.white.alpha(0.85))
                }
            }
        }
        let coin = c.at(0, 30)
        pen.shape(pen.oval(coin.0, coin.1, 3.2, 3), Hue.brass, shade: 0.2, line: 0.5)
        pen.outline(pen.oval(coin.0, coin.1, 1.9, 1.8), 0.35, Hue.brass.deep)
    }], ends: [round(neck: V3(12.2, 62.8, 3), wide: 0.5)])

    /// A gathered strip of cloth that ends in scallops.
    static func frill(_ widths: [V2], waves: Int, sway: Float = 0, tone: Tone? = nil, under: Bool = false) -> Body {
        Body(widths: widths, sway: sway, shade: 2, base: .sheer, pen: 1.5, hem: false, under: under, rows: 5) { pen, c in pen.scallops(c, from: -1, to: c.height, waves: waves, tone) }
    }
}
