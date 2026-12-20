import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: What's sewn from a paper pattern: white linen that gets its red embroidery on the way

    func cutItem(_ tier: Int) {
        let red = PaintBox.toy.main, linen = Hue.white
        /// A band of crosses and diamonds between two points.
        func stitches(_ from: (CGFloat, CGFloat), _ to: (CGFloat, CGFloat), _ n: Int, _ size: CGFloat) {
            let dx = (to.0 - from.0) / CGFloat(n), dy = (to.1 - from.1) / CGFloat(n), long = hypot(dx, dy), across = (-dy / long * size, dx / long * size)
            for i in 0..<n {
                let x = from.0 + dx * (CGFloat(i) + 0.5), y = from.1 + dy * (CGFloat(i) + 0.5), along = (dx * 0.46, dy * 0.46)
                paint(poly([(x - along.0, y - along.1), (x + across.0, y + across.1), (x + along.0, y + along.1), (x - across.0, y - across.1)]), i.isMultiple(of: 2) ? red : PaintBox.berry.main)
            }
            for s in [-1, 1] as [CGFloat] { line([(from.0 + across.0 * s * 1.4, from.1 + across.1 * s * 1.4), (to.0 + across.0 * s * 1.4, to.1 + across.1 * s * 1.4)], 0.9, red) }
        }
        func pin(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat) { rotated(angle, x, y) { line([(x, y), (x + 15, y)], 1.3, Hue.slate); shape(oval(x, y, 3.4, 3.4), red, shade: 0, line: 0.8) } }
        switch tier {
        case 1:
            // Half of a shirt front, cut double, with the seam marked in chalk.
            let half = blob([(34, 14), (46, 14), (52, 27), (68, 33), (84, 31), (82, 60), (84, 90), (30, 90), (32, 64), (24, 44), (32, 32)], tension: 0.25)
            moved(9, -1) { rotated(9, 50, 50) { shape(half, Hue.straw, shade: 0.08) } }
            rotated(-7, 46, 52) {
                shape(half, linen, shade: 0.06)
                outline(blob([(39, 20), (43, 20), (49, 33), (66, 39), (77, 38), (75, 60), (77, 84), (37, 84), (39, 64), (31, 45), (38, 34)], tension: 0.25), 1.1, PaintBox.clay.deep)
            }
            pin(35, 45, -14); pin(34, 76, 12); pin(58, 45, 28)
            for (x, y, t) in [(66, 57, Hue.white), (77, 53, Hue.sunshine), (88, 60, PaintBox.clay.main)] as [(CGFloat, CGFloat, Tone)] { line([(x, y), (76 + (x - 76) * 0.5, 72)], 1.3, Hue.slate); shape(oval(x, y, 3.2, 3.2), t, shade: 0, line: 0.8) }
            shape(oval(76, 79, 18, 13), red) { for rx in [6, 14] as [CGFloat] { outline(oval(76, 79, rx, 13), 0.8, PaintBox.toy.deep) } }
            for a in [-160, -90, -20] as [CGFloat] { leafAt(76, 69, a, 8, PaintBox.green.main) }
        case 2:
            rotated(5, 50, 50) { shape(box(9, 22, 80, 42, 3), Hue.straw, shade: 0.05) { for y in stride(from: CGFloat(28), to: 64, by: 7) { line([(5, y), (95, y)], 0.8, Hue.straw.deep) } } }
            rotated(-4, 50, 60) { shape(box(5, 44, 90, 40, 3), linen, shade: 0.08); stitches((8, 73), (92, 73), 11, 4.6) }
            for (i, x) in ([17, 34, 51, 68, 85] as [CGFloat]).enumerated() { pin(x, 57 - CGFloat(i) * 1.2, -84) }
            line([(88, 84), (80, 94), (68, 90), (72, 82)], 1.2, red); line([(86, 88), (97, 70)], 1.8, Hue.slate)
        case 3:
            // The dummy has one arm done.
            let oak = PaintBox.wood
            for d in [-17, 17] as [CGFloat] { tube([(48, 84), (48 + d, 95)], 3.6, oak.deep, line: 0.9) }; tube([(48, 66), (48, 92)], 4.4, oak.deep, line: 0.9)
            shape(oval(48, 11, 5.4, 5), oak.main, shade: 0.1); shape(blob([(42, 14), (54, 14), (56, 28), (40, 28)], tension: 0.3), PaintBox.cloth.main, shade: 0.1)
            shape(oval(24, 32, 6.4, 11), PaintBox.cloth.main, shade: 0.08)
            shape(blob([(70, 22), (80, 27), (94, 56), (80, 64), (67, 46)], tension: 0.35), linen, shade: 0.1); stitches((77.5, 58.5), (91, 52.5), 4, 3)
            shape(blob([(25, 22), (39, 18), (48, 27), (58, 18), (71, 22), (69, 44), (72, 74), (60, 71), (48, 76), (36, 71), (24, 74), (28, 48), (22, 40)], tension: 0.3), linen, shade: 0.08)
            stitches((59, 27), (59, 62), 6, 3.6); line([(48, 27), (48, 46)], 1)
            line([(33, 70), (33, 52), (29, 42)], 1.1, red); line([(34, 53), (24, 42)], 1.8, Hue.slate)
            for x in [30, 42, 55, 66] as [CGFloat] { line([(x, 72), (x + 1, 79)], 0.9, red) }
        default:
            line([(50, 16), (50, 10), (56.5, 7.5), (55, 3.5), (48, 4.5)], 1.9, Hue.slate); tube([(27, 27), (50, 15), (73, 27)], 4.6, PaintBox.wood.pale, line: 0.9)
            for s in [-1, 1] as [CGFloat] {
                shape(blob([(50 + s * 22, 22), (50 + s * 32, 28), (50 + s * 46, 62), (50 + s * 32, 70), (50 + s * 21, 46)], tension: 0.4), linen, shade: 0.1)
                stitches((50 + s * 30.5, 65), (50 + s * 44, 57.5), 4, 3.4); stitches((50 + s * 25, 33), (50 + s * 35, 29), 3, 3)
            }
            shape(blob([(27, 23), (41, 18), (50, 24), (59, 18), (73, 23), (72, 46), (75, 92), (25, 92), (28, 48)], tension: 0.25), linen, shade: 0.08)
            stitches((39, 24), (39, 66), 7, 4.4); stitches((61, 24), (61, 66), 7, 4.4); stitches((27, 84), (73, 84), 9, 4)
            line([(50, 24), (50, 52)], 1); line([(41, 18.5), (50, 24.5), (59, 18.5)], 2, red)
            for s in [-1, 1] as [CGFloat] { line([(50, 25), (50 + s * 4, 33), (50 + s * 5, 41)], 1.1, red); shape(oval(50 + s * 5, 43.5, 2.8, 3.4), red, shade: 0, line: 0.8) }
        }
    }

    /// Leeks at the top, a loaf beside them.
    func shoppingBag() {
        let straw = Hue.straw, leaf = PaintBox.green
        for (x, lean, t) in [(38, -10, leaf.main), (47, -2, leaf.deep), (56, 7, leaf.main)] as [(CGFloat, CGFloat, Tone)] { rotated(lean, x, 50) { leafAt(x - 1, 22, -112, 22, t); leafAt(x + 1, 22, -68, 22, t == leaf.main ? leaf.deep : leaf.main); tube([(x, 50), (x, 18)], 7, Hue.white); line([(x - 1, 40), (x - 1, 22)], 0.8, leaf.pale.shade) } }
        rotated(16, 72, 40) { shape(box(63, 12, 17, 50, 8), PaintBox.bake.main); for y in [20, 29, 38] as [CGFloat] { line([(66, y + 4), (77, y - 1)], 1.8, PaintBox.bake.pale) } }
        let bag = blob([(13, 45), (87, 45), (91, 78), (80, 93), (20, 93), (9, 78)], tension: 0.3)
        shape(bag, straw, shade: 0.14) {
            for row in 0..<7 { for k in 0..<13 { let x = 6 + CGFloat(k) * 8 + (row.isMultiple(of: 2) ? 0 : 4), y = 49 + CGFloat(row) * 7; line([(x - 3, y - 2), (x, y + 2), (x + 3, y - 2)], 0.8, straw.deep) } }
            paint(box(0, 61, 100, 9, 0), PaintBox.toy.main); for k in 0..<10 { paint(poly([(5 + CGFloat(k) * 10, 62.5), (8 + CGFloat(k) * 10, 65.5), (5 + CGFloat(k) * 10, 68.5), (2 + CGFloat(k) * 10, 65.5)]), Hue.white) }
        }
        shape(box(11, 42, 78, 7, 3), straw.shade, shade: 0.06)
        tube([(27, 48), (31, 60), (44, 66), (57, 62), (63, 48)], 4, PaintBox.wood.main, line: 0.9)
    }
}
