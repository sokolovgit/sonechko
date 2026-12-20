import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Curiosities: dark, with one ring or dial of brass

    func curioItem(_ tier: Int) {
        let p = PaintBox.curio
        func notes(_ spots: [(CGFloat, CGFloat)]) { for (x, y) in spots { paint(oval(x, y, 3.2, 2.5), Hue.ink); line([(x + 2.6, y), (x + 2.6, y - 12), (x + 8, y - 9)], 1, smooth: false) } }

        switch tier {
        case 1:
            rotated(-38, 50, 50) {
                let bow = [(50, 14), (37, 28), (63, 28)].reduce(oval(50, 26, 10, 10)) { $0.union(oval($1.0, $1.1, 12, 12)) }
                tube([(50, 36), (50, 92)], 8, p.main)
                for (y, w) in [(74, 20), (86, 15)] as [(CGFloat, CGFloat)] { shape(box(52, y - 4.5, w, 9, 1.5), p.main) }
                shape(box(43, 40, 14, 6, 2), Hue.brass, shade: 0, line: 0.8)
                shape(bow, p.main)
                for (x, y) in [(50, 14), (37, 28), (63, 28)] as [(CGFloat, CGFloat)] { outline(oval(x, y, 5.6, 5.6), 2, Hue.brass) }
            }
            line([(17, 24), (10, 42), (16, 56)], 1.2, Hue.brass.deep)
            rotated(12, 18, 66) { shape(poly([(10, 60), (18, 54), (26, 60), (26, 80), (10, 80)]), Hue.cream, shade: 0.08); line([(14, 67), (22, 67)], 0.7); line([(14, 72), (20, 72)], 0.7); dot(18, 60, 1.5) }
        case 2:
            rotated(13, 58, 40) {
                shape(box(24, 14, 64, 46, 2), Hue.white, shade: 0.05)
                shape(wavy(76, 27, 8, 9, 10, dip: 0.88), PaintBox.toy.main, shade: 0, line: 0.7); paint(heart(76, 27, 3.4), Hue.white)
                for y in [22, 28] as [CGFloat] { line([(42, y), (50, y - 2), (58, y), (66, y - 2)], 0.8, p.pale) }
            }
            rotated(-6, 46, 64) {
                let w: CGFloat = 80, h: CGFloat = 50, x0: CGFloat = 4, y0: CGFloat = 41
                shape(box(x0, y0, w, h, 3), Hue.white, shade: 0.05)
                let picture = box(x0 + 4.5, y0 + 4.5, w - 9, h - 9, 1)
                shape(picture, p.pale, shade: 0, line: 0.7) {
                    shape(oval(58, 55, 9, 9), Hue.brass, shade: 0, line: 0.7)
                    paint(poly([(0, 78), (22, 50), (34, 64), (46, 54), (64, 74), (76, 60), (100, 84), (100, 100), (0, 100)]), p.main)
                    paint(poly([(22, 50), (27, 56), (22, 58), (17, 56)]), Hue.white)
                    paint(blob([(0, 76), (24, 72), (48, 80), (74, 73), (100, 80), (100, 100), (0, 100)]), p.deep)
                    for (x, k) in [(26, 1), (33, 0.8), (70, 0.9)] as [(CGFloat, CGFloat)] { paint(poly([(x, 82), (x + 4 * k, 82 - 13 * k), (x + 8 * k, 82)]), PaintBox.green.deep) }
                }
            }
        case 3:
            for (i, (x, y)) in ([(79, 35), (86, 42), (90, 51), (90, 61), (88, 71), (89, 81)] as [(CGFloat, CGFloat)]).enumerated() { rotated([45, 55, 80, 95, 95, 75][i], x, y) { let link = oval(x, y, 6.2, 3.6); outline(link, 3.4); outline(link, 1.8, Hue.brass) } }
            rotated(24, 90, 90) { shape(box(82, 87.5, 16, 4.6, 2), Hue.brass, shade: 0, line: 0.8) }
            rotated(-14, 28, 29) {
                shape(oval(28, 29, 24, 21), p.main); shape(oval(28, 29, 18.5, 15.5), p.pale, shade: 0.1, line: 0.8)
                shape(heart(28, 30, 8), PaintBox.cloth.main, shade: 0, line: 0.8)
            }
            rotated(40, 52, 61) { shape(oval(52, 25, 6.5, 6), Hue.brass, shade: 0); shape(oval(52, 25, 2.8, 2.4), p.deep, shade: 0, line: 0.7); shape(box(47, 29, 10, 8, 2), Hue.brass) }
            shape(oval(52, 61, 30, 30), p.main)
            shape(oval(52, 61, 23.5, 23.5), Hue.brass, shade: 0, line: 0.9)
            clockFace(52, 61, 19.5, 10.2)
        case 4:
            line([(12, 44), (4, 60), (12, 84)], 2, p.deep); line([(88, 44), (97, 56), (92, 70)], 2, p.deep)
            shape(box(10, 36, 80, 50, 7), p.main); paint(box(11, 48, 78, 24, 0), p.deep)
            shape(box(18, 26, 24, 12, 3), p.pale); shape(box(62, 28, 16, 9, 3), Hue.brass)
            shape(box(64, 41, 18, 10, 2), PaintBox.clay.pale, shade: 0, line: 0.8)
            shape(oval(48, 61, 22, 22), Hue.brass); shape(oval(48, 61, 16, 16), p.deep, shade: 0); shape(oval(48, 61, 10, 10), PaintBox.clay.main, shade: 0.2); dot(44, 57, 3, Hue.white)
            rotated(10, 82, 84) { shape(box(70, 76, 28, 15, 1), Hue.silver, shade: 0.06, line: 0.9); for k in 0..<5 { for y in [79, 88] as [CGFloat] { paint(box(72 + CGFloat(k) * 5.4, y - 1, 2.6, 2, 0), p.deep) } } }
        case 5:
            shape(poly([(22, 46), (74, 46), (79, 8), (17, 8)]), p.main)
            shape(poly([(28, 44), (68, 44), (72, 13), (24, 13)]), Hue.silver, shade: 0, line: 0.8)
            // On one toe, with her arms in a ring above her head.
            for s in [-1, 1] as [CGFloat] { line([(48 + s * 2.4, 26), (48 + s * 9.5, 17), (48 + s * 6, 8), (48 + s * 1, 5.5)], 1.7, 0xF7D2B2) }
            line([(48, 38), (48, 47)], 2, 0xF7D2B2)
            shape(blob([(48, 30), (57, 35), (66, 37), (60, 42), (48, 43), (36, 42), (30, 37), (39, 35)], tension: 0.6), PaintBox.cloth.main, shade: 0.08, line: 0.85)
            shape(blob([(44.6, 24), (51.4, 24), (50.6, 32), (45.4, 32)], tension: 0.3), PaintBox.cloth.deep, shade: 0, line: 0.8)
            shape(oval(48, 9.6, 2.9, 2.7), PaintBox.wood.main, shade: 0, line: 0.8)
            shape(oval(48, 17.2, 5.8, 5.9), 0xF7D2B2, shade: 0, line: 0.85); paint(blob([(42.3, 17), (43.4, 12.4), (48, 11.2), (52.6, 12.4), (53.7, 17), (48, 14.2)], tension: 0.6), PaintBox.wood.main)
            for s in [-1, 1] as [CGFloat] { line([(48 + s * 2.6 - 1.3, 17.6), (48 + s * 2.6, 18.5), (48 + s * 2.6 + 1.3, 17.6)], 0.6); dot(48 + s * 3.9, 20, 0.9, PaintBox.cloth.deep) }
            shape(box(14, 46, 66, 42, 4), p.main); line([(15, 54), (79, 54)], 1, p.deep)
            shape(oval(47, 71, 11.5, 11.5), Hue.brass); shape(heart(47, 71.5, 5.4), p.deep, shade: 0, line: 0)
            line([(80, 70), (89, 70), (89, 58)], 2.2, Hue.brass.deep); shape(oval(89, 55, 4.4, 4.4), PaintBox.toy.main)
            for x in [20, 74] as [CGFloat] { shape(oval(x, 90, 5, 3), Hue.brass, shade: 0, line: 0.8) }
        case 6:
            wood(box(24, 66, 66, 26, 4), PaintBox.wood.deep, grain: 0); shape(box(44, 74, 26, 10, 2), Hue.brass, shade: 0, line: 0.8)
            shape(oval(56, 66, 31, 7), Hue.ink.deep, shade: 0); outline(oval(56, 66, 21, 4.4), 0.5, p.pale); shape(oval(56, 66, 8, 2.6), PaintBox.toy.main, shade: 0, line: 0.5)
            tube([(84, 66), (91, 50), (80, 42)], 6, Hue.brass)
            shape(blob([(82, 46), (70, 52), (52, 46), (34, 56), (22, 34), (36, 10), (54, 16), (72, 26), (86, 38)], tension: 0.5), p.main) {
                for a in [(40, 20), (50, 22), (52, 38), (42, 46)] as [(CGFloat, CGFloat)] { line([(82, 43), (64, (a.1 + 42) / 2), a], 0.8, p.deep) }
            }
            rotated(14, 31, 33) { shape(wavy(31, 33, 15, 25, 8, dip: 0.88), p.pale, shade: 0, line: 1); shape(oval(32, 33, 8, 15), p.deep, shade: 0, line: 0) }
            notes([(10, 74), (8, 54)])
        case 7:
            shape(box(24, 82, 52, 11, 3), p.deep)
            shape(box(30, 38, 40, 46, 2), p.main)
            shape(box(37, 45, 26, 34, 8), PaintBox.clay.pale, shade: 0, line: 0.8)
            line([(50, 45), (52, 64)], 1.2, Hue.brass.deep); shape(oval(52.5, 67, 7, 7), Hue.brass, shade: 0.15, line: 0.8)
            shape(blob([(22, 42), (22, 20), (34, 13), (50, 4), (66, 13), (78, 20), (78, 42)], tension: 0.35), p.main)
            shape(oval(50, 27, 16.5, 16.5), Hue.brass, shade: 0); clockFace(50, 27, 12.5, 8)
            for x in [25, 75] as [CGFloat] { shape(oval(x, 15, 3.6, 4.6), Hue.brass, shade: 0, line: 0.8) }
        case 8:
            for (a, b) in [(22, 93), (70, 93), (48, 95)] as [(CGFloat, CGFloat)] { tube([(46, 58), (a, b)], 5, PaintBox.wood.deep) }
            rotated(-30, 46, 52) {
                shape(box(4, 46, 24, 13, 3), p.deep)
                shape(box(24, 42, 34, 21, 3), p.main); shape(box(22, 41, 6, 23, 2), Hue.brass, shade: 0, line: 0.9)
                shape(box(56, 38, 32, 29, 4), p.main); shape(box(54, 37, 6, 31, 2), Hue.brass, shade: 0, line: 0.9)
                shape(box(84, 35, 8, 35, 3), p.deep); line([(30, 46), (50, 46)], 1.4, p.pale); line([(64, 43), (80, 43)], 1.4, p.pale)
            }
            shape(oval(46, 58, 7, 7), Hue.brass); star(16, 30, 7, PaintBox.light.main, line: 0.8); star(34, 12, 5, PaintBox.light.main, line: 0.8)
        case 9: globe()
        default: orrery()
        }
    }

    private func globe() {
        let p = PaintBox.curio, x: CGFloat = 46, y: CGFloat = 43
        shape(blob([(22, 95), (28, 87), (42, 84), (50, 84), (64, 87), (70, 95)], tension: 0.5), p.deep)
        tube([(46, 79), (46, 86)], 6, Hue.brass)
        let arm = path { $0.addArc(center: CGPoint(x: x, y: y), radius: 36.5, startAngle: -1.15, endAngle: 1.99, clockwise: false) }
        shape(arm.copy(strokingWithWidth: 4.4, lineCap: .round, lineJoin: .round, miterLimit: 2), Hue.brass, shade: 0.1)
        shape(oval(x, y, 33, 33), p.main, shade: 0.12) {
            rotated(-14, x, y) {
                for land in [
                    [(38, 39), (39, 30), (45, 25), (54, 20), (65, 21), (75, 31), (79, 43), (72, 50), (67, 46), (61, 42), (53, 40), (46, 42)],
                    [(43, 46), (53, 44), (62, 48), (68, 54), (61, 61), (58, 70), (52, 72), (49, 62), (42, 57), (39, 51)],
                    [(13, 35), (19, 22), (29, 16), (33, 23), (27, 31), (23, 40), (16, 43)], [(17, 51), (26, 50), (32, 57), (27, 68), (21, 71), (17, 62)],
                ] as [[(CGFloat, CGFloat)]] { shape(blob(land, tension: 0.6), Hue.cream, shade: 0.06, line: 0.9) }
            }
            for (a, b) in [(21, 60), (69, 66), (41, 72), (72, 58)] as [(CGFloat, CGFloat)] { line([(a - 5, b), (a - 1.6, b - 1.6), (a + 1.6, b), (a + 5, b - 1.6)], 0.8, p.pale) }
            paint(blob([(20, 42), (23, 27), (34, 17), (30, 27), (24, 40)], tension: 0.8), Hue.white.alpha(0.28))
        }
        for (a, b) in [(61, 9.6), (31, 76.4)] as [(CGFloat, CGFloat)] { shape(oval(a, b, 3.4, 3.4), Hue.brass, shade: 0, line: 0.9) }
        line([(57, 34), (57, 27)], 1.2); shape(heart(57, 23, 5.4), PaintBox.toy.main, shade: 0.1, line: 0.9)
        for k in 0..<5 { let t = CGFloat(k) / 5; dot(62 + t * 20, 27 - sin(t * .pi) * 9 - t * 4, 1, Hue.white) }
        rotated(-18, 88, 20) { shape(poly([(79, 24), (98, 16), (88, 29), (87, 25)]), Hue.white, shade: 0, line: 0.95); line([(87, 25), (98, 16)], 0.7) }
    }

    private func orrery() {
        let p = PaintBox.curio
        func track(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ width: CGFloat, tilt: CGFloat, front: Bool) {
            rotated(tilt, x, y) { clipped(box(-30, front ? y : y - 80, 160, 80, 0)) { shape(oval(x, y, rx, ry).copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2), Hue.brass, shade: 0, line: 0.7) } }
        }
        func planet(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, _ ink: Tone = Hue.white) {
            shape(oval(x, y, r, r), t, shade: 0.16); paint(oval(x - r * 0.35, y - r * 0.5, r * 0.26, r * 0.15), Hue.white.alpha(0.7))
            for s in [-1, 1] as [CGFloat] { dot(x + s * r * 0.36, y + r * 0.04, 1, ink) }
            line([(x - r * 0.24, y + r * 0.34), (x, y + r * 0.48), (x + r * 0.24, y + r * 0.34)], 0.8, ink)
        }
        let tracks: [(CGFloat, CGFloat)] = [(22, 7), (40, 14.5)]
        for (a, b) in tracks { track(50, 40, a, b, 1.9, tilt: -9, front: false) }
        shape(oval(31, 31, 4.6, 4.6), PaintBox.cloth.main, shade: 0.16)
        tube([(50, 78), (50, 46)], 4, Hue.brass)
        sun(50, 28, 10)
        for (a, b) in tracks { track(50, 40, a, b, 1.9, tilt: -9, front: true) }
        planet(86, 40, 7.6, PaintBox.clay.main, Hue.ink); planet(34, 55, 6.6, p.pale); planet(67, 54, 10, p.main)
        track(15, 38, 13, 4.2, 2, tilt: -16, front: false); planet(15, 38, 9.4, p.main); track(15, 39, 13, 4.2, 2, tilt: -16, front: true)

        shape(blob([(20, 74), (80, 74), (85, 90), (15, 90)], tension: 0.15), p.main); shape(box(11, 88, 78, 7, 2), p.deep, shade: 0.1); shape(box(17, 71, 66, 5.6, 2), p.deep, shade: 0.1)
        for (x, r, n) in [(44.4, 5.4, 9), (54.4, 3.9, 7)] as [(CGFloat, CGFloat, Int)] {
            for k in 0..<n { rotated(CGFloat(k) / CGFloat(n) * 360, x, 82) { shape(box(x - 1.2, 82 - r - 1.5, 2.4, 3.6, 0.4), Hue.brass, shade: 0, line: 0.6) } }
            shape(oval(x, 82, r, r), Hue.brass, shade: 0.06, line: 0.8); shape(oval(x, 82, r * 0.36, r * 0.36), p.deep, shade: 0, line: 0.7)
        }
        line([(82, 82), (92, 82), (92, 73)], 2, Hue.brass.deep, smooth: false); shape(oval(92, 71, 3.6, 3.6), PaintBox.toy.main, shade: 0.1, line: 0.9)
    }
}
