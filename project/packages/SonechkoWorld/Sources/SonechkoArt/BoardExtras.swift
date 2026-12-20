import CoreGraphics
import HearthInk

/// What the board shows besides things: warmth, light, visitors, and what waits on the belt.
public enum Extra: Hashable, Sendable {
    /// A line around a cell, 0 to 24 filled with warmth.
    case warmth(Int)
    case lamplight
    /// Three places for a producer's pieces, and which of them are filled.
    case pieces(Int)
    /// The front of the empty box, without what's behind it.
    case boxFront
    /// A box for a room that comes with a later chapter. The sticker shows which one.
    case box(Int, chapter: Int)
    /// On a producer: a tap costs two, or nothing.
    case doubleBadge, freeBadge
    case paws
    /// The moving box of the first minute: closed, ajar, open.
    case movingBox(Int)

    var canvas: CGSize {
        switch self {
        case .pieces: CGSize(width: 100, height: 30)
        case .movingBox: CGSize(width: 160, height: 170)
        default: CGSize(width: 100, height: 100)
        }
    }

    /// Plain light has no paper grain.
    var isFlat: Bool { switch self { case .lamplight, .warmth: true; default: false } }
}

extension Pen {
    func extra(_ e: Extra) {
        switch e {
        case let .warmth(step): warmth(CGFloat(step) / 24)
        case .lamplight:
            glow(50, 50, 50, 0xFFCF70, 0.85)
            glow(50, 50, 30, 0xFFF0C0, 0.7)
        case let .pieces(bits):
            for i in 0..<3 {
                let x = 18 + CGFloat(i) * 32
                if bits & (1 << i) != 0 { shape(oval(x, 15, 12, 12), Hue.sunshine, line: 2.4); paint(oval(x - 3.5, 11, 3.6, 2.8), Hue.white) } else { shape(oval(x, 15, 10.5, 10.5), Tone(0xFFF8E8, 0.92), shade: 0, line: 2) }
            }
        case .boxFront: emptyBox(front: true)
        case let .movingBox(state): movingBox(state)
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

    // MARK: The first box

    private func movingBox(_ state: Int) {
        let card: Tone = 0xD3AC7C, lid: Tone = 0xDFBF95
        paint(oval(80, 160, 74, 8), Hue.walnut.alpha(0.2))
        // The front
        shape(poly([(12, 84), (148, 84), (142, 158), (18, 158)]), card, shade: 0.12, line: 1.1)
        shape(box(66, 124, 28, 11, 5.5), Hue.walnut.deep, shade: 0, line: 0.8)
        rotated(-4, 38, 140) {
            shape(box(24, 126, 28, 24, 2), Hue.white, shade: 0.04, line: 0.8)
            shape(poly([(29, 138), (38, 130), (47, 138)]), Hue.terracotta, shade: 0, line: 0.6)
            shape(box(31, 138, 14, 9, 0.5), Hue.cream, shade: 0, line: 0.6)
            paint(box(36.5, 141, 3.5, 6, 0.4), Hue.teal)
        }
        for (x, y) in [(116, 150), (120, 150), (124, 150)] as [(CGFloat, CGFloat)] { line([(x, y), (x, y - 9)], 0.8, card.deep) }
        line([(112, 152), (128, 152)], 0.8, card.deep)
        // The lid from above, a little flattened
        if state < 2 {
            let gap = CGFloat(state) * 5
            shape(poly([(12, 84), (30, 22), (79 - gap, 22), (79 - gap * 2, 84)]), lid, shade: 0.08, line: 1.1)
            shape(poly([(81 + gap * 2, 84), (81 + gap, 22), (130, 22), (148, 84)]), lid, shade: 0.08, line: 1.1)
            if state == 0 { paint(poly([(73, 22), (87, 22), (90, 84), (70, 84)]), Hue.cream.alpha(0.75)); line([(80, 22), (80, 84)], 0.8, lid.deep) } else { glow(80, 56, 30, Hue.sunshine, 0.8) }
        } else {
            paint(poly([(12, 84), (30, 34), (130, 34), (148, 84)]), Hue.walnut.deep)
            glow(80, 58, 52, Hue.sunshine, 0.95)
            shape(poly([(12, 84), (30, 34), (10, 8), (2, 52)] as [(CGFloat, CGFloat)]), lid, shade: 0.1, line: 1.1)
            shape(poly([(148, 84), (130, 34), (150, 8), (158, 52)]), lid, shade: 0.1, line: 1.1)
            for (i, t) in [Hue.rose, Hue.teal, Hue.honey].enumerated() { cloth(blob([(40 + CGFloat(i) * 26, 84), (34 + CGFloat(i) * 26, 66), (50 + CGFloat(i) * 26, 56), (66 + CGFloat(i) * 26, 68), (62 + CGFloat(i) * 26, 84)], tension: 0.7), Fabric(name: "", base: t, accent: Hue.white, pattern: [.flowers, .stripes, .dots][i])) }
            shape(poly([(12, 84), (148, 84), (147, 92), (13, 92)]), card, shade: 0.05, line: 1)
        }
    }

    // MARK: What parcels leave, and what supper starts with

    /// The flaps are open. `front` is only the part that hides somebody's paws.
    func emptyBox(front: Bool = false) {
        let card: Tone = 0xCFA878
        if !front {
            shape(poly([(16, 46), (28, 30), (72, 30), (84, 46)]), card.deep, shade: 0, line: 1)
            paint(poly([(24, 46), (32, 35), (68, 35), (76, 46)]), Hue.walnut.alpha(0.35))
            shape(poly([(16, 46), (4, 34), (14, 24), (28, 31)]), Tone(0xDDBC8E), shade: 0.08, line: 1)
            shape(poly([(84, 46), (96, 34), (86, 24), (72, 31)]), Tone(0xDDBC8E), shade: 0.08, line: 1)
        }
        shape(box(15, 46, 70, 44, 3), card, shade: 0.14, line: 1.1)
        shape(poly([(15, 46), (85, 46), (91, 58), (9, 58)]), Tone(0xDDBC8E), shade: 0.06, line: 1)
        paint(box(44, 58, 12, 32, 0), Hue.cream.alpha(0.7))
        for (x, y) in [(27, 78), (33, 78), (30, 73)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.6, 2.6), Hue.walnut.alpha(0.55)) }
        paint(oval(30, 81, 4.4, 3.6), Hue.walnut.alpha(0.55))
    }

    func shoppingBag() {
        for (x, lean, t) in [(40, -8, Hue.leaf), (48, -2, Hue.moss), (56, 6, Hue.leaf)] as [(CGFloat, CGFloat, Tone)] { rotated(lean, x, 50) { tube([(x, 48), (x, 12)], 5, Hue.white); leafAt(x - 4, 14, -70, 15, t); leafAt(x + 3, 12, -110, 15, t) } }
        shape(blob([(60, 48), (64, 26), (78, 22), (84, 34), (78, 50)], tension: 0.6), 0xD9A063, line: 1)
        for (x, y) in [(68, 32), (74, 30), (71, 39)] as [(CGFloat, CGFloat)] { line([(x, y), (x + 5, y + 2)], 0.9, Hue.cream) }
        outline(blob([(34, 46), (36, 22), (50, 16), (64, 22), (66, 46)], closed: false), 2.4, Hue.bark)
        cloth(blob([(20, 42), (80, 42), (86, 84), (72, 92), (28, 92), (14, 84)], tension: 0.22), .sky)
        line([(20, 48), (80, 48)], 0.9, Hue.white)
        shape(blob([(50, 78), (39, 67), (40, 59), (46, 57), (50, 62), (54, 57), (60, 59), (61, 67)], tension: 0.7), Hue.terracotta, shade: 0, line: 0.8)
    }
}
