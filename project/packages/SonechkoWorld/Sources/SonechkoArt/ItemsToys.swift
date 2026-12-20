import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Toys: built from circles, painted red

    func toyItem(_ tier: Int) {
        let p = PaintBox.toy
        func wheel(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            shape(oval(x, y, r, r), p.deep)
            shape(oval(x, y, r * 0.45, r * 0.45), Hue.brass, shade: 0, line: 0.7)
        }

        switch tier {
        case 1:
            line([(5, 40), (16, 52), (34, 64), (56, 68), (78, 58), (92, 40), (96, 30)], 1.3, Hue.brass.deep)
            func bead(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, _ tilt: CGFloat) {
                shape(oval(x, y, r, r), t)
                rotated(tilt, x, y) { for s in [-1, 1] as [CGFloat] { paint(oval(x + s * r * 0.86, y, r * 0.16, r * 0.34), t.deep) } }
                paint(oval(x - r * 0.3, y - r * 0.42, r * 0.26, r * 0.16), Hue.white.alpha(0.85))
            }
            bead(19, 55, 11, Hue.cream, 40)
            bead(81, 55, 12, Hue.brass, -42)
            bead(50, 66, 22, p.main, 0)
            for (x, y) in [(42, 62), (54, 56), (60, 70), (46, 76)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 3, 3), Hue.cream) }
        case 2:
            rotated(32, 50, 50) {
                tube([(50, 48), (50, 80)], 7, Hue.straw)
                outline(oval(50, 90, 8, 8), 3, Hue.straw); outline(oval(50, 90, 10, 10), 0.8); outline(oval(50, 90, 6, 6), 0.7)
                for s in [-1, 1] as [CGFloat] { shape(blob([(50, 55), (50 + s * 15, 48), (50 + s * 16, 61)], tension: 0.9), Hue.cream, shade: 0.1, line: 0.9) }
                shape(oval(50, 27, 25, 24), p.main) { paint(box(20, 21, 60, 12, 0), Hue.cream); for x in [32, 44, 56, 68] as [CGFloat] { dot(x, 27, 2.6, p.deep) } }
            }
            for l in [[(92, 12), (97, 22), (96, 34)], [(44, 8), (36, 12), (32, 20)]] as [[(CGFloat, CGFloat)]] { line(l, 1) }
        case 3:
            func block(_ x: CGFloat, _ y: CGFloat, _ t: Tone, _ tilt: CGFloat, _ letter: () -> Void) {
                rotated(tilt, x, y) {
                    shape(box(x - 18, y - 18, 36, 36, 5), t, shade: 0.1)
                    shape(box(x - 12.5, y - 12.5, 25, 25, 3), Hue.cream, shade: 0, line: 0.5)
                    letter()
                }
            }
            block(25, 72, p.main, 0) { line([(18, 80), (25, 63), (32, 80)], 1.9, p.deep, smooth: false); line([(21, 75), (29, 75)], 1.7, p.deep) }
            block(66, 73, p.pale, 3) { line([(72, 67), (66, 64), (60, 70), (61, 78), (67, 81), (73, 79)], 1.9, p.deep); line([(61, 73), (69, 73)], 1.7, p.deep) }
            block(45, 33, p.main, -11) { line([(45, 31), (45, 42)], 2, p.deep); for s in [-1, 1] as [CGFloat] { dot(45 + s * 4.4, 25.5, 2.1, p.deep) } }
        case 4:
            rotated(11, 50, 60) {
                tube([(50, 8), (50, 34)], 5, Hue.straw, line: 0.9)
                shape(oval(50, 8, 6.5, 5.5), p.main)
                shape(blob([(50, 26), (74, 33), (88, 46), (76, 62), (50, 92), (24, 62), (12, 46), (26, 33)], tension: 0.4), p.main) {
                    paint(blob([(0, 36), (50, 45), (100, 36), (100, 48), (50, 60), (0, 48)]), Hue.cream)
                    for x in [20, 35, 50, 65, 80] as [CGFloat] { dot(x, 52.5 - abs(x - 50) * 0.18, 3.2, PaintBox.wool.main) }
                    paint(blob([(0, 58), (50, 70), (100, 58), (100, 63), (50, 76), (0, 63)]), Hue.brass)
                }
            }
            for l in [[(8, 62), (4, 72), (10, 80)], [(90, 72), (93, 82), (86, 89)]] as [[(CGFloat, CGFloat)]] { line(l, 1) }
        case 5:
            for s in [-1, 1] as [CGFloat] {
                shape(oval(50 + s * 23, 82, 14, 11), p.main); shape(oval(50 + s * 24, 83, 7.5, 6), Hue.cream, shade: 0, line: 0.5)
                rotated(s * 24, 50 + s * 25, 58) { shape(oval(50 + s * 25, 58, 8.5, 14), p.main) }
                shape(oval(50 + s * 19, 13, 10, 10), p.main); paint(oval(50 + s * 19, 14, 5.6, 5.6), Hue.cream)
            }
            shape(oval(50, 68, 24, 24), p.main) { paint(oval(50, 72, 15, 16), Hue.cream) }
            shape(oval(50, 32, 27, 23), p.main, shade: 0.1); paint(oval(50, 40, 12.5, 9), Hue.cream)
            for s in [-1, 1] as [CGFloat] { dot(50 + s * 10, 29, 2.7, Hue.ink.deep); paint(oval(50 + s * 17, 37, 4, 2.4), p.pale) }
            paint(oval(50, 36, 3.8, 2.7), Hue.ink.deep); line([(46, 43), (50, 45), (54, 43)], 0.8)
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 55), (50 + s * 14, 49), (50 + s * 14, 62)], tension: 0.7), PaintBox.clay.main, shade: 0, line: 0.9) }
            shape(oval(50, 55.5, 4, 3.6), PaintBox.clay.deep, shade: 0, line: 0.8)
            for (x, y) in [(60, 74), (64, 80)] as [(CGFloat, CGFloat)] { line([(x - 3, y), (x + 3, y - 1)], 0.8, p.deep) }
        case 6:
            for (x, y, r) in [(22, 18, 6), (34, 10, 8), (50, 8, 6)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x, y, r, r * 0.85), Hue.white, shade: 0.1, line: 0.8) }
            shape(box(50, 34, 40, 42, 4), p.main); shape(box(58, 42, 22, 17, 3), Hue.cream, shade: 0, line: 0.8); line([(69, 42), (69, 59)], 0.7)
            shape(box(45, 26, 50, 9, 4), PaintBox.wool.main)
            shape(blob([(14, 50), (58, 50), (58, 76), (14, 76), (9, 63)], tension: 0.35), p.main) { for x in [26, 42] as [CGFloat] { paint(box(x, 46, 4.5, 34, 0), Hue.brass) } }
            shape(oval(13, 63, 6, 11), Hue.cream, shade: 0, line: 0.8)
            shape(blob([(20, 50), (16, 28), (36, 28), (32, 50)], tension: 0.25), Hue.brass)
            shape(box(4, 74, 90, 7, 3), p.deep, shade: 0)
            wheel(22, 83, 9); wheel(42, 83, 9); wheel(74, 80, 12)
        case 7: rockingHorse(52.5, 92, 0.92, coat: p.main, mane: Hue.cream, rocker: Hue.brass, cloth: Fabric(Hue.cream, .dots, accent: PaintBox.wool.main))
        default:
            shape(box(66, 12, 10, 22, 1), p.deep, shade: 0)
            shape(box(13, 40, 74, 50, 2), p.main)
            shape(poly([(5, 43), (50, 6), (95, 43)]), p.deep, shade: 0.08) { for r in 0..<5 { for c in 0..<11 { outline(oval(0 + CGFloat(c) * 10 + CGFloat(r % 2) * 5, 8 + CGFloat(r) * 8, 5, 4.4), 0.5, p.pale) } } }
            shape(oval(50, 29, 7.5, 7.5), Hue.cream, shade: 0, line: 0.9); line([(50, 22), (50, 36)], 0.6); line([(43, 29), (57, 29)], 0.6)
            let rooms: [(CGFloat, CGFloat, Tone)] = [(18, 46, Hue.cream), (52, 46, PaintBox.light.main), (18, 69, PaintBox.clay.pale), (52, 69, PaintBox.curio.main)]
            for (x, y, t) in rooms { shape(box(x, y, 30, 19, 1.5), t, shade: 0.06, line: 0.9) }
            shape(box(21, 56, 18, 7, 2), PaintBox.wood.pale, shade: 0, line: 0.6); shape(box(21, 53, 7, 5, 2), Hue.white, shade: 0, line: 0.6)
            line([(67, 46), (67, 52)], 0.6); shape(poly([(62, 57), (72, 57), (69, 51), (65, 51)]), Hue.white, shade: 0, line: 0.6)
            shape(box(25, 79, 16, 2.6, 1), PaintBox.wood.main, shade: 0, line: 0.6); line([(33, 81), (33, 87)], 1)
            for (x, r) in [(61, 2.6), (70, 2.6)] as [(CGFloat, CGFloat)] { paint(oval(x, 79, r, r), Hue.white) ; dot(x + 0.5, 79, 1.1) }
            shape(box(8, 88, 84, 5, 2), PaintBox.green.main, shade: 0)
        }
    }
}
