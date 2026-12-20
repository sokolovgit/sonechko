import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Wool: knitted V marks and cream cuffs

    func woolItem(_ tier: Int) {
        let p = PaintBox.wool
        func knitted(_ path: CGPath, _ t: Tone, shade: CGFloat = 0.13, _ inside: () -> Void = {}) {
            let b = path.boundingBoxOfPath
            shape(path, t, shade: shade) {
                for y in stride(from: b.minY + 5, to: b.maxY, by: 8) { for x in stride(from: b.minX + 4, to: b.maxX, by: 8) { line([(x - 2.8, y - 2.6), (x, y + 1.8), (x + 2.8, y - 2.6)], 0.65, t.deep.alpha(0.6)) } }
                inside()
            }
        }
        func cuff(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            shape(box(x, y, w, h, 4), Hue.cream, shade: 0.12) { for k in stride(from: x + 3.5, to: x + w, by: 4) { line([(k, y + 1.5), (k, y + h - 1.5)], 0.6, Hue.straw.deep.alpha(0.7)) } }
        }
        func fringe(_ xs: StrideTo<CGFloat>, _ y: CGFloat, _ t: Tone) { for x in xs { line([(x, y), (x - 0.6, y + 9)], 1.2, t) } }

        switch tier {
        case 1:
            let wisp: [(CGFloat, CGFloat)] = [(66, 74), (78, 84), (88, 81), (84, 73), (78, 80), (85, 91), (96, 92)]
            line(wisp, 3.8); line(wisp, 1.9, p.pale)
            let curls: [(CGFloat, CGFloat, CGFloat)] = [(45, 22, 15), (65, 27, 13.5), (75, 44, 14.5), (71, 63, 13.5), (55, 74, 15), (35, 73, 13.5), (21, 60, 14), (18, 42, 13), (27, 27, 13)]
            let lump = curls.reduce(oval(46, 49, 27, 25)) { $0.union(oval($1.0, $1.1, $1.2, $1.2)) }
            shape(lump, p.pale, shade: 0.07) {
                for (x, y, r) in curls.dropFirst(2).prefix(5) { paint(oval(x + 3, y + 4, r * 0.9, r * 0.8), p.main.alpha(0.55)) }
                paint(wavy(40, 42, 20, 18, 9, dip: 0.86), p.pale.mixed(Hue.cream, 0.75))
                // Every lock rolls up on itself.
                for (i, (x, y, r)) in (curls + [(45, 49, 13)]).enumerated() {
                    let way: CGFloat = i.isMultiple(of: 2) ? 1 : -1, from = atan2(y - 49, x - 46) + .pi
                    let roll = (0...12).map { k -> (CGFloat, CGFloat) in let t = CGFloat(k) / 12, a = from + way * t * 7.4, q = r * (0.92 - t * 0.78); return (x + cos(a) * q, y + sin(a) * q) }
                    line(roll, 0.95, p.deep)
                }
            }
        case 2:
            for (a, b) in [((16, 22), (70, 84)), ((84, 18), (26, 80))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { tube([a, b], 3.6, Hue.straw, line: 0.8); shape(oval(a.0, a.1, 4.6, 4.6), PaintBox.toy.main, shade: 0, line: 0.8) }
            line([(62, 84), (76, 93), (88, 88), (84, 78), (95, 74)], 1.7, p.deep)
            yarnBall(50, 58, 32, p.main)
        case 3:
            for (x, f) in [(26, false), (74, true)] as [(CGFloat, Bool)] {
                moved(x, 66, scale: 0.92, flip: f) {
                    knitted(blob([(-8, -14), (17, -14), (17, 6), (15, 26), (-16, 27), (-25, 19), (-21, 9), (-9, 5)], tension: 0.5), p.main) { paint(box(-30, 20, 60, 12, 0), Hue.brass) }
                    cuff(-12, -25, 33, 13)
                    for s in [-1, 1] as [CGFloat] { shape(blob([(4, -2), (4 + s * 9, -8), (4 + s * 10, 2)], tension: 0.9), Hue.cream, shade: 0, line: 0.8) }
                }
            }
        case 4:
            line([(32, 20), (42, 7), (58, 7), (68, 20)], 1.8, PaintBox.toy.main)
            for x in [30, 70] as [CGFloat] {
                moved(x, 58, flip: x > 50) {
                    rotated(7, 0, 0) {
                        shape(blob([(9, -6), (20, -2), (20, 12), (10, 16)]), p.main, shade: 0.14)
                        knitted(blob([(-13, -20), (13, -20), (16, 12), (9, 34), (-9, 34), (-16, 12)], tension: 0.5), p.main)
                        shape(heart(0, 8, 9), PaintBox.toy.main, shade: 0, line: 0.7)
                        cuff(-15, -37, 30, 20)
                    }
                }
            }
        case 5:
            /// A striped end with its fringe, which points the way it lies.
            func end(_ pts: [(CGFloat, CGFloat)], _ tip: (CGFloat, CGFloat)) {
                let spine = blob(pts, closed: false), last = pts[pts.count - 1]
                func wide(_ p: CGPath, _ w: CGFloat) -> CGPath { p.copy(strokingWithWidth: w, lineCap: .butt, lineJoin: .round, miterLimit: 2) }
                for k in -2...2 { let d = CGFloat(k) * 3.4; line([(last.0 - tip.1 * d, last.1 + tip.0 * d), (last.0 - tip.1 * d * 1.2 + tip.0 * 9, last.1 + tip.0 * d * 1.2 + tip.1 * 9)], 1.3, Hue.straw.shade) }
                knitted(wide(spine, 18).normalized(using: .winding), p.main, shade: 0.08) { paint(wide(spine.copy(dashingWithPhase: 3, lengths: [5.5, 10]), 20), Hue.cream) }
            }
            shape(oval(41, 26, 35, 17), p.deep, shade: 0)
            end([(42, 48), (35, 62), (27, 76)], (-0.5, 0.86))
            end([(52, 48), (52, 66), (60, 81), (76, 83), (86, 72), (84, 56)], (-0.2, -0.98))
            knitted(blob([(5, 21), (7, 38), (23, 51), (57, 51), (76, 39), (77, 21), (64, 33), (41, 37), (18, 33)], tension: 0.7), p.main) { for (a, b) in [((16, 28), (9, 46)), ((31, 32), (27, 56)), ((73, 24), (81, 40))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { line([a, b], 4.4, Hue.cream) } }
            shape(blob([(41, 37), (59, 36), (63, 49), (57, 57), (42, 56), (37, 47)], tension: 0.6), p.pale, shade: 0.14)
        case 6:
            for s in [-1, 1] as [CGFloat] {
                knitted(blob([(50 + s * 14, 26), (50 + s * 24, 27), (50 + s * 44, 54), (50 + s * 34, 63), (50 + s * 20, 48)], tension: 0.35), p.main)
                rotated(s * -38, 50 + s * 38, 59) { cuff(50 + s * 38 - 8.5, 53, 17, 11) }
            }
            knitted(blob([(35, 24), (65, 24), (74, 33), (76, 82), (24, 82), (26, 33)], tension: 0.35), p.main) {
                paint(box(20, 38, 60, 24, 0), Hue.cream)
                for y in [41, 59] as [CGFloat] { for x in stride(from: CGFloat(29), to: 76, by: 7) { dot(x, y, 1.5, p.deep) } }
                for k in 0..<5 { let x = 28 + CGFloat(k) * 11; paint(k == 2 ? heart(x, 50, 6) : poly([(x - 4.6, 50), (x, 44), (x + 4.6, 50), (x, 56)]), k == 2 ? PaintBox.toy.main : p.main) }
            }
            cuff(24, 78, 52, 11); cuff(36, 15, 28, 12)
        case 7:
            func pompoms(_ from: CGFloat, _ to: CGFloat, _ y: CGFloat) {
                for k in 0..<5 { let x = from + (to - from) * CGFloat(k) / 4; line([(x, y - 4), (x, y + 4)], 1.1, p.deep); shape(oval(x, y + 6, 4.6, 4.6), PaintBox.toy.main, shade: 0.1, line: 0.8) }
            }
            pompoms(35, 83, 83)
            knitted(blob([(30, 12), (78, 12), (88, 22), (89, 84), (59, 81), (29, 84)], tension: 0.3), p.deep)
            pompoms(18, 69, 65)
            knitted(blob([(12, 22), (20, 11), (48, 8), (80, 12), (75, 24), (76, 66), (45, 63), (11, 67)], tension: 0.35), p.main) {
                for x in [15, 37, 59] as [CGFloat] {
                    paint(box(x, 0, 13, 90, 0), Hue.cream)
                    for y in stride(from: CGFloat(4), to: 80, by: 14) { for s in [-1, 1] as [CGFloat] { line([(x + 6.5 + s * 4, y), (x + 6.5 - s * 4, y + 7), (x + 6.5 + s * 4, y + 14)], 1.3, p.main) } }
                }
                paint(blob([(0, 54), (45, 51), (90, 54), (90, 59), (45, 56), (0, 59)]), p.deep)
            }
        case 8:
            // Fat and low, with cables running down its sides and one button that holds it all together.
            let side = blob([(4, 60), (8, 44), (26, 36), (74, 36), (92, 44), (96, 60), (93, 78), (76, 90), (24, 90), (7, 78)], tension: 0.7)
            knitted(side, p.pale, shade: 0.12) {
                for k in -2...2 {
                    let d = CGFloat(k), top = 50 + d * 17, foot = 50 + d * 20.5, half: CGFloat = 5.4 - abs(d) * 0.7
                    paint(poly([(top - half, 40), (top + half, 40), (foot + half, 94), (foot - half, 94)]), Hue.cream)
                    for y in stride(from: CGFloat(52), to: 92, by: 11) { for s in [-1, 1] as [CGFloat] { let x = top + (foot - top) * (y - 40) / 54; line([(x + s * half * 0.6, y), (x, y + 5.5), (x - s * half * 0.6, y + 11)], 1.5, p.main) } }
                }
            }
            shape(oval(50, 46, 43, 16), Hue.cream, shade: 0.06) {
                for i in 0..<18 { let a = CGFloat(i) * .pi / 9 + 0.1; line([(50 + cos(a) * 9, 46 + sin(a) * 3.6), (50 + cos(a + 0.1) * 27, 46 + sin(a + 0.1) * 10), (50 + cos(a) * 43, 46 + sin(a) * 16)], 1.8, p.main) }
            }
            shape(oval(50, 45.5, 9.6, 5.4), PaintBox.toy.main); outline(oval(50, 45.2, 6.4, 3.3), 0.6, PaintBox.toy.deep); for d in [-2.4, 2.4] as [CGFloat] { paint(oval(50 + d, 45.2, 1.3, 0.9), ink) }
        case 9:
            func cable(_ x: CGFloat, _ from: CGFloat, _ to: CGFloat) {
                paint(box(x - 5.5, from - 12, 11, to - from + 24, 0), p.main)
                for y in stride(from: from, to: to, by: 10) { for s in [-1, 1] as [CGFloat] { line([(x + s * 3.4, y), (x, y + 5), (x - s * 3.4, y + 10)], 1.5, p.pale) } }
            }
            line([(50, 18), (50, 11), (56.5, 8.5), (55, 3.5), (48, 4.5)], 1.9, Hue.slate)
            tube([(27, 29), (50, 17), (73, 29)], 5.5, PaintBox.wood.pale)
            for s in [-1, 1] as [CGFloat] {
                knitted(blob([(50 + s * 22, 26), (50 + s * 32, 31), (50 + s * 41, 56), (50 + s * 43, 76), (50 + s * 31, 78), (50 + s * 27, 54)], tension: 0.35), p.deep)
                cuff(50 + s * 37 - 8, 74, 16, 10)
            }
            shape(poly([(40, 25), (60, 25), (55, 46), (50, 50), (45, 46)]), p.deep.deep, shade: 0)
            for s in [-1, 1] as [CGFloat] {
                knitted(blob([(50 + s * 10, 22), (50 + s * 24, 26), (50 + s * 27, 44), (50 + s * 28, 84), (50 + s * 1, 84), (50 + s * 1, 50)], tension: 0.2), p.deep, shade: s > 0 ? 0.14 : 0.06) { cable(50 + s * 19, 30, 88) }
                shape(blob([(50 + s * 9, 21), (50 + s * 14, 21), (50 + s * 7, 46), (50 + s * 6, 86), (50 + s * 0.4, 86), (50 + s * 0.4, 47)], tension: 0.2), Hue.cream, shade: 0, line: 0.9)
            }
            cuff(22, 82, 56, 10)
            for y in [53, 64, 75] as [CGFloat] { shape(oval(53, y, 2.8, 2.8), PaintBox.wood.main, shade: 0, line: 0.7) }
            mouse(68, 63)
            for x in [32, 68] as [CGFloat] { shape(box(x - 8, 63, 16, 15, 2.5), p.main, shade: 0.12); cuff(x - 8.5, 61, 17, 6) }
        default:
            /// The same jumper in any size, hanging from its shoulders at (x, y).
            func jumper(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, tail: Bool = false) {
                moved(x, y, scale: k) {
                    if tail { tube([(13, 29), (23, 34), (28, 26)], 5, p.main, line: 0.9) }
                    for s in [-1, 1] as [CGFloat] { shape(blob([(s * 12, 0), (s * 19, 2), (s * 28, tail ? 18 : 25), (s * 21, tail ? 22 : 30), (s * 14, 15)], tension: 0.35), p.main, shade: 0.1); shape(poly([(s * 29.5, tail ? 17 : 24), (s * 20.5, tail ? 24 : 31), (s * 23, tail ? 27 : 34), (s * 32, tail ? 20 : 27)]), Hue.cream, shade: 0, line: 0.9) }
                    shape(blob([(-13, -1), (13, -1), (18, 5), (18, 35), (-18, 35), (-18, 5)], tension: 0.3), p.main) {
                        paint(box(-20, 9, 40, 14, 0), Hue.cream); for d in [-13, 13] as [CGFloat] { paint(poly([(d - 3.6, 16), (d, 11), (d + 3.6, 16), (d, 21)]), p.main) }
                    }
                    shape(heart(0, 16.5, 5.6), PaintBox.toy.main, shade: 0, line: 0.7)
                    shape(box(-19, 32, 38, 6, 2), Hue.cream, shade: 0.1, line: 0.9); shape(box(-8, -5, 16, 7, 2.5), Hue.cream, shade: 0.1, line: 0.9)
                }
            }
            for (a, b) in [((3, 8), (97, 6)), ((3, 58), (97, 61))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { line([a, (50, (a.1 + b.1) / 2 + 3.5), b], 1.5, Hue.straw.deep) }
            jumper(30, 11, 0.86); jumper(74, 11.5, 0.72)
            jumper(28, 62, 0.64); jumper(71, 63, 0.54, tail: true)
            for (x, y) in [(19.5, 10), (40.5, 11), (65.5, 11), (82.5, 10), (20, 61), (36, 62), (65, 63), (77, 63)] as [(CGFloat, CGFloat)] { shape(box(x - 1.8, y - 5.5, 3.6, 10, 1), PaintBox.wood.pale, shade: 0, line: 0.7) }
        }
    }

    /// Looks out of something, with its paws on the edge at (x, y).
    private func mouse(_ x: CGFloat, _ y: CGFloat) {
        let fur: Tone = 0xB9AFAE
        for s in [-1, 1] as [CGFloat] { shape(oval(x + s * 6.4, y - 13.5, 4.6, 4.8), fur, shade: 0, line: 0.9); paint(oval(x + s * 6.4, y - 13, 2.6, 2.8), PaintBox.cloth.main) }
        shape(blob([(x - 8, y + 4), (x - 7.5, y - 7), (x, y - 13), (x + 7.5, y - 7), (x + 8, y + 4)], tension: 0.8), fur, shade: 0.1)
        for s in [-1, 1] as [CGFloat] { dot(x + s * 3, y - 6, 1.2) }; paint(oval(x, y - 3, 1.5, 1.1), PaintBox.party.main)
    }

    /// Wound in two directions, with a band of undyed wool across.
    func yarnBall(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        moved(x, y, scale: r / 32) {
            shape(oval(0, 0, 32, 31), t) {
                for k in -2...2 { let d = CGFloat(k) * 11; line([(-32, d - 10), (0, d + 4), (32, d - 10)], 0.8, t.deep) }
                paint(blob([(-28, 20), (-14, -2), (-4, -34), (18, -32), (8, 0), (-8, 32)], tension: 0.6), Hue.cream)
                for d in [0, 7, 14] as [CGFloat] { line([(-24 + d, 24), (-8 + d, -2), (2 + d * 0.8, -31)], 0.7, Hue.straw.deep) }
            }
        }
    }
}
