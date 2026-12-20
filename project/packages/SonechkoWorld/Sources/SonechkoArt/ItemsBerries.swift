import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Berries: a bunch of dots under a green cap

    func berryItem(_ tier: Int) {
        let p = PaintBox.berry, green = PaintBox.green
        /// A raspberry: many small beads.
        func raspberry(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, cap: Bool = true) {
            let body = blob([(x, y - r * 0.82), (x + r * 0.78, y - r * 0.66), (x + r * 0.92, y + r * 0.05), (x + r * 0.5, y + r * 0.84), (x, y + r * 1.08), (x - r * 0.5, y + r * 0.84), (x - r * 0.92, y + r * 0.05), (x - r * 0.78, y - r * 0.66)])
            shape(body, p.main, shade: 0.12, line: r > 15 ? 1 : 0.85) {
                let step = r * 0.46
                for row in -2...2 { for k in -2...2 {
                    let a = x + (CGFloat(k) + (row.isMultiple(of: 2) ? 0 : 0.5)) * step, b = y + r * 0.1 + CGFloat(row) * step * 0.9
                    if r > 15 { outline(oval(a, b, step * 0.52, step * 0.5), 0.45, p.deep) }
                    paint(oval(a - step * 0.14, b - step * 0.16, step * 0.15 + 0.5, step * 0.13 + 0.4), row + k < 1 ? p.pale.light : p.pale)
                } }
            }
            guard cap else { return }
            for a in [-165, -125, -90, -55, -15] as [CGFloat] { rotated(a + 90, x, y - r * 0.78) { shape(blob([(x - r * 0.16, y - r * 0.76), (x, y - r * 1.32), (x + r * 0.16, y - r * 0.76)], tension: 0.5), green.main, shade: 0, line: 0.8) } }
        }

        switch tier {
        case 1:
            line([(50, 26), (53, 14), (62, 8)], 2.2, green.deep)
            raspberry(50, 58, 32)
        case 2:
            leafAt(60, 30, -34, 34, green.main); leafAt(42, 30, 212, 30, green.main)
            for (x, y) in [(50, 34), (27, 48), (73, 50), (50, 58), (33, 74), (67, 76)] as [(CGFloat, CGFloat)] { raspberry(x, y, 16) }
            flower(84, 30, 9, Hue.white, petals: 5, heart: Hue.brass)
        case 3:
            for (x, y) in [(18, 54), (30, 43), (46, 37), (62, 38), (76, 44), (84, 55), (38, 52), (54, 51), (70, 56), (26, 60), (50, 62)] as [(CGFloat, CGFloat)] { raspberry(x, y, 13.5) }
            shape(blob([(6, 64), (94, 64), (84, 81), (64, 90), (36, 90), (16, 81)], tension: 0.45), Hue.cream) {
                for i in 0..<9 { let x = 8 + CGFloat(i) * 10.6; paint(poly([(x, 71), (x + 4, 76), (x, 81), (x - 4, 76)]), p.pale) }
            }
            raspberry(89, 86, 8.5)
        case 4:
            shape(blob([(28, 32), (72, 32), (77, 46), (76, 92), (24, 92), (23, 46)], tension: 0.35), p.main) { paint(blob([(28, 42), (33, 39), (32, 84), (28, 82)]), p.pale) }
            shape(box(32, 51, 37, 29, 3), Hue.white, shade: 0, line: 0.8); raspberry(50.5, 66, 10)
            cloth(blob([(24, 16), (36, 8), (50, 10), (64, 7), (76, 16), (82, 35), (69, 32), (60, 38), (50, 33), (40, 39), (31, 32), (18, 36)], tension: 0.6), Fabric(green.main, .gingham), scale: 0.7)
            line([(25, 27), (50, 30), (75, 27)], 1.4, Hue.brass)
            for s in [-1, 1] as [CGFloat] { outline(blob([(67, 28), (67 + s * 6, 34), (67 + s * 5, 41)], closed: false), 1.1, Hue.brass) }
        default:
            shape(blob([(6, 62), (94, 62), (82, 85), (18, 85)], tension: 0.25), PaintBox.bake.main) { for x in stride(from: CGFloat(10), to: 96, by: 9) { line([(x, 60), (x + (50 - x) * 0.14, 88)], 0.8, PaintBox.bake.deep) } }
            shape(oval(50, 58, 45, 18), PaintBox.bake.pale, shade: 0); shape(oval(50, 56, 40.5, 15), p.deep, shade: 0, line: 0.6)
            for (x, y) in [(18, 50), (33, 42), (50, 39), (67, 42), (82, 50), (26, 60), (42, 54), (59, 54), (75, 60), (50, 66)] as [(CGFloat, CGFloat)] { raspberry(x, y, 12, cap: false) }
            shape(blob([(40, 33), (44, 21), (54, 14), (55, 23), (62, 29), (60, 37), (50, 40)], tension: 0.8), Hue.white, shade: 0.1)
            leafAt(62, 29, -30, 20, green.main)
        }
    }
}
