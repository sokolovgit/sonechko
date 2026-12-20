import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Paper: ink blue, with the white edge of the pages showing

    func paperItem(_ tier: Int) {
        let p = PaintBox.paper
        func moon(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath {
            blob([(x + r * 0.35, y - r), (x - r * 0.75, y - r * 0.55), (x - r * 0.85, y + r * 0.45), (x + r * 0.1, y + r), (x + r * 0.85, y + r * 0.45), (x + r * 0.05, y + r * 0.3), (x - r * 0.15, y - r * 0.35)], tension: 0.8)
        }

        switch tier {
        case 1:
            moved(5, 8, scale: 0.9) { rotated(-12, 50, 50) {
                shape(blob([(24, 12), (77, 12), (77, 74), (64, 90), (24, 90), (27, 78), (22, 66), (26, 52), (22, 38), (26, 24)], tension: 0.15), Hue.white, shade: 0.05) {
                    paint(box(30, 17, 43, 46, 2), p.main)
                    shape(moon(44, 30, 7.5), PaintBox.light.main, shade: 0, line: 0)
                    for (x, y) in [(60, 26), (66, 38), (37, 43), (56, 40)] as [(CGFloat, CGFloat)] { dot(x, y, 1.3, Hue.white) }
                    paint(blob([(28, 60), (38, 50), (50, 55), (64, 48), (78, 58), (78, 68), (28, 68)]), p.deep)
                    paint(poly([(52, 57), (52, 50), (57, 45), (62, 50), (62, 57)]), Hue.straw); paint(box(55.5, 51, 3, 6, 0), p.deep)
                    paint(box(26, 63, 52, 34, 0), Hue.white)
                }
                outline(box(30, 17, 43, 46, 2), 0.7)
                for (i, w) in [42, 36, 20].enumerated() { line([(31, 70 + CGFloat(i) * 7), (31 + CGFloat(w), 70.5 + CGFloat(i) * 7)], 1, p.pale) }
                shape(poly([(64, 90), (65, 75), (77, 74)]), Hue.oat, shade: 0, line: 0.9)
            } }
        case 2:
            rotated(7, 50, 50) {
                shape(box(27, 15, 53, 76, 4), Hue.white, shade: 0.06)
                shape(box(23, 11, 54, 76, 5), p.main)
                shape(box(37, 24, 30, 21, 2), Hue.white, shade: 0, line: 0.8)
                line([(42, 31), (62, 31)], 0.9); line([(42, 37), (54, 37)], 0.9)
                paint(box(66, 11, 4.4, 76, 0), PaintBox.toy.main)
                for y in stride(from: CGFloat(18), through: 82, by: 9) { outline(oval(22, y, 6, 3), 1.2, Hue.brass.deep) }
                rotated(-4, 50, 66) { pencil(34, 66, 22) }
            }
        case 3:
            shape(poly([(6, 55), (44, 74), (45, 90), (7, 70)]), p.deep, shade: 0)
            shape(poly([(45, 75), (93, 51), (93, 64), (45, 88)]), Hue.white, shade: 0.06, line: 0.8) { for k in 0..<3 { line([(45, 79 + CGFloat(k) * 3.4), (93, 55 + CGFloat(k) * 3.4)], 0.5, Hue.straw.deep) } }
            line([(44, 91), (96, 66)], 2.4, p.deep)
            shape(poly([(6, 54), (54, 31), (96, 49), (45, 75)]), p.main, shade: 0.05)
            outline(poly([(17, 54), (54, 37), (85, 50), (46, 68)]), 1, Hue.brass)
            moved(50, 52.5) { c.concatenate(CGAffineTransform(a: 1, b: 0.32, c: -0.9, d: 0.5, tx: 0, ty: 0)); shape(moon(0, 0, 13), Hue.brass, shade: 0, line: 0.9) }
            for y in [62, 69] as [CGFloat] { line([(14, y + 3), (38, y + 15)], 1.1, Hue.brass) }
            shape(poly([(70, 62), (76, 59), (80, 76), (75, 74), (72, 79)]), PaintBox.toy.main, shade: 0, line: 0.8)
        case 4:
            for (i, (x, w, t)) in [(16, 66, p.main), (22, 58, Hue.straw), (15, 62, p.deep), (25, 52, Hue.cream), (19, 56, p.main)].enumerated() as EnumeratedSequence<[(Int, Int, Tone)]> {
                book(CGFloat(x), 79 - CGFloat(i) * 12.5, CGFloat(w), 13, t)
                line([(CGFloat(x) + 18, 85 - CGFloat(i) * 12.5), (CGFloat(x) + 40, 85 - CGFloat(i) * 12.5)], 1, i == 1 || i == 3 ? p.main : Hue.brass)
            }
            for s in [-1, 1] as [CGFloat] { shape(oval(47 + s * 13, 20, 10, 8.5), Hue.white.alpha(0.75), shade: 0, line: 1.3) }
            line([(44, 18), (47, 16), (50, 18)], 1.3); line([(70, 18), (80, 22), (84, 28)], 1.2)
        case 5:
            for (i, (h, t)) in [(30, p.main), (37, Hue.straw), (28, PaintBox.toy.main), (35, p.deep), (30, Hue.cream)].enumerated() as EnumeratedSequence<[(CGFloat, Tone)]> { book(13 + CGFloat(i) * 12.6, 68 - h, 12.4, h, t) }
            rotated(13, 82, 68) { book(77, 37, 12.4, 33, p.pale) }
            wood(box(4, 58, 92, 34, 3), p.main, grain: 0)
            for y in [69, 80] as [CGFloat] { line([(5, y), (95, y)], 1, p.deep) }
            for x in [9, 91] as [CGFloat] { for y in [63, 75, 87] as [CGFloat] { dot(x, y, 1.3, Hue.brass) } }
            shape(box(36, 65, 28, 17, 2), Hue.white, shade: 0, line: 0.8); shape(heart(50, 73.5, 5), PaintBox.toy.main, shade: 0, line: 0.6)
        case 6:
            wood(box(12, 5, 76, 88, 3), p.main, grain: 0)
            let rows: [[(CGFloat, CGFloat, Tone)]] = [
                [(9, 19, p.deep), (8, 21, Hue.straw), (10, 17, p.pale), (8, 20, PaintBox.toy.main), (9, 18, p.deep)],
                [(8, 20, Hue.white), (10, 18, p.deep), (8, 21, p.pale)],
                [(10, 18, p.pale), (8, 21, p.deep), (9, 19, Hue.brass), (9, 20, p.deep)],
            ]
            for (s, row) in rows.enumerated() {
                let top = 11 + CGFloat(s) * 27
                shape(box(18, top, 64, 23, 1), Hue.cream, shade: 0, line: 0.7)
                var x: CGFloat = 20
                for (w, h, t) in row { book(x, top + 23 - h, w, h, t); x += w + 0.6 }
                if s == 1 { pot(66, top + 23, 15, 10, Hue.straw); leafAt(66, top + 13, -55, 11, PaintBox.green.main); leafAt(66, top + 13, -125, 11, PaintBox.green.main) }
                if s == 2 { rotated(16, 62, top + 23) { book(60, top + 4, 9, 19, p.main) } }
            }
        case 7: readingCorner()
        default: littleLibrary()
        }
    }

    /// An open book lying with its spine at (x, y).
    private func openBook(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        moved(x, y, scale: k) {
            shape(blob([(-17, 3), (-15, -7), (-1, -3), (1, -3), (15, -7), (17, 3), (0, 7)], tension: 0.25), PaintBox.toy.main, shade: 0)
            for s in [-1, 1] as [CGFloat] {
                shape(blob([(0, -4), (s * 6, -8.5), (s * 14, -8.5), (s * 15.5, 0.5), (s * 7, 0), (0, 4)], tension: 0.45), Hue.white, shade: s > 0 ? 0.1 : 0, line: 0.9)
                for d in [-5, -2] as [CGFloat] { line([(s * 4, d), (s * 12, d - 0.8)], 0.6, PaintBox.paper.pale) }
            }
        }
    }

    private func readingCorner() {
        let p = PaintBox.paper
        shape(oval(50, 91, 46, 5), PaintBox.toy.main, shade: 0); outline(oval(50, 90.5, 39, 3.4), 0.9, Hue.straw)
        // The lamp looks over the shoulder of whoever sits there.
        glow(79, 36, 20, Hue.sunshine, 0.8)
        shape(oval(87, 89, 8.5, 3), Hue.brass, shade: 0); tube([(87, 88), (88, 40), (86, 18), (79, 11)], 3.2, Hue.brass, line: 0.8)
        shape(blob([(73, 6), (85, 6), (97, 32), (79, 37), (61, 32)], tension: 0.3), PaintBox.light.main, shade: 0.1)
        for x in [17, 65] as [CGFloat] { shape(box(x, 84, 7, 9, 2), PaintBox.wood.main, shade: 0) }
        shape(blob([(17, 60), (14, 34), (20, 16), (43, 9), (66, 16), (72, 34), (69, 60)], tension: 0.6), p.pale) { for (x, y) in [(31, 28), (43, 25), (55, 28), (37, 41), (49, 41)] as [(CGFloat, CGFloat)] { dot(x, y, 1.8, p.main) } }
        for s in [-1, 1] as [CGFloat] { shape(blob([(43 + s * 25, 22), (43 + s * 33, 26), (43 + s * 33, 46), (43 + s * 25, 54)], tension: 0.6), p.main, shade: 0.12) }
        cloth(blob([(30, 38), (43, 41), (57, 37), (59, 59), (43, 62), (28, 60)], tension: 0.6), Fabric(Hue.white, .dots, accent: PaintBox.toy.main), scale: 0.85)
        shape(box(19, 60, 48, 16, 6), Hue.white, shade: 0.1); shape(box(17, 72, 52, 15, 3), p.pale)
        for s in [-1, 1] as [CGFloat] { shape(blob([(43 + s * 22, 50), (43 + s * 36, 49), (43 + s * 38, 58), (43 + s * 35, 87), (43 + s * 24, 87), (43 + s * 22, 62)], tension: 0.4), p.pale, shade: s > 0 ? 0.16 : 0.08) }
        shape(blob([(64, 48), (81, 48), (83, 70), (80, 79), (66, 77), (64, 62)], tension: 0.3), PaintBox.wool.main, shade: 0.12) { for y in [56, 67] as [CGFloat] { paint(box(60, y, 30, 4, 0), Hue.white) } }
        openBook(43, 62, 0.95)
        for (i, (w, t)) in ([(19, PaintBox.toy.main), (16, Hue.straw)] as [(CGFloat, Tone)]).enumerated() { book(3 + CGFloat(i) * 2, 85 - CGFloat(i) * 7, w, 7, t) }
    }

    private func littleLibrary() {
        let p = PaintBox.paper
        func row(_ from: CGFloat, _ floor: CGFloat, _ list: [(CGFloat, CGFloat, Tone)]) { var x = from; for (w, h, t) in list { book(x, floor - h, w, h, t); x += w + 0.5 } }
        for x in [15, 78] as [CGFloat] { shape(box(x, 88, 9, 6, 2), p.deep, shade: 0) }
        shape(arch(9, 17, 82, 73, rise: 33), p.main)
        let inner = arch(16, 24, 68, 62, rise: 27)
        shape(inner, Hue.cream, shade: 0, line: 0.9) {
            glow(50, 40, 34, Hue.sunshine, 0.4)
            row(27, 45.5, [(8, 13, p.deep), (7, 15, PaintBox.toy.main), (9, 17, p.main), (7, 18, Hue.straw), (8, 16, p.pale), (8, 14, p.deep)])
            row(17, 65.5, [(9, 15, p.main), (7, 17, Hue.white), (8, 14, p.deep), (9, 16, Hue.brass), (8, 17, p.pale), (7, 14, p.deep), (9, 16, PaintBox.toy.main)])
            row(17, 86, [(8, 17, Hue.straw), (9, 15, p.deep), (8, 17, p.main), (7, 15, p.pale), (9, 17, p.deep), (8, 14, Hue.white), (9, 16, p.main), (8, 15, p.deep)])
            for y in [45.5, 65.5] as [CGFloat] { wood(box(14, y, 72, 4, 0), p.main, grain: 0) }
        }
        outline(inner, 0.9)
        for x in [64, 79] as [CGFloat] { tube([(x + 7, 94), (x - 1, 26)], 3.6, PaintBox.wood.pale, line: 0.9) }
        for i in 0..<5 { let y = 38 + CGFloat(i) * 11.5, x = 65.4 + (y - 38) * 0.118; line([(x, y), (x + 15, y)], 2.6, PaintBox.wood.main) }
        moved(13, -13.5, scale: 0.36) { cat(CatLook(coat: .cream, marks: 2), .loaf, 0) }
    }
}
