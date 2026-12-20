import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Flowers: lavender, with a scalloped edge

    func bloomItem(_ tier: Int) {
        let p = PaintBox.bloom, green = PaintBox.green
        func petal(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ angle: CGFloat, _ t: Tone) {
            rotated(angle, x, y) {
                shape(blob([(x, y + 34 * k), (x - 14 * k, y + 20 * k), (x - 27 * k, y - 8 * k), (x - 20 * k, y - 30 * k), (x - 7 * k, y - 33 * k), (x, y - 25 * k), (x + 8 * k, y - 34 * k), (x + 21 * k, y - 29 * k), (x + 27 * k, y - 7 * k), (x + 13 * k, y + 20 * k)], tension: 0.8), t, shade: 0.1) {
                    paint(blob([(x, y + 36 * k), (x - 15 * k, y + 14 * k), (x, y - 4 * k), (x + 15 * k, y + 14 * k)], tension: 0.7), Hue.white.alpha(0.9))
                }
                for d in [-9, 0, 9] as [CGFloat] { line([(x + d * 0.3 * k, y + 14 * k), (x + d * k, y - 14 * k)], 0.8, t.deep) }
            }
        }
        func bee(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            for s in [-1, 1] as [CGFloat] { shape(oval(x + s * 2.5 * k, y - 4.5 * k, 2.6 * k, 3.8 * k), Hue.white, shade: 0, line: 0.6) }
            shape(oval(x, y, 5.6 * k, 4 * k), PaintBox.light.deep, shade: 0, line: 0.8) { for d in [-1.5, 1.8] as [CGFloat] { paint(box(x + d * k - 0.9 * k, y - 5 * k, 1.8 * k, 10 * k, 0), Hue.ink) } }
        }
        func blossom(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) { flower(x, y, r, t, petals: 5, heart: Hue.brass) }
        func rosette(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
            shape(wavy(x, y, r, r * 0.96, 6, dip: 0.9), t, shade: 0.12, line: 0.85)
            line([(x - r * 0.5, y), (x, y - r * 0.55), (x + r * 0.45, y), (x, y + r * 0.4), (x - r * 0.2, y)], 0.8, t.deep)
        }

        switch tier {
        case 1:
            petal(42, 54, 1.05, 22, p.main)
            petal(82, 28, 0.4, -40, p.pale)
            line([(70, 72), (80, 66), (84, 76), (93, 70)], 1.1, p.deep)
        case 2:
            tube([(50, 46), (49, 70), (52, 94)], 3.6, green.deep, line: 0.8)
            leafAt(50, 80, -26, 28, green.main); leafAt(50, 86, 206, 24, green.main)
            for i in 0..<12 { let a = CGFloat(i) / 12 * 360; rotated(a, 50, 36) { shape(blob([(50, 36), (44, 18), (46, 4.5), (50, 2.5), (54, 4.5), (56, 18)], tension: 0.7), i.isMultiple(of: 2) ? p.main : p.pale, shade: 0.06, line: 0.8) } }
            shape(oval(50, 36, 11, 11), Hue.brass, shade: 0.12)
        case 3:
            rotated(-64, 51, 54) {
                for x in [30, 50, 70] as [CGFloat] { line([(x, 30), (50, 62), (50 + (50 - x) * 0.5, 100)], 2, green.deep) }
                leafAt(44, 54, 200, 24, green.main); leafAt(56, 54, -20, 24, green.main)
                blossom(28, 36, 18, p.main); blossom(72, 34, 18, p.pale); blossom(50, 20, 19, p.main); blossom(50, 42, 14, Hue.white)
                for s in [-1, 1] as [CGFloat] { shape(blob([(50, 70), (50 + s * 16, 62), (50 + s * 16, 78)], tension: 0.8), Hue.cream, shade: 0.1) }
                shape(oval(50, 70, 4.5, 4.5), Hue.cream, shade: 0)
            }
        case 4:
            for (x, y, a) in [(28, 42, 200), (72, 42, -20), (33, 24, 235), (67, 22, -55)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(x, y, a, 20, green.main) }
            for (x, y, t) in [(32, 43, p.main), (36, 27, p.pale), (56, 18, p.main), (69, 31, p.pale), (70, 48, p.main), (47, 44, Hue.white), (58, 36, p.main)] as [(CGFloat, CGFloat, Tone)] { blossom(x, y, 13.5, t) }
            shape(blob([(25, 52), (37, 61), (50, 56), (63, 61), (76, 52), (59, 95), (41, 95)], tension: 0.3), Hue.cream) { for x in stride(from: CGFloat(20), to: 90, by: 13) { line([(x, 48), (50 + (x - 50) * 0.5, 96)], 0.7, p.pale.deep.alpha(0.6)) } }
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 78), (50 + s * 15, 71), (50 + s * 14, 86)], tension: 0.8), p.deep, shade: 0.1) }
            shape(oval(50, 78, 4.2, 4.2), p.deep, shade: 0)
        case 5:
            tube([(18, 68), (25, 32), (50, 20), (75, 32), (82, 68)], 4, Hue.cream)
            for (x, y, t) in [(17, 64, p.main), (30, 50, p.pale), (50, 42, p.main), (70, 50, p.main), (83, 64, p.main), (24, 71, p.main), (41, 60, p.main), (59, 61, Hue.white), (75, 71, p.pale), (50, 72, p.main)] as [(CGFloat, CGFloat, Tone)] { blossom(x, y, 14.5, t) }
            shape(blob([(14, 76), (50, 80), (86, 76), (79, 93), (21, 93)], tension: 0.3), Hue.cream) { for r in 0..<3 { for c in 0..<10 where (r + c).isMultiple(of: 2) { paint(box(12 + CGFloat(c) * 8, 76 + CGFloat(r) * 6, 7.4, 5, 2), Hue.straw) } } }
            bee(36, 26, 1.3); bee(90, 36, 1.1)
            line([(44, 25), (51, 30), (58, 26)], 0.7)
        case 6:
            shape(blob([(16, 90), (50, 83), (84, 90), (50, 95)]), Hue.walnut, shade: 0)
            shape(wavy(50, 50, 43, 38, 11, dip: 0.9), green.deep)
            for (x, y, a) in [(8, 46, 170), (92, 52, 10), (50, 10, -90), (20, 18, 225), (80, 18, -45)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(50 + (x - 50) * 0.8, 50 + (y - 50) * 0.8, a, 12, green.main) }
            for (x, y, r, t) in [(24, 40, 12, p.main), (45, 26, 13, p.pale), (68, 30, 12, p.main), (80, 52, 11, p.main), (52, 51, 14, p.main), (29, 64, 12, p.pale), (70, 72, 11.5, p.pale), (50, 76, 10, p.main)] as [(CGFloat, CGFloat, CGFloat, Tone)] { rosette(x, y, r, t) }
        case 7:
            for s in [-1, 1] as [CGFloat] { for d in [30, 40] as [CGFloat] { tube([(50 + s * d, 94), (50 + s * d, 40)], 3, Hue.white, line: 0.8) }; for y in [54, 68, 82] as [CGFloat] { line([(50 + s * 30, y), (50 + s * 40, y - 6)], 1.6) } }
            shape(poly([(34, 94), (66, 94), (59, 82), (41, 82)]), Hue.straw, shade: 0, line: 0.7)
            let arch = (0...14).map { i -> (CGFloat, CGFloat) in let a = CGFloat(i) / 14 * .pi; return (50 - cos(a) * 36, 42 - sin(a) * 30) }
            for (i, (x, y)) in arch.enumerated() { leafAt(x, y, CGFloat(i * 53), 13, i.isMultiple(of: 2) ? green.main : green.deep) }
            for (i, (x, y)) in arch.enumerated() { rosette(x, y, i.isMultiple(of: 2) ? 9 : 7, [p.main, Hue.white, p.pale, Hue.white][i % 4]) }
            for (x, long) in [(14, 5), (24, 3), (76, 3), (86, 5), (50, 2)] as [(CGFloat, Int)] { for k in 0..<long { for s in [-1, 1] as [CGFloat] { shape(oval(x + s * (4 - CGFloat(k) * 0.6), (x == 50 ? 22 : 48) + CGFloat(k) * 7, 4.4, 4.2), [p.main, Hue.white, p.pale][k % 3], shade: 0, line: 0.6) } } }
        default:
            for x in [16, 84] as [CGFloat] { line([(x, 60), (x, 20)], 2.4, Hue.straw.deep) }
            for x in [27, 73] as [CGFloat] { shape(oval(x, 82, 12, 12), Hue.brass); shape(oval(x, 82, 8, 8), Hue.cream, shade: 0, line: 0.7); for k in 0..<4 { let a = CGFloat(k) * .pi / 4; line([(x - cos(a) * 8, 82 - sin(a) * 8), (x + cos(a) * 8, 82 + sin(a) * 8)], 0.8) } }
            for (x, y, t) in [(18, 50, Hue.white), (30, 42, p.main), (44, 47, Hue.white), (57, 41, p.main), (70, 47, p.pale), (83, 49, Hue.white), (36, 53, p.pale), (64, 54, p.main)] as [(CGFloat, CGFloat, Tone)] { blossom(x, y, 11.5, t) }
            shape(box(8, 57, 84, 18, 4), p.main); shape(heart(50, 66.5, 5), Hue.white, shade: 0, line: 0.7)
            line([(92, 62), (98, 58)], 2.4, Hue.straw.deep)
            for i in 0..<6 { let x = 6 + CGFloat(i) * 14.7; shape(blob([(x, 8), (x + 14.7, 8), (x + 14.7, 22), (x + 7.3, 29), (x, 22)], tension: 0.4), i.isMultiple(of: 2) ? p.main : Hue.white, shade: 0.08) }
        }
    }
}
