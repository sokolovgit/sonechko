import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Flowers: lavender, with a scalloped edge

    func bloomItem(_ tier: Int) {
        let p = PaintBox.bloom, green = PaintBox.green
        /// Bent like a spoon, with a notch at the tip. It starts at (x, y) and points to `angle`.
        func petal(_ x: CGFloat, _ y: CGFloat, _ long: CGFloat, _ angle: CGFloat, _ t: Tone) {
            func at(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { (x + u * long, y + (v + sin(u * .pi) * 0.14) * long) }
            rotated(angle, x, y) {
                shape(blob([at(0, 0), at(0.1, -0.06), at(0.38, -0.2), at(0.72, -0.31), at(0.94, -0.22), at(0.93, -0.01), at(0.99, 0.17), at(0.78, 0.29), at(0.42, 0.2), at(0.1, 0.05)], tension: 0.85), t, shade: 0.16) {
                    paint(blob([at(0.3, -0.1), at(0.5, -0.2), at(0.76, -0.25), at(0.6, -0.13)], tension: 0.8), t.light)
                }
                line([at(0.08, 0), at(0.4, 0.01), at(0.68, -0.01)], 0.9, t.deep)
                for s in [-1, 1] as [CGFloat] { line([at(0.36, s * 0.04), at(0.6, s * 0.14)], 0.7, t.deep) }
            }
        }
        func bee(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            for s in [-1, 1] as [CGFloat] { shape(oval(x + s * 2.5 * k, y - 4.5 * k, 2.6 * k, 3.8 * k), Hue.white, shade: 0, line: 0.6) }
            shape(oval(x, y, 5.6 * k, 4 * k), PaintBox.light.deep, shade: 0, line: 0.8) { for d in [-1.5, 1.8] as [CGFloat] { paint(box(x + d * k - 0.9 * k, y - 5 * k, 1.8 * k, 10 * k, 0), Hue.ink) } }
        }
        func blossom(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) { flower(x, y, r, t, petals: 5, heart: Hue.brass) }

        switch tier {
        case 1:
            petal(94, 30, 32, -158, p.pale)
            petal(78, 34, 64, 136, p.main)
            petal(62, 88, 32, -12, p.deep)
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
            let oak = PaintBox.wood
            func rib(_ k: Int, _ r: CGFloat) -> (CGFloat, CGFloat) { let a = CGFloat(k) / 8 * .pi; return (50 - cos(a) * r, 44 - sin(a) * r * 0.94) }
            for r in [26, 40] as [CGFloat] { tube([(50 - r, 94), (50 - r, 60)] + (0...8).map { rib($0, r) } + [(50 + r, 60), (50 + r, 94)], 3.8, oak.pale, line: 0.85) }
            for k in 0...8 { tube([rib(k, 26), rib(k, 40)], 2.6, oak.pale, line: 0.7) }
            for s in [-1, 1] as [CGFloat] { for y in [58, 72, 86] as [CGFloat] { tube([(50 + s * 26, y), (50 + s * 40, y)], 2.6, oak.pale, line: 0.7) } }
            for s in [-1, 1] as [CGFloat] {
                line([(50 + s * 33, 94), (50 + s * 39, 80), (50 + s * 27, 66), (50 + s * 39, 50), (50 + s * 31, 34), (50 + s * 27, 18), (50 + s * 12, 11)], 1.8, green.deep)
                for (x, y, a) in [(36, 85, 20), (26, 74, 200), (36, 62, -20), (27, 56, 190), (36, 40, 10), (33, 23, -40), (20, 13, -70)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(50 + s * x, y, s > 0 ? a : 180 - a, 10.5, y > 60 ? green.deep : green.main) }
                for (x, y, r, t) in [(34, 88, 7.5, p.main), (30, 74, 6.5, p.pale), (38, 64, 8, p.deep), (30, 51, 7, p.main), (39, 41, 8, p.pale), (34, 28, 8.5, p.main), (25, 17, 8, p.deep)] as [(CGFloat, CGFloat, CGFloat, Tone)] { rosette(50 + s * x, y, s > 0 ? r : r * 0.95, t) }
            }
            leafAt(43, 12, -120, 11, green.main); leafAt(58, 12, -55, 11, green.main)
            rosette(38, 11.5, 7, p.pale); rosette(62, 11.5, 7, p.main); rosette(50, 11.5, 9, Hue.white)
        case 8:
            for x in [16, 84] as [CGFloat] { line([(x, 60), (x, 20)], 2.4, Hue.straw.deep) }
            for x in [27, 73] as [CGFloat] { shape(oval(x, 82, 12, 12), Hue.brass); shape(oval(x, 82, 8, 8), Hue.cream, shade: 0, line: 0.7); for k in 0..<4 { let a = CGFloat(k) * .pi / 4; line([(x - cos(a) * 8, 82 - sin(a) * 8), (x + cos(a) * 8, 82 + sin(a) * 8)], 0.8) } }
            for (x, y, t) in [(18, 50, Hue.white), (30, 42, p.main), (44, 47, Hue.white), (57, 41, p.main), (70, 47, p.pale), (83, 49, Hue.white), (36, 53, p.pale), (64, 54, p.main)] as [(CGFloat, CGFloat, Tone)] { blossom(x, y, 11.5, t) }
            shape(box(8, 57, 84, 18, 4), p.main); shape(heart(50, 66.5, 5), Hue.white, shade: 0, line: 0.7)
            line([(92, 62), (98, 58)], 2.4, Hue.straw.deep)
            for i in 0..<6 { let x = 6 + CGFloat(i) * 14.7; shape(blob([(x, 8), (x + 14.7, 8), (x + 14.7, 22), (x + 7.3, 29), (x, 22)], tension: 0.4), i.isMultiple(of: 2) ? p.main : Hue.white, shade: 0.08) }
        case 9: flowerClock()
        default: rosePavilion()
        }
    }

    private func rosette(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        shape(wavy(x, y, r, r * 0.96, 6, dip: 0.9), t, shade: 0.12, line: 0.85)
        line([(x - r * 0.5, y), (x, y - r * 0.55), (x + r * 0.45, y), (x, y + r * 0.4), (x - r * 0.2, y)], 0.8, t.deep)
    }

    private func flowerClock() {
        let p = PaintBox.bloom, leaf = PaintBox.green, x: CGFloat = 50, y: CGFloat = 42
        func on(_ hour: CGFloat, _ r: CGFloat) -> (CGFloat, CGFloat) { let a = hour / 6 * .pi - .pi / 2; return (x + cos(a) * r, y + sin(a) * r) }
        for (a, b, turn) in [(36, 81, 206), (64, 81, -26)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(a, b, turn, 14, leaf.main) }
        shape(oval(x, y, 33, 33), leaf.deep, shade: 0)
        for i in 0..<12 { let (a, b) = on(CGFloat(i), 30); flower(a, b, 10.2, i == 0 ? Hue.white : i.isMultiple(of: 3) ? p.main : p.pale, petals: i == 0 ? 6 : 5, heart: Hue.brass) }
        shape(oval(x, y, 20, 20), leaf.pale, shade: 0.05)
        for i in 0..<12 { let (a, b) = on(CGFloat(i), 16); dot(a, b, i.isMultiple(of: 3) ? 2 : 1.1, Hue.white) }
        for (hour, long, width) in [(10.1, 10.5, 4.6), (1.7, 15.5, 3.6)] as [(CGFloat, CGFloat, CGFloat)] { tube([(x, y), on(hour, long)], width, Hue.brass, line: 1) }
        flower(x, y, 4.8, p.deep, petals: 5, heart: Hue.brass)
        let (u, v) = (79, 17) as (CGFloat, CGFloat)
        for s in [-1, 1] as [CGFloat] { rotated(24, u, v) { shape(blob([(u, v), (u + s * 6.6, v - 6.4), (u + s * 8.6, v - 0.6), (u + s * 4.2, v + 4.8)], tension: 0.8), Hue.white, shade: 0, line: 0.9) } }
        rotated(24, u, v) { line([(u, v - 4.4), (u, v + 4.4)], 1.7) }
        shape(blob([(35, 80), (65, 80), (62, 88), (57, 95), (43, 95), (38, 88)], tension: 0.35), p.deep) { paint(box(20, 86.5, 60, 3.4, 0), Hue.brass) }
        shape(box(31, 76, 38, 7, 2.5), p.deep, shade: 0.1)
    }

    private func rosePavilion() {
        let p = PaintBox.bloom, leaf = PaintBox.green
        shape(oval(50, 91, 45, 5), p.pale, shade: 0.08); shape(oval(50, 86.5, 39, 4.6), p.pale, shade: 0)
        for x in [30, 70] as [CGFloat] { tube([(x, 46), (x, 82)], 4, Hue.cream.shade, line: 0.8) }
        line([(50, 76), (50, 87)], 2, PaintBox.wood.main)
        shape(blob([(36, 69), (50, 67), (64, 69), (66, 78), (58, 76), (50, 79), (42, 76), (34, 78)], tension: 0.5), Hue.white, shade: 0.06)
        moved(38.6, 48.4, scale: 0.21) { clayItem(6) }
        for x in [14, 86] as [CGFloat] { tube([(x, 44), (x, 84)], 5.6, Hue.white); shape(box(x - 5, 85, 10, 4, 1.5), Hue.white, shade: 0, line: 0.9) }
        for s in [-1, 1] as [CGFloat] {
            line([(50 + s * 39, 84), (50 + s * 33, 74), (50 + s * 39, 62), (50 + s * 34, 50)], 1.5, leaf.deep)
            for (y, r, t) in [(76, 5, p.deep), (64, 5.6, p.main), (53, 5, p.deep)] as [(CGFloat, CGFloat, Tone)] { leafAt(50 + s * 37, y + 3, s > 0 ? 30 : 150, 9, leaf.main); rosette(50 + s * 36, y, r, t) }
        }
        line([(50, 10), (50, 4)], 1.4); shape(oval(50, 5, 2.8, 2.8), Hue.brass, shade: 0, line: 0.8)
        shape(blob([(6, 45), (10, 32), (22, 19), (38, 11), (50, 9), (62, 11), (78, 19), (90, 32), (94, 45), (50, 49)], tension: 0.5), leaf.deep)
        for (a, b, r, t) in [(18, 34, 9, p.main), (31, 22, 9, p.deep), (47, 17.5, 9, p.main), (64, 19, 9, p.deep), (79, 30, 9, p.main), (34, 37, 9.5, p.deep), (51, 32, 9.5, p.pale), (68, 37, 9.5, p.deep)] as [(CGFloat, CGFloat, CGFloat, Tone)] { rosette(a, b, r, t) }
        for i in 0..<9 { let t = CGFloat(i) / 8; rosette(9 + t * 82, 45.5 + sin(t * .pi) * 3.4, 6.4, [p.deep, Hue.white, p.main][i % 3]) }
    }
}
