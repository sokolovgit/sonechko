import CoreGraphics
import HearthFigure
import HearthInk

/// Little things that make an outfit, and what goes on the feet.
extension Garment {
    /// Only in front. Round the sides as well, it was a bag.
    private static let skirt = [
        V2(-180, 45), V2(-110, 45), V2(-86, 44), V2(-77, 36), V2(-72, 24), V2(-67, 15.6), V2(-52, 13.4), V2(-24, 12.8), V2(0, 12.6), V2(24, 12.8), V2(52, 13.4), V2(67, 15.6), V2(72, 24), V2(77, 36),
        V2(86, 44), V2(110, 45),
    ]
    public static let apron = Garment("Apron", .accessory, body: Body(widths: [V2(1, 46), V2(1.4, 34), V2(5.4, 11)], sway: 0.6, shade: 4, edge: skirt, hugs: true) { pen, c in
        pen.line(c.along(skirt, 2.4), 0.5, c.tone.deep)
        pen.folds(c, 2, 6, every: 8)
        // Somebody is never without a spoon.
        let p = c.at(8, 11.5)
        pen.shape(pen.oval(p.0 + 1.8, p.1 - 8.4, 2.5, 3.2), Hue.wood, shade: 0.15, line: 0.5)
        pen.line([(p.0 + 1.4, p.1 - 5), (p.0 + 0.6, p.1 + 3)], 1.25, Hue.wood.deep)
        pen.pocket(p, 12, 10.5, c.tone.light)
    }, trims: [
        Body(widths: [V2(0.8, 67), V2(0.9, 45)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
            let bib = pen.blob([c.at(-8.6, 8.6), c.at(8.6, 8.6), c.at(11.4, 21.6), c.at(-11.4, 21.6)], tension: 0.14)
            for s in [-1, 1] as [CGFloat] {
                pen.line([c.at(s * 8, 10), c.at(s * 11, -1)], 2.9)
                pen.line([c.at(s * 8, 10), c.at(s * 11, -1)], 1.5, c.tone.light)
            }
            c.cover(bib, pen)
            pen.outline(bib, 0.85)
            pen.line([c.at(-8, 11), c.at(8, 11)], 0.5, c.tone.deep)
        },
        Body(widths: [V2(1.4, 47.4), V2(1.5, 43.6)], shade: 0, pen: 1.3, hugs: true),
    ], ends: [round(neck: V3(11, 66.6, 3), wide: 1.1)] + bow(at: V3(0, 45.5, -17), wide: 10, tall: 7.6, long: 17))

    private static let triangle = [V2(-180, 24), V2(-160, 29), V2(-130, 38), V2(-100, 45), V2(-70, 46.5), V2(-45, 42), V2(-26, 35.5), V2(-17, 35), V2(-8, 43), V2(0, 50), V2(8, 43), V2(17, 35), V2(26, 35.5), V2(45, 42), V2(70, 46.5), V2(100, 45), V2(130, 38), V2(160, 29)]
    public static let shawl = Garment("Shawl", .accessory, body: Body(widths: [V2(12.5, 70), V2(19.8, 65.5), V2(25.6, 57), V2(28, 48), V2(28.4, 37), V2(26, 22)], depth: 0.88, sway: 0.4, shade: 5, edge: triangle) { pen, c in
        flowers(triangle, clear: 5)(pen, c)
        pen.line(c.along(triangle, 2.6), 1.1, c.tone.clearest([c.second, Hue.white]))
    }, trims: [Body(widths: [V2(19.9, 65.5), V2(25.8, 57), V2(28.2, 48), V2(28.6, 37), V2(26.2, 17)], depth: 0.88, sway: 0.4, shade: 0, base: .sheer, pen: 0) { pen, c in
        // The fringe hangs from its border.
        let tone = c.tone.clearest([c.second, c.tone.deep])
        for a in stride(from: Float(-180), to: 180, by: 5) {
            let y = (triangle + [V2(180, 24)]).height(at: a), from = c.spot(a, y), to = c.spot(a + 0.6, y - 4.8)
            pen.line([from, to], 0.95)
            pen.line([from, to], 0.55, tone)
        }
        let brooch = c.at(0, 11)
        pen.shape(pen.oval(brooch.0, brooch.1, 2.7, 2.3), Hue.brass, shade: 0.2, line: 0.5)
        pen.dot(brooch.0, brooch.1, 1.1, Hue.brick)
    }], drapes: 42)

    public static let bowTie = Garment("Bow tie", .accessory, ends: bow(at: V3(0, 58.4, 16.4), wide: 9, tall: 7.4, long: 0).filter(\.stiff))

    public static let satchel = Garment("Satchel", .accessory, trims: [Body(widths: [V2(1, 68), V2(1, 27)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
        let from = CGFloat(c.profile.wide(67))
        func at(_ t: CGFloat, back: Bool = false) -> Pen.Spot { c.at(((from + 21) * t - from) * (back ? -1 : 1), 1 + 39 * t, back: back) }
        for back in [false, true] {
            let strap = (0...9).map { at(CGFloat($0) / 9, back: back) }
            pen.line(strap, 2.5)
            pen.line(strap, 1.75, Hue.walnut)
        }
        let buckle = at(0.34)
        pen.outline(pen.box(buckle.0 - 1.8, buckle.1 - 1.8, 3.6, 3.6, 0.8), 0.8, Hue.brass)
    }], ends: [Strand(path: [V3(21, 31, 8), V3(22, 24, 9), V3(22.4, 17, 9)], wide: [8.6, 9.4, 8.8], depth: 0.42, stiff: true, turn: 48, draw: { pen, c in
        let flap = pen.blob([(-14, -3), (14, -3), (12, c.height * 0.5), (0, c.height * 0.62), (-12, c.height * 0.5)], tension: 0.3)
        pen.shape(flap, c.tone.light, shade: 0, line: 0.75)
        pen.shape(pen.box(-1.8, c.height * 0.4, 3.6, c.height * 0.38, 0.8), Hue.walnut, shade: 0, line: 0.5)
        pen.shape(pen.box(-1.5, c.height * 0.6, 3, 2.6, 0.5), Hue.brass, shade: 0, line: 0.45)
    })], turn: -40)

    // MARK: Feet

    /// For puddles, and for looking for them.
    public static let wellies = Garment("Wellies", .shoes, shoe: Hue.honey, shaft: Tube(wide: V2(8.3, 7.4), reach: 0.95) { pen, c in
        pen.band(c, 0, c.height * 0.2, c.tone.clearest([c.second, Hue.white]))
        pen.round(c, c.height * 0.2, 0.6)
        pen.line([(-6, c.height * 0.34), (-6.6, c.height * 0.7)], 1.2, c.tone.light)
    }, toe: { pen, c in
        pen.band(c, c.height * 0.76, c.height, Hue.cream)
        pen.round(c, c.height * 0.76, 0.6)
        pen.line([(-7, 8), (-5, 6.4), (-2, 6)], 1.1, c.tone.light)
    })
}
