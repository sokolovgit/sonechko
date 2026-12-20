import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Cloth: soft and wide, with a pinked, stitched or fringed edge

    func clothItem(_ tier: Int) {
        let p = PaintBox.cloth
        switch tier {
        case 1:
            line([(58, 62), (78, 78), (91, 68), (82, 54), (94, 40)], 1.1, Hue.brass)
            shape(wavy(46, 60, 32, 31, 13), p.main, shade: 0.1)
            shape(oval(46, 59, 21.5, 20.5), Hue.white, shade: 0.08, line: 0.6)
            for (x, y) in [(39, 52), (53, 52), (39, 66), (53, 66)] as [(CGFloat, CGFloat)] { dot(x, y, 3) }
            line([(39, 52), (53, 66)], 1.5, Hue.brass)
            line([(53, 52), (39, 66)], 1.5, Hue.brass)
        case 2:
            line([(60, 66), (78, 76), (86, 56), (80, 38), (79, 18)], 1, p.deep)
            shape(blob([(30, 26), (59, 26), (63, 52), (59, 80), (30, 80), (26, 52)], tension: 0.5), p.main) {
                for y in stride(from: CGFloat(26), through: 90, by: 6) { line([(22, y + 3), (67, y - 3)], 0.6, p.deep) }
            }
            for y in [21, 85] as [CGFloat] { shape(box(20, y - 6, 49, 12, 5), Hue.cream, shade: 0.16) }
            line([(78, 91), (81, 10)], 1.5, Hue.slate)
            outline(oval(80.6, 16, 1.8, 4), 0.7)
        case 3:
            line([(22, 72), (14, 80), (20, 88), (12, 94)], 0.9, p.deep)
            rotated(-10, 50, 50) {
                cloth(pinked([(10, 26), (86, 22), (88, 66), (26, 84)], 10), Fabric(p.main, .flowers), scale: 1.5)
                shape(blob([(93, 44), (93, 73), (48, 83), (64, 62)], tension: 0.4), Hue.white, shade: 0.06)
            }
            line([(26, 60), (45, 42)], 1.1, Hue.slate)
            shape(oval(46.5, 40.5, 4.2, 4.2), Hue.brass, shade: 0, line: 0.8)
        case 4:
            let pile = [Fabric(p.deep, .dots), Fabric(Hue.white, .plain), Fabric(p.main, .gingham), Fabric(Hue.straw, .plain), Fabric(Hue.white, .stripes, accent: p.main)]
            for (i, f) in pile.enumerated() {
                let y = 79 - CGFloat(i) * 12.5, x = [22, 25, 20, 24, 23][i] as CGFloat
                cloth(blob([(x + 4, y), (73, y - 1), (78, y + 6), (74, y + 12.5), (x + 5, y + 12.5), (x - 1, y + 6)], tension: 0.45), f, scale: 0.95)
                line([(78, y + 5.5), (58, y + 6.5), (x + 10, y + 6)], 0.55)
            }
            cloth(blob([(23, 25), (40, 21), (75, 23), (81, 28), (73, 43), (64, 66), (55, 46), (44, 33), (24, 32)], tension: 0.4), Fabric(p.main, .flowers), scale: 1.1)
            line([(26, 20), (42, 15), (60, 12)], 0.9, PaintBox.green.deep)
            for k in 0..<5 { let x = 41 + CGFloat(k) * 5.2, y = 15 - CGFloat(k) * 0.9; for s in [-1, 1] as [CGFloat] { shape(oval(x, y + s * 2.6, 3.1, 2.6), PaintBox.bloom.main, shade: 0, line: 0.5) } }
        case 5:
            for (x, a) in [(14, 36), (86, -36)] as [(CGFloat, CGFloat)] { tassel(x, 86, a) }
            let pillow = blob([(11, 34), (29, 36), (41, 40), (50, 48), (59, 40), (71, 36), (89, 34), (86, 61), (88, 88), (50, 85), (12, 88), (14, 61)], tension: 0.7)
            shape(pillow, p.main) {
                paint(box(0, 52, 100, 25, 0), Hue.white)
                for y in [52, 77] as [CGFloat] { line([(0, y), (100, y)], 0.6, p.deep) }
                for i in 0..<7 { let x = 10 + CGFloat(i) * 13.4; for (k, t) in [(1, p.deep), (0.45, Hue.white)] as [(CGFloat, Tone)] { paint(poly([(x, 64.5 - 10 * k), (x + 6.6 * k, 64.5), (x, 64.5 + 10 * k), (x - 6.6 * k, 64.5)]), t) } }
            }
            for l in [[(50, 47), (49.4, 50), (50, 53)], [(44, 44), (39, 49)], [(56, 44), (61, 49)]] as [[(CGFloat, CGFloat)]] { line(l, 0.8) }
        case 6:
            line([(4, 9), (50, 14), (96, 7)], 1.2, Hue.bark)
            for i in 0..<11 { let x = 21 + CGFloat(i) * 6, y = 83 + sin(CGFloat(i)) * 1.5; line([(x, y - 2), (x + 1, y + 12)], 1.1, Hue.straw.shade) }
            shape(blob([(20, 11), (50, 14), (80, 9), (80, 40), (84, 84), (66, 87), (48, 82), (30, 87), (17, 84), (21, 44)], tension: 0.5), p.main, shade: 0.1) {
                for k in 0..<3 { let x = 26 + CGFloat(k) * 18; paint(box(x, 4, 10, 90, 0), Hue.white.alpha(0.9)) }
                for y in [24, 44, 64] as [CGFloat] { paint(blob([(0, y + 3), (50, y + 4), (100, y), (100, y + 8), (50, y + 12), (0, y + 11)], tension: 0.5), Hue.white.alpha(0.6)); line([(0, y + 7), (50, y + 8), (100, y + 4)], 1.1, PaintBox.toy.main) }
            }
            for x in [25, 75] as [CGFloat] { shape(box(x - 2.5, 3, 5, 15, 2), Hue.cream, shade: 0.2, line: 0.8) }
        case 7:
            func at(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { let w = 31 + v * 10; return (50 - w + u * w * 2, 46 + v * 42) }
            for i in 0..<9 { let v = (CGFloat(i) + 0.5) / 9; for s in [0, 1] as [CGFloat] { let e = at(s, v); line([e, (e.0 + (s * 2 - 1) * 7, e.1 + 1.5)], 1, Hue.straw.shade) } }
            shape(poly([at(0, 0), at(1, 0), at(1, 1), at(0, 1)]), p.main, shade: 0.06) {
                for s in [0, 1] as [CGFloat] {
                    let a = abs(s - 0.16), b = abs(s - 0.02)
                    paint(poly([at(a, 0), at(b, 0), at(b, 1), at(a, 1)]), Hue.white)
                    paint(poly((0...6).map { at(abs(s - ($0.isMultiple(of: 2) ? 0.035 : 0.115)), CGFloat($0) / 6) } + (0...6).reversed().map { at(abs(s - ($0.isMultiple(of: 2) ? 0.07 : 0.15)), CGFloat($0) / 6) }), p.deep)
                }
            }
            for (u, r) in [(0.28, 0.1), (0.5, 0.17), (0.72, 0.1)] as [(CGFloat, CGFloat)] {
                for (k, t) in [(1, Hue.white), (0.66, p.deep), (0.34, Hue.brass)] as [(CGFloat, Tone)] { shape(poly([at(u, 0.5 - r * 2.3 * k), at(u + r * k, 0.5), at(u, 0.5 + r * 2.3 * k), at(u - r * k, 0.5)]), t, shade: 0, line: k == 1 ? 0.7 : 0) }
            }
        default:
            let quilt = blob([(10, 12), (30, 9), (50, 11), (70, 9), (90, 12), (92, 32), (90, 52), (92, 72), (90, 92), (70, 94), (50, 92), (30, 94), (10, 92), (8, 72), (10, 52), (8, 32)], tension: 0.9)
            shape(quilt, p.main, shade: 0) {
                let f: [Fabric] = [Fabric(p.main, .flowers), Fabric(Hue.white, .dots, accent: p.main), Fabric(p.deep, .dots), Fabric(Hue.straw, .plain), Fabric(p.main, .gingham), Fabric(Hue.silver, .plain), Fabric(Hue.white, .plain)]
                for (i, k) in [3, 0, 6, 2, 1, 4, 5, 0, 0, 6, 0, 3, 5, 2, 1, 4].enumerated() {
                    let x = 14.5 + CGFloat(i % 4) * 18, y = 16 + CGFloat(i / 4) * 18
                    cloth(box(x, y, 18, 18, 0), f[k], scale: 0.8, shade: 0, line: 0.5)
                    switch i {
                    case 0: star(x + 9, y + 9, 6.5, Hue.white, line: 0.5)
                    case 2, 12: shape(heart(x + 9, y + 9, 6), p.deep, shade: 0, line: 0.5)
                    case 6: shape(blob([(x + 12, y + 3), (x + 4.5, y + 6), (x + 5, y + 13), (x + 13, y + 15), (x + 8.5, y + 9)], tension: 0.8), Hue.white, shade: 0, line: 0.5)
                    case 9: shape(poly([(x + 4, y + 15), (x + 4, y + 8), (x + 9, y + 3), (x + 14, y + 8), (x + 14, y + 15)]), Hue.brass, shade: 0, line: 0.5)
                    case 11: leafAt(x + 4, y + 13, -42, 13, PaintBox.green.main)
                    default: break
                    }
                }
            }
            shadow(quilt, Hue.white, 0.08)
            outline(quilt)
        }
    }

    /// A round shape with a scalloped edge.
    func wavy(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ n: Int, dip: CGFloat = 0.92) -> CGPath {
        blob((0..<2 * n).map { i in
            let a = CGFloat(i) * .pi / CGFloat(n), k = i.isMultiple(of: 2) ? 1 : dip
            return (x + cos(a) * rx * k, y + sin(a) * ry * k)
        }, tension: 1)
    }

    func heart(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
        blob([(x, y + r), (x - r, y - r * 0.1), (x - r * 0.6, y - r * 0.85), (x, y - r * 0.4), (x + r * 0.6, y - r * 0.85), (x + r, y - r * 0.1)], tension: 0.7)
    }

    /// Cut with pinking shears along every side, `n` teeth each.
    private func pinked(_ corners: [(CGFloat, CGFloat)], _ n: Int) -> CGPath {
        poly(corners.indices.flatMap { side in
            let a = corners[side], b = corners[(side + 1) % corners.count], long = hypot(b.0 - a.0, b.1 - a.1)
            return (0..<2 * n).map { i in
                let t = CGFloat(i) / CGFloat(2 * n), out: CGFloat = i.isMultiple(of: 2) ? 0 : 3.8 / long
                return (a.0 + (b.0 - a.0) * t + (b.1 - a.1) * out, a.1 + (b.1 - a.1) * t - (b.0 - a.0) * out)
            }
        })
    }

    private func tassel(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat) {
        rotated(angle, x, y) {
            shape(blob([(x - 2.5, y - 2), (x + 2.5, y - 2), (x + 5, y + 11), (x - 5, y + 11)], tension: 0.2), Hue.straw, shade: 0.1, line: 0.8)
            for d in [-1.6, 1.6] as [CGFloat] { line([(x + d * 0.6, y + 3), (x + d, y + 11)], 0.45) }
        }
    }
}
