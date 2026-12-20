import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Wood

    func woodItem(_ tier: Int) {
        func leg(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, lean: CGFloat = 0, w: CGFloat = 6, _ t: Tone = Hue.wood) { wood(poly([(x, y), (x + w, y), (x + w - 1 + lean, y + h), (x + 1 + lean, y + h)]), t, grain: 0) }
        switch tier {
        case 1:
            shape(blob([(22, 62), (40, 44), (70, 40), (80, 52), (62, 68), (34, 74)]), Hue.wood) { line([(32, 64), (52, 54), (72, 50)], 0.6, Hue.bark) }
            shape(blob([(56, 30), (66, 24), (74, 30), (66, 36)]), Hue.sand, shade: 0)
            shape(blob([(26, 34), (34, 32), (36, 40), (28, 42)]), Hue.sand, shade: 0)
        case 2:
            rotated(-12, 50, 50) { wood(box(18, 38, 58, 24, 2), Hue.wood, grain: 2); shape(poly([(76, 38), (84, 33), (84, 56), (76, 62)]), Hue.sand, shade: 0); line([(79, 42), (80, 54)], 0.5, Hue.bark) }
        case 3:
            rotated(-16, 50, 50) { for (i, t) in [Hue.bark, Hue.wood].enumerated() { let y = 54 - CGFloat(i) * 16; wood(box(8, y, 84, 13, 2), t, grain: 2); dot(16, y + 6, 1.3); dot(84, y + 6, 1.3) } }
        case 4:
            leg(28, 46, 40, lean: -7); leg(66, 46, 40, lean: 7); leg(47, 48, 42)
            line([(29, 70), (72, 70)], 1.4, Hue.bark)
            wood(oval(50, 42, 31, 10), Hue.sand, grain: 1)
        case 5:
            leg(28, 60, 32, lean: -2); leg(66, 60, 32, lean: 2)
            wood(box(27, 10, 6, 50, 3), Hue.wood, grain: 0); wood(box(67, 10, 6, 50, 3), Hue.wood, grain: 0)
            for y in [16, 28, 40] as [CGFloat] { wood(box(31, y, 38, 7, 3), Hue.sand, grain: 0) }
            cloth(blob([(21, 52), (50, 50), (79, 52), (82, 62), (50, 66), (18, 62)]), .rose, scale: 0.7)
        case 6:
            wood(blob([(10, 78), (10, 26), (24, 14), (50, 10), (76, 14), (90, 26), (90, 78)], tension: 0.35), Hue.wood, grain: 0)
            for x in [26, 38, 50, 62, 74] as [CGFloat] { line([(x, 24), (x, 56)], 1.4, Hue.bark) }
            wood(box(6, 56, 88, 17, 4), Hue.sand, grain: 1)
            leg(9, 73, 15); leg(84, 73, 15)
            shape(oval(50, 22, 5, 4.5), Hue.terracotta, shade: 0)
        case 7:
            for (x, l) in [(16, -2), (78, 2)] as [(CGFloat, CGFloat)] { leg(x, 48, 40, lean: l, w: 7) }
            wood(box(16, 46, 68, 12, 2), Hue.bark, grain: 0)
            shape(box(42, 48, 16, 8, 2), Hue.sand, shade: 0); dot(50, 52, 1.6, Hue.brass)
            wood(box(7, 36, 86, 11, 5), Hue.wood, grain: 1)
            shape(blob([(42, 36), (40, 26), (60, 26), (58, 36)], tension: 0.3), Hue.cream, shade: 0.15); line([(50, 26), (50, 14)], 0.8, Hue.moss); shape(oval(50, 13, 5, 5), Hue.rose, shade: 0)
        case 8:
            leg(18, 82, 9); leg(76, 82, 9)
            wood(box(12, 18, 76, 66, 4), Hue.wood, grain: 0)
            for x in [17, 52] as [CGFloat] { wood(box(x, 24, 31, 54, 3), Hue.sand, grain: 1, vertical: true); shape(blob([(x + 7, 32), (x + 24, 32), (x + 24, 52), (x + 7, 52)], tension: 0.3), Hue.sky.light, shade: 0, line: 0.7) }
            dot(46, 60, 2, Hue.brass); dot(54, 60, 2, Hue.brass)
            shape(oval(26, 14, 6, 5), Hue.teal, shade: 0.15); shape(box(60, 9, 16, 9, 2), Hue.terracotta, shade: 0.1)
        default:
            leg(16, 88, 8); leg(78, 88, 8)
            wood(blob([(13, 88), (13, 16), (30, 8), (50, 5), (70, 8), (87, 16), (87, 88)], tension: 0.3), Hue.bark, grain: 0)
            for x in [19, 51] as [CGFloat] { wood(box(x, 19, 30, 64, 4), Hue.wood, grain: 2, vertical: true); outline(box(x + 5, 25, 20, 24, 3), 0.6); outline(box(x + 5, 54, 20, 24, 3), 0.6) }
            dot(46, 52, 2.2, Hue.brass); dot(54, 52, 2.2, Hue.brass)
            cloth(blob([(62, 83), (62, 72), (74, 70), (78, 88), (70, 94)]), .rose, scale: 0.6)
        }
    }

    // MARK: Light

    func flame(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) {
        glow(x, y, 26 * k, Hue.sunshine, 0.65)
        shape(blob([(x, y - 13 * k), (x + 6.5 * k, y), (x, y + 7 * k), (x - 6.5 * k, y)], tension: 0.75), Hue.sunshine, shade: 0, line: 0.75)
        paint(oval(x, y + 2 * k, 2.6 * k, 3.6 * k), Hue.white)
    }

    func lightItem(_ tier: Int) {
        switch tier {
        case 1: shape(blob([(50, 18), (64, 46), (70, 64), (50, 82), (30, 64), (36, 46)]), 0xF6D389, shade: 0.12); paint(oval(41, 60, 4, 8), Hue.white.alpha(0.75))
        case 2:
            line([(50, 46), (50, 38)], 0.9)
            flame(50, 28)
            shape(blob([(37, 47), (50, 44), (63, 47), (64, 82), (36, 82)], tension: 0.3), Hue.cream) { paint(blob([(38, 46), (44, 47), (43, 62), (38, 58)]), Hue.white) }
            shape(oval(50, 84, 25, 7), Hue.sand)
        case 3:
            glow(50, 56, 46, Hue.sunshine, 0.5)
            shape(blob([(28, 34), (72, 34), (78, 48), (77, 84), (23, 84), (22, 48)], tension: 0.4), Tone(0xDCEDEA, 0.75), shade: 0)
            shape(box(38, 62, 24, 19, 3), Hue.cream, shade: 0.12, line: 0.8)
            flame(50, 52, 0.8)
            line([(29, 46), (28, 70)], 1.6, Hue.white)
            cloth(blob([(27, 22), (50, 18), (73, 22), (76, 36), (50, 39), (24, 36)]), .rose, scale: 0.6)
            line([(26, 33), (50, 36), (74, 33)], 1, Hue.bark)
        case 4:
            flame(50, 19)
            shape(box(43, 32, 14, 34, 3), Hue.cream)
            shape(oval(50, 66, 17, 5), Hue.brass); shape(blob([(45, 69), (55, 69), (58, 82), (42, 82)], tension: 0.3), Hue.brass)
            shape(oval(50, 85, 28, 8), Hue.brass)
            outline(oval(84, 80, 8, 8), 2.6, Hue.brass.shade); outline(oval(84, 80, 8, 8), 0.7)
        case 5:
            glow(50, 50, 50, Hue.sunshine, 0.6)
            line([(50, 4), (50, 16)], 0.9)
            shape(blob([(50, 18), (74, 24), (86, 50), (74, 76), (50, 82), (26, 76), (14, 50), (26, 24)]), 0xFBD9A6, shade: 0.1) { for rx in [12, 25] as [CGFloat] { outline(oval(50, 50, rx, 32), 0.55, Hue.apricot.shade) } }
            shape(box(37, 13, 26, 8, 3), Hue.terracotta); shape(box(37, 79, 26, 8, 3), Hue.terracotta)
            for x in [45, 50, 55] as [CGFloat] { line([(x, 87), (x + 0.5, 97)], 0.8, Hue.terracotta) }
        case 6: lamp(50, 92, 1, .honey)
        case 7:
            glow(50, 28, 48, Hue.sunshine, 0.6)
            line([(50, 34), (50, 90)], 2.4, Hue.bark); line([(50, 34), (50, 90)], 1, Hue.wood)
            shape(oval(50, 91, 21, 5.5), Hue.bark)
            cloth(blob([(34, 8), (66, 8), (80, 38), (50, 42), (20, 38)], tension: 0.25), .rose, scale: 0.8)
            line([(64, 41), (64, 54)], 0.6); dot(64, 56, 2.4, Hue.brass)
        default:
            glow(50, 52, 52, Hue.sunshine, 0.5)
            line([(50, 2), (50, 26)], 1.3, Hue.brass.shade)
            shape(oval(50, 30, 9, 8), Hue.brass)
            for s in [-1, 1] as [CGFloat] {
                tube([(50, 60), (50 + s * 20, 74), (50 + s * 36, 58)], 4, Hue.brass, line: 0.8)
                tube([(50, 52), (50 + s * 12, 60), (50 + s * 19, 46)], 4, Hue.brass, line: 0.8)
                shape(box(50 + s * 36 - 4, 44, 8, 14, 2), Hue.cream, line: 0.8); flame(50 + s * 36, 35, 0.6)
                shape(box(50 + s * 19 - 4, 33, 8, 13, 2), Hue.cream, line: 0.8); flame(50 + s * 19, 24, 0.6)
            }
            tube([(50, 34), (50, 66)], 7, Hue.brass)
            for (x, y) in [(50, 78), (32, 76), (68, 76), (20, 68), (80, 68)] as [(CGFloat, CGFloat)] { shape(blob([(x, y - 5), (x + 4, y + 2), (x, y + 8), (x - 4, y + 2)]), Hue.sky, shade: 0.15, line: 0.7) }
        }
    }

    /// Table lamp standing at (x, y).
    func lamp(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ f: Fabric) {
        glow(x, y - 58 * k, 46 * k, Hue.sunshine, 0.55)
        shape(blob([(x - 9 * k, y - 38 * k), (x + 9 * k, y - 38 * k), (x + 17 * k, y - 18 * k), (x + 9 * k, y - 3 * k), (x - 9 * k, y - 3 * k), (x - 17 * k, y - 18 * k)]), Hue.teal)
        shape(box(x - 14 * k, y - 5 * k, 28 * k, 6 * k, 3), Hue.bark)
        line([(x, y - 38 * k), (x, y - 46 * k)], 1.4, Hue.brass)
        cloth(blob([(x - 18 * k, y - 80 * k), (x + 18 * k, y - 80 * k), (x + 34 * k, y - 46 * k), (x, y - 42 * k), (x - 34 * k, y - 46 * k)], tension: 0.25), f, scale: 0.8 * k)
    }

    // MARK: Green things

    func leafAt(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ size: CGFloat, _ t: Tone = Hue.leaf) {
        rotated(angle, x, y) {
            shape(blob([(x, y), (x + size * 0.45, y - size * 0.32), (x + size, y), (x + size * 0.45, y + size * 0.32)], tension: 0.9), t, shade: 0.16, line: 0.8)
            line([(x + size * 0.12, y), (x + size * 0.78, y)], 0.45, t.deep)
        }
    }

    func pot(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone = Hue.terracotta) {
        shape(blob([(x - w * 0.42, y - h * 0.8), (x + w * 0.42, y - h * 0.8), (x + w * 0.32, y), (x - w * 0.32, y)], tension: 0.2), t)
        shape(box(x - w * 0.5, y - h, w, h * 0.3, 3), t.light, shade: 0.12)
    }

    func greenItem(_ tier: Int) {
        switch tier {
        case 1: shape(blob([(50, 24), (66, 44), (64, 66), (50, 76), (36, 66), (34, 44)]), Hue.bark, shade: 0.14) { line([(50, 30), (54, 50), (50, 70)], 0.7, Hue.walnut); line([(42, 40), (43, 60)], 0.7, Hue.sand) }
        case 2:
            shape(blob([(16, 82), (34, 70), (66, 70), (84, 82), (66, 90), (34, 90)]), Hue.walnut, shade: 0.1)
            line([(50, 74), (49, 54), (50, 44)], 1.6, Hue.moss)
            leafAt(50, 45, -34, 30); leafAt(50, 45, 214, 30)
        case 3:
            line([(50, 68), (50, 24)], 1.6, Hue.moss)
            leafAt(50, 56, -20, 27); leafAt(50, 50, 200, 27); leafAt(50, 38, -36, 24); leafAt(50, 34, 216, 22); leafAt(50, 26, -90, 18, Hue.sage)
            pot(50, 92, 36, 28)
        case 4:
            for (x, a) in [(38, -110), (44, -96), (50, -84), (56, -76), (62, -64)] as [(CGFloat, CGFloat)] {
                let r = a * .pi / 180, top = CGPoint(x: x + cos(r) * 44, y: 64 + sin(r) * 44)
                line([(x, 64), (top.x, top.y)], 1.1, Hue.moss)
                for k in [0.35, 0.6, 0.85] as [CGFloat] { let px = x + cos(r) * 44 * k, py = 64 + sin(r) * 44 * k; leafAt(px, py, a + 55, 12); leafAt(px, py, a - 55, 12) }
            }
            pot(50, 92, 48, 32, Hue.cream)
            line([(36, 76), (64, 76)], 1.2, Hue.teal)
        case 5:
            for a in stride(from: CGFloat(-165), through: -15, by: 21) {
                let r = a * .pi / 180, mid = (50 + cos(r) * 26, 58 + sin(r) * 34), end = (50 + cos(r) * 45, 58 + sin(r) * 34 + abs(cos(r)) * 18)
                line([(50, 62), mid, end], 1.2, Hue.moss)
                for k in stride(from: CGFloat(0.3), through: 1, by: 0.14) {
                    let x = 50 + cos(r) * 45 * k, y = 60 + sin(r) * 36 * min(1, k * 1.5) + abs(cos(r)) * 18 * max(0, k - 0.5) * 1.7
                    leafAt(x, y, a + 70, 11 * (1.25 - k * 0.6), Hue.leaf); leafAt(x, y, a - 70, 11 * (1.25 - k * 0.6), Hue.moss.light)
                }
            }
            pot(50, 94, 42, 32, Hue.teal)
        case 6:
            for s in [-1, 1] as [CGFloat] { line([(50, 2), (50 + s * 22, 44)], 0.9, Hue.bark) }
            for (x, l) in [(30, 34), (38, 44), (46, 36), (54, 46), (62, 38), (70, 30)] as [(CGFloat, CGFloat)] {
                line([(x, 56), (x + (x - 50) * 0.2, 56 + l)], 0.9, Hue.moss)
                for k in stride(from: CGFloat(6), to: l, by: 8) { leafAt(x + (x - 50) * 0.2 * k / l, 56 + k, 35, 11); leafAt(x + (x - 50) * 0.2 * k / l, 56 + k, 145, 11, Hue.sage) }
            }
            shape(blob([(24, 42), (76, 42), (70, 64), (50, 70), (30, 64)], tension: 0.35), Hue.cream) { for x in stride(from: CGFloat(24), to: 78, by: 10) { line([(x, 46), (x + 6, 54), (x + 11, 46)], 0.7, Hue.terracotta) } }
            for (x, a) in [(34, 200), (44, 250), (56, 290), (66, 340)] as [(CGFloat, CGFloat)] { leafAt(x, 44, a, 20) }
        case 7:
            bush(50, 52, 1) { for (x, y) in [(30, 48), (44, 34), (60, 40), (72, 54), (52, 58), (36, 64), (66, 68), (24, 60)] as [(CGFloat, CGFloat)] { shape(oval(x, y, 4.6, 4.6), 0xD0566A, shade: 0.2, line: 0.75) } }
            shape(blob([(22, 88), (50, 80), (78, 88), (50, 94)]), Hue.walnut, shade: 0)
        default:
            line([(50, 70), (49, 46)], 2.6, Hue.bark)
            bush(50, 36, 0.95) { for (x, y) in [(32, 36), (56, 24), (66, 46)] as [(CGFloat, CGFloat)] { shape(blob([(x - 8, y), (x, y - 6), (x + 8, y), (x, y + 6)], tension: 0.9), 0xF7DB6B, shade: 0.18, line: 0.8) } }
            pot(50, 96, 42, 28, Hue.sea)
        }
    }

    func bush(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone = Hue.leaf, _ inside: () -> Void) {
        let pts = (0..<11).map { i -> (CGFloat, CGFloat) in let a = CGFloat(i) / 11 * 2 * .pi, r: CGFloat = i.isMultiple(of: 2) ? 36 : 31; return (x + cos(a) * r * 1.12 * k, y + sin(a) * r * 0.92 * k) }
        shape(blob(pts, tension: 1), t, shade: 0.15) {
            for i in 0..<14 { let a = CGFloat(i) * 2.4, r = CGFloat(i % 5) * 7 * k; line([(x + cos(a) * r - 4, y + sin(a) * r), (x + cos(a) * r, y + sin(a) * r - 3), (x + cos(a) * r + 4, y + sin(a) * r)], 0.55, t.deep) }
        }
        inside()
    }

    // MARK: Crockery

    func clayItem(_ tier: Int) {
        switch tier {
        case 1: rotated(38, 50, 50) { tube([(50, 44), (50, 90)], 5, Hue.slate.light); shape(oval(50, 28, 11, 16), Hue.slate.light) ; shape(oval(50, 28, 6.5, 11), Hue.slate, shade: 0, line: 0.5) }
        case 2: cup(50, 80, 1.15, Hue.cream, Hue.teal)
        case 3:
            shape(blob([(14, 44), (86, 44), (76, 70), (60, 80), (40, 80), (24, 70)], tension: 0.45), Hue.sky) { for x in stride(from: CGFloat(16), to: 88, by: 12) { line([(x, 56), (x + 6, 62), (x + 12, 56)], 0.9, Hue.cream) } }
            shape(oval(50, 44, 37, 9.5), Hue.cream, shade: 0); paint(oval(50, 46, 30, 6), Hue.apricot)
            shape(box(38, 79, 24, 6, 3), Hue.sky.shade, shade: 0)
        case 4: for i in 0..<5 { let y = 78 - CGFloat(i) * 9; shape(oval(50, y, 38 - CGFloat(i % 2) * 2, 9.5), [Hue.cream, Hue.rose, Hue.cream, Hue.sky, Hue.cream][i], shade: 0.1); if i == 4 { outline(oval(50, y - 1, 24, 5), 0.6, Hue.teal) } }
        case 5:
            outline(blob([(70, 36), (88, 40), (86, 62), (72, 68)], closed: false), 3.4, Hue.cream.shade); outline(blob([(70, 34), (90, 39), (88, 64), (72, 70)], closed: false), 0.9)
            shape(blob([(34, 24), (28, 16), (20, 24), (32, 34), (26, 56), (32, 82), (66, 82), (73, 56), (66, 32), (66, 20), (50, 24)], tension: 0.5), Hue.cream) { for (x, y) in [(40, 56), (56, 64), (58, 46), (44, 72)] as [(CGFloat, CGFloat)] { for k in 0..<5 { let a = CGFloat(k) * 1.257; dot(x + cos(a) * 3, y + sin(a) * 3, 2, Hue.sea) }; dot(x, y, 1.6, Hue.honey) } }
        case 6: teapot(50, 84, 1)
        case 7:
            shape(oval(50, 82, 46, 10), Hue.wood); shape(oval(50, 80, 40, 7.5), Hue.sand, shade: 0, line: 0.5)
            teapot(42, 78, 0.72); cup(76, 80, 0.62, Hue.cream, Hue.teal); cup(16, 82, 0.5, Hue.cream, Hue.teal)
        default:
            for s in [-1, 1] as [CGFloat] { outline(oval(50 + s * 42, 52, 7, 9), 2, Hue.cream.shade); outline(oval(50 + s * 42, 52, 8.5, 10.5), 0.8) }
            shape(blob([(10, 44), (90, 44), (84, 68), (64, 82), (36, 82), (16, 68)], tension: 0.5), Hue.cream) { for x in stride(from: CGFloat(16), to: 90, by: 11) { paint(oval(x, 60, 3, 5), Hue.terracotta); paint(oval(x + 5.5, 66, 2, 2), Hue.moss) } }
            shape(blob([(10, 44), (30, 28), (50, 24), (70, 28), (90, 44), (50, 49)]), Hue.cream, shade: 0.08)
            shape(oval(50, 21, 6, 5), Hue.terracotta); shape(box(34, 81, 32, 7, 3), Hue.cream.shade, shade: 0)
            line([(60, 16), (64, 8), (60, 1)], 0.7, Hue.white)
        }
    }

    func cup(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, _ band: Tone) {
        shape(oval(x, y, 33 * k, 6.5 * k), t.shade.light, shade: 0)
        outline(oval(x + 24 * k, y - 23 * k, 9 * k, 9 * k), 2.1, t.shade); outline(oval(x + 24 * k, y - 23 * k, 11 * k, 11 * k), 0.8)
        shape(blob([(x - 23 * k, y - 40 * k), (x + 23 * k, y - 40 * k), (x + 18 * k, y - 12 * k), (x + 9 * k, y - 2 * k), (x - 9 * k, y - 2 * k), (x - 18 * k, y - 12 * k)], tension: 0.4), t) { paint(box(x - 30 * k, y - 28 * k, 60 * k, 6 * k, 0), band) }
        shape(oval(x, y - 40 * k, 23 * k, 5.5 * k), t, shade: 0); paint(oval(x, y - 39 * k, 18 * k, 3.4 * k), Hue.bark)
    }

    func teapot(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        outline(oval(x + 34 * k, y - 28 * k, 12 * k, 14 * k), 2.6, Hue.teal.shade); outline(oval(x + 34 * k, y - 28 * k, 14.5 * k, 16.5 * k), 0.8)
        tube([(x - 26 * k, y - 18 * k), (x - 40 * k, y - 30 * k), (x - 44 * k, y - 44 * k)], 9 * k, Hue.teal)
        shape(blob([(x, y - 52 * k), (x + 26 * k, y - 44 * k), (x + 33 * k, y - 22 * k), (x + 18 * k, y - 2 * k), (x - 18 * k, y - 2 * k), (x - 33 * k, y - 22 * k), (x - 26 * k, y - 44 * k)]), Hue.teal) { for (dx, dy) in [(-14, -30), (6, -20), (18, -36), (-4, -42)] as [(CGFloat, CGFloat)] { dot(x + dx * k, y + dy * k, 2.6 * k, Hue.cream) } }
        shape(oval(x, y - 50 * k, 17 * k, 5 * k), Hue.teal.light, shade: 0); shape(oval(x, y - 57 * k, 5 * k, 4.5 * k), Hue.terracotta)
    }

    // MARK: Baking

    func bakeItem(_ tier: Int) {
        let crust: Tone = 0xDDA064
        switch tier {
        case 1:
            shape(blob([(28, 34), (72, 34), (80, 56), (74, 84), (26, 84), (20, 56)], tension: 0.5), Hue.oat); shape(blob([(30, 36), (38, 22), (50, 26), (62, 20), (70, 36), (50, 40)]), Hue.cream, shade: 0)
            shape(oval(50, 60, 13, 12), Hue.cream, shade: 0, line: 0.7); line([(50, 68), (50, 52)], 0.8, Hue.honey.deep); for s in [-1, 1] as [CGFloat] { for y in [54, 59, 64] as [CGFloat] { line([(50, y), (50 + s * 5, y - 4)], 0.8, Hue.honey.deep) } }
        case 2:
            shape(oval(50, 80, 34, 7), Hue.oat.alpha(0.9), shade: 0, line: 0)
            shape(blob([(18, 72), (28, 48), (50, 38), (74, 48), (84, 70), (70, 84), (32, 84)]), 0xF8E5C2) { line([(36, 58), (48, 52), (58, 56)], 0.6, Hue.sand) }
        case 3:
            shape(blob([(16, 66), (26, 42), (50, 32), (74, 42), (84, 66), (66, 80), (34, 80)]), crust) { paint(blob([(30, 50), (44, 40), (54, 42), (40, 52)]), 0xF0C489); for (x, y) in [(46, 48), (58, 46), (52, 56), (64, 56), (40, 60)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.6, 1.6), Hue.cream) } }
        case 4:
            shape(blob([(12, 68), (18, 46), (34, 38), (66, 36), (84, 44), (89, 64), (78, 78), (26, 80)]), crust) { for x in [32, 48, 64] as [CGFloat] { paint(blob([(x - 4, 64), (x + 2, 46), (x + 8, 44), (x + 3, 62)]), 0xF6D9A6); line([(x - 5, 64), (x + 1, 46)], 0.6) } }
        case 5: for i in 0..<5 { let x = 18 + CGFloat(i) * 16; shape(blob([(x - 8, 62), (x + 2, 44), (x + 16, 42), (x + 12, 60), (x + 2, 72)]), i.isMultiple(of: 2) ? crust : crust.light, shade: 0.14) }
        case 6:
            shape(blob([(10, 60), (90, 60), (80, 82), (20, 82)], tension: 0.25), Hue.sky); shape(blob([(8, 60), (24, 44), (50, 38), (76, 44), (92, 60), (50, 67)]), crust) { for d in stride(from: CGFloat(-30), through: 40, by: 14) { line([(50 + d - 18, 70), (50 + d + 10, 36)], 1.7, 0xF0C489); line([(50 - d + 18, 70), (50 - d - 10, 36)], 1.7, 0xF0C489) } }
            for i in 0..<9 { shape(oval(12 + CGFloat(i) * 9.5, 61 + sin(CGFloat(i) / 8 * .pi) * 5, 5.6, 4.2), crust.light, shade: 0.1, line: 0.7) }
            for x in [40, 52, 62] as [CGFloat] { line([(x, 32), (x + 3, 24), (x - 1, 16)], 0.7, Hue.white) }
        case 7:
            shape(oval(50, 88, 38, 7), Hue.cream, shade: 0.1)
            for (i, t) in [Hue.rose, Hue.cream, Hue.rose].enumerated() { let y = 70 - CGFloat(i) * 15; shape(box(20 + CGFloat(i), y, 60 - CGFloat(i) * 2, 16, 4), i == 1 ? 0xF3D9A4 : t) ; line([(23, y + 2), (77, y + 2)], 1.6, Hue.white) }
            shape(blob([(21, 42), (36, 34), (66, 34), (79, 42), (74, 52), (66, 46), (58, 55), (48, 46), (38, 53), (30, 46), (24, 50)]), Hue.white, shade: 0); for x in [34, 50, 66] as [CGFloat] { shape(oval(x, 32, 5, 5), 0xD0566A, shade: 0.2, line: 0.75) }
        default:
            shape(oval(50, 91, 44, 7), Hue.sky, shade: 0.1)
            shape(box(12, 62, 76, 28, 5), Hue.rose); shape(box(23, 36, 54, 27, 5), Hue.cream)
            for (x0, x1, y) in [(12, 88, 64), (23, 77, 38)] as [(CGFloat, CGFloat, CGFloat)] { shape(blob([(x0, y - 4), (x1, y - 4), (x1, y + 5)] + stride(from: x1 - 6, to: x0, by: -8).enumerated().map { i, x in (x, y + (i.isMultiple(of: 2) ? 10 : 3)) } + [(x0, y + 5)], tension: 0.5), Hue.white, shade: 0, line: 0.8) }
            for x in [22, 36, 50, 64, 78] as [CGFloat] { dot(x, 80, 2.6, Hue.honey) }
            for (x, t) in [(36, Hue.teal), (50, Hue.terracotta), (64, Hue.honey)] as [(CGFloat, Tone)] { shape(box(x - 2, 20, 4, 15, 1), t, shade: 0, line: 0.7); flame(x, 13, 0.5) }
        }
    }
}
