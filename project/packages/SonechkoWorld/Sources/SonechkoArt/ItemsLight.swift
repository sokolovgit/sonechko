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
            flame(50, 24, 1.15)
        case 3:
            glow(50, 56, 44, Hue.sunshine, 0.7)
            outline(blob([(25, 30), (28, 10), (50, 3), (72, 10), (75, 30)], closed: false), 1.5, Hue.slate)
            let jar = blob([(29, 34), (71, 34), (80, 49), (79, 90), (21, 90), (20, 49)], tension: 0.4)
            shape(jar, p.pale, shade: 0.06) {
                paint(box(0, 30, 100, 70, 0), p.main.alpha(0.55)); glow(50, 56, 34, Hue.white, 0.9)
                shape(blob([(35, 92), (34, 74), (40, 69), (60, 69), (66, 74), (65, 92)], tension: 0.4), Hue.white, shade: 0.14, line: 0.95)
                shape(blob([(34, 74), (40, 68), (60, 68), (66, 74), (63, 82), (59, 76), (54, 77), (51, 84), (46, 76), (39, 78)], tension: 0.7), p.main, shade: 0, line: 0.8)
                line([(50, 70), (50, 64)], 1.2)
            }
            flame(50, 57, 1.15)
            line([(28, 48), (27, 74)], 2, Hue.white)
            shape(box(24, 22, 52, 10, 4), Hue.silver)
            for y in [33.5, 37] as [CGFloat] { tube([(28, y), (50, y + 1), (72, y)], 3, 0xE2C48C, line: 0.75) }
            line([(70, 37), (76, 45)], 0.9)
            rotated(-16, 78, 54) { shape(heart(78, 54, 10), Hue.white, shade: 0.08, line: 0.95); dot(78, 53.5, 4, PaintBox.berry.main) }
        case 4:
            handle(84, 78, 9, 9, 4.8, p.deep)
            shape(blob([(7, 77), (42, 72), (77, 77), (69, 90), (42, 94), (15, 90)], tension: 0.6), p.main)
            shape(oval(42, 77, 34, 7.4), Hue.white, shade: 0)
            shape(blob([(32, 76), (29, 63), (55, 63), (52, 76)], tension: 0.3), p.main)
            shape(box(33, 35, 18, 33, 3), Hue.white)
            shape(blob([(32, 37), (42, 32), (52, 37), (52, 48), (48.5, 52), (45, 43), (40, 42), (38, 58), (33.5, 56)], tension: 0.7), p.pale, shade: 0, line: 0.8)
            line([(42, 34), (42, 27)], 0.9)
            flame(42, 20, 1.1, halo: 18)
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
            glow(50, 37, 38, Hue.sunshine, 0.55)
            shape(box(34, 84, 32, 8, 3), Hue.bark)
            shape(blob([(43, 52), (57, 52), (66, 69), (59, 85), (41, 85), (34, 69)]), PaintBox.wool.main) {
                for (x, y) in [(42, 66), (52, 72), (60, 64), (48, 81)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.6, 2.6), Hue.white) }
            }
            line([(50, 52), (50, 44)], 1.6, Hue.brass)
            shade(50, 10, top: 17, hem: 36, high: 34, waves: 6)
        case 7:
            let oak = PaintBox.wood
            shape(oval(49, 89, 43, 6), p.main, shade: 0) { glow(40, 88, 30, Hue.white, 0.9) }; outline(oval(49, 88.6, 36, 4.2), 1, Hue.white)
            glow(40, 42, 42, Hue.sunshine, 0.6)
            for x in [67, 87] as [CGFloat] { tube([(x, 64), (x, 88)], 4, oak.main, line: 0.9) }
            shape(oval(77, 62, 16.5, 4.6), oak.pale, shade: 0.1)
            book(66, 53, 22, 6, PaintBox.toy.main); book(68, 47.5, 18, 5.5, p.deep)
            shape(oval(40, 88, 13, 4), oak.deep, shade: 0)
            tube([(40, 36), (40, 87)], 4.4, oak.deep, line: 0.8)
            shape(oval(40, 43, 7.5, 6), Hue.white, shade: 0, line: 0.8)
            shade(40, 5, top: 18, hem: 34, high: 33, waves: 7)
            line([(56, 44), (57, 55)], 0.8); dot(57, 57, 2.3, Hue.brass)
        case 8:
            glow(50, 48, 50, Hue.sunshine, 0.5)
            line([(50, 3), (50, 24)], 1.6, Hue.brass.shade)
            for s in [-1, 1] as [CGFloat] {
                tube([(50, 68), (50 + s * 20, 76), (50 + s * 36, 58)], 5, Hue.white, line: 0.8)
                tube([(50, 60), (50 + s * 10, 64), (50 + s * 18, 46)], 5, Hue.white, line: 0.8)
            }
            tube([(50, 28), (50, 72)], 10, Hue.white)
            for (x, y, k) in [(32, 24, 1), (68, 24, 1), (50, 12, 1), (14, 36, 1.1), (86, 36, 1.1)] as [(CGFloat, CGFloat, CGFloat)] { shade(x, y, top: 5 * k, hem: 10.5 * k, high: 17 * k, waves: 2) }
            for (x, y) in [(50, 82), (33, 80), (67, 80), (14, 68), (86, 68)] as [(CGFloat, CGFloat)] { shape(blob([(x, y - 7), (x + 6, y + 2), (x, y + 10), (x - 6, y + 2)]), PaintBox.clay.main, shade: 0.15, line: 0.7) }
        case 9: lanternTree()
        case 10: sunflowerWindow()
        case 11: lighthouse()
        default: littleMoon()
        }
    }

    private func lanternTree() {
        let p = PaintBox.light, bark = PaintBox.wood.deep
        func lantern(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
            glow(x, y, r * 1.5, Hue.sunshine, 0.6)
            shape(oval(x, y, r, r * 0.9), t, shade: 0.12, line: 0.9) { paint(oval(x - r * 0.3, y - r * 0.15, r * 0.28, r * 0.42), Hue.white.alpha(0.85)) }
            outline(oval(x, y, r * 0.42, r * 0.88), 0.5, p.deep.shade)
            for s in [-1, 1] as [CGFloat] { shape(box(x - r * 0.45, y + s * r * 0.92 - 1.5, r * 0.9, 3, 1), PaintBox.toy.main, shade: 0, line: 0.7) }
        }
        glow(50, 42, 43, Hue.sunshine, 0.45)
        shape(blob([(20, 92), (30, 86), (50, 82), (70, 85), (82, 92), (50, 95)], tension: 0.7), PaintBox.wool.deep, shade: 0.1) { for (x, y) in [(29, 91), (37, 88), (66, 88), (74, 92)] as [(CGFloat, CGFloat)] { for d in [-2, 0, 2] as [CGFloat] { line([(x + d * 0.5, y + 1), (x + d, y - 3)], 0.8, PaintBox.wool.pale) } } }
        for twig in [[(50, 66), (30, 46), (13, 38)], [(50, 62), (36, 36), (24, 13)], [(50, 60), (52, 30), (47, 7)], [(52, 62), (62, 32), (73, 8)], [(52, 66), (72, 46), (88, 22)], [(52, 70), (74, 58), (92, 46)]] as [[(CGFloat, CGFloat)]] {
            line(twig, 2.6, Hue.ink)
            if let (x, y) = twig.last { shape(blob([(x, y - 5), (x + 2.6, y), (x, y + 2), (x - 2.6, y)], tension: 0.6), Hue.white, shade: 0, line: 0.7) }
        }
        shape(blob([(39, 90), (46, 78), (46, 64), (42, 54), (51, 60), (61, 53), (55, 66), (55, 78), (62, 90), (50, 88)], tension: 0.5), bark)
        for (x, y, r, t) in [(14, 52, 10, p.main), (27, 30, 10.5, p.pale), (48, 19, 10, p.main), (70, 24, 11, p.main), (85, 41, 9.5, p.deep), (87, 64, 8.5, p.main), (35, 57, 9.5, p.deep), (59, 47, 11, p.pale)] as [(CGFloat, CGFloat, CGFloat, Tone)] { lantern(x, y, r, t) }
        for s in [-1, 1] as [CGFloat] { rotated(-20, 69, 70) { shape(blob([(69, 70), (69 + s * 5, 66), (69 + s * 5.6, 71), (69 + s * 2.6, 73.5)], tension: 0.7), Hue.white, shade: 0, line: 0.7) } }
    }

    private func sunflowerWindow() {
        let p = PaintBox.light
        func arch(_ e: CGFloat) -> CGPath {
            path { c in
                c.move(to: CGPoint(x: 18 + e, y: 80 - e))
                c.addLine(to: CGPoint(x: 18 + e, y: 40))
                c.addCurve(to: CGPoint(x: 50, y: 4 + e * 1.3), control1: CGPoint(x: 18 + e, y: 22), control2: CGPoint(x: 36, y: 10 + e))
                c.addCurve(to: CGPoint(x: 82 - e, y: 40), control1: CGPoint(x: 64, y: 10 + e), control2: CGPoint(x: 82 - e, y: 22))
                c.addLine(to: CGPoint(x: 82 - e, y: 80 - e))
                c.closeSubpath()
            }
        }
        for (i, t) in [p.main, PaintBox.clay.main, p.main, p.deep, PaintBox.cloth.deep, p.main, PaintBox.green.main, p.main].enumerated() {
            let x = 18 + CGFloat(i) * 8
            paint(poly([(x, 82), (x + 8, 82), (x + 17 + CGFloat(i) * 0.6, 96), (x + 8 + CGFloat(i) * 0.6, 96)]), t.alpha(0.85))
        }
        shape(arch(0), PaintBox.paper.pale)
        let x: CGFloat = 50, y: CGFloat = 39
        shape(arch(5), p.pale, shade: 0) {
            for i in 0..<12 {
                let a = (CGFloat(i) + 0.5) * .pi / 6, b = a + .pi / 6
                shape(poly([(x, y), (x + cos(a) * 60, y + sin(a) * 60), (x + cos(b) * 60, y + sin(b) * 60)]), [p.main, p.main, PaintBox.clay.main][i % 3], shade: 0, line: 1)
            }
            line([(50, 46), (50, 80)], 2.4, PaintBox.green.deep)
            leafAt(50, 72, -28, 24, PaintBox.green.main); leafAt(50, 74, 208, 24, PaintBox.green.main)
            for i in 0..<12 {
                let a = CGFloat(i) * 30
                rotated(a, x, y) { shape(blob([(x, y - 6), (x + 5, y - 13), (x, y - 22), (x - 5, y - 13)], tension: 0.5), i.isMultiple(of: 2) ? p.deep : 0xF7DA78, shade: 0, line: 1) }
            }
            shape(oval(x, y, 8, 8), PaintBox.wood.main, shade: 0, line: 1.1)
            for (dx, dy) in [(-3, -2), (2, -4), (0, 1), (4, 2), (-2, 4)] as [(CGFloat, CGFloat)] { dot(x + dx, y + dy, 1.1, p.deep) }
        }
        shape(box(12, 78, 76, 6, 2), PaintBox.paper.pale)
    }

    private func lighthouse() {
        let p = PaintBox.light, sea = PaintBox.clay, red = PaintBox.toy
        rotated(-7, 50, 25) {
            for s in [-1, 1] as [CGFloat] { for far in [45, 33] as [CGFloat] { paint(poly([(50 + s * 5, 21), (50 + s * far, 25 - far * 0.4), (50 + s * far, 25 + far * 0.4), (50 + s * 5, 29)]), p.main.alpha(0.42)) } }
        }
        glow(50, 25, 26, Hue.sunshine, 0.8)
        line([(78, 91), (85, 95), (90, 90), (94, 92)], 1.4)
        shape(box(90, 87, 6.5, 6, 1.5), Hue.white, shade: 0, line: 0.9); for y in [88.8, 91.4] as [CGFloat] { line([(96.5, y), (99, y)], 0.8) }
        shape(poly([(40, 36), (60, 36), (67, 90), (33, 90)]), p.main) { for y in [46, 68] as [CGFloat] { paint(poly([(30, y + 3), (70, y - 4), (70, y + 7), (30, y + 14)]), Hue.white) } }
        shape(blob([(45, 88), (45, 77), (50, 72), (55, 77), (55, 88)], tension: 0.4), red.main, shade: 0, line: 0.9); dot(53, 81, 0.9, Hue.brass)
        shape(oval(50, 58, 3.2, 4), sea.deep, shade: 0, line: 0.9)
        shape(box(43, 18, 14, 15, 1), Hue.white, shade: 0); paint(oval(50, 26, 4.4, 5.4), Hue.sunshine)
        for x in [46.5, 53.5] as [CGFloat] { line([(x, 18), (x, 33)], 0.7) }
        shape(box(35, 32, 30, 5, 1.5), red.main, shade: 0.1)
        shape(blob([(39, 19), (43, 11), (50, 7), (57, 11), (61, 19)], tension: 0.4), red.main)
        shape(oval(50, 5.4, 2.4, 2.4), Hue.brass, shade: 0, line: 0.8)
        shape(oval(48, 92, 36, 5), PaintBox.wood.deep, shade: 0)
        shape(frilled([(15, 85), (81, 85), (81, 91), (15, 91)], [6, 0, 1, 0], 2.6), sea.main, shade: 0) { line([(17, 89), (28, 87.4), (40, 89), (52, 87.4), (64, 89), (79, 87.4)], 1, Hue.white) }
        rotated(-6, 22, 80) { shape(poly([(12, 78), (32, 78), (28, 84), (16, 84)]), Hue.white, shade: 0.1, line: 0.9); shape(poly([(16.5, 78), (22, 70), (27.5, 78)]), Hue.white, shade: 0, line: 0.9) }
    }

    private func littleMoon() {
        let p = PaintBox.light
        glow(44, 43, 43, Hue.sunshine, 0.7)
        line([(52, 8), (70, 5), (86, 12), (91, 24)], 1.5, Hue.brass.deep)
        for (x, y, long, r, t) in [(64, 33, 27, 6.6, p.deep), (78, 45, 37, 5.2, Hue.white), (90, 36, 14, 4.6, p.deep)] as [(CGFloat, CGFloat, CGFloat, CGFloat, Tone)] { line([(x, y - long), (x, y - r)], 0.7, Hue.brass.deep); star(x, y, r, t, line: 0.9) }
        let moon = oval(44, 43, 38, 38).subtracting(oval(62, 34, 29.5, 29.5))
        shape(moon, p.main, shade: 0.05) {
            wash(box(0, 0, 100, 100, 0), p.pale.mixed(p.main, 0.6), p.deep)
            for (x, y, r) in [(15, 35, 4), (23, 66, 5), (51, 74, 3.4), (11, 49, 2.4), (31, 17, 3)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, r, r * 0.85), p.deep.shade.alpha(0.5)) }
        }
        line([(20, 47), (25, 51), (30.5, 48.5)], 1.4); for (a, b) in [((21.5, 49.5), (19.5, 52)), ((25.5, 51), (25.5, 54))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { line([a, b], 0.9) }
        paint(oval(23, 58.5, 4.2, 2.8), PaintBox.cloth.deep)
        line([(32, 59), (36.5, 63), (42, 62)], 1.3)
        line([(76, 63), (80, 66)], 0.8)
        rotated(14, 83, 72) { shape(poly([(78, 69), (83, 64.5), (88, 69), (88, 80), (78, 80)]), Hue.white, shade: 0, line: 0.9); paint(heart(83, 74.5, 2.8), PaintBox.toy.main); dot(83, 68, 0.8) }
        let cloud = ([(20, 85, 10), (36, 80, 13), (55, 82, 12), (72, 87, 9), (46, 89, 12)] as [(CGFloat, CGFloat, CGFloat)]).map { oval($0, $1, $2, $2 * 0.78) }
        shape(cloud.dropFirst().reduce(cloud[0]) { $0.union($1) }, Hue.white, shade: 0.1) { for (x, y, r) in [(30, 96, 15), (62, 97, 13)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, r, r * 0.5), PaintBox.clay.pale) } }
    }
}
