import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Crockery: a handle or a spout at the side, white inside

    /// A ring of clay. A thick line would stay thick when a small copy stands on a shelf.
    func handle(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ width: CGFloat, _ t: Tone) {
        shape(oval(x, y, rx, ry).copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2), t, shade: 0, line: 0.8)
    }

    func clayItem(_ tier: Int) {
        let p = PaintBox.clay
        func steam(_ x: CGFloat, _ y: CGFloat) { line([(x, y), (x + 4, y - 7), (x - 1, y - 13), (x + 3, y - 20)], 1, Hue.white) }
        func sprig(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
            for s in [-1, 1] as [CGFloat] { paint(oval(x + s * 6 * k, y + 2 * k, 3.4 * k, 1.8 * k), PaintBox.green.deep) }
            for i in 0..<5 { let a = CGFloat(i) * 1.257 - 1.57; dot(x + cos(a) * 2.8 * k, y + sin(a) * 2.8 * k, 2 * k, t) }
            dot(x, y, 1.5 * k, Hue.brass)
        }
        /// A cup with its handle on the right, standing at (x, y).
        func mug(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, saucer: Tone? = nil) {
            if let saucer { shape(oval(x, y - 1, 34 * k, 7 * k), saucer, shade: 0.1); outline(oval(x, y - 2 * k, 24 * k, 4 * k), 0.5) }
            handle(x + 24 * k, y - 23 * k, 9.5 * k, 10 * k, 5 * k, t)
            shape(blob([(x - 25 * k, y - 43 * k), (x + 25 * k, y - 43 * k), (x + 21 * k, y - 14 * k), (x + 10 * k, y - 2 * k), (x - 10 * k, y - 2 * k), (x - 21 * k, y - 14 * k)], tension: 0.45), t)
            shape(oval(x, y - 43 * k, 25 * k, 6.5 * k), Hue.white, shade: 0); paint(oval(x, y - 41.5 * k, 20 * k, 4 * k), Hue.bark)
        }

        switch tier {
        case 1:
            rotated(40, 50, 50) {
                tube([(50, 44), (49, 70), (50, 94)], 7, p.main)
                for y in [58, 68, 78] as [CGFloat] { paint(oval(50, y, 1.9, 2.4), Hue.white) }
                shape(heart(50, 95, 8), p.deep, shade: 0.12)
                shape(blob([(50, 4), (65, 14), (66, 34), (50, 50), (34, 34), (35, 14)], tension: 0.8), p.main)
                shape(blob([(50, 10), (60, 18), (60, 33), (50, 43), (40, 33), (40, 18)], tension: 0.8), Hue.white, shade: 0.12, line: 0.6)
            }
        case 2:
            mug(47, 90, 1.22, p.main, saucer: p.deep)
            line([(18, 39), (66, 39)], 1.4, Hue.brass)
            sprig(46, 62, 1.7, Hue.white)
            line([(34, 40), (29, 50), (31, 58)], 0.8)
            rotated(8, 31, 64) { shape(poly([(26, 60), (31, 56), (36, 60), (36, 71), (26, 71)]), Hue.straw, shade: 0, line: 0.8) }
            steam(52, 24)
        case 3:
            shape(box(37, 84, 26, 7, 3), p.deep, shade: 0)
            shape(blob([(8, 52), (92, 52), (85, 74), (64, 87), (36, 87), (15, 74)], tension: 0.5), p.main) {
                for i in 0..<8 { let x = 4 + CGFloat(i) * 12; line([(x, 67), (x + 6, 75), (x + 12, 67)], 1.4, Hue.white) }
            }
            shape(oval(50, 52, 42, 11), Hue.white, shade: 0)
            paint(oval(50, 54, 36, 7.6), PaintBox.berry.main)
            shape(blob([(38, 53), (46, 48), (57, 50), (60, 55), (48, 58)], tension: 0.9), Hue.white, shade: 0, line: 0)
            for (x, y) in [(28, 52), (34, 58), (66, 51), (70, 56), (50, 52)] as [(CGFloat, CGFloat)] { line([(x - 2, y + 1), (x + 2, y - 1)], 1, PaintBox.green.deep) }
            steam(36, 41); steam(58, 39)
        case 4:
            let lean: [CGFloat] = [0, 2, -1, 3, 1, 5]
            for i in 0..<6 {
                let y = 86 - CGFloat(i) * 9, x = 48 + lean[i], t = [p.main, Hue.white, p.deep, Hue.straw, p.main, PaintBox.cloth.deep][i]
                shape(blob([(x - 37, y - 5), (x + 37, y - 5), (x + 30, y + 3), (x + 14, y + 6), (x - 14, y + 6), (x - 30, y + 3)], tension: 0.5), t, shade: 0.1)
            }
            shape(oval(53, 36, 37, 6), Hue.white, shade: 0); outline(oval(53, 36.5, 25, 3.4), 0.5, p.deep)
            mug(51, 37, 0.6, p.deep)
        case 5:
            tube([(62, 34), (80, 35), (81, 60), (64, 69)], 6.5, p.deep, line: 0.9)
            shape(blob([(38, 23), (31, 9), (17, 14), (32, 35), (27, 55), (28, 80), (36, 92), (60, 92), (68, 80), (70, 57), (62, 36), (65, 11), (50, 18)], tension: 0.6), Hue.cream) {
                paint(blob([(0, 0), (100, 0), (100, 60), (70, 62), (63, 73), (55, 62), (46, 66), (39, 79), (31, 66), (0, 64)], tension: 0.6), p.main)
                paint(blob([(18, 13), (32, 11), (50, 20), (65, 12), (63, 21), (50, 27), (36, 23)], tension: 0.6), p.deep)
            }
            for x in [41, 56] as [CGFloat] { dot(x, 46, 2.4); line([(x - 4, 40 + (x - 41) * 0.12), (x + 3, 38.5 - (x - 41) * 0.02)], 1) }
            line([(44, 54), (49, 52), (53, 53)], 1)
        case 6:
            handle(81, 62, 11, 13, 6, p.main)
            tube([(26, 73), (14, 65), (10, 49)], 10, p.main)
            shape(oval(8.5, 45, 5.5, 3.6), Hue.white, shade: 0, line: 0.8)
            shape(box(34, 87, 32, 5, 2), p.deep, shade: 0)
            shape(blob([(50, 38), (76, 45), (83, 66), (68, 89), (32, 89), (17, 66), (24, 45)]), p.main) {
                paint(box(0, 56, 100, 20, 0), Hue.white)
                for y in [56, 76] as [CGFloat] { line([(0, y), (100, y)], 0.8, p.deep) }
                for x in [26, 74] as [CGFloat] { sprig(x, 66, 1.1, p.deep) }
                sprig(50, 66, 1.8, PaintBox.toy.main)
            }
            shape(oval(50, 40, 20, 6), p.deep, shade: 0)
            shape(oval(50, 31, 6, 5.5), Hue.brass)
            steam(8, 36)
        case 7:
            shape(oval(50, 79, 46, 15), PaintBox.wood.main, shade: 0.1); outline(oval(50, 78, 41, 11.5), 0.6, PaintBox.wood.deep)
            handle(69, 40, 8, 10, 4.4, Hue.white)
            tube([(34, 48), (25, 41), (22, 29)], 7, Hue.white)
            shape(blob([(50, 18), (67, 25), (71, 44), (61, 66), (39, 66), (29, 44), (33, 25)]), Hue.white) { sprig(50, 42, 1.9, p.deep); paint(box(20, 55, 60, 20, 0), p.main) }
            shape(oval(50, 21, 15, 5), p.main, shade: 0); shape(oval(50, 14, 4.6, 4.2), Hue.brass)
            mug(25, 87, 0.64, p.main); mug(71, 89, 0.68, p.main)
            shape(blob([(41, 74), (55, 74), (54, 88), (42, 88)], tension: 0.4), p.deep); shape(oval(48, 74, 7, 2.8), Hue.white, shade: 0, line: 0.8)
        case 8:
            steam(82, 28)
            for s in [-1, 1] as [CGFloat] { handle(50 + s * 38.5, 55, 5.4, 7.6, 4, Hue.brass) }
            shape(blob([(42, 76), (58, 76), (57, 84), (70, 92), (30, 92), (43, 84)], tension: 0.4), p.deep)
            shape(blob([(11, 48), (89, 48), (84, 64), (68, 78), (32, 78), (16, 64)], tension: 0.5), p.deep) { for (x, y) in [(22, 58), (36, 58), (50, 59), (64, 58), (78, 58), (30, 68), (43, 69), (57, 69), (70, 68)] as [(CGFloat, CGFloat)] { dot(x, y, 2.4, Hue.white) } }
            shape(blob([(13, 46), (18, 30), (34, 20), (50, 17), (66, 20), (82, 30), (87, 46), (50, 51)], tension: 0.6), p.deep, shade: 0.12) {
                for (x, y) in [(30, 33), (44, 30), (58, 30), (72, 34), (24, 42), (37, 41), (51, 41), (65, 41), (78, 43)] as [(CGFloat, CGFloat)] { dot(x, y, 2.4, Hue.white) }
                paint(blob([(20, 38), (28, 27), (42, 21), (34, 28), (26, 38)], tension: 0.8), p.pale.alpha(0.8))
            }
            shape(blob([(9, 47), (50, 52), (91, 47), (91, 52), (50, 57), (9, 52)], tension: 0.5), Hue.white, shade: 0)
            // A cabbage, because that's what is in there.
            let leaf = PaintBox.green
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 19), (50 + s * 10, 18), (50 + s * 13, 10), (50 + s * 7, 5), (50, 10)], tension: 0.8), leaf.main, shade: 0.1, line: 0.9) }
            shape(oval(50, 10.5, 8, 8), leaf.pale, shade: 0.12, line: 0.95); line([(50, 18), (50, 5)], 0.7, leaf.deep); for s in [-1, 1] as [CGFloat] { line([(50, 12), (50 + s * 5, 7)], 0.7, leaf.deep) }
            tube([(62, 91), (80, 87), (95, 79)], 3.6, Hue.silver, line: 0.8); shape(oval(57, 91, 10, 4.6), Hue.silver, shade: 0.1); paint(oval(57, 90.4, 6.6, 2.6), Hue.slate)
        case 9: cakeStand()
        case 10: paintedVase()
        case 11: dinnerService()
        default: tiledStove()
        }
    }

    private func cakeStand() {
        let p = PaintBox.clay
        func cherry(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 2.6) { shape(oval(x, y, r, r), PaintBox.berry.main, shade: 0.1, line: 0.7); dot(x - r * 0.3, y - r * 0.35, r * 0.25, Hue.white) }
        func cupcake(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
            shape(poly([(x - 6, y - 8), (x + 6, y - 8), (x + 4.4, y), (x - 4.4, y)]), PaintBox.bake.main, shade: 0.1, line: 0.8)
            for d in [-2, 2] as [CGFloat] { line([(x + d * 1.3, y - 7.5), (x + d, y - 1)], 0.5) }
            shape(blob([(x - 7.5, y - 8), (x - 5.5, y - 13), (x, y - 16), (x + 5.5, y - 13), (x + 7.5, y - 8), (x, y - 6.5)], tension: 0.7), t, shade: 0.08, line: 0.8)
            cherry(x + 0.6, y - 16.5)
        }
        func macaron(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
            shape(box(x - 6, y - 4.5, 12, 4.5, 2.2), t, shade: 0, line: 0.8); shape(box(x - 5.5, y - 6.4, 11, 2.8, 1), Hue.white, shade: 0, line: 0.5); shape(blob([(x - 6, y - 6), (x - 4, y - 10), (x + 4, y - 10), (x + 6, y - 6)], tension: 0.6), t, shade: 0.08, line: 0.8)
        }
        /// A plate with a scalloped china skirt of `n` waves.
        func tier(_ y: CGFloat, _ r: CGFloat, _ deep: CGFloat, _ n: Int, _ cakes: () -> Void) {
            let flat = r * 0.2
            shape(oval(50, y, r, flat), p.pale, shade: 0)
            cakes()
            func front(_ i: Int, of m: Int, _ down: CGFloat) -> (CGFloat, CGFloat) { let a = CGFloat(i) / CGFloat(m) * .pi; return (50 + cos(a) * r, y + sin(a) * flat + down) }
            let rim = (0...10).reversed().map { front($0, of: 10, 0) }, hem = (0...n).map { front($0, of: n, deep * 0.6) }
            shape(frilled(rim + hem, rim.map { _ in 0 } + hem.dropLast().map { _ in 1 } + [0], deep * 0.4), p.main, shade: 0.1) {
                line((0...10).map { front($0, of: 10, deep * 0.3) }, 1.1, Hue.white)
            }
            for i in 0..<n { let a = (CGFloat(i) + 0.5) / CGFloat(n) * .pi; dot(50 + cos(a) * r, y + sin(a) * flat + deep * 0.68, 1.1, Hue.white) }
        }
        shape(blob([(44, 78), (56, 78), (56, 86), (68, 94), (32, 94), (44, 86)], tension: 0.4), p.deep)
        tier(70, 44, 11, 9) {
            shape(box(47, 50, 6, 22, 1), Hue.white, shade: 0.1, line: 0.8)
            cupcake(22, 74, PaintBox.party.pale); macaron(37, 76, PaintBox.green.main)
            shape(poly([(66, 76), (80, 72.5), (80, 61), (66, 65)]), PaintBox.bake.main, shade: 0, line: 0.8); shape(poly([(66, 65), (80, 61), (73, 58)]), Hue.white, shade: 0, line: 0.8)
            line([(66, 70.5), (80, 66.8)], 1.3, Hue.white); cherry(73.5, 58.4, 2.4)
        }
        tier(44, 31, 9, 7) { shape(box(47.5, 26, 5, 20, 1), Hue.white, shade: 0.1, line: 0.8); cupcake(34, 47, Hue.cream); macaron(65, 48, PaintBox.bloom.main) }
        tier(21, 19, 7.5, 5) { cherry(39, 18.5, 3.2); cherry(61, 18.5, 3.2) }
        shape(blob([(47.6, 22), (52.4, 22), (51.6, 13), (48.4, 13)], tension: 0.3), Hue.brass, shade: 0, line: 0.8)
        handle(50, 8.6, 4.4, 4.4, 2.6, Hue.brass)
    }

    /// In the spirit of Petrykivka, but a design of our own.
    private func paintedVase() {
        let p = PaintBox.clay, leaf = PaintBox.green, red = PaintBox.toy
        func comma(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ long: CGFloat, _ t: Tone) { rotated(angle, x, y) { paint(blob([(x, y), (x + long * 0.35, y - long * 0.2), (x + long, y), (x + long * 0.4, y + long * 0.14)], tension: 0.8), t) } }
        func mallow(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
            for i in 0..<6 {
                let a = CGFloat(i) * .pi / 3 - .pi / 2
                shape(oval(x + cos(a) * r * 0.56, y + sin(a) * r * 0.56, r * 0.44, r * 0.44), t, shade: 0, line: 0.7)
            }
            for i in 0..<6 { let a = CGFloat(i) * 60 - 90; for d in [-13, 0, 13] as [CGFloat] { comma(x, y, a + d, r * 0.82, t.light) } }
            shape(oval(x, y, r * 0.24, r * 0.24), Hue.brass, shade: 0, line: 0.7)
        }
        func swallow(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
            shape(blob([(x + s * 8, y + 1), (x + s * 3, y - 2), (x - s * 3, y - 8), (x - s * 1, y - 1), (x - s * 9, y - 3), (x - s * 5, y + 1), (x - s * 10, y + 4), (x - s * 2, y + 3.5), (x + s * 4, y + 3.5)], tension: 0.3), PaintBox.paper.main, shade: 0, line: 0.7)
            paint(oval(x + s * 3, y + 2, 2.4, 1.2), Hue.white)
        }
        for s in [-1, 1] as [CGFloat] { tube([(50 + s * 9, 17), (50 + s * 25, 15), (50 + s * 33, 27), (50 + s * 27, 40)], 5, p.deep, line: 0.9) }
        func side(_ s: CGFloat) -> [(CGFloat, CGFloat)] { [(50 + s * 14, 7), (50 + s * 9, 16), (50 + s * 11, 27), (50 + s * 30, 42), (50 + s * 34, 57), (50 + s * 25, 74), (50 + s * 13, 84), (50 + s * 19, 94)] }
        let body = blob(side(1) + side(-1).reversed(), tension: 0.55)
        shape(body, p.main) {
            for (y, high) in [(0, 27), (82, 20)] as [(CGFloat, CGFloat)] { paint(box(0, y, 100, high, 0), p.deep) }
            paint(frilled([(8, 34), (92, 34), (92, 74), (8, 74)], [8, 0, 8, 0], 3), Hue.white)
            paint(frilled([(8, 38), (92, 38), (92, 70), (8, 70)], [8, 0, 8, 0], 3), p.pale)
            for y in [27, 82] as [CGFloat] { line([(0, y), (50, y + 1.6), (100, y)], 1.4, Hue.brass) }
            for s in [-1, 1] as [CGFloat] {
                for (dx, dy, a, long, t) in [(9, 69, 8, 18, p.deep), (10, 66, -14, 18, leaf.deep), (21, 53, -62, 12, p.deep), (25, 53, -28, 11, leaf.deep), (3, 46, -70, 9, p.deep)] as [(CGFloat, CGFloat, CGFloat, CGFloat, Tone)] { comma(50 + s * dx, dy, s > 0 ? a : 180 - a, long, t) }
                dot(50 + s * 3.4, 39.5, 1.6, red.main)
            }
            dot(50, 36.5, 1.6, red.main)
        }
        mallow(50, 58, 13, red.main)
        for s in [-1, 1] as [CGFloat] { mallow(50 + s * 23, 61, 7, Hue.white); swallow(50 + s * 15.5, 42, -s) }
        shape(oval(50, 8, 14, 3.6), p.pale, shade: 0)
    }

    private func dinnerService() {
        let p = PaintBox.clay
        func sprig(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            for s in [-1, 1] as [CGFloat] { paint(oval(x + s * 5.6 * k, y + 1.4 * k, 3 * k, 1.6 * k), PaintBox.green.deep) }
            flower(x, y, 4.6 * k, PaintBox.toy.main, petals: 5, heart: Hue.brass)
        }
        func plates(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ tones: [Tone]) {
            for (i, t) in tones.enumerated() { let up = y - CGFloat(i) * 4.6, lean = CGFloat(i % 3) * 0.9 - 0.8; shape(blob([(x + lean - r, up - 4), (x + lean + r, up - 4), (x + lean + r * 0.7, up + 1), (x + lean, up + 2.4), (x + lean - r * 0.7, up + 1)], tension: 0.5), t, shade: 0, line: 0.9) }
            let top = y - CGFloat(tones.count - 1) * 4.6 - 4
            shape(oval(x, top, r, r * 0.16), Hue.white, shade: 0, line: 0.9)
        }
        func teacup(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
            handle(x + 9.5 * k, y - 7.5 * k, 3.8 * k, 4 * k, 2.4 * k, t)
            shape(blob([(x - 9.5 * k, y - 14 * k), (x + 9.5 * k, y - 14 * k), (x + 7 * k, y - 4 * k), (x + 3.6 * k, y), (x - 3.6 * k, y), (x - 7 * k, y - 4 * k)], tension: 0.45), t, line: 0.9)
            shape(oval(x, y - 14 * k, 9.5 * k, 2.4 * k), Hue.white, shade: 0, line: 0.8)
        }

        shape(oval(57, 41, 38.5, 26.5), p.main, shade: 0.06)
        outline(oval(57, 41, 35, 23.2), 1.2, Hue.brass)
        shape(oval(57, 41, 26.5, 15.8), Hue.white, shade: 0.04, line: 0.9)
        for i in 0..<14 { let a = CGFloat(i) / 14 * 2 * .pi; dot(57 + cos(a) * 30.8, 41 + sin(a) * 19.5, 1.4, Hue.white) }
        sprig(38, 39, 1.1); sprig(76, 39, 1.1)

        plates(24, 92, 20, [p.main, Hue.white, p.main, Hue.white, p.main, Hue.white, p.main, Hue.white])
        teacup(23, 56, 0.95, p.main)
        handle(71, 63, 8, 10.5, 4.2, p.main)
        tube([(43, 73), (35, 63), (34, 50)], 6, p.main)
        shape(blob([(46, 42), (63, 42), (65, 53), (72, 69), (68, 88), (55, 93), (42, 88), (37, 69), (44, 53)], tension: 0.5), Hue.white) {
            paint(box(20, 76, 60, 20, 0), p.main); paint(box(20, 30, 60, 22, 0), p.main); for y in [52, 76] as [CGFloat] { line([(20, y), (55, y + 1.6), (80, y)], 1.2, Hue.brass) }
        }
        sprig(55, 65, 2)
        shape(blob([(44, 43), (48, 36), (54.5, 33), (61, 36), (65, 43), (54.5, 45.5)], tension: 0.5), p.main); shape(oval(54.5, 31, 3.4, 3.4), Hue.brass)

        shape(oval(84, 91, 12.5, 3.4), Hue.white, shade: 0)
        teacup(83, 90, 0.9, p.main)
        rotated(13, 84, 72) { teacup(83, 77, 0.82, p.main) }
        rotated(-28, 81, 84) { shape(box(76, 82, 11, 4, 2), 0xF0CDA4, shade: 0, line: 0.7); for d in [-1, 0.8] as [CGFloat] { dot(81.4 + d, 84, 0.5, Hue.bark) } }
    }

    private func tiledStove() {
        let p = PaintBox.clay, teal = PaintBox.wool
        func tile(_ i: Int, _ x: CGFloat, _ y: CGFloat) {
            let pale = i.isMultiple(of: 2)
            shape(box(x - 6.2, y - 6.2, 12.4, 12.4, 1), pale ? p.pale : p.deep, shade: 0, line: 0.6)
            moved(x, y, scale: 0.92) { story(i, pale ? PaintBox.paper.main : Hue.white) }
        }
        for x in [17, 75] as [CGFloat] { shape(box(x, 90, 8, 5, 1.5), Hue.brass, shade: 0, line: 0.9) }
        shape(box(10, 58, 80, 33, 2), p.main)
        for (i, (x, y)) in ([(21, 67.5), (21, 81.5), (79, 67.5), (79, 81.5)] as [(CGFloat, CGFloat)]).enumerated() { tile(i, x, y) }
        glow(50, 74, 25, Hue.apricot, 0.6)
        shape(blob([(32, 91), (32, 74), (40, 65), (50, 62.5), (60, 65), (68, 74), (68, 91)], tension: 0.5), Hue.brass, shade: 0.1)
        shape(blob([(37, 89), (37, 76), (43, 69.5), (50, 68), (57, 69.5), (63, 76), (63, 89)], tension: 0.5), Hue.walnut.deep, shade: 0)
        flame(44, 83, 0.7); flame(56, 83, 0.65); flame(50, 80, 0.9)

        shape(box(28.5, 13, 43, 42, 1), p.main)
        for i in 0..<9 { tile(i + 4, 36.4 + CGFloat(i % 3) * 13.6, 21.2 + CGFloat(i / 3) * 13.4) }
        shape(blob([(33, 9), (40, 7.5), (44, 4), (50, 2.6), (56, 4), (60, 7.5), (67, 9)], tension: 0.5), p.deep)
        shape(box(23, 8, 54, 6.5, 2.5), p.deep, shade: 0.1)
        for x in [27, 73] as [CGFloat] { shape(oval(x, 5.4, 3.2, 3.2), Hue.brass) }
        line([(30, 22), (6, 22)], 1.8, Hue.brass.deep); shape(oval(6, 22, 2, 2), Hue.brass, shade: 0, line: 0.8)
        for (x, a) in [(12, 6), (22, -5)] as [(CGFloat, CGFloat)] {
            rotated(a, x, 22) {
                shape(blob([(x - 4, 27), (x + 4, 27), (x + 4.4, 34), (x + 2.4, 40), (x - 2.4, 40), (x - 4.4, 35), (x - 7, 35.5), (x - 6.6, 31)], tension: 0.5), teal.main, shade: 0.1, line: 0.9)
                shape(box(x - 4.8, 22.6, 9.6, 5.4, 1.5), Hue.cream, shade: 0, line: 0.9)
            }
        }
        handle(87, 47, 3.4, 3.8, 2.4, PaintBox.toy.main)
        shape(blob([(76, 42), (86, 42), (85.4, 54), (76.6, 54)], tension: 0.2), PaintBox.toy.main, line: 0.9)
        line([(80, 38), (82.4, 34), (79.6, 30), (82, 26)], 1, Hue.white)
        shape(box(6, 53, 88, 6.5, 2.5), p.deep, shade: 0.1)
    }

    /// The pictures on the stove, 12 wide, around 0, 0. Every tile tells another one.
    private func story(_ i: Int, _ t: Tone) {
        switch i {
        case 0: paint(blob([(-5, 1), (-1, -3), (3, -3.6), (4.6, -1), (2, 2.4), (-2, 2.4)], tension: 0.7), t); paint(poly([(-4, 0.4), (-6, -2.6), (-6, 2)]), t); line([(0, 2), (0, 5)], 0.7, t)
        case 1: line([(0, 5), (0, 0)], 0.9, t); for k in 0..<5 { let a = CGFloat(k) * 1.257 - 1.57; dot(cos(a) * 2.6, -1.6 + sin(a) * 2.6, 1.8, t) }; dot(0, -1.6, 1.3, Hue.brass)
        case 2: paint(poly([(-4.6, 1), (4.6, 1), (2.6, 4), (-2.6, 4)]), t); paint(poly([(-0.4, 0), (-0.4, -5), (-4, 0)]), t); paint(poly([(0.6, 0), (0.6, -5), (3.8, 0)]), t)
        case 3: paint(poly([(-3.4, 4.4), (-3.4, 0), (-5, 0), (0, -5), (5, 0), (3.4, 0), (3.4, 4.4)]), t); paint(box(-1, 1.4, 2, 3, 0), Hue.brass)
        case 4: for k in 0..<8 { let a = CGFloat(k) * .pi / 4; line([(cos(a) * 3.4, sin(a) * 3.4), (cos(a) * 5.4, sin(a) * 5.4)], 0.9, t) }; dot(0, 0, 2.6, Hue.brass)
        case 5: paint(oval(0, -1.6, 4, 3.4), t); paint(box(-0.7, 0, 1.4, 5, 0), t); for (x, y) in [(-1.6, -2.4), (1.6, -1), (0, -3.6)] as [(CGFloat, CGFloat)] { dot(x, y, 0.8, Hue.brass) }
        case 6: paint(blob([(-5, 0), (-1, -2.8), (3, 0), (-1, 2.8)], tension: 0.8), t); paint(poly([(2, 0), (5.4, -2.6), (5.4, 2.6)]), t)
        case 7: paint(heart(0, 0, 4), t)
        case 8: paint(blob([(0.8, -5), (-4, -2), (-4, 3), (0.8, 5), (-1.2, 0)], tension: 0.8), t); dot(3, -1.6, 1.1, Hue.brass)
        case 9: paint(blob([(-3.6, 4.6), (-3.4, -1), (-3.6, -4.6), (-1.4, -2.8), (1.4, -2.8), (3.6, -4.6), (3.4, -1), (3.6, 4.6)], tension: 0.3), t); for s in [-1, 1] as [CGFloat] { dot(s * 1.5, -0.6, 0.6, Hue.brass) }
        case 10: paint(box(-3.4, -1.4, 5.8, 5, 1.6), t); outline(oval(3, 0.8, 1.6, 1.8), 0.8, t); line([(-0.8, -2.8), (0.4, -4), (-0.6, -5.2)], 0.7, t)
        case 11: for (x, y) in [(-2.4, 1.4), (2.4, 1.4), (0, -2.4)] as [(CGFloat, CGFloat)] { dot(x, y, 2, t); dot(x, y, 0.7, Hue.brass) }
        default: star(0, 0.3, 5, t, line: 0)
        }
    }
}
