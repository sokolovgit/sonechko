import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Wool

    func yarnBall(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        shape(oval(x, y, r, r * 0.96), t, shade: 0.16) {
            for k in -2...2 { let d = CGFloat(k) * r * 0.36; line([(x - r, y + d - r * 0.3), (x, y + d + r * 0.12), (x + r, y + d - r * 0.3)], 0.55, t.deep) }
            for k in -1...1 { let d = CGFloat(k) * r * 0.4; line([(x + d - r * 0.3, y - r), (x + d + r * 0.2, y - r * 0.1), (x + d, y + r * 0.5)], 0.55, t.deep) }
        }
    }

    func knit(_ p: CGPath, _ t: Tone, shade: CGFloat = 0.13) {
        let b = p.boundingBoxOfPath
        shape(p, t, shade: shade) {
            for y in stride(from: b.minY + 5, to: b.maxY, by: 8) { for x in stride(from: b.minX + 4, to: b.maxX, by: 8) { line([(x - 2.6, y - 2.4), (x, y + 1.6), (x + 2.6, y - 2.4)], 0.5, t.deep.alpha(0.6)) } }
        }
    }

    func woolItem(_ tier: Int) {
        switch tier {
        case 1: shape(blob([(22, 60), (26, 44), (40, 40), (48, 28), (62, 36), (76, 42), (80, 58), (70, 72), (54, 70), (42, 78), (28, 72)], tension: 1), Hue.cream) { line([(38, 56), (50, 50), (60, 58), (50, 62)], 0.5, Hue.sand.deep) }
        case 2: yarnBall(48, 48, 29, Hue.rose); line([(64, 72), (74, 84), (88, 80), (92, 88)], 1.4, Hue.rose.shade)
        case 3: for (x, f) in [(32, false), (66, true)] as [(CGFloat, Bool)] { moved(x, 56, flip: f) { knit(blob([(-8, -26), (12, -26), (12, 2), (8, 22), (-18, 22), (-24, 12), (-10, 2)], tension: 0.5), Hue.sky); knit(box(-11, -32, 26, 12, 5), Hue.cream); dot(0, 2, 3, Hue.cream) } }
        case 4:
            line([(28, 22), (50, 8), (72, 22)], 1.2, Hue.terracotta)
            for (x, f) in [(28, false), (72, true)] as [(CGFloat, Bool)] { moved(x, 50, flip: f) { shape(oval(15, 8, 8, 12), Hue.terracotta, shade: 0.14); knit(blob([(-13, -16), (13, -16), (15, 14), (8, 32), (-8, 32), (-15, 14)], tension: 0.5), Hue.terracotta); knit(box(-14, -29, 28, 15, 5), Hue.cream) } }
        case 5:
            knit(blob([(22, 20), (78, 20), (84, 34), (64, 46), (36, 46), (16, 34)]), Hue.honey)
            for x in [24, 56] as [CGFloat] { let end = blob([(x, 40), (x + 19, 40), (x + 21, 84), (x - 2, 84)], tension: 0.2); knit(end, Hue.honey); clipped(end) { for k in 0..<3 { paint(box(x - 4, 52 + CGFloat(k) * 12, 28, 4, 0), Hue.terracotta.alpha(0.55)) } }; outline(end); for k in 0..<4 { line([(x + 1 + CGFloat(k) * 5.6, 84), (x + CGFloat(k) * 5.6, 93)], 1, Hue.honey.deep) } }
        case 6:
            for s in [-1, 1] as [CGFloat] { knit(blob([(50 + s * 22, 22), (50 + s * 42, 40), (50 + s * 44, 72), (50 + s * 32, 74), (50 + s * 26, 48)], tension: 0.4), Hue.teal); knit(box(50 + s * 38 - 8, 70, 16, 9, 3), Hue.cream) }
            knit(blob([(34, 20), (66, 20), (76, 34), (76, 84), (24, 84), (24, 34)], tension: 0.35), Hue.teal)
            for k in 0..<5 { shape(poly([(27 + CGFloat(k) * 10.5, 50), (32 + CGFloat(k) * 10.5, 42), (37 + CGFloat(k) * 10.5, 50), (32 + CGFloat(k) * 10.5, 58)]), Hue.cream, shade: 0, line: 0.5) }
            knit(box(24, 80, 52, 9, 3), Hue.cream); knit(box(37, 13, 26, 10, 4), Hue.cream)
        default:
            knit(blob([(10, 40), (28, 28), (74, 27), (90, 40), (90, 72), (74, 82), (26, 83), (9, 72)]), Hue.plum.light)
            for (i, t) in [Hue.cream, Hue.terracotta, Hue.cream].enumerated() { knit(box(12 + CGFloat(i), 56 + CGFloat(i) * 8, 76, 7, 2), t, shade: 0) }
            for x in stride(from: CGFloat(18), through: 84, by: 11) { line([(x, 83), (x, 90)], 1, Hue.plum); shape(oval(x, 92, 3.6, 3.6), Hue.cream, shade: 0, line: 0.6) }
        }
    }

    // MARK: Toys

    func teddy(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone = 0xD3A276) {
        func o(_ dx: CGFloat, _ dy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath { oval(x + dx * k, y + dy * k, rx * k, ry * k) }
        for s in [-1, 1] as [CGFloat] { shape(o(s * 17, -8, 11, 9), t); shape(o(s * 22, -34, 8, 12), t); shape(o(s * 16, -74, 8.5, 8.5), t); paint(o(s * 16, -73, 4.6, 4.6), t.light) }
        shape(o(0, -24, 20, 22), t) { paint(o(0, -20, 12, 14), t.light) }
        shape(o(0, -56, 23, 20), t, shade: 0.1); paint(o(0, -49, 10, 7.5), t.light)
        for s in [-1, 1] as [CGFloat] { dot(x + s * 8.5 * k, y - 58 * k, 2.2 * k, Hue.ink.deep) }
        paint(o(0, -53, 3, 2.1), Hue.ink.deep); line([(x - 3 * k, y - 47 * k), (x, y - 45.5 * k), (x + 3 * k, y - 47 * k)], 0.7)
        shape(poly([(x, y - 36 * k), (x - 10 * k, y - 42 * k), (x - 10 * k, y - 31 * k)]), Hue.terracotta, shade: 0, line: 0.7); shape(poly([(x, y - 36 * k), (x + 10 * k, y - 42 * k), (x + 10 * k, y - 31 * k)]), Hue.terracotta, shade: 0, line: 0.7)
    }

    func blocks(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        for (dx, dy, t, sign) in [(-26, 0, Hue.terracotta, 0), (4, 0, Hue.teal, 1), (-11, -27, Hue.honey, 2)] as [(CGFloat, CGFloat, Tone, Int)] {
            let bx = x + dx * k, by = y + (dy - 26) * k
            shape(box(bx, by, 27 * k, 26 * k, 3), t, shade: 0.12); shape(box(bx + 5 * k, by + 5 * k, 17 * k, 16 * k, 2), Hue.cream, shade: 0, line: 0.5)
            let cx = bx + 13.5 * k, cy = by + 13 * k
            switch sign { case 0: shape(oval(cx, cy, 4.5 * k, 4.5 * k), t, shade: 0, line: 0.6); case 1: shape(poly([(cx, cy - 5.5 * k), (cx + 5.5 * k, cy + 4.5 * k), (cx - 5.5 * k, cy + 4.5 * k)]), t, shade: 0, line: 0.6); default: star(cx, cy, 6.5 * k, t) }
        }
    }

    func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, line: CGFloat = 0.7) {
        shape(blob((0..<10).map { i in let a = CGFloat(i) * .pi / 5 - .pi / 2, d = i.isMultiple(of: 2) ? r : r * 0.5; return (x + cos(a) * d, y + sin(a) * d) }, tension: 0.22), t, shade: 0.1, line: line)
    }

    func toyItem(_ tier: Int) {
        switch tier {
        case 1: for (x, y, t) in [(36, 58, Hue.terracotta), (60, 46, Hue.teal), (58, 70, Hue.honey)] as [(CGFloat, CGFloat, Tone)] { shape(oval(x, y, 13, 12.5), t); shape(oval(x - 2, y - 3, 3.6, 3), Hue.ink, shade: 0, line: 0) }
        case 2: rotated(30, 50, 50) { tube([(50, 46), (50, 86)], 7, Hue.wood); outline(oval(50, 88, 7, 7), 1.8, Hue.bark); shape(oval(50, 30, 23, 21), Hue.rose) { paint(box(24, 26, 52, 8, 0), Hue.cream); for x in [34, 50, 66] as [CGFloat] { dot(x, 30, 2, Hue.terracotta) } } }
        case 3: blocks(51, 82, 1.15)
        case 4:
            line([(50, 8), (50, 30)], 1.8, Hue.bark); shape(oval(50, 8, 5, 4), Hue.terracotta, shade: 0)
            shape(blob([(50, 24), (80, 40), (76, 56), (50, 88), (24, 56), (20, 40)], tension: 0.4), Hue.teal) { paint(blob([(16, 38), (50, 46), (84, 38), (82, 47), (50, 56), (18, 47)]), Hue.honey); paint(blob([(22, 54), (50, 63), (78, 54), (72, 62), (50, 72), (28, 62)]), Hue.terracotta) }
        case 5: teddy(50, 92, 1)
        case 6:
            for x in [26, 46, 70, 84] as [CGFloat] { shape(oval(x, 78, 9, 9), Hue.brick); dot(x, 78, 2.6, Hue.honey) }
            shape(box(12, 46, 52, 26, 5), Hue.teal); shape(box(56, 26, 34, 46, 4), Hue.terracotta); shape(box(63, 34, 20, 15, 3), Hue.sky, shade: 0)
            shape(box(51, 20, 43, 8, 3), Hue.brick); shape(blob([(20, 46), (16, 28), (34, 28), (30, 46)], tension: 0.25), Hue.honey); shape(oval(44, 45, 7, 6), Hue.honey)
            for (x, y, r) in [(25, 18, 6), (35, 9, 8)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x, y, r, r * 0.85), Hue.white, shade: 0.1, line: 0.7) }
        case 7: rockingHorse(50, 90, 1)
        default: dollhouse(50, 92, 1)
        }
    }

    func rockingHorse(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        moved(x, y, scale: k) {
            tube([(-42, -14), (-24, -3), (0, 0), (24, -3), (42, -14)], 6, Hue.terracotta)
            for (a, b) in [(-20, -26), (-10, -8), (14, 12), (22, 28)] as [(CGFloat, CGFloat)] { tube([(a, -36), (b, -5)], 7, Hue.cream) }
            tube([(28, -50), (40, -46), (44, -28)], 7, Hue.bark)
            shape(blob([(-30, -46), (-10, -54), (20, -56), (32, -44), (24, -30), (-20, -30)]), Hue.cream)
            shape(blob([(-6, -44), (-26, -38), (-31, -56), (-40, -56), (-50, -54), (-54, -62), (-48, -72), (-36, -82), (-22, -80), (-10, -66)], tension: 0.55), Hue.cream, shade: 0.1)
            shape(blob([(-28, -80), (-30, -92), (-22, -84)], tension: 0.4), Hue.cream, shade: 0, line: 0.9)
            shape(blob([(-34, -86), (-22, -88), (-10, -74), (-2, -52), (-12, -54), (-18, -66), (-26, -76)], tension: 0.7), Hue.bark, shade: 0.1)
            dot(-38, -70, 2.4, Hue.ink.deep); paint(oval(-34, -62, 4, 2.6), Hue.rose.alpha(0.8)); dot(-51, -62, 1)
            line([(-50, -56), (-46, -54.5), (-42, -56)], 0.7)
            cloth(blob([(-8, -58), (12, -59), (14, -42), (-6, -41)], tension: 0.35), .sky, scale: 0.6); line([(-43, -74), (-42, -58)], 1.1, Hue.terracotta); line([(-42, -62), (-24, -56), (-6, -56)], 1, Hue.terracotta)
        }
    }

    func dollhouse(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        moved(x, y, scale: k) {
            wood(box(-38, -58, 76, 58, 2), Hue.cream, grain: 0)
            shape(poly([(-46, -56), (0, -90), (46, -56)]), Hue.terracotta) { for r in 0..<4 { for c in 0..<12 { outline(oval(-48 + CGFloat(c) * 9 + CGFloat(r % 2) * 4.5, -84 + CGFloat(r) * 8, 4.5, 4), 0.4, Hue.brick) } } }
            for (a, b, t) in [(-33, -53, Hue.sky), (3, -53, Hue.rose), (-33, -26, Hue.sage), (3, -26, Hue.honey)] as [(CGFloat, CGFloat, Tone)] { shape(box(a, b, 30, 23, 2), t.light, shade: 0.08, line: 0.8) }
            wood(box(-28, -37, 14, 6, 2), Hue.wood, grain: 0); shape(box(8, -38, 18, 7, 2), Hue.plum, shade: 0, line: 0.7); wood(box(-26, -12, 16, 4, 1), Hue.wood, grain: 0); line([(-18, -8), (-18, -3)], 1)
            dot(20, -12, 4, Hue.terracotta); shape(oval(0, -68, 6, 6), Hue.sunshine, shade: 0, line: 0.8)
        }
    }

    // MARK: Paper

    func book(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone) {
        shape(box(x, y, w, h, 2), t, shade: 0.12, line: 0.85)
        if h > w { line([(x + 1.5, y + h * 0.2), (x + w - 1.5, y + h * 0.2)], 0.9, Hue.cream); line([(x + 1.5, y + h * 0.78), (x + w - 1.5, y + h * 0.78)], 0.5, Hue.cream) } else { shape(box(x + w - 10, y + 2, 9, h - 4, 1), Hue.cream, shade: 0, line: 0.4); line([(x + 8, y + 1), (x + 8, y + h - 1)], 0.9, Hue.cream) }
    }

    static let spines: [Tone] = [Hue.terracotta, Hue.teal, Hue.honey, Hue.sea, Hue.plum, Hue.moss, Hue.rose, Hue.brick]

    func paperItem(_ tier: Int) {
        switch tier {
        case 1: rotated(-8, 50, 50) { shape(poly([(28, 16), (62, 16), (74, 28), (74, 84), (28, 84)]), Hue.white, shade: 0.06); shape(poly([(62, 16), (62, 28), (74, 28)]), Hue.oat, shade: 0); for (i, w) in [32, 34, 27, 33, 18].enumerated() { line([(34, 38 + CGFloat(i) * 9), (34 + CGFloat(w), 38.5 + CGFloat(i) * 9)], 0.7, Hue.sand.deep) } }
        case 2: rotated(6, 50, 50) { shape(box(25, 17, 52, 67, 4), Hue.sage); paint(box(26, 18, 9, 65, 2), Hue.moss); shape(box(43, 30, 26, 17, 2), Hue.cream, shade: 0, line: 0.7); line([(47, 36), (64, 36)], 0.6); line([(47, 41), (58, 41)], 0.6); for y in stride(from: CGFloat(24), through: 78, by: 10) { outline(oval(25, y, 5, 2.6), 0.8) } }
        case 3: rotated(9, 50, 50) { shape(box(25, 23, 54, 64, 4), Hue.cream, shade: 0.08); shape(box(23, 15, 54, 64, 4), Hue.terracotta); paint(box(24, 16, 8, 62, 2), Hue.brick); outline(box(38, 22, 33, 50, 3), 0.7, Hue.honey); shape(blob([(54, 58), (43, 47), (48, 38), (54, 43), (60, 38), (65, 47)], tension: 0.7), Hue.honey, shade: 0, line: 0.6) }
        case 4: for (i, (x, w)) in [(14, 72), (21, 60), (12, 66), (24, 52)].enumerated() { book(CGFloat(x), 70 - CGFloat(i) * 16, CGFloat(w), 16, Pen.spines[i]) }
        case 5:
            for (i, h) in [34, 41, 30, 38, 33].enumerated() { book(19 + CGFloat(i) * 12.6, 60 - CGFloat(h), 12, CGFloat(h) + 4, Pen.spines[(i + 1) % 8]) }
            wood(box(10, 50, 80, 40, 3), Hue.sand, grain: 0); line([(12, 63), (88, 63)], 0.8); line([(12, 77), (88, 77)], 0.8); shape(box(39, 54, 22, 7, 3), Hue.walnut, shade: 0, line: 0.6)
        default: bookcase(50, 94, 1, .rose)
        }
    }

    func bookcase(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ f: Fabric, shelves: Int = 3) {
        moved(x, y, scale: k) {
            let high = CGFloat(shelves) * 28 + 6
            wood(box(-38, -high, 76, high, 3), Hue.bark, grain: 0)
            for s in 0..<shelves {
                let top = -high + 6 + CGFloat(s) * 28
                paint(box(-32, top, 64, 23, 1), Hue.walnut)
                var bx: CGFloat = -31
                for i in 0..<5 {
                    if s == 1, i == 3 { pot(bx + 11, top + 23, 13, 11, f.base); leafAt(bx + 11, top + 12, -60, 10); leafAt(bx + 11, top + 12, -120, 10); break }
                    let h = [19, 21, 16, 20, 17][(i * 2 + s) % 5]
                    if s == 2, i == 4 { rotated(14, bx + 4, top + 23) { book(bx + 2, top + 23 - CGFloat(h), 9, CGFloat(h), Pen.spines[(i + s * 3) % 8]) }; break }
                    book(bx, top + 23 - CGFloat(h), 10.5, CGFloat(h), Pen.spines[(i + s * 3) % 8]); bx += 12
                }
                wood(box(-35, top + 22, 70, 5, 1), Hue.wood, grain: 0)
            }
        }
    }

    // MARK: Curiosities

    func curioItem(_ tier: Int) {
        switch tier {
        case 1: rotated(-35, 50, 50) { outline(oval(50, 28, 13, 13), 3.6, Hue.brass.shade); outline(oval(50, 28, 15, 15), 0.8); outline(oval(50, 28, 10, 10), 0.8); tube([(50, 43), (50, 88)], 6, Hue.brass); shape(box(52, 74, 14, 6, 1), Hue.brass); shape(box(52, 83, 10, 6, 1), Hue.brass) }
        case 2: rotated(-7, 50, 50) { shape(box(14, 26, 72, 50, 3), Hue.cream, shade: 0.07); wash(box(18, 30, 34, 42, 1), 0xBFDDE2, 0xF4DDB4); paint(blob([(18, 62), (30, 52), (42, 60), (52, 54), (52, 72), (18, 72)]), Hue.leaf); dot(42, 40, 5, Hue.sunshine); outline(box(18, 30, 34, 42, 1), 0.6); shape(box(70, 31, 11, 13, 1), Hue.terracotta, shade: 0, line: 0.6); for y in [52, 59, 66] as [CGFloat] { line([(58, y), (80, y)], 0.6) } }
        case 3: line([(50, 22), (58, 10), (74, 12), (84, 24), (92, 22)], 1.6, Hue.brass.shade); shape(oval(50, 24, 5, 5), Hue.brass); shape(oval(50, 58, 31, 31), Hue.brass); clockFace(50, 58, 23, 10.2)
        case 4:
            shape(box(12, 34, 76, 46, 6), Hue.bark); paint(box(13, 52, 74, 18, 0), Hue.walnut); shape(box(18, 25, 22, 11, 3), Hue.slate); shape(box(62, 28, 14, 7, 2), Hue.slate)
            shape(oval(50, 58, 20, 20), Hue.slate); shape(oval(50, 58, 14, 14), Hue.iron); shape(oval(50, 58, 8, 8), Hue.sea, shade: 0.2); dot(46, 54, 2.4, Hue.white); shape(oval(77, 44, 4.5, 4.5), Hue.sunshine, shade: 0, line: 0.7)
        case 5:
            shape(poly([(16, 50), (84, 50), (78, 26), (22, 26)]), Hue.rose); line([(50, 50), (50, 34)], 0.8)
            shape(oval(50, 24, 5.5, 5.5), 0xF7D2B2, shade: 0, line: 0.7); shape(blob([(44, 30), (56, 30), (64, 43), (50, 47), (36, 43)]), Hue.white, shade: 0.08, line: 0.7)
            wood(box(14, 50, 72, 34, 4), Hue.bark, grain: 1); shape(oval(50, 66, 8, 8), Hue.honey, shade: 0, line: 0.7); line([(86, 66), (96, 66), (96, 56)], 1.6, Hue.brass.shade); dot(96, 54, 3.4, Hue.terracotta)
        case 6: gramophone(50, 92, 1, Hue.honey)
        case 7: tallClock(50, 97, 1, Hue.bark)
        default: telescope(50, 94, 1, Hue.brass)
        }
    }

    func clockFace(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hour: CGFloat) {
        shape(oval(x, y, r, r), Hue.white, shade: 0.06, line: 0.8)
        for k in 0..<12 { let a = CGFloat(k) / 12 * 2 * .pi; line([(x + cos(a) * r * 0.8, y + sin(a) * r * 0.8), (x + cos(a) * r * 0.9, y + sin(a) * r * 0.9)], 0.7) }
        let a = hour / 12 * 2 * .pi - .pi / 2; line([(x, y), (x + cos(a) * r * 0.5, y + sin(a) * r * 0.5)], 1.2); line([(x, y), (x + r * 0.1, y - r * 0.72)], 0.9); dot(x, y, 1.8, Hue.terracotta)
    }

    func gramophone(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            wood(box(-32, -26, 64, 26, 4), Hue.bark, grain: 1); shape(oval(-4, -27, 25, 6), Hue.iron); shape(oval(-4, -27, 8, 2.4), Hue.terracotta, shade: 0, line: 0.5)
            tube([(20, -26), (26, -42), (14, -50)], 5, Hue.brass)
            shape(blob([(12, -46), (2, -58), (-28, -60), (-38, -78), (-22, -92), (4, -90), (18, -74), (20, -52)], tension: 0.7), t) { for a in [(-30, -80), (-20, -88), (-4, -88), (10, -80)] as [(CGFloat, CGFloat)] { line([(12, -50), a], 0.6, t.deep) } }
            shape(blob([(-28, -60), (-38, -78), (-22, -92), (-14, -78)], tension: 0.9), t.shade, shade: 0)
            for (a, b) in [(-38, -50), (-44, -64)] as [(CGFloat, CGFloat)] { dot(a, b, 2, Hue.ink); line([(a + 2, b), (a + 2, b - 9), (a + 6, b - 7)], 0.8) }
        }
    }

    func tallClock(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            wood(box(-20, -10, 40, 10, 2), t, grain: 0); wood(box(-15, -62, 30, 53, 2), t, grain: 0); shape(box(-9, -56, 18, 40, 4), Tone(0xD8E6E2), shade: 0, line: 0.7)
            line([(0, -56), (2, -30)], 0.9, Hue.brass.shade); shape(oval(2, -27, 5.5, 5.5), Hue.brass, shade: 0.15, line: 0.7)
            wood(blob([(-21, -62), (-21, -88), (0, -97), (21, -88), (21, -62)], tension: 0.25), t, grain: 0); clockFace(0, -77, 12.5, 8)
        }
    }

    func telescope(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            for (a, b) in [(-24, 0), (24, 0), (4, 2)] as [(CGFloat, CGFloat)] { tube([(0, -44), (a, b)], 4.5, Hue.wood) }
            rotated(-28, 0, -50) { shape(box(-40, -55, 26, 11, 2), t.shade); shape(box(-18, -58, 34, 17, 2), t); shape(box(12, -62, 26, 25, 3), t.light); shape(box(35, -64, 7, 29, 2), t.shade); line([(-6, -57), (-6, -42)], 0.8) }
            shape(oval(0, -46, 5, 5), Hue.terracotta, shade: 0)
            star(-34, -78, 6, Hue.sunshine); star(-14, -90, 4, Hue.sunshine)
        }
    }

    // MARK: Flowers

    func flower(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, petals: Int = 6, heart: Tone = Hue.honey) {
        for i in 0..<petals { let a = CGFloat(i) / CGFloat(petals) * 2 * .pi + 0.3; shape(oval(x + cos(a) * r * 0.62, y + sin(a) * r * 0.62, r * 0.42, r * 0.42), t, shade: 0.06, line: 0.65) }
        shape(oval(x, y, r * 0.34, r * 0.34), heart, shade: 0.1, line: 0.6)
    }

    func bloomItem(_ tier: Int) {
        let mix: [Tone] = [Hue.rose, Hue.white, Hue.honey, Hue.lilac, Hue.apricot, Hue.sky]
        switch tier {
        case 1: rotated(24, 50, 50) { shape(blob([(50, 20), (68, 42), (62, 70), (50, 80), (38, 70), (32, 42)], tension: 0.8), Hue.rose, shade: 0.1); line([(50, 74), (50, 40)], 0.5, Hue.brick) }
        case 2: line([(50, 48), (48, 92)], 1.6, Hue.moss); leafAt(49, 76, -30, 22); leafAt(49, 82, 205, 20); flower(50, 36, 27, Hue.white, petals: 10)
        case 3: for (x, y, i) in [(34, 34, 0), (64, 32, 1), (50, 22, 3)] as [(CGFloat, CGFloat, Int)] { line([(x, y), (50, 72)], 1.2, Hue.moss); flower(x, y, 15, mix[i], petals: 6) }; leafAt(46, 58, 200, 22); leafAt(54, 58, -20, 22); for x in [44, 50, 56] as [CGFloat] { line([(50, 72), (x, 92)], 1.2, Hue.moss) }; shape(box(42, 66, 16, 8, 3), Hue.terracotta, shade: 0)
        case 4: for (x, y, i) in [(24, 36, 0), (38, 24, 2), (54, 18, 1), (70, 26, 3), (78, 40, 4), (34, 44, 1), (50, 38, 0), (64, 46, 2)] as [(CGFloat, CGFloat, Int)] { flower(x, y, 13.5, mix[i], petals: 6) }; leafAt(24, 48, 190, 18); leafAt(76, 50, -10, 18); cloth(blob([(20, 48), (50, 56), (80, 48), (62, 90), (50, 95), (38, 90)], tension: 0.3), .sky, scale: 0.7); shape(box(38, 72, 24, 7, 3), Hue.rose, shade: 0)
        case 5: tube([(22, 60), (30, 18), (50, 8), (70, 18), (78, 60)], 5, Hue.wood); for (x, y, i) in [(22, 52, 2), (36, 44, 0), (50, 38, 1), (64, 44, 3), (78, 52, 4), (30, 60, 1), (44, 56, 4), (58, 56, 0), (70, 62, 2)] as [(CGFloat, CGFloat, Int)] { flower(x, y, 12, mix[i], petals: 6) }; shape(blob([(16, 62), (84, 62), (74, 90), (26, 90)], tension: 0.3), Hue.sand) { for r in 0..<4 { for c in 0..<9 where (r + c).isMultiple(of: 2) { paint(box(14 + CGFloat(c) * 8, 63 + CGFloat(r) * 7.5, 7.4, 6.6, 2), Hue.bark.alpha(0.33)) } } }
        case 6: bush(50, 50, 1.05, Hue.moss) { for (x, y) in [(28, 44), (44, 30), (62, 34), (74, 50), (52, 54), (36, 62), (64, 68)] as [(CGFloat, CGFloat)] { rose(x, y, 8.5) } }; shape(blob([(22, 88), (50, 81), (78, 88), (50, 94)]), Hue.walnut, shade: 0)
        case 7: flowerArch(50, 96, 1, Hue.rose)
        default:
            for x in [26, 72] as [CGFloat] { shape(oval(x, 82, 12, 12), Hue.bark); shape(oval(x, 82, 4, 4), Hue.honey, shade: 0); for k in 0..<4 { let a = CGFloat(k) * .pi / 4; line([(x - cos(a) * 11, 82 - sin(a) * 11), (x + cos(a) * 11, 82 + sin(a) * 11)], 0.7) } }
            for x in [14, 84] as [CGFloat] { line([(x, 56), (x, 18)], 1.8, Hue.bark) }
            for (x, y, i) in [(20, 48, 0), (32, 44, 2), (44, 48, 3), (56, 44, 1), (68, 48, 4), (80, 46, 0), (26, 56, 1), (50, 56, 2), (74, 56, 3)] as [(CGFloat, CGFloat, Int)] { flower(x, y, 10.5, mix[i], petals: 6) }
            wood(box(8, 58, 84, 16, 3), Hue.teal, grain: 1)
            for i in 0..<6 { let x = 6 + CGFloat(i) * 14.8; shape(blob([(x, 10), (x + 14.8, 10), (x + 14.8, 22), (x + 7.4, 28), (x, 22)], tension: 0.4), i.isMultiple(of: 2) ? Hue.terracotta : Hue.cream, shade: 0.08) }
        }
    }

    func rose(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone = Hue.rose) { shape(oval(x, y, r, r * 0.94), t, shade: 0.15, line: 0.75); line([(x - r * 0.5, y), (x, y - r * 0.55), (x + r * 0.45, y), (x, y + r * 0.35), (x - r * 0.15, y)], 0.6, t.deep) }

    func flowerArch(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            for s in [-1, 1] as [CGFloat] { tube([(s * 34, 0), (s * 34, -50), (s * 24, -76), (0, -86)], 6, Hue.cream) }
            for i in 0..<19 { let a = CGFloat(i) / 18 * .pi, px = -cos(a) * 36, py = i < 4 || i > 14 ? -50 + (i < 4 ? CGFloat(4 - i) : CGFloat(i - 14)) * 12 : -50 - sin(a) * 37; leafAt(px, py, CGFloat(i * 67), 15, i.isMultiple(of: 2) ? Hue.leaf : Hue.moss); if i.isMultiple(of: 2) { rose(i < 4 ? -34 : i > 14 ? 34 : px, py, 7, i.isMultiple(of: 4) ? t : Hue.white) } }
        }
    }

    // MARK: Party things

    func partyItem(_ tier: Int) {
        let mix: [Tone] = [Hue.terracotta, Hue.teal, Hue.honey, Hue.lilac, Hue.sage, Hue.rose]
        switch tier {
        case 1: rotated(-20, 50, 50) { shape(blob([(14, 44), (50, 40), (86, 46), (86, 58), (50, 53), (14, 57)], tension: 0.5), Hue.terracotta) }
        case 2: for i in 0..<5 { let x = 18 + CGFloat(i) * 16, y = 44 + sin(CGFloat(i) / 4 * .pi) * 14; outline(oval(x, y, 10, 11), 3.4, mix[i]); outline(oval(x, y, 12, 13), 0.7); outline(oval(x, y, 8, 9), 0.7) }
        case 3: line([(50, 66), (46, 78), (54, 88), (50, 97)], 0.8); shape(blob([(50, 8), (72, 18), (77, 40), (62, 60), (50, 66), (38, 60), (23, 40), (28, 18)]), Hue.terracotta) { paint(oval(39, 28, 5, 9), Hue.terracotta.light) }; shape(poly([(46, 65), (54, 65), (50, 71)]), Hue.terracotta, shade: 0)
        case 4: bunting([(4, 30), (50, 48), (96, 30)], 6, 1); bunting([(8, 58), (50, 74), (92, 58)], 5, 1)
        case 5: fairyLights([(6, 24), (30, 44), (60, 30), (92, 48), (70, 70), (36, 66), (10, 84)], 1)
        case 6: present(30, 88, 40, 34, Hue.teal, Hue.cream); present(60, 88, 32, 44, Hue.rose, Hue.honey); present(34, 56, 28, 24, Hue.honey, Hue.terracotta)
        default:
            shape(oval(50, 88, 40, 8), Hue.teal); for x in [22, 50, 78] as [CGFloat] { line([(x, 34), (x, 82)], 1.7, Hue.brass.shade) }
            for (x, y, t) in [(34, 66, Hue.cream), (64, 62, Hue.rose)] as [(CGFloat, CGFloat, Tone)] { shape(blob([(x - 12, y), (x - 2, y - 6), (x + 10, y - 4), (x + 12, y + 8), (x - 10, y + 9)]), t); shape(blob([(x - 10, y), (x - 16, y - 12), (x - 9, y - 16), (x - 3, y - 5)]), t, shade: 0); dot(x - 11, y - 10, 1.2); for dx in [-8, 8] as [CGFloat] { line([(x + dx, y + 8), (x + dx + 2, y + 16)], 1.4, t.deep) } }
            shape(blob([(10, 34), (50, 8), (90, 34), (50, 42)], tension: 0.35), Hue.terracotta) { for x in stride(from: CGFloat(18), to: 90, by: 18) { paint(poly([(50, 8), (x, 42), (x + 9, 42)]), Hue.cream) } }
            shape(oval(50, 8, 4.5, 4.5), Hue.honey, shade: 0); for i in 0..<6 { shape(oval(17 + CGFloat(i) * 13, 38 + sin(CGFloat(i) / 5 * .pi) * 3, 7, 5.5), i.isMultiple(of: 2) ? Hue.cream : Hue.honey, shade: 0, line: 0.7) }
        }
    }

    private func along(_ pts: [(CGFloat, CGFloat)], _ n: Int) -> [CGPoint] {
        let flat = Rough.flatten(blob(pts, closed: false), step: 2).first?.points ?? []
        return (0..<n).map { flat[min(flat.count - 1, (2 * $0 + 1) * flat.count / (2 * n))] }
    }

    func bunting(_ pts: [(CGFloat, CGFloat)], _ n: Int, _ k: CGFloat) {
        let mix: [Tone] = [Hue.terracotta, Hue.honey, Hue.teal, Hue.rose, Hue.sage]
        line(pts, 0.9)
        for (i, p) in along(pts, n).enumerated() { shape(poly([(p.x - 6.5 * k, p.y), (p.x + 6.5 * k, p.y), (p.x, p.y + 15 * k)]), mix[i % 5], shade: 0.1, line: 0.8) }
    }

    func fairyLights(_ pts: [(CGFloat, CGFloat)], _ k: CGFloat, lit: Int = 0) {
        let mix: [Tone] = [Hue.sunshine, 0xFFB38A, 0xFFE9A8, 0xF7A6A0]
        line(pts, 0.8, Hue.moss.deep)
        for (i, p) in along(pts, 10).enumerated() { glow(p.x, p.y + 5 * k, 11 * k, mix[i % 4], (i + lit).isMultiple(of: 3) ? 0.45 : 0.85); shape(blob([(p.x - 2.6 * k, p.y + 1.5 * k), (p.x + 2.6 * k, p.y + 1.5 * k), (p.x + 3.6 * k, p.y + 7 * k), (p.x, p.y + 10.5 * k), (p.x - 3.6 * k, p.y + 7 * k)]), mix[i % 4], shade: 0, line: 0.65) }
    }

    func present(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone, _ ribbon: Tone) {
        shape(box(x - w / 2, y - h, w, h, 2), t); paint(box(x - 3, y - h, 6, h, 0), ribbon); shape(box(x - w / 2 - 2, y - h - 2, w + 4, h * 0.24, 2), t.light, shade: 0.08); paint(box(x - 3, y - h - 1, 6, h * 0.22, 0), ribbon)
        for s in [-1, 1] as [CGFloat] { shape(blob([(x, y - h - 2), (x + s * 10, y - h - 11), (x + s * 12, y - h - 3)], tension: 0.9), ribbon, shade: 0.1, line: 0.8) }
    }

    // MARK: Berries

    func berry(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(oval(x, y, r, r * 1.04), 0xD0566A, shade: 0.18, line: 0.85); for (dx, dy) in [(-0.35, -0.2), (0.25, -0.3), (0, 0.2), (-0.4, 0.4), (0.45, 0.25)] as [(CGFloat, CGFloat)] { dot(x + dx * r, y + dy * r, r * 0.07 + 0.5, 0xF6C3B8) } }

    func berryItem(_ tier: Int) {
        switch tier {
        case 1: berry(50, 58, 21); for a in [-150, -90, -30] as [CGFloat] { leafAt(50, 38, a, 18) }
        case 2: for (x, y) in [(34, 50), (58, 42), (48, 62), (70, 60), (28, 70), (58, 78)] as [(CGFloat, CGFloat)] { berry(x, y, 12.5) }; leafAt(58, 31, -50, 18); leafAt(34, 39, -130, 16)
        case 3: for (x, y) in [(28, 44), (42, 36), (58, 34), (72, 44), (36, 50), (50, 46), (64, 52)] as [(CGFloat, CGFloat)] { berry(x, y, 10.5) }; shape(blob([(14, 52), (86, 52), (76, 76), (60, 86), (40, 86), (24, 76)], tension: 0.45), Hue.cream) { paint(box(10, 62, 80, 5, 0), Hue.teal) }
        case 4:
            shape(blob([(26, 34), (74, 34), (80, 46), (78, 88), (22, 88), (20, 46)], tension: 0.35), 0xC65368) { paint(blob([(26, 40), (32, 38), (31, 80), (26, 78)]), 0xE58C98) }
            shape(box(30, 52, 40, 24, 3), Hue.cream, shade: 0, line: 0.8); berry(50, 64, 7); cloth(blob([(22, 22), (50, 17), (78, 22), (82, 37), (66, 34), (50, 40), (34, 34), (18, 37)]), .sky, scale: 0.6); line([(24, 33), (50, 36), (76, 33)], 1, Hue.bark)
        default:
            shape(blob([(8, 58), (92, 58), (80, 80), (20, 80)], tension: 0.25), 0xDDA064) { for x in stride(from: CGFloat(14), to: 92, by: 9) { line([(x, 60), (x + (50 - x) * 0.1, 80)], 0.6, 0xA9703F) } }
            shape(oval(50, 56, 43, 13), 0xEFC489, shade: 0); paint(oval(50, 55, 36, 9.5), 0xB9475C)
            for (x, y) in [(26, 54), (38, 49), (50, 47), (62, 49), (74, 54), (44, 57), (57, 57)] as [(CGFloat, CGFloat)] { berry(x, y, 7) }; leafAt(50, 42, -50, 14); leafAt(50, 42, -130, 14)
        }
    }
}
