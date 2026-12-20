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
            func cloud(_ list: [(CGFloat, CGFloat, CGFloat)]) -> CGPath { list.dropFirst().reduce(oval(list[0].0, list[0].1, list[0].2, list[0].2)) { $0.union(oval($1.0, $1.1, $1.2, $1.2)) } }
            moved(12, 22, scale: 0.76) {
                for l in [[(16, 60), (7, 54), (9, 43)], [(40, 40), (36, 28), (25, 27)], [(64, 40), (71, 29), (82, 32)], [(84, 64), (94, 60), (95, 50)]] as [[(CGFloat, CGFloat)]] { line(l, 1) }
                shape(cloud([(36, 62, 20), (60, 62, 20), (48, 50, 15), (20, 66, 12), (30, 48, 11), (64, 48, 12), (78, 60, 11), (80, 72, 10), (34, 78, 12), (52, 80, 12), (68, 78, 12)]), p.main, shade: 0.08) {
                    paint(cloud([(30, 48, 9), (40, 43, 8), (50, 41, 8), (22, 56, 7), (34, 54, 7), (46, 50, 6)]), Hue.cream)
                    paint(cloud([(70, 80, 9), (80, 73, 8), (58, 84, 8), (70, 70, 6)]), Hue.cream)
                    for (x, y, t) in [(32, 52, Hue.straw.deep), (50, 60, p.deep), (70, 56, p.deep), (34, 70, p.deep), (72, 78, Hue.straw.deep), (54, 74, p.deep)] as [(CGFloat, CGFloat, Tone)] { line([(x - 8, y + 2), (x - 4, y - 6), (x + 4, y - 5), (x + 5, y + 2), (x, y + 4)], 1, t) }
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
        default:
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
        }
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
