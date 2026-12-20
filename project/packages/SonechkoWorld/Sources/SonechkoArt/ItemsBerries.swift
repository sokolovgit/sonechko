import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Berries: a bunch of beads under a green cap

    func berryItem(_ tier: Int) {
        let p = PaintBox.berry, green = PaintBox.green, crust = PaintBox.bake
        switch tier {
        case 1:
            line([(50, 26), (53, 14), (62, 8)], 2.2, green.deep)
            raspberry(50, 58, 32)
        case 2:
            leafAt(60, 30, -34, 34, green.main); leafAt(42, 30, 212, 30, green.main)
            for (x, y) in [(50, 34), (27, 48), (73, 50), (50, 58), (33, 74), (67, 76)] as [(CGFloat, CGFloat)] { raspberry(x, y, 16) }
            flower(84, 30, 9, Hue.white, petals: 5, heart: Hue.brass)
        case 3:
            for (x, y) in [(33, 36), (52, 29), (70, 36), (20, 50), (81, 50), (42, 48), (61, 47), (30, 61), (71, 61), (51, 62)] as [(CGFloat, CGFloat)] { raspberry(x, y, 15.5) }
            shape(box(36, 86, 28, 7, 3), Hue.cream.shade, shade: 0)
            shape(blob([(7, 65), (93, 65), (84, 81), (64, 90), (36, 90), (16, 81)], tension: 0.45), Hue.cream) {
                for i in 0..<9 { let x = 8 + CGFloat(i) * 10.6; paint(poly([(x, 71), (x + 4, 76), (x, 81), (x - 4, 76)]), p.pale) }
            }
        case 4:
            shape(blob([(32, 32), (68, 32), (73, 46), (72, 94), (28, 94), (27, 46)], tension: 0.35), p.main) { paint(blob([(32, 42), (36, 39), (35, 84), (32, 82)]), p.pale) }
            shape(box(33, 49, 34, 34, 3), Hue.white, shade: 0, line: 0.8); raspberry(50, 67, 13.5)
            cloth(blob([(28, 14), (37, 8), (50, 10), (63, 7), (72, 14), (77, 32), (67, 29), (59, 34), (50, 30), (41, 35), (33, 29), (23, 33)], tension: 0.6), Fabric(green.main, .gingham), scale: 0.7)
            line([(28, 26), (50, 29), (72, 26)], 1.4, Hue.brass)
            for s in [-1, 1] as [CGFloat] { outline(blob([(64, 27), (64 + s * 6, 33), (64 + s * 5, 40)], closed: false), 1.1, Hue.brass) }
        default:
            // Seen from above at an angle, so that it can lie on a table too: two rings of berries and a star of cream.
            shape(blob([(8, 55), (92, 55), (86, 78), (68, 89), (32, 89), (14, 78)], tension: 0.5), crust.deep, shade: 0.12) { for i in 0..<13 { let x = 8 + CGFloat(i) * 7; line([(x, 62), (50 + (x - 50) * 0.86, 92)], 0.8, crust.deep.shade) } }
            shape(wavy(50, 53, 46, 33, 18, dip: 0.95), crust.main); shape(oval(50, 52.5, 42, 29), p.deep, shade: 0, line: 0.9)
            func ring(_ n: Int, _ r: CGFloat, _ size: CGFloat) {
                let spots = (0..<n).map { i -> (CGFloat, CGFloat) in let a = CGFloat(i) * 2 * .pi / CGFloat(n) - 1.3; return (50 + cos(a) * r, 51 + sin(a) * r * 0.66) }
                for (x, y) in spots.sorted(by: { $0.1 < $1.1 }) { raspberry(x, y, size, cap: false) }
            }
            ring(13, 32.5, 9); ring(8, 18, 8.4)
            shape(blob((0..<12).map { i in let a = CGFloat(i) * .pi / 6 - .pi / 2, r: CGFloat = i.isMultiple(of: 2) ? 16 : 9.5; return (50 + cos(a) * r, 49 + sin(a) * r * 0.72) }, tension: 0.7), Hue.white, shade: 0.14, line: 0.9)
            raspberry(50, 46.5, 7.4, cap: false); leafAt(54, 41, -36, 16, green.main)
        }
    }

    /// Made of beads, which stay beads when it's small.
    func raspberry(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, cap: Bool = true) {
        let p = PaintBox.berry, big = r > 20
        let body = blob([(x, y - r * 0.82), (x + r * 0.78, y - r * 0.66), (x + r * 0.92, y + r * 0.05), (x + r * 0.5, y + r * 0.84), (x, y + r * 1.08), (x - r * 0.5, y + r * 0.84), (x - r * 0.92, y + r * 0.05), (x - r * 0.78, y - r * 0.66)])
        shape(body, big ? p.main : p.deep, shade: big ? 0.12 : 0, line: r > 15 ? 1 : 0.85) {
            let step = r * (big ? 0.46 : r > 10 ? 0.56 : 0.66)
            for row in -2...2 { for k in -2...2 {
                let a = x + (CGFloat(k) + (row.isMultiple(of: 2) ? 0 : 0.5)) * step, b = y + r * 0.1 + CGFloat(row) * step * 0.9
                if big { outline(oval(a, b, step * 0.52, step * 0.5), 0.45, p.deep) } else { paint(oval(a, b, step * 0.45, step * 0.44), row + k < 0 ? p.pale : p.main) }
                paint(oval(a - step * 0.14, b - step * 0.16, step * 0.15 + (big ? 0.5 : 0.2), step * 0.13 + (big ? 0.4 : 0.2)), row + k < 1 ? p.pale.light : p.pale)
            } }
        }
        guard cap else { return }
        for a in [-165, -125, -90, -55, -15] as [CGFloat] { rotated(a + 90, x, y - r * 0.78) { shape(blob([(x - r * 0.16, y - r * 0.76), (x, y - r * 1.32), (x + r * 0.16, y - r * 0.76)], tension: 0.5), PaintBox.green.main, shade: 0, line: 0.8) } }
    }
}
