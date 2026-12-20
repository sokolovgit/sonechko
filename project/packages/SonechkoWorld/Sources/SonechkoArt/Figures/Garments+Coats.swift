import CoreGraphics
import HearthFigure
import HearthInk

/// What goes over everything else.
extension Garment {
    private static let capeEdge = [
        V2(-180, 37), V2(-120, 37.5), V2(-60, 38), V2(-30, 38), V2(-17, 39), V2(-10, 45), V2(-5, 56), V2(0, 60), V2(5, 56), V2(10, 45), V2(17, 39), V2(30, 38), V2(60, 38), V2(120, 37.5),
    ]
    private static let capeHood = [V2(-180, -32), V2(-110, -31), V2(-80, -27), V2(-64, -14), V2(-57, 4), V2(-39, 20), V2(0, 28), V2(39, 20), V2(57, 4), V2(64, -14), V2(80, -27), V2(110, -31)]
    public static let cape = Garment("Hooded cape", .coat, body: Body(widths: [V2(11.5, 69), V2(19.5, 64.5), V2(26, 54), V2(30.4, 44), V2(32.6, 34)], depth: 0.86, sway: 0.5, edge: capeEdge) { pen, c in
        pen.line(c.along(capeEdge, 2.6), 1.3, c.tone.clearest([c.second, Hue.white]))
        pen.folds(c, c.row(43), 11, every: 13, up: true)
    }, trims: [Body(widths: [V2(1, 66), V2(1, 54)], shade: 0, base: .sheer, pen: 0, hugs: true) { pen, c in
        let a = c.at(-4.6, 4.6), b = c.at(4.6, 4.6)
        pen.line([a, (0, a.1 + 1.6), b], 1.3, Hue.brass.deep)
        for p in [a, b] { pen.button(p, 2.1, Hue.brass) }
    }], shell: Shell(
        mass: [V2(0, 45), V2(14, 39.5), V2(27, 30.5), V2(36.5, 12), V2(38, -8), V2(34.5, -23), V2(20, -31), V2(0, -33)], back: 4,
        edge: zip(capeHood, [0, 0, 0, 0.2, 0.4, 0.5, 0.5, 0.5, 0.4, 0.2, 0, 0]).map { V3($0.x, $0.y, $1) },
        draw: { pen, c in pen.line(c.along(capeHood, 3.2), 1.3, c.tone.clearest([c.second, Hue.white])) }
    ), drapes: 38)

    /// For mornings that last until noon.
    public static let dressingGown = Garment("Dressing gown", .coat, body: Body(widths: [V2(10, 68), V2(17.2, 63.5), V2(21.4, 48), V2(22.4, 40), V2(25.4, 24), V2(26.4, 10)], sway: 0.4, base: .sheer) { pen, c in
        let neck = [c.at(8, -2), c.at(6.6, 10), c.at(3, 20), c.at(0, 26)]
        pen.open(c, neck)
        pen.line([c.at(0, 26), c.at(2.4, 36), c.at(4.4, 47), c.at(5.4, 59)], 0.9)
        for s in [-1, 1] as [CGFloat] { pen.pocket(c.at(s * 15, 38), 10.5, 11, c.tone.light) }
        // The collar lies flat, wide at the chest and narrow at the belt.
        for s in [-1, 1] as [CGFloat] {
            let flap = pen.blob([c.at(s * 8, -2), c.at(s * 6.6, 10), c.at(s * 3, 20), c.at(0, 26.4), c.at(s * 5.6, 22), c.at(s * 12.4, 11), c.at(s * 13.4, -2)], tension: 0.35)
            pen.shape(flap, c.tone.light, shade: 0, line: 0.85)
        }
        pen.shape(pen.poly([c.at(-12, -2, back: true), c.at(-10, 5, back: true), c.at(10, 5, back: true), c.at(12, -2, back: true)]), c.tone.light, shade: 0, line: 0.8)
    }, trims: [Body(widths: [V2(0.9, 43.4), V2(1, 38)], shade: 0, pen: 1.4, hugs: true) { pen, c in
        pen.band(c, -1, c.height + 2, c.tone.clearest([c.second, c.tone.deep]))
    }], sleeve: Tube(wide: V2(6.6, 7.2)) { pen, c in
        pen.band(c, c.height * 0.72, c.height, c.tone.light)
        pen.round(c, c.height * 0.72, 0.7)
    }, ends: [(-1, 15), (1, 19)].map { (s: Float, long: Float) in
        Strand(path: [V3(2 + s, 40.5, 18.6), V3(2.4 + s * 2.6, 40.5 - long * 0.5, 20.5), V3(2.6 + s * 3.4, 40.5 - long, 21.5)], wide: [1.8, 2.1, 2.5], depth: 0.4, tie: s > 0 ? .start : nil, knot: 2.6) { pen, c in
            pen.band(c, -1, c.height + 2, c.tone.clearest([c.second, c.tone.deep]))
        }
    })
}
