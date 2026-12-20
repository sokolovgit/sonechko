import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Baking: low and round, golden on top

    func bakeItem(_ tier: Int) {
        let p = PaintBox.bake
        func steam(_ x: CGFloat, _ y: CGFloat) { line([(x, y), (x + 4, y - 6), (x - 1, y - 12), (x + 3, y - 18)], 1, Hue.white) }
        func cherry(_ x: CGFloat, _ y: CGFloat) { shape(oval(x, y, 5.4, 5.4), PaintBox.berry.pale, shade: 0.2, line: 0.75); dot(x - 1.6, y - 1.8, 1.3, Hue.white) }
        /// Icing that runs down the side between two points.
        func icing(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ deep: CGFloat) {
            let n = Int((x1 - x0) / 7), drips = (0...n).reversed().map { i -> (CGFloat, CGFloat) in (x0 + (x1 - x0) * CGFloat(i) / CGFloat(n), y + (i.isMultiple(of: 2) ? 4 : deep * (i % 3 == 0 ? 0.7 : 1))) }
            shape(blob([(x0, y - 4), (x1, y - 4)] + drips, tension: 0.6), Hue.white, shade: 0, line: 0.8)
        }

        switch tier {
        case 1:
            shape(blob([(29, 34), (65, 34), (72, 58), (71, 88), (47, 91), (23, 88), (22, 58)], tension: 0.5), p.main) {
                for y in [43, 82] as [CGFloat] { line([(15, y), (85, y)], 0.8, p.deep) }
            }
            shape(blob([(29, 32), (31, 18), (40, 10), (50, 15), (60, 8), (67, 20), (66, 33), (48, 39)], tension: 0.8), Hue.white, shade: 0.08)
            shape(blob([(26, 32), (48, 38), (69, 32), (71, 39), (48, 46), (24, 39)], tension: 0.5), p.pale, shade: 0.1)
            shape(oval(47, 64, 15, 15), Hue.white, shade: 0, line: 0.8)
            line([(47, 75), (47, 54)], 1, p.deep); for s in [-1, 1] as [CGFloat] { for y in [57, 63, 69] as [CGFloat] { rotated(s * -35, 47 + s * 5, y) { shape(oval(47 + s * 5, y, 3.6, 2), p.main, shade: 0, line: 0.4) } } }
            for (x, y, r) in [(76, 84, 7), (84, 89, 6), (72, 91, 6)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, r, r * 0.7), Hue.white) }
        case 2:
            shape(blob([(16, 62), (20, 42), (40, 31), (64, 32), (82, 44), (84, 62), (50, 68)]), Hue.cream, shade: 0.1)
            for s in [-1, 1] as [CGFloat] { line([(50 + s * 15 - 4, 47), (50 + s * 15, 50), (50 + s * 15 + 4, 47)], 1.1); paint(oval(50 + s * 21, 54, 4, 2.4), PaintBox.cloth.deep) }
            line([(46, 54), (50, 56.5), (54, 54)], 1)
            shape(blob([(6, 60), (50, 68), (94, 60), (85, 80), (68, 91), (32, 91), (15, 80)], tension: 0.5), p.main) {
                for (y, t) in [(73, Hue.white), (81, p.deep)] as [(CGFloat, Tone)] { line([(0, y - 3), (50, y + 3), (100, y - 3)], 1.8, t) }
            }
            tube([(6, 60), (28, 66), (50, 68), (72, 66), (94, 60)], 6, p.pale)
        case 3:
            shape(oval(50, 83, 44, 10), Hue.white, shade: 0.1); outline(oval(50, 82, 34, 6.5), 0.5, PaintBox.clay.deep)
            shape(blob([(17, 68), (24, 46), (42, 34), (62, 35), (70, 40), (74, 48), (82, 50), (85, 58), (84, 72), (70, 86), (30, 86)], tension: 0.7), p.main) {
                paint(blob([(26, 56), (36, 42), (52, 40), (44, 50), (32, 62)]), p.pale)
                for (x, y) in [(46, 48), (58, 44), (54, 56), (40, 60), (66, 60)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 3, 1.9), Hue.cream) }
            }
            shape(blob([(70, 38), (75, 49), (82, 51), (87, 60), (78, 62), (69, 54), (64, 44)], tension: 0.7), Hue.cream, shade: 0, line: 0.8)
            for (x, y) in [(86, 82), (82, 77), (78, 87)] as [(CGFloat, CGFloat)] { dot(x, y, 1.7, p.deep) }
            steam(32, 30); steam(50, 28)
        case 4:
            shape(blob([(22, 50), (30, 34), (50, 30), (80, 26), (92, 34), (94, 52), (90, 74), (40, 90), (24, 86)], tension: 0.5), p.main) {
                for x in [56, 70, 84] as [CGFloat] { paint(blob([(x - 6, 52), (x - 2, 34), (x + 4, 32), (x + 1, 50)], tension: 0.8), p.pale); line([(x - 7, 52), (x - 3, 34)], 0.7, p.deep) }
            }
            func slice(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
                let s = blob([(x - 17, y + 36), (x - 18, y + 14), (x - 20, y + 5), (x - 12, y - 4), (x, y - 6), (x + 12, y - 4), (x + 20, y + 5), (x + 18, y + 14), (x + 17, y + 36)], tension: 0.4)
                shape(s, t, shade: 0)
                moved(x, y + 15.5, scale: 0.8) { paint(blob([(-17, 20.5), (-18, -1.5), (-19, -10), (-12, -19), (0, -21), (12, -19), (19, -10), (18, -1.5), (17, 20.5)], tension: 0.4), Hue.cream); for (a, b) in [(-7, -8), (6, -12), (2, 2), (-8, 10), (10, 8)] as [(CGFloat, CGFloat)] { paint(oval(a, b, 1.9, 1.4), Hue.straw) } }
            }
            slice(38, 50, p.main)
            rotated(-14, 27, 70) { slice(25, 54, p.deep) }
        case 5:
            shape(poly([(16, 66), (84, 66), (90, 94), (10, 94)]), Hue.white, shade: 0.05) {
                for y in [86, 91] as [CGFloat] { line([(0, y), (100, y)], 1, PaintBox.toy.main) }
                for i in 0..<8 { let x = 13 + CGFloat(i) * 10.5; paint(poly([(x, 76), (x + 4, 80.5), (x, 85), (x - 4, 80.5)]), PaintBox.toy.main) }
            }
            for i in 0..<11 {
                let a = CGFloat(i) / 11 * 2 * .pi - 1.2, r: CGFloat = 28
                func at(_ t: CGFloat, _ r: CGFloat) -> (CGFloat, CGFloat) { (50 + cos(t) * r, 43 + sin(t) * r * 0.92) }
                shape(blob([at(a - 0.1, r - 9), at(a + 0.14, r + 4), at(a + 0.48, r + 11), at(a + 0.92, r + 6), at(a + 0.72, r - 6), at(a + 0.32, r - 11)], tension: 0.9), i.isMultiple(of: 2) ? p.main : p.pale, shade: 0.14)
            }
            for (x, y) in [(31, 22), (70, 25), (77, 52), (25, 56), (52, 12)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.4, 1.6), Hue.cream) }
        case 6:
            shape(blob([(11, 66), (89, 66), (78, 90), (22, 90)], tension: 0.25), Hue.white) { line([(12, 81), (88, 81)], 2, PaintBox.clay.deep) }
            shape(oval(50, 62, 41, 16), PaintBox.berry.main, shade: 0) {
                for d in stride(from: CGFloat(-32), through: 32, by: 16) { for s in [-1, 1] as [CGFloat] { let strip = poly([(50 + d - s * 17 - 4, 80), (50 + d - s * 17 + 4, 80), (50 + d + s * 17 + 4, 44), (50 + d + s * 17 - 4, 44)]); paint(strip, s > 0 ? p.pale : p.main); outline(strip, 0.5) } }
            }
            for i in 0..<22 { let a = CGFloat(i) / 22 * 2 * .pi; shape(oval(50 + cos(a) * 41, 62 + sin(a) * 16.5, 5.8, 4.4), i.isMultiple(of: 2) ? p.main : p.pale, shade: 0.1, line: 0.7) }
            steam(36, 38); steam(52, 35); steam(66, 39)
        case 7:
            shape(oval(44, 89, 33, 6.5), Hue.white, shade: 0.1)
            for i in 0..<4 {
                let y = 74 - CGFloat(i) * 15, x = CGFloat(i) * 4.6 - 4
                shape(box(25 + x, y, 41, 14, 3), i == 2 ? p.deep : p.main) { for (a, b) in [(30, 5), (40, 9), (51, 4), (59, 9)] as [(CGFloat, CGFloat)] { dot(a + x, y + b, 1.3, p.deep) } }
                if i < 3 { shape(box(23.5 + x, y - 4, 45, 6, 3), Hue.white, shade: 0, line: 0.8) }
            }
            icing(34, 77, 28, 13)
            cherry(45, 20); cherry(57, 17); cherry(68, 20)
        default:
            shape(poly([(44, 84), (56, 84), (62, 93), (38, 93)]), PaintBox.party.pale); shape(oval(50, 83, 46, 7), PaintBox.party.pale, shade: 0.1)
            for (x, y, w, h) in [(10, 59, 80, 23), (26, 40, 48, 21)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                shape(box(x, y, w, h, 4), p.main)
                for i in 0..<Int(w / 13) { shape(heart(x + 8.5 + CGFloat(i) * 12.6, y + h - 6.5, 3.4), PaintBox.party.deep, shade: 0, line: 0.5) }
                icing(x, x + w, y + 1, 7)
            }
            for (x, t) in [(37, PaintBox.party.main), (50, PaintBox.clay.main), (63, PaintBox.green.main)] as [(CGFloat, Tone)] { shape(box(x - 2.4, 25, 4.8, 14, 1), t, shade: 0, line: 0.8); flame(x, 18, 0.6) }
        }
    }
}
