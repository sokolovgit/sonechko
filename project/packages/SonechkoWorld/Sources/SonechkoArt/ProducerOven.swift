import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Oven: baking. An arch with a fire in it, and in the end a bakery with that fire for a door

    func oven(_ tier: Int, _ rests: Bool) {
        let crust = PaintBox.bake, oak = PaintBox.wood, red = PaintBox.toy
        func smoke(_ x: CGFloat, _ y: CGFloat) { if !rests { line([(x, y), (x + 4, y - 5), (x - 1, y - 9), (x + 3, y - 14)], 1.3, Hue.white) } }
        /// The arch, its foot at (x, y). A fire burns in it, or its door is shut.
        func mouth(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, stones: Tone? = nil) {
            let arch = blob([(x - 21 * k, y), (x - 21 * k, y - 22 * k), (x - 10 * k, y - 34 * k), (x + 10 * k, y - 34 * k), (x + 21 * k, y - 22 * k), (x + 21 * k, y)], tension: 0.4)
            if rests {
                planks(arch, oak.main, 4); tube([(x - 13 * k, y - 23 * k), (x + 13 * k, y - 23 * k)], 3 * k, Hue.brass, line: 0.8)
                let towel = poly([(x - 10 * k, y - 25 * k), (x + 10 * k, y - 25 * k), (x + 10.5 * k, y - 3 * k), (x - 10.5 * k, y - 3 * k)])
                shape(towel, Hue.white, shade: 0.06) { paint(box(x - 12 * k, y - 8 * k, 24 * k, 2 * k, 0), red.main); for d in [-7, 0, 7] as [CGFloat] { let u = x + d * k, v = y - 13 * k; paint(poly([(u, v - 3.6 * k), (u + 3 * k, v), (u, v + 3.6 * k), (u - 3 * k, v)]), red.main) } }
            } else {
                shape(arch, Hue.walnut.deep, shade: 0) { glow(x, y - 4 * k, 34 * k, Hue.apricot, 0.8) }
                clipped(box(x - 40 * k, y - 60 * k, 80 * k, 60 * k, 0)) { flame(x - 9 * k, y - 8 * k, 0.95 * k); flame(x + 9 * k, y - 8 * k, 0.85 * k); flame(x, y - 12 * k, 1.2 * k) }
            }
            if let stones { for i in 0..<9 { let a = CGFloat(i) / 8 * .pi; shape(oval(x - cos(a) * 25 * k, y - 11 * k - sin(a) * 27 * k, 6.2 * k, 5.6 * k), stones, shade: 0.1, line: 0.8) } }
        }
        func dome(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) -> CGPath { blob([(x - 43 * k, y), (x - 44 * k, y - 39 * k), (x - 25 * k, y - 72 * k), (x + 25 * k, y - 72 * k), (x + 44 * k, y - 39 * k), (x + 43 * k, y)], tension: 0.45) }
        func bread(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ level: Int) { moved(x - 50 * k, y - 91 * k, scale: k) { bakeItem(level) } }
        /// The awning of the stall, rolled up at night.
        func blind(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ high: CGFloat) {
            if rests { tube([(x + 3, y + 4), (x + w - 3, y + 4)], 9, red.main); for i in 0..<3 { paint(box(x + w * (CGFloat(i) + 0.4) / 3, y, 6, 8, 0), Hue.white) } } else { awning(x, y, w, 5, red.main, high: high) }
        }
        /// One of the queue.
        func sparrow(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
            shape(poly([(x - 3, y - 4), (x - 8, y - 7), (x - 4, y - 7)]), t, shade: 0, line: 0.7); shape(poly([(x + 5, y - 9), (x + 9, y - 8), (x + 5, y - 6.5)]), Hue.honey, shade: 0, line: 0.6)
            shape(blob([(x - 5, y - 3), (x - 1, y - 8), (x + 2, y - 12), (x + 6, y - 9), (x + 5, y - 2), (x, y)], tension: 0.8), t, shade: 0, line: 0.8); paint(oval(x + 2.6, y - 3.6, 2.6, 2.6), Hue.cream); dot(x + 3.2, y - 8.6, 0.9)
        }
        /// A wide hearth with a hood and a shelf of loaves.
        func hearth() {
            smoke(58, 4)
            bricks(poly([(24, 40), (36, 4), (64, 4), (76, 40)]), crust.main); shape(box(33, 0, 34, 7, 2), crust.deep, shade: 0)
            bricks(box(8, 42, 84, 51, 2), crust.main); mouth(50, 92, 1, stones: Hue.silver)
            bread(21, 40, 0.34, 4); bread(80, 40, 0.32, 5); bread(51, 40, 0.3, 3)
            wood(box(2, 38, 96, 8, 2), oak.main, grain: 1)
        }
        /// A roof of straw around `x`, `w` wide, its edge at `y`.
        func thatch(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ high: CGFloat) {
            func at(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { (x + u * w, y - v * high) }
            shape(blob([at(-0.5, 0.09), at(-0.33, 0.85), at(-0.15, 1), at(0.15, 1), at(0.33, 0.85), at(0.5, 0.09), at(0.33, 0), at(0.15, 0.09), at(0, 0), at(-0.15, 0.09), at(-0.33, 0)], tension: 0.4), Hue.straw) {
                let n = Int(w / 4.8)
                for i in 0...n { let u = CGFloat(i) / CGFloat(n) - 0.5; line([at(u * 0.66, 1.03), at(u, -0.03)], 0.7, Hue.straw.deep) }
                line([at(-0.42, 0.38), at(0, 0.47), at(0.42, 0.38)], 1.4, Hue.straw.deep)
            }
        }
        /// Loaves behind glass.
        func shopWindow(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ loaves: [Int]) {
            window(box(x, y, w, h, 2), dark: rests) { for (i, n) in loaves.enumerated() { bread(x + w * (CGFloat(i) + 0.5) / CGFloat(loaves.count), y + h - 0.5, w / CGFloat(loaves.count) / 84, n) } }
        }
        /// Whitewashed and painted, under a thatched roof.
        func village() {
            for x in [5, 89] as [CGFloat] { wood(box(x, 34, 6, 59, 1), oak.main, grain: 0) }
            shape(dome(50, 92, 0.86), Hue.white) {
                for s in [-1, 1] as [CGFloat] {
                    line([(50 + s * 5, 47), (50 + s * 20, 50), (50 + s * 32, 66)], 1.4, PaintBox.green.deep)
                    for (a, b, r) in [(17, 45, -20), (28, 56, 40), (32, 72, -10)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(50 + s * a, b, s > 0 ? r : 180 - r, 10, PaintBox.green.main) }
                    flower(50 + s * 25, 52, 7, red.main, petals: 5, heart: Hue.brass); flower(50 + s * 33, 75, 5.5, PaintBox.clay.deep, petals: 5, heart: Hue.brass)
                }
                flower(50, 46, 9, red.main, petals: 6, heart: Hue.brass)
            }
            mouth(50, 92, 0.86, stones: crust.main)
            shape(box(60, 2, 13, 22, 2), Hue.white); shape(box(58, 0, 17, 5, 2), red.main, shade: 0); smoke(70, 5)
            thatch(50, 43, 104, 34)
            for (x, t) in [(24, PaintBox.clay.main), (12, red.main)] as [(CGFloat, Tone)] { shape(blob([(x - 8, 84), (x + 8, 84), (x + 5, 93), (x - 5, 93)], tension: 0.45), t, line: 0.9); shape(oval(x, 84, 8, 2.4), Hue.white, shade: 0, line: 0.8) }
        }

        switch tier {
        case 1:
            tube([(16, 92), (54, 45)], 11, Hue.straw)
            rotated(39, 60, 36) {
                glow(60, 24, 26, Hue.sunshine, 0.8)
                shape(blob([(60, -3), (71, 11), (77, 26), (71, 40), (60, 45), (49, 40), (43, 26), (51, 13)], tension: 0.75), crust.main, shade: 0)
                shape(blob([(60, 7), (69, 21), (70, 33), (60, 41), (50, 33), (52, 20)], tension: 0.75), Hue.sunshine, shade: 0, line: 0.8)
                shape(oval(60, 39, 9.5, 12), PaintBox.berry.main)
            }
        case 2:
            for (x, y) in [(30, 78), (58, 80), (43, 56)] as [(CGFloat, CGFloat)] {
                shape(box(x - 18, y - 13, 56, 26, 12), 0xE6E2DD) { for (a, b) in [(4, -7), (17, 2), (27, -6), (9, 8), (29, 8)] as [(CGFloat, CGFloat)] { paint(blob([(x + a, y + b), (x + a + 5, y + b - 2.6), (x + a + 11, y + b), (x + a + 5, y + b + 2.6)], tension: 0.7), Hue.iron) } }
                shape(oval(x - 11, y, 11, 13), Hue.straw, shade: 0); for k in [0.65, 0.3] as [CGFloat] { outline(oval(x - 11, y, 11 * k, 13 * k), 0.6, oak.pale) }
            }
            leafAt(70, 46, -40, 16, PaintBox.green.main)
        case 3:
            for (r, n) in [(0, 4), (1, 3), (2, 2)] { for c in 0..<n { let x = 6 + CGFloat(r) * 11 + CGFloat(c) * 22.5, y = 75 - CGFloat(r) * 17; shape(box(x, y, 21, 15, 2), [0xC27F6A, 0xE6CDB6, 0xD9A591][(r + c) % 3], shade: 0.12) } }
            line([(80, 50), (90, 24)], 2.6, oak.main); shape(poly([(68, 46), (88, 52), (70, 74)]), Hue.slate.light, shade: 0.1)
        case 4:
            for x in [26, 74] as [CGFloat] { tube([(x, 78), (x + (x < 50 ? -6 : 6), 92)], 6.5, oak.deep) }
            rotated(8, 66, 30) { shape(box(60, 10, 12, 22, 2), Hue.straw.shade); shape(box(58, 8, 16, 5, 2), Hue.straw, shade: 0) }; smoke(70, 6)
            shape(blob([(13, 72), (12, 46), (30, 23), (70, 23), (88, 46), (87, 72)], tension: 0.5), Hue.straw) {
                paint(blob([(14, 74), (18, 52), (30, 38), (40, 42), (30, 56), (30, 74)], tension: 0.7), Hue.iron.alpha(0.3))
                for (x, y) in [(72, 36), (80, 56), (44, 29)] as [(CGFloat, CGFloat)] { line([(x, y), (x + 4, y + 5), (x + 2, y + 10)], 0.9, Hue.straw.deep) }
            }
            mouth(52, 72, 0.82); if rests { bread(42, 26, 0.36, 4) }
            wood(box(5, 70, 90, 10, 4), oak.main, grain: 1)
        case 5:
            shape(box(58, 2, 18, 28, 2), crust.deep); shape(box(55, -1, 24, 7, 2), crust.main, shade: 0); smoke(70, 0)
            bricks(dome(50, 90, 0.98), crust.main); mouth(50, 90, 1.04, stones: crust.pale); if rests { bread(36, 24, 0.36, 5) }
            shape(box(1, 87, 98, 7, 3), Hue.silver)
        case 6: hearth()
        case 7:
            moved(27, 13, scale: 0.8) { hearth() }
            shape(box(0, 8, 38, 85, 2), Hue.cream, shade: 0.06)
            for (i, y) in ([88, 62, 36] as [CGFloat]).enumerated() { bread(19, y + 1, 0.4, [4, 5, 3][i]); wood(box(-1, y, 40, 6, 1), oak.main, grain: 0) }
            for x in [-1, 34] as [CGFloat] { wood(box(x, 6, 5, 87, 1), oak.deep, grain: 0) }
        case 8: village()
        case 9:
            shape(box(66, 6, 13, 18, 2), crust.deep); shape(box(63, 3, 19, 6, 2), crust.main, shade: 0); smoke(74, 3)
            bricks(box(9, 34, 82, 59, 2), crust.main)
            shape(arch(15, 50, 21, 43, rise: 9), red.main); window(box(20, 57, 11, 13, 2), dark: rests); knob(32, 75)
            shape(box(41, 79, 48, 6, 2), Hue.white, shade: 0.06); shopWindow(43, 53, 44, 27, [4, 5])
            blind(39, 47, 52, 17)
            thatch(50, 45, 104, 32)
            line([(12, 45), (12, 50)], 1.4); shape(blob([(8.5, 51), (12, 48.6), (15.5, 51), (19, 61), (5, 61)], tension: 0.4), Hue.brass, shade: 0.12); shape(oval(12, 63, 2.8, 2.8), Hue.brass.deep, shade: 0, line: 0.8)
            if !rests { line([(0, 52), (-2, 57), (0, 62)], 1); line([(22, 51), (24, 55), (22, 60)], 1) }
        case 10:
            if !rests { for (x, y, r) in [(86, 46, 5), (91, 33, 7), (84, 16, 10)] as [(CGFloat, CGFloat, CGFloat)] { shape(wavy(x, y, r, r * 0.86, 7, dip: 0.9), Hue.white, shade: 0.08, line: 0.9) } }
            shape(box(79, 49, 10, 14, 2), crust.deep); shape(box(77, 47, 14, 5, 2), crust.main, shade: 0)
            bricks(box(4, 66, 92, 27, 2), crust.main)
            for x in [9, 71] as [CGFloat] { shopWindow(x, 74, 20, 15, [x < 50 ? 4 : 5]); blind(x - 2, 70, 24, 9) }
            thatch(17, 71, 40, 15); thatch(83, 71, 40, 15)
            shape(poly([(31, 24), (69, 24), (72, 93), (28, 93)]), Hue.white, shade: 0.12) { for (y, w) in [(56, 9), (51, 7), (30, 6)] as [(CGFloat, CGFloat)] { line([(33, y), (33 + w, y)], 0.8, crust.main); line([(67 - w, y + 3), (67, y + 3)], 0.8, crust.main) } }
            clockFace(50, 40, 11, 8)
            mouth(50, 92, 0.72, stones: crust.main)
            shingles(poly([(24, 27), (50, 0), (76, 27)]), red.main, 8)
            line([(50, 2), (50, -3)], 1.5); shape(blob([(43, -1), (38, -8), (44, -6.6), (49, -5.6), (53, -8.6), (58, -8.6), (61, -5.6), (57, -4.6), (55, 0), (49, 1.6)], tension: 0.5), Hue.brass, shade: 0, line: 0.9)
        default:
            shape(box(73, 4, 14, 26, 2), red.main); shape(box(70, 1, 20, 6, 2), Hue.white, shade: 0)
            if !rests { shape(heart(88, -1, 6), Hue.white, shade: 0, line: 0.7) }
            shape(blob([(4, 93), (4, 52), (50, 46), (96, 52), (96, 93)], tension: 0.15), Hue.white)
            for x in [8, 74] as [CGFloat] {
                window(box(x, 64, 18, 19, 2), dark: rests) { bread(x + 9, 83, 0.2, x < 50 ? 4 : 8) }
                shape(box(x - 2, 82, 22, 4, 1), oak.main, shade: 0, line: 0.8); awning(x - 3, 57, 24, 4, red.main, high: 11)
            }
            mouth(50, 92, 0.84, stones: red.main)
            shape(blob([(-2, 51), (2, 32), (18, 16), (50, 9), (82, 16), (98, 32), (102, 51), (88, 57), (70, 54), (50, 56), (30, 54), (12, 57)], tension: 0.55), crust.main, shade: 0.12) {
                paint(blob([(6, 34), (22, 19), (50, 12), (76, 17), (50, 19), (26, 26)], tension: 0.7), crust.pale)
                for x in [22, 78] as [CGFloat] { let s: CGFloat = x < 50 ? -1 : 1; shape(blob([(x - s * 7, 23), (x, 20), (x + s * 7, 38), (x + s * 8, 51), (x, 44)], tension: 0.6), Hue.cream, shade: 0, line: 0.7) }
                for (x, y) in [(40, 18), (60, 17), (36, 30), (66, 30), (90, 42), (9, 42), (50, 14)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.2, 1.4), Hue.cream) }
            }
            shape(oval(50, 39, 11.5, 11.5), Hue.white, shade: 0); line([(50, 48), (50, 31)], 1.1, crust.deep)
            for s in [-1, 1] as [CGFloat] { for y in [34, 39, 44] as [CGFloat] { rotated(s * -35, 50 + s * 4.4, y) { shape(oval(50 + s * 4.4, y, 3.2, 1.8), crust.main, shade: 0, line: 0.4) } } }
            if !rests { for (x, t) in [(6, oak.pale), (17, Hue.slate.light), (28, red.pale)] as [(CGFloat, Tone)] { sparrow(x, 94, t) } }
        }
    }
}
