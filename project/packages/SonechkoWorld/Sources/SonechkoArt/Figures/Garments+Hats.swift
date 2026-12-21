import CoreGraphics
import HearthFigure
import HearthInk

/// What goes on the head.
extension Garment {
    private static let straw: Tone = 0xEBD3A0

    public static let strawHat = Garment("Straw hat", .hat, shell: Shell(
        mass: [V2(0, 42), V2(15, 41), V2(27, 37), V2(33.6, 28), V2(35.6, 18), V2(35.8, 9), V2(31, -8), V2(18, -20), V2(0, -24)],
        // A brim that droops or is pulled down hides the face as soon as somebody looks down at a book.
        edge: stride(from: Float(-180), to: 180, by: 30).map { V3($0, 12, 0) }, tone: straw, tilt: V2(3, -4),
        draw: { pen, c in
            for y in stride(from: Float(40), to: 24, by: -2.6) { pen.round(c, c.row(y), 0.35, straw.deep.alpha(0.7)) }
            c.cover(pen.box(-c.around / 2 - 2, c.row(23.4), c.around + 4, c.row(13) - c.row(23.4), 0), pen)
            pen.round(c, c.row(23.4), 0.5)
        },
        brim: Body(widths: [V2(0, 14), V2(34, 13.6), V2(42, 12.8), V2(46, 11.4), V2(34, 10.8), V2(0, 11.2)], depth: 0.98, base: straw) { pen, c in
            for y in stride(from: c.height * 0.2, to: c.height * 0.5, by: 2.1) { pen.round(c, y, 0.35, straw.deep.alpha(0.7)) }
            pen.band(c, c.height * 0.47, 1.2, straw.deep.alpha(0.6))
        }
    ), ribbons: [-1, 1].map { (s: Float) in
        // Cut to different lengths and turned a little apart. Two alike side by side look like legs, and from the side like a string.
        Strand(path: [V3(s * 3, 14, -36.5), V3(s * 6, 2, -40), V3(s * 9.5, -10, -40), V3(s * 12, s > 0 ? -25 : -18, -39)], wide: [2.4, 2.8, 3, 3.4], depth: 0.25, tie: s > 0 ? .start : nil, knot: 2.8, turn: 180 - s * 24)
    }, turn: 150)

    private static let band = [V2(-180, 4), V2(-135, 5), V2(-90, 8), V2(-45, 11), V2(0, 12.6), V2(45, 11), V2(90, 8), V2(135, 5)]
    public static let beret = Garment("Beret", .hat, shell: Shell(
        mass: [V2(0, 39.6), V2(20, 38.4), V2(35.6, 32.6), V2(41, 25.4), V2(39, 18), V2(35, 11.4), V2(33, 4), V2(18, -18), V2(0, -23)],
        edge: band.map { V3($0.x, $0.y, 0.7) }, tilt: V2(-3, 11),
        draw: { pen, c in
            pen.line(c.along(band, 3), 0.55, c.tone.deep)
            for a in stride(from: Float(-180), to: 180, by: 24) { pen.line([c.spot(a, 38), c.spot(a + 2, 33)], 0.4, c.tone.deep) }
        }, bobble: V2(41, 2.6)
    ))

    private static let kerchief = [V2(-180, -31.5), V2(-125, -31), V2(-98, -30), V2(-80, -25), V2(-67, -13), V2(-59, 1), V2(-43, 12.5), V2(-20, 18), V2(0, 19.6), V2(20, 18), V2(43, 12.5), V2(59, 1), V2(67, -13), V2(80, -25), V2(98, -30), V2(125, -31)]
    /// As grandmothers wear it: the corners tied under the chin, the point on the back.
    public static let headscarf = Garment("Headscarf", .hat, shell: Shell(
        mass: [V2(0, 37.6), V2(20, 33.8), V2(33.6, 16), V2(36.2, -4), V2(33.4, -19), V2(21, -29), V2(0, -32.6)], back: 2.5,
        edge: kerchief.map { V3($0.x, $0.y, abs($0.x) < 90 ? 0.9 : 0.3) }, draw: { pen, c in
            flowers(kerchief)(pen, c)
            let rim = c.tone.clearest([c.second, Hue.white])
            pen.line(c.along(kerchief, 3), 8, c.tone)
            pen.line(c.along(kerchief, 2.2), 2, rim)
            pen.line(c.along(kerchief, 5.6), 0.7, rim)
        }
    ), ribbons: corners)
    private static let corners: [Strand] = {
        let knot = [-1, 1].map { (s: Float) in
            Strand(path: [V3(s * 1.4, -31, 20), V3(s * 6.4, -35.4, 24), V3(s * 11, -41.5, 25)], wide: [1.8, 3.8, 4.4], depth: 0.35, tie: s > 0 ? .start : nil, knot: 3)
        }
        let point = Strand(path: [V3(0, -25, -33), V3(0, -33, -33.6), V3(0, -42, -33), V3(0, -50, -31)], wide: [19, 14, 7.6, 1.4], depth: 0.1, draw: { pen, c in
            flowers()(pen, c)
            pen.band(c, c.height * 0.93, c.height, c.tone.clearest([c.second, Hue.white]))
        })
        // Under the chin, from ear to ear.
        let chin = [-1, 1].map { (s: Float) in Strand(path: [V3(s * 25, -19, 4), V3(s * 15, -27.6, 14), V3(0, -31, 20)], wide: [4.6, 3.4, 2], depth: 0.4, stiff: true, turn: s * 40) }
        return chin + knot + [point]
    }()

    /// Plain kerchiefs and shawls have roses on them. Printed ones have enough going on.
    static func flowers(_ border: [V2] = [], clear: CGFloat = 8) -> Drawing { { pen, c in
        guard c.fabric == nil else { return }
        let red = c.tone.clearest([0xC4586A, 0xE99A98]), pale = c.tone.clearest([Hue.white, Hue.honey])
        let tones = c.tone.apart(from: red) > 0.3 ? [red, pale] : [pale, Hue.honey]
        for row in 0...Int(c.height / 15) {
            let y = 6 + CGFloat(row) * 15, wide = c.spread(y), n = (c.around / wide / 42).rounded() * 2
            // Where the cloth comes together there's no room for roses.
            guard n > 3 else { continue }
            for k in 0..<Int(n) {
                let x = ((CGFloat(k) + (row.isMultiple(of: 2) ? 0.5 : 0)) / n - 0.5) * c.around, a = Float(x / c.around) * 360
                // None is cut in two by the border.
                guard border.isEmpty || [-10, 0, 10].allSatisfy({ y < c.row(border.height(at: a + $0)) - clear }) else { continue }
                pen.c.saveGState()
                pen.c.translateBy(x: x, y: y)
                pen.c.scaleBy(x: wide, y: 1)
                pen.rose(0, 0, 3.7, tones[(k + row) % 2], leaves: CGFloat((k * 37 + row * 53) % 60 - 30))
                pen.dot(10.5, -1.5, 0.9, tones[1])
                pen.dot(8.5, 1, 0.7, tones[0])
                pen.c.restoreGState()
            }
        }
    } }

    /// Braided on the meadow. The ribbons are as long as the day.
    public static let wreath = Garment("Flower wreath", .hat, blooms: { base, print in
        let colours = [base, Hue.white, print.apart(from: base) < 0.25 ? Hue.honey : print], n = 12
        return (0..<n).flatMap { k -> [Bloom] in
            func at(_ a: Float, _ up: Float) -> (Float, Float) { (a > 180 ? a - 360 : a, 16 - 6 * (1 - cos(a.radians)) / 2 + up) }
            let a = Float(k) / Float(n) * 360, flower = at(a, k.isMultiple(of: 2) ? 0 : 1.6), leaf = at(a + 15, k.isMultiple(of: 2) ? 5 : -3.6), tone = colours[k == 0 ? 0 : k % 3]
            return [
                Bloom(round: leaf.0, up: leaf.1, size: 3.8, tone: k.isMultiple(of: 3) ? Hue.moss : Hue.leaf, petals: 3),
                Bloom(round: flower.0, up: flower.1, size: k.isMultiple(of: 2) ? 7.2 : 5.8, tone: tone, heart: tone.clearest([Hue.honey, Hue.walnut]), petals: k.isMultiple(of: 2) ? 6 : 5),
            ]
        }
    }, ribbons: [(-9, 0, 62), (-4.4, 1, 70), (0.4, 2, 66), (5, 0, 72), (9.4, 1, 60)].map { (x: Float, k: Int, long: Float) in
        Strand(path: [V3(x * 0.7, 8, -35), V3(x, 8 - long * 0.33, -38), V3(x * 1.3, 8 - long * 0.66, -37), V3(x * 1.6, 8 - long, -36)], wide: [1.6, 1.8, 1.9, 2.2], depth: 0.25, dye: { [$0, $0.clearest([$1, Hue.white]), $0.light][k] }, turn: 180 - x * 3)
    })
}
