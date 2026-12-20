import CoreGraphics
import HearthInk

/// What the board shows besides things: warmth, light, visitors, and what waits on the belt.
public enum Extra: Hashable, Sendable {
    /// A line around a cell, 0 to 24 filled with warmth.
    case warmth(Int)
    /// Sunshine over one column.
    case sunlight(rows: Int)
    case lamplight
    /// Wings wide, half and nearly closed.
    case butterfly(Int)
    /// A box for a room that comes with a later chapter. The sticker shows which one.
    case box(Int, chapter: Int)
    /// On a producer: a tap costs two, or nothing.
    case doubleBadge, freeBadge
    case paws

    var canvas: CGSize {
        switch self {
        case let .sunlight(rows): CGSize(width: 116, height: CGFloat(rows) * 100 + 20)
        default: CGSize(width: 100, height: 100)
        }
    }

    /// Plain light has no paper grain.
    var isFlat: Bool { switch self { case .sunlight, .lamplight, .warmth: true; default: false } }
}

extension Pen {
    func extra(_ e: Extra) {
        switch e {
        case let .warmth(step): warmth(CGFloat(step) / 24)
        case let .sunlight(rows):
            let h = CGFloat(rows) * 100
            for k in 0..<9 {
                let inset = CGFloat(k) * 3.4
                paint(box(5 + inset, 8 + inset * 0.7, 106 - inset * 2, h + 4 - inset * 1.4, 26), Tone(0xFFE08A, 0.1))
            }
            for (x, w) in [(22, 15), (52, 24), (88, 9)] as [(CGFloat, CGFloat)] { paint(box(x, 14, w, h - 8, 8), Tone(0xFFF6D0, 0.28)) }
        case .lamplight:
            glow(50, 50, 50, 0xFFCF70, 0.85)
            glow(50, 50, 30, 0xFFF0C0, 0.7)
        case let .butterfly(frame): butterfly([1, 0.62, 0.26][frame % 3])
        case let .box(variant, chapter): laterBox(variant, chapter)
        case .doubleBadge:
            sun(36, 42, 24, face: false)
            sun(64, 62, 24, face: false)
        case .freeBadge:
            line([(52, 56), (56, 78), (66, 92)], 2.6, Hue.forest)
            for a in [45, 135, 225, 315] as [CGFloat] { rotated(a, 50, 46) { shape(blob([(50, 46), (34, 30), (36, 14), (50, 20), (64, 14), (66, 30)], tension: 0.7), Hue.leaf, shade: 0.12, line: 1.6) } }
        case .paws:
            shape(blob([(50, 46), (72, 60), (74, 80), (58, 86), (50, 82), (42, 86), (26, 80), (28, 60)], tension: 0.8), Hue.apricot, line: 1.6)
            for (x, y, r) in [(22, 44, 10), (39, 26, 11), (61, 26, 11), (78, 44, 10)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x, y, r, r * 1.2), Hue.apricot, line: 1.6) }
        }
    }

    /// Stitches around the cell, and the part of them that glows.
    private func warmth(_ part: CGFloat) {
        let edge = roundedEdge(inset: 6, radius: 24, count: 96)
        line(edge, 1.5, Hue.walnut.alpha(0.16))
        guard part > 0 else { return }
        let lit = Array(edge.prefix(max(3, Int((CGFloat(edge.count) * part).rounded()))))
        line(lit, 5.2, Tone(0xFFC255, 0.35))
        line(lit, 3.1, 0xF09A3E)
        line(lit, 1.1, 0xFFE2A0)
    }

    /// Points along a rounded square, clockwise from the middle of the top.
    private func roundedEdge(inset: CGFloat, radius: CGFloat, count: Int) -> [(CGFloat, CGFloat)] {
        let a = inset, b = 100 - inset, straight = b - a - radius * 2, arc = radius * .pi / 2, all = straight * 4 + arc * 4
        func corner(_ cx: CGFloat, _ cy: CGFloat, _ start: CGFloat, _ d: CGFloat) -> (CGFloat, CGFloat) {
            let angle = start + d / arc * .pi / 2
            return (cx + cos(angle) * radius, cy + sin(angle) * radius)
        }
        return (0...count).map { i in
            var d = (CGFloat(i) / CGFloat(count) * all + straight / 2).truncatingRemainder(dividingBy: all)
            for side in 0..<4 {
                if d <= straight { return [(a + radius + d, a), (b, a + radius + d), (b - radius - d, b), (a, b - radius - d)][side] }
                d -= straight
                if d <= arc { return [corner(b - radius, a + radius, -.pi / 2, d), corner(b - radius, b - radius, 0, d), corner(a + radius, b - radius, .pi / 2, d), corner(a + radius, a + radius, .pi, d)][side] }
                d -= arc
            }
            return (50, a)
        }
    }

    private func butterfly(_ open: CGFloat) {
        for s in [-1, 1] as [CGFloat] {
            let x = { (v: CGFloat) in 50 + s * v * open }
            shape(blob([(50, 50), (x(16), 22), (x(40), 12), (x(44), 34), (x(26), 52)], tension: 0.8), Hue.apricot, line: 1.3) { paint(oval(x(31), 27, 6 * open, 6), Hue.cream) }
            shape(blob([(50, 52), (x(26), 54), (x(36), 70), (x(24), 84), (x(8), 70)], tension: 0.8), Hue.terracotta, line: 1.3) { paint(oval(x(22), 70, 4 * open, 5), Hue.cream) }
        }
        tube([(50, 32), (50, 72)], 6, Hue.walnut, line: 0.6)
        line([(50, 32), (42, 18)], 1.1)
        line([(50, 32), (58, 18)], 1.1)
    }

    // MARK: Boxes for later

    private func laterBox(_ variant: Int, _ chapter: Int) {
        let card: Tone = [0xC9A77C, 0xC4A176][variant % 2], tape: Tone = [0xF3E6CB, 0x9CC3C0, 0xEBB9B0, 0xB9AECB, 0xB4CC94, 0xF0D592][min(chapter, 5)]
        shape(box(8, 12, 84, 80, 6), card, shade: 0.12, line: 1.05)
        line([(10, 36), (50, 37), (90, 36)], 0.75, card.deep)
        shape(box(41, 12, 18, 80, 0), tape, shade: 0, line: 0.55)
        // Every other box carries the sticker, so a row reads as one delivery and not as a pattern.
        guard variant.isMultiple(of: 2) else { return }
        rotated(CGFloat(variant % 5) * 3 - 6, 50, 62) {
            shape(box(26, 42, 48, 42, 5), Hue.white, shade: 0, line: 0.9)
            switch chapter {
            case 1: shape(blob([(36, 54), (60, 54), (57, 72), (50, 76), (42, 73)], tension: 0.35), Hue.teal, line: 0.9); outline(blob([(60, 57), (68, 58), (66, 66), (58, 68)], closed: false), 1.2)
            case 2:
                shape(blob([(52, 48), (42, 54), (39, 64), (45, 74), (56, 76), (48, 66), (47, 57)], tension: 0.7), Hue.sunshine, line: 0.9)
                star(61, 58, 8, Hue.rose, line: 0.8)
            case 3: shape(box(33, 56, 34, 20, 3), Hue.lilac, line: 0.9); outline(blob([(33, 58), (36, 49), (50, 47), (64, 49), (67, 58)], closed: false), 1.2); shape(box(47, 60, 6, 7, 1), Hue.brass, shade: 0, line: 0.7)
            case 4:
                for a in stride(from: CGFloat(0), to: 360, by: 72) { rotated(a, 50, 62) { shape(oval(50, 52.5, 5.6, 7), Hue.rose, shade: 0, line: 0.8) } }
                dot(50, 62, 4.4, Hue.sunshine)
            default: shape(blob([(50, 77), (35, 62), (36, 51), (44, 48), (50, 54), (56, 48), (64, 51), (65, 62)], tension: 0.7), Hue.terracotta, shade: 0, line: 0.9)
            }
        }
    }

    // MARK: Sewing from a paper pattern

    func patternItem() {
        rotated(-6, 50, 50) {
            shape(box(18, 14, 64, 72, 4), 0xF6E7C6, line: 1.1)
            line([(30, 78), (31, 44), (42, 30), (50, 35), (58, 30), (69, 44), (70, 78)], 1, Hue.sea, smooth: false)
            line([(50, 35), (50, 78)], 0.7, Hue.sea)
            for y in [52, 60, 68] as [CGFloat] { line([(35, y), (44, y)], 0.6, Hue.terracotta) }
        }
        shape(box(12, 60, 76, 12, 2), Hue.rose, shade: 0.1, line: 0.9)
        shape(blob([(50, 66), (38, 58), (34, 66), (39, 73)], tension: 0.6), Hue.rose, line: 0.9)
        shape(blob([(50, 66), (62, 58), (66, 66), (61, 73)], tension: 0.6), Hue.rose, line: 0.9)
        dot(50, 66, 4, Hue.terracotta)
    }

    func cutItem(_ tier: Int) {
        let f = Fabric.sky
        switch tier {
        case 1:
            cloth(blob([(26, 24), (70, 18), (82, 42), (72, 80), (34, 82), (18, 56)], tension: 0.45), f)
            line([(32, 32), (66, 27), (74, 44), (66, 72), (38, 74), (26, 54)], 0.8, Hue.white)
            line([(54, 46), (68, 34)], 1.3, Hue.slate); dot(69, 33, 3.4, Hue.terracotta)
        case 2:
            cloth(box(16, 30, 38, 48, 5), f); cloth(box(46, 24, 38, 50, 5), f)
            for y in [34, 46, 58, 68] as [CGFloat] { line([(45, y), (57, y - 2)], 1.2, Hue.slate); dot(58, y - 2, 2.8, Hue.terracotta) }
        case 3:
            cloth(blob([(30, 30), (44, 22), (58, 22), (72, 30), (70, 84), (32, 84)], tension: 0.3), f)
            cloth(blob([(70, 30), (90, 48), (82, 60), (69, 50)], tension: 0.35), f)
            line([(31, 34), (33, 80)], 1, Hue.white); line([(51, 24), (51, 82)], 0.8, Hue.white)
            line([(22, 62), (30, 52)], 1.3, Hue.slate)
        default:
            line([(50, 10), (50, 18), (22, 30)], 1.8, Hue.bark); line([(50, 18), (78, 30)], 1.8, Hue.bark)
            cloth(blob([(32, 26), (44, 22), (50, 27), (56, 22), (68, 26), (90, 46), (81, 57), (70, 48), (72, 86), (28, 86), (30, 48), (19, 57), (10, 46)], tension: 0.25), f)
            for y in [40, 54, 68] as [CGFloat] { dot(50, y, 2.6, Hue.white) }
            star(82, 20, 10, Hue.sunshine, line: 0.8)
        }
    }

    func patchItem(_ tier: Int) {
        let cloths = [Fabric.sky, Fabric.rose, Fabric.honey, Fabric.sage]
        switch tier {
        case 1:
            rotated(8, 50, 50) { shape(box(20, 20, 58, 62, 3), 0xF6E7C6, line: 1); line([(30, 72), (34, 40), (50, 30), (66, 40), (68, 72)], 0.8, Hue.sea, smooth: false) }
            cloth(box(44, 46, 34, 32, 3), cloths[0]); line([(58, 60), (70, 50)], 1.3, Hue.slate); dot(71, 49, 3, Hue.terracotta)
        case 2: for i in 0..<2 { cloth(box(14 + CGFloat(i) * 36, 32, 36, 36, 3), cloths[i]) }; line([(50, 34), (50, 66)], 1, Hue.white)
        case 3: for i in 0..<4 { cloth(box(6 + CGFloat(i) * 22, 36, 22, 28, 2), cloths[i]) }; for i in 1..<4 { line([(6 + CGFloat(i) * 22, 38), (6 + CGFloat(i) * 22, 62)], 0.9, Hue.white) }
        default:
            shape(box(12, 16, 76, 68, 8), Hue.cream)
            for i in 0..<9 { cloth(box(18 + CGFloat(i % 3) * 22, 20 + CGFloat(i / 3) * 20, 20, 18, 2), cloths[(i * 3 + i / 3) % 4]) }
            for x in stride(from: CGFloat(18), through: 82, by: 8) { line([(x, 84), (x, 92)], 1, Hue.terracotta) }
        }
    }
}
