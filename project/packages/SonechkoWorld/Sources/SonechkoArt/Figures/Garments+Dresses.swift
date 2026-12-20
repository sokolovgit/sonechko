import CoreGraphics
import HearthFigure
import HearthInk

/// Dresses, skirts and trousers made from paper patterns.
extension Garment {
    public static let sundress = Garment("Sundress", .dress, body: Body(widths: [V2(17, 57.5), V2(18.3, 51), V2(18.2, 45.5), V2(24, 31), V2(31.4, 16), V2(30.6, 11.5)], sway: 0.9) { pen, c in
        for y in [55, 52.6, 50.2, 47.8] as [Float] { pen.round(c, c.row(y), 0.4, c.tone.deep) }
        pen.round(c, c.row(45.6), 0.8)
        pen.folds(c, c.row(45.6) + 1, 13, every: 8)
        let y = c.row(18.4), tone = c.tone.clearest([c.second, Hue.white])
        pen.band(c, y, 3, tone)
        pen.round(c, y, 0.4, c.tone.deep)
        pen.round(c, y + 3, 0.4, c.tone.deep)
        for k in 0..<2 {
            let p = c.at(0, [2, 11.6][k])
            for s in [-1, 1] as [CGFloat] { pen.shape(pen.blob([p, (p.0 + s * 3.4, p.1 - 1.8), (p.0 + s * 3.6, p.1 + 1.6)], tension: 0.7), tone, shade: 0, line: 0.45) }
        }
    }, trims: [Body(widths: [V2(0.5, 68), V2(0.4, 55.5)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
        for s in [-1, 1] as [CGFloat] {
            for back in [false, true] {
                let strap = pen.poly([c.at(s * 11.4 - 1.5, -1, back: back), c.at(s * 11.4 + 1.5, -1, back: back), c.at(s * 9.6 + 1.7, 13.5, back: back), c.at(s * 9.6 - 1.7, 13.5, back: back)])
                c.cover(strap, pen)
                pen.outline(strap, 0.75)
            }
        }
    }])

    public static let longSkirt = Garment("Long skirt", .dress, body: Body(widths: [V2(18.8, 45), V2(21.6, 37), V2(25, 22), V2(29, 7), V2(28.6, 4.6)], sway: 1, shade: 6) { pen, c in
        pen.band(c, 0, 3.6, c.tone.deep.alpha(0.5))
        pen.folds(c, 4, 15, every: 7)
        pen.folds(c, c.height - 10, 9, every: 13, up: true)
        let ribbon = c.tone.clearest([c.second, Hue.white])
        for (y, tall) in [(13.4, 3.4), (8.6, 1.2)] as [(Float, CGFloat)] {
            pen.band(c, c.row(y), tall, ribbon)
            pen.round(c, c.row(y), 0.35, c.tone.deep)
            pen.round(c, c.row(y) + tall, 0.35, c.tone.deep)
        }
    })

    /// Three layers, and a bow that arrives a little after her.
    public static let partyDress = Garment("Party dress", .dress, body: Body(widths: [V2(9.6, 67.2), V2(15.4, 63.5), V2(18, 51), V2(18.4, 46.5), V2(27, 28), V2(32.6, 13)], sway: 0.9) { pen, c in
        for k in -2...2 { let p = c.at(CGFloat(k) * 2.6, 9.6 + CGFloat(2 - abs(k)) * 0.8); pen.shape(pen.oval(p.0, p.1, 1.2, 1.2), Hue.white, shade: 0, line: 0.35) }
    }, trims: [
        frill([V2(31, 20), V2(34.4, 9)], waves: 18, sway: 0.9),
        frill([V2(18.4, 47), V2(26, 34), V2(31.4, 21)], waves: 16, sway: 0.9),
        frill([V2(18.6, 47.4), V2(23.4, 41), V2(28.2, 32.6)], waves: 14, sway: 0.9),
        Body(widths: [V2(19.3, 49.6), V2(19.6, 44.6)], shade: 0, pen: 1.3) { pen, c in
            let tone = c.tone.clearest([c.second, c.tone.deep])
            pen.band(c, -1, c.height + 2, tone)
        },
    ], sleeve: Tube(wide: V2(5.8, 4.9), reach: 0.46, middle: 8.8) { pen, c in
        pen.folds(c, c.height * 0.2, c.height * 0.5, every: 6)
        pen.band(c, c.height * 0.84, c.height, c.tone.light)
        pen.round(c, c.height * 0.84, 0.5)
    }, ends: bow(at: V3(0, 47.5, -15), wide: 16, tall: 14, long: 24) { pen, c in pen.band(c, -1, c.height + 2, c.tone.clearest([c.second, c.tone.deep])) })

    /// Wide enough to dance in.
    public static let wideTrousers = Garment("Wide trousers", .bottom, body: seat(19.6), leg: Tube(wide: V2(8.8, 13.4), middle: 10.4, sway: 0.5) { pen, c in
        pen.line([(0, 4), (0.4, c.height * 0.5), (0, c.height)], 0.5, c.tone.deep)
        pen.round(c, c.height * 0.91, 0.5, c.tone.deep)
    })
}
