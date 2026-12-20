import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Green things: a crown of leaves on a plain clay pot

    func greenItem(_ tier: Int) {
        let p = PaintBox.green, clay: Tone = 0xD9B08C
        /// An arching frond with rounded leaflets, drawn as one shape so that the ink doesn't swallow it.
        func frond(_ x: CGFloat, _ y: CGFloat, _ reach: CGFloat, _ lift: CGFloat, _ drop: CGFloat, _ t: Tone) {
            func at(_ k: CGFloat) -> (CGFloat, CGFloat) { (x + reach * k, y - lift * sin(k * 2.4) + drop * k * k) }
            let spine = (0...8).map { at(CGFloat($0) / 8) }
            var leaf = blob(spine, closed: false).copy(strokingWithWidth: 3, lineCap: .round, lineJoin: .round, miterLimit: 2).normalized(using: .winding)
            for i in 2...8 {
                let k = CGFloat(i) / 8, a = at(k - 0.02), b = at(k + 0.02), turn = atan2(b.1 - a.1, b.0 - a.0), size = 8.6 * (1.25 - k * 0.75)
                for s in [-1, 1] as [CGFloat] {
                    let way = turn + s * 1.05
                    var place = CGAffineTransform(translationX: a.0 + cos(way) * size * 0.75, y: a.1 + sin(way) * size * 0.75).rotated(by: way)
                    leaf = leaf.union(CGPath(ellipseIn: CGRect(x: -size, y: -size * 0.42, width: size * 2, height: size * 0.84), transform: &place))
                }
            }
            shape(leaf, t, shade: 0, line: 0.75)
            line(spine, 0.6, t.deep)
        }

        switch tier {
        case 1:
            tube([(52, 46), (49, 32), (56, 20)], 5.5, p.main, line: 0.9)
            leafAt(56, 22, -30, 30, p.main)
            leafAt(54, 26, 208, 24, p.deep)
            shape(blob([(48, 42), (68, 48), (76, 66), (66, 84), (46, 90), (28, 80), (24, 62), (34, 47)]), p.main)
            shape(blob([(30, 52), (38, 60), (38, 70), (50, 78), (64, 86), (46, 91), (28, 81), (23, 64)], tension: 0.5), Hue.straw, shade: 0.14) { line([(30, 66), (36, 78), (48, 86)], 0.7, Hue.straw.deep) }
        case 2:
            shape(blob([(20, 88), (34, 76), (50, 73), (66, 76), (80, 88), (50, 93)]), Hue.walnut, shade: 0.1)
            for (x, y) in [(36, 84), (62, 86), (50, 80)] as [(CGFloat, CGFloat)] { dot(x, y, 1.6, Hue.bark) }
            tube([(50, 78), (48, 62), (50, 48)], 5, p.deep, line: 0.9)
            leafAt(50, 50, -32, 44, p.main)
            leafAt(50, 50, 206, 40, p.main)
            paint(oval(72, 34, 4, 2.2), p.pale)
            shape(blob([(27, 33), (31, 39), (27, 42), (23, 39)], tension: 0.7), PaintBox.clay.pale, shade: 0, line: 0.7)
        case 3:
            tube([(51, 70), (55, 46), (64, 20)], 3.6, p.deep, line: 0.7)
            leafAt(52, 58, 190, 30, p.main); leafAt(52, 56, -10, 32, p.main)
            leafAt(56, 42, 202, 27, p.pale); leafAt(56, 40, -20, 29, p.main)
            leafAt(62, 26, 214, 23, p.main); leafAt(63, 23, -42, 25, p.main)
            tube([(31, 72), (31, 11)], 4.6, Hue.straw, line: 0.8)
            line([(31, 37), (44, 41), (57, 36)], 1.8, PaintBox.toy.main)
            for s in [-1, 1] as [CGFloat] { shape(blob([(31, 37), (31 + s * 9, 31), (31 + s * 10, 41)], tension: 0.9), PaintBox.toy.main, shade: 0, line: 0.7) }
            pot(48, 92, 38, 25, clay)
        case 4:
            shape(wavy(50, 51, 45, 21, 13, dip: 0.82), p.main) {
                for (x, y, a) in [(18, 46, 30), (32, 36, -20), (48, 30, 20), (66, 36, -30), (27, 58, -10), (44, 48, 10), (62, 56, 40), (82, 50, 100)] as [(CGFloat, CGFloat, CGFloat)] { rotated(a, x, y) { paint(oval(x, y, 7.5, 4.6), p.deep); line([(x - 6, y), (x + 6, y)], 0.5, p.pale) } }
            }
            leafAt(20, 36, 215, 13, p.main); leafAt(56, 33, -55, 14, p.main)
            shape(blob([(14, 72), (86, 72), (79, 92), (21, 92)], tension: 0.2), clay)
            shape(box(9, 65, 82, 10, 4), Hue.cream)
            line((0...10).map { (19 + CGFloat($0) * 6.2, $0.isMultiple(of: 2) ? 86 : 80) }, 1.8, Hue.white, smooth: false)
            line([(72, 70), (79, 44)], 1.4, Hue.bark)
            rotated(10, 80, 40) { shape(box(68, 32, 25, 14, 2), Hue.straw, shade: 0.08, line: 0.8); line([(72, 37), (89, 37)], 0.6); line([(72, 41), (83, 41)], 0.6) }
        case 5:
            for (reach, lift, drop, t) in [(-27, 58, 12, p.deep), (30, 54, 14, p.deep), (6, 55, -4, p.deep), (-40, 46, 32, p.main), (40, 44, 34, p.main), (-38, 22, 30, p.pale), (39, 22, 32, p.pale)] as [(CGFloat, CGFloat, CGFloat, Tone)] { frond(50, 68, reach, lift, drop, t) }
            pot(50, 93, 36, 30, clay)
        case 6:
            for s in [-1, 1] as [CGFloat] { line([(50, 7), (50 + s * 23, 42)], 1.1, Hue.straw.deep) }
            shape(oval(50, 7, 3.4, 3.4), Hue.brass, shade: 0, line: 0.8)
            for (x, y) in [(34, 36), (48, 30), (62, 32)] as [(CGFloat, CGFloat)] { leafAt(x, y + 8, -110 + (x - 34) * 1.5, 24, p.main) }
            for (x, long, way) in [(32, 34, -1), (43, 46, 1), (57, 38, -1), (69, 46, 1)] as [(CGFloat, CGFloat, CGFloat)] {
                line([(x, 46), (x + way * 5, 46 + long * 0.5), (x - way * 2, 46 + long * 0.9)], 1.1, p.deep)
            }
            shape(blob([(25, 40), (75, 40), (69, 55), (50, 60), (31, 55)], tension: 0.35), clay) { line([(20, 47), (80, 47)], 1.6, Hue.cream) }
            for (x, long, way) in [(32, 34, -1), (43, 46, 1), (57, 38, -1), (69, 46, 1)] as [(CGFloat, CGFloat, CGFloat)] {
                for (i, d) in stride(from: CGFloat(16), through: long, by: 11).enumerated() {
                    let px = x + way * 5 * sin(d / long * 3), side: CGFloat = i.isMultiple(of: 2) ? 1 : -1
                    shape(heart(px + side * 4, 46 + d, 6.4), i.isMultiple(of: 3) ? p.pale : p.main, shade: 0.12, line: 0.8)
                }
            }
        case 7:
            shape(blob([(14, 88), (50, 80), (86, 88), (50, 94)]), Hue.walnut, shade: 0)
            bush(50, 52, 1.06, p.main) {
                for (x, y) in [(27, 46), (43, 32), (62, 34), (77, 50), (52, 54), (35, 66), (68, 68), (20, 62)] as [(CGFloat, CGFloat)] {
                    shape(oval(x, y, 5.6, 5.6), PaintBox.berry.main, shade: 0.2, line: 0.75)
                    dot(x - 1.6, y - 1.8, 1.3, PaintBox.berry.pale.light)
                }
            }
        default:
            line([(50, 72), (48, 60), (51, 46)], 3.6, Hue.bark)
            shape(wavy(50, 30, 34, 26, 9, dip: 0.88), p.main) { for (x, y) in [(34, 20), (56, 14), (70, 30), (30, 38), (50, 30)] as [(CGFloat, CGFloat)] { line([(x - 5, y + 2), (x, y - 2), (x + 5, y + 2)], 0.7, p.deep) } }
            for (x, y, a) in [(30, 44, 12), (54, 38, -8), (72, 46, 14)] as [(CGFloat, CGFloat, CGFloat)] {
                rotated(a, x, y) { shape(blob([(x, y - 10), (x + 7, y - 4), (x + 7, y + 5), (x, y + 11), (x - 7, y + 5), (x - 7, y - 4)]), 0xF8DC7C, shade: 0.16, line: 0.9); leafAt(x, y - 9, -20, 11, p.deep) }
            }
            pot(50, 94, 46, 28, clay)
        }
    }
}
