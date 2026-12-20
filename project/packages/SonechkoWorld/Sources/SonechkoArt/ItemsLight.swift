import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Light: tall and narrow, always lit

    func lightItem(_ tier: Int) {
        let p = PaintBox.light
        /// A bell of cloth with a scalloped hem.
        func shade(_ x: CGFloat, _ y: CGFloat, top: CGFloat, hem: CGFloat, high: CGFloat, waves n: Int) {
            let edge = (0...2 * n).map { i -> (CGFloat, CGFloat) in (x + hem - CGFloat(i) * hem / CGFloat(n), y + high + (i.isMultiple(of: 2) ? 0 : 5)) }
            shape(blob([(x - top, y), (x + top, y)] + edge, tension: 0.4), p.main, shade: 0.1) {
                for k in [-0.5, 0, 0.5] as [CGFloat] { line([(x + k * top * 1.2, y), (x + k * hem * 1.1, y + high + 4)], 0.6, p.deep) }
            }
        }

        switch tier {
        case 1:
            glow(48, 58, 48, Hue.sunshine, 0.45)
            shape(blob([(46, 10), (56, 34), (68, 58), (63, 80), (46, 88), (29, 80), (24, 58), (36, 34)], tension: 0.5), p.main, shade: 0.12)
            paint(blob([(34, 56), (40, 44), (41, 60), (38, 74), (32, 68)], tension: 0.8), Hue.white)
            shape(blob([(80, 34), (86, 48), (80, 56), (74, 48)], tension: 0.55), p.deep, shade: 0, line: 0.9)
            shape(blob([(84, 66), (88, 74), (84, 80), (80, 74)], tension: 0.55), Hue.white, shade: 0, line: 0.8)
        case 2:
            shape(oval(50, 86, 34, 8), PaintBox.clay.main, shade: 0.12)
            shape(oval(50, 84.5, 27, 5), Hue.white, shade: 0, line: 0.5)
            let wax = blob([(33, 44), (50, 41), (67, 44), (68, 82), (50, 86), (32, 82)], tension: 0.3)
            shape(wax, Hue.white) { wash(box(28, 38, 44, 34, 0), p.main, p.main.alpha(0)); paint(box(28, 38, 44, 16, 0), p.main) }
            shape(blob([(31, 44), (40, 39), (60, 39), (69, 44), (69, 56), (65, 62), (61, 54), (54, 53), (51, 70), (46, 70), (43, 53), (37, 52), (34, 60), (31, 56)], tension: 0.7), p.main, shade: 0)
            line([(50, 40), (50, 33)], 0.9)
            flame(50, 23, 1.15)
        case 3:
            outline(blob([(26, 34), (30, 12), (50, 4), (70, 12), (74, 34)], closed: false), 1.4, Hue.slate)
            shape(blob([(28, 36), (72, 36), (79, 50), (78, 88), (22, 88), (21, 50)], tension: 0.4), p.pale, shade: 0.06) { paint(oval(48, 61, 27, 29), p.main) }
            shape(box(34, 64, 28, 21, 3), Hue.white, shade: 0.14, line: 0.9)
            flame(48, 53, 0.9)
            line([(28, 50), (27, 74)], 1.8, Hue.white)
            shape(box(23, 29, 54, 10, 4), Hue.silver)
            line([(68, 38), (74, 46)], 0.8)
            rotated(-18, 76, 54) { shape(heart(76, 54, 9), Hue.white, shade: 0.08, line: 0.9); dot(76, 53.5, 3.6, PaintBox.berry.main) }
        case 4:
            handle(82, 76, 9, 9, 4.6, p.deep)
            shape(blob([(8, 76), (42, 71), (76, 76), (68, 89), (42, 92), (16, 89)], tension: 0.6), p.main)
            shape(oval(42, 76, 33, 7), Hue.white, shade: 0)
            shape(blob([(33, 74), (31, 62), (53, 62), (51, 74)], tension: 0.3), p.main)
            shape(box(34, 28, 16, 38, 3), Hue.white)
            shape(blob([(33, 30), (42, 26), (51, 30), (51, 40), (48, 44), (45, 36), (40, 35), (38, 50), (34, 48)], tension: 0.7), p.pale, shade: 0, line: 0.7)
            flame(42, 14)
        case 5:
            glow(50, 50, 50, Hue.sunshine, 0.55)
            line([(50, 2), (50, 12)], 1)
            shape(blob([(50, 14), (76, 20), (90, 47), (76, 74), (50, 80), (24, 74), (10, 47), (24, 20)]), p.main, shade: 0.1) {
                for y in [23, 45, 67] as [CGFloat] { paint(blob([(0, y - 5), (50, y), (100, y - 5), (100, y + 2), (50, y + 7), (0, y + 2)]), Hue.white) }
                for rx in [13, 27] as [CGFloat] { outline(oval(50, 47, rx, 33), 0.6, p.deep.shade) }
            }
            shape(box(35, 9, 30, 8, 3), PaintBox.clay.deep); shape(box(35, 77, 30, 8, 3), PaintBox.clay.deep)
            for x in [45, 50, 55] as [CGFloat] { line([(x, 85), (x + 0.5, 95)], 1.2, PaintBox.clay.deep) }
            for s in [-1, 1] as [CGFloat] { rotated(24, 87, 14) { shape(blob([(87, 14), (87 + s * 9, 7), (87 + s * 10, 15), (87 + s * 5, 20)], tension: 0.7), Hue.white, shade: 0, line: 0.8) } }
            line([(89, 9), (85, 20)], 1.6)
        case 6:
            glow(50, 34, 46, Hue.sunshine, 0.5)
            shape(box(34, 84, 32, 8, 3), Hue.bark)
            shape(blob([(43, 52), (57, 52), (66, 69), (59, 85), (41, 85), (34, 69)]), PaintBox.wool.main) {
                for (x, y) in [(42, 66), (52, 72), (60, 64), (48, 81)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.6, 2.6), Hue.white) }
            }
            line([(50, 52), (50, 44)], 1.6, Hue.brass)
            shade(50, 10, top: 17, hem: 36, high: 34, waves: 6)
        case 7:
            paint(poly([(48, 42), (88, 42), (98, 90), (38, 90)]), p.pale.alpha(0.34))
            shape(oval(24, 89, 14, 4.4), PaintBox.wood.deep)
            tube([(24, 87), (23, 50), (26, 22), (40, 8), (58, 8), (68, 18)], 4.2, PaintBox.wood.deep, line: 0.8)
            shade(68, 18, top: 10, hem: 24, high: 24, waves: 4)
            shape(oval(68, 49, 6.5, 5), Hue.white, shade: 0, line: 0.7)
            line([(86, 44), (87, 56)], 0.7); dot(87, 58, 2.2, Hue.brass)
        default:
            glow(50, 48, 50, Hue.sunshine, 0.5)
            line([(50, 3), (50, 24)], 1.6, Hue.brass.shade)
            for s in [-1, 1] as [CGFloat] {
                tube([(50, 68), (50 + s * 20, 76), (50 + s * 36, 58)], 5, Hue.white, line: 0.8)
                tube([(50, 60), (50 + s * 10, 64), (50 + s * 18, 46)], 5, Hue.white, line: 0.8)
            }
            tube([(50, 28), (50, 72)], 10, Hue.white)
            for (x, y, k) in [(32, 24, 1), (68, 24, 1), (50, 12, 1), (14, 36, 1.1), (86, 36, 1.1)] as [(CGFloat, CGFloat, CGFloat)] { shade(x, y, top: 5 * k, hem: 10.5 * k, high: 17 * k, waves: 2) }
            for (x, y) in [(50, 82), (33, 80), (67, 80), (14, 68), (86, 68)] as [(CGFloat, CGFloat)] { shape(blob([(x, y - 7), (x + 6, y + 2), (x, y + 10), (x - 6, y + 2)]), PaintBox.clay.main, shade: 0.15, line: 0.7) }
        }
    }
}
