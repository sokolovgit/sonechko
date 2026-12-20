import CoreGraphics
import Foundation
import HearthInk

/// Parts are tiers 1 to 3; tiers 4 to 8 work, and each looks clearly grander than the last.
extension Pen {
    private func tools(_ list: [(CGFloat, CGFloat, Int)]) {
        for (x, y, kind) in list {
            switch kind {
            case 0: line([(x, y + 22), (x, y)], 1.8, Hue.wood.shade); shape(box(x - 8, y - 7, 16, 8, 2), Hue.slate, line: 0.8)
            case 1: shape(poly([(x - 3, y - 8), (x + 5, y - 8), (x + 3, y + 22), (x - 5, y + 14)]), Hue.slate.light, shade: 0, line: 0.8); shape(box(x - 5, y - 16, 11, 10, 3), Hue.terracotta, line: 0.8)
            default: line([(x, y + 22), (x, y + 6)], 1.2, Hue.slate); shape(box(x - 3, y - 10, 6, 17, 3), Hue.honey, line: 0.8)
            }
        }
    }

    func benchProducer(_ tier: Int) {
        func table(_ top: CGFloat, _ t: Tone, drawers: Int = 0) {
            for x in [16, 76] as [CGFloat] { wood(box(x, top + 8, 9, 90 - top - 8, 1), t.shade, grain: 0) }
            line([(24, 76), (77, 76)], 1.6, Hue.bark)
            for i in 0..<drawers { shape(box(28 + CGFloat(i) * 23, top + 11, 20, 13, 2), t.light, shade: 0.1, line: 0.8); dot(38 + CGFloat(i) * 23, top + 17, 1.7, Hue.brass) }
            wood(box(7, top, 86, 11, 3), t, grain: 1)
        }
        switch tier {
        case 1: for (x, a) in [(38, -24), (58, 14)] as [(CGFloat, CGFloat)] { rotated(a, x, 50) { wood(blob([(x - 6, 24), (x + 6, 24), (x + 4, 74), (x, 80), (x - 4, 74)], tension: 0.3), Hue.wood, grain: 1, vertical: true); shape(oval(x, 24, 9, 5), Hue.sand, shade: 0) } }
        case 2: rotated(-32, 50, 50) { tube([(50, 40), (50, 90)], 7, Hue.wood); wood(box(26, 16, 48, 27, 6), Hue.bark, grain: 1); for x in [31, 66] as [CGFloat] { line([(x, 17), (x, 42)], 0.8) } }
        case 3: for s in [-1, 1] as [CGFloat] { for d in [0, 1] as [CGFloat] { tube([(50 + s * 22, 40), (50 + s * (30 + d * 10), 88)], 6, d == 0 ? Hue.wood.shade : Hue.wood) } }; wood(box(14, 32, 72, 13, 3), Hue.wood, grain: 1)
        case 4: table(52, Hue.wood); tools([(30, 30, 0)]); wood(box(48, 43, 32, 9, 2), Hue.sand, grain: 1)
        case 5: table(52, Hue.wood, drawers: 2); tools([(26, 30, 0), (44, 30, 1)]); shape(box(68, 38, 16, 14, 2), Hue.slate); line([(60, 45), (92, 45)], 1.6, Hue.iron)
        case 6: wood(box(12, 6, 76, 44, 3), Hue.sand, grain: 2); tools([(24, 20, 0), (38, 24, 1), (52, 22, 2), (66, 24, 1), (78, 20, 0)]); table(54, Hue.wood, drawers: 2)
        case 7, 8:
            let best = tier == 8
            shape(poly([(4, 34), (50, 3), (96, 34)]), best ? Hue.teal : Hue.terracotta) { for x in stride(from: CGFloat(8), to: 96, by: 10) { line([(x, 36), (50 + (x - 50) * 0.3, 6)], 0.5, Hue.ink.alpha(0.5)) } }
            wood(box(11, 34, 78, 56, 2), Hue.sand, grain: 3); paint(box(18, 40, 64, 30, 2), Hue.walnut.alpha(0.5)); tools([(26, 48, 0), (39, 50, 1), (52, 48, 2), (65, 50, 1), (76, 48, 0)])
            wood(box(5, 68, 90, 9, 2), Hue.wood, grain: 1); for x in [12, 80] as [CGFloat] { wood(box(x, 77, 8, 15, 1), Hue.bark, grain: 0) }
            if best { star(50, 23, 8, Hue.sunshine); bunting([(10, 36), (50, 44), (90, 36)], 6, 0.6) } else { shape(oval(50, 22, 6, 6), Hue.cream, shade: 0) }
        default: break
        }
    }

    func potProducer(_ tier: Int) {
        func pan(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, spoon: Bool = true) {
            glow(x, y + 4, 34 * k, Hue.apricot, 0.6)
            tube([(x + 32 * k, y - 30 * k), (x + 46 * k, y - 38 * k)], 7 * k, t.shade)
            shape(blob([(x - 37 * k, y - 38 * k), (x + 37 * k, y - 38 * k), (x + 34 * k, y - 14 * k), (x + 20 * k, y), (x - 20 * k, y), (x - 34 * k, y - 14 * k)], tension: 0.5), t)
            shape(oval(x, y - 38 * k, 37 * k, 10 * k), t.light, shade: 0); paint(oval(x, y - 37 * k, 31 * k, 7 * k), 0xF6D389)
            shape(blob([(x - 26 * k, y - 34 * k), (x - 17 * k, y - 33 * k), (x - 18 * k, y - 18 * k), (x - 22 * k, y - 14 * k), (x - 26 * k, y - 20 * k)]), 0xF6D389, shade: 0, line: 0.7)
            if spoon { line([(x + 8 * k, y - 38 * k), (x + 20 * k, y - 66 * k)], 2, Hue.wood.shade) }
            line([(x - 8 * k, y - 52 * k), (x - 12 * k, y - 60 * k), (x - 7 * k, y - 68 * k)], 0.8, Hue.white)
        }
        switch tier {
        case 1: tube([(42, 88), (48, 60), (44, 40), (54, 14)], 5, Hue.cream); line([(40, 80), (50, 70)], 0.5); line([(44, 50), (52, 44)], 0.5)
        case 2: for (dx, dy) in [(0, 0), (12, -14)] as [(CGFloat, CGFloat)] { shape(poly([(20 + dx, 56 + dy), (52 + dx, 44 + dy), (76 + dx, 58 + dy), (76 + dx, 72 + dy), (44 + dx, 86 + dy), (20 + dx, 70 + dy)]), Hue.honey); line([(20 + dx, 57 + dy), (44 + dx, 71 + dy), (76 + dx, 58 + dy)], 0.7); line([(44 + dx, 71 + dy), (44 + dx, 85 + dy)], 0.7) }
        case 3: shape(blob([(24, 36), (76, 36), (74, 80), (26, 80)], tension: 0.2), Hue.slate); shape(oval(50, 36, 26, 8), Hue.slate.light, shade: 0); paint(oval(50, 37, 21, 5), Hue.iron); line([(26, 54), (74, 54)], 0.6); line([(26, 66), (74, 66)], 0.6)
        case 4: pan(48, 88, 1, Hue.terracotta)
        case 5: pan(48, 84, 1, 0xD08A5E); line([(16, 60), (80, 60)], 1, Hue.brass); for i in 0..<4 { shape(blob([(22 + CGFloat(i) * 17, 96), (28 + CGFloat(i) * 17, 84), (34 + CGFloat(i) * 17, 96)]), Hue.sunshine, shade: 0, line: 0.7) }
        case 6: wood(box(6, 68, 88, 24, 3), Hue.wood, grain: 1); pan(36, 68, 0.72, 0xD08A5E); for (i, t) in [Hue.rose, Hue.cream, Hue.teal].enumerated() { shape(box(68 + CGFloat(i) * 9, 52 - CGFloat(i % 2) * 6, 7, 16 + CGFloat(i % 2) * 6, 2), t, line: 0.7); flame(71.5 + CGFloat(i) * 9, 44 - CGFloat(i % 2) * 6, 0.45) }
        default:
            let best = tier == 8
            wood(box(10, 30, 80, 62, 3), best ? Hue.sea : Hue.bark, grain: 0); paint(box(17, 42, 66, 30, 2), 0xFFE7B0); glow(50, 56, 40, Hue.sunshine, 0.6)
            for (x, t) in [(26, 2), (42, 3), (58, 6), (74, 2)] as [(CGFloat, Int)] { moved(x - 10, 50, scale: 0.21) { lightItem(t) } }
            wood(box(6, 70, 88, 9, 2), Hue.wood, grain: 0); for i in 0..<6 { let x = 6 + CGFloat(i) * 14.7; shape(blob([(x, 24), (x + 14.7, 24), (x + 14.7, 37), (x + 7.3, 43), (x, 37)], tension: 0.4), i.isMultiple(of: 2) ? Hue.honey : Hue.cream, shade: 0.08) }
            if best { for s in [-1, 1] as [CGFloat] { moved(50 + s * 38 - 10, 2, scale: 0.22) { lightItem(5) } }; star(50, 13, 8, Hue.sunshine) } else { moved(38, 0, scale: 0.24) { lightItem(5) } }
        }
    }

    func hutchProducer(_ tier: Int) {
        func crate(_ y: CGFloat, _ k: CGFloat = 1) { wood(box(50 - 38 * k, y, 76 * k, 90 - y, 2), Hue.sand, grain: 0); for i in 1..<3 { let h = y + (90 - y) * CGFloat(i) / 3; line([(50 - 38 * k, h), (50 + 38 * k, h)], 0.8) }; shape(box(50 - 11 * k, y + 5, 22 * k, 6, 3), Hue.walnut, shade: 0, line: 0.6) }
        func straw(_ y: CGFloat) { for i in 0..<13 { let x = 16 + CGFloat(i) * 5.6; line([(x, y + 4), (x + sin(CGFloat(i) * 2.1) * 6, y - 8 - CGFloat(i % 3) * 3)], 0.9, Hue.honey.shade) } }
        switch tier {
        case 1: for i in 0..<9 { let a = CGFloat(i - 4); line([(50 + a * 2, 84), (50 + a * 4, 50), (50 + a * 8, 20 + abs(a) * 3)], 1.5, i.isMultiple(of: 2) ? Hue.honey : Hue.sand.shade) }; shape(box(38, 56, 24, 8, 3), Hue.terracotta, shade: 0)
        case 2: shape(blob([(34, 26), (66, 26), (61, 78), (39, 78)], tension: 0.25), 0xD9B088) { for (x, y) in [(42, 40), (54, 46), (46, 58), (56, 66), (44, 70)] as [(CGFloat, CGFloat)] { dot(x, y, 1.8, Hue.bark) } }; shape(oval(50, 26, 16, 5), 0xE8C8A2, shade: 0)
        case 3: straw(58); crate(58, 0.85)
        case 4: straw(50); cup(34, 58, 0.5, Hue.cream, Hue.teal); moved(50, 20, scale: 0.4) { clayItem(5) }; straw(56); crate(54)
        case 5: straw(46); moved(8, 16, scale: 0.46) { clayItem(6) }; moved(52, 14, scale: 0.42) { clayItem(5) }; cup(50, 56, 0.5, Hue.rose, Hue.cream); straw(54); crate(52); cloth(blob([(10, 50), (90, 50), (84, 62), (70, 58), (56, 66), (42, 58), (28, 65), (14, 58)], tension: 0.5), .sky, scale: 0.6)
        default:
            let t: Tone = [Hue.wood, Hue.teal, Hue.sea][tier - 6]
            wood(box(12, 8, 76, 48, 3), t, grain: 0); for y in [12, 34] as [CGFloat] { paint(box(18, y, 64, 18, 1), Hue.cream) }
            for (i, c) in [Hue.rose, Hue.sky, Hue.honey, Hue.cream].enumerated() { shape(oval(26 + CGFloat(i) * 16, 22, 7, 7.5), c, shade: 0, line: 0.7); outline(oval(26 + CGFloat(i) * 16, 22, 4, 4.5), 0.4) }
            cup(28, 52, 0.36, Hue.cream, Hue.teal); moved(38, 31, scale: 0.21) { clayItem(6) }; cup(70, 52, 0.36, Hue.rose, Hue.cream)
            wood(box(7, 54, 86, 36, 3), t, grain: 0); wood(box(4, 51, 92, 7, 3), t.light, grain: 0)
            for x in [14, 52] as [CGFloat] { shape(box(x, 62, 34, 23, 3), t.light, shade: 0.1, line: 0.8); dot(x == 14 ? 43 : 57, 74, 2, Hue.brass) }
            if tier >= 7 { shape(oval(20, 5, 5, 5), Hue.terracotta); moved(60, -10, scale: 0.18) { clayItem(8) } }
            if tier == 8 { star(50, 4, 6.5, Hue.sunshine); for x in [31, 69] as [CGFloat] { flower(x, 73, 6, Hue.rose) } }
        }
    }

    func ovenProducer(_ tier: Int) {
        func dome(_ t: Tone, bricks: Bool, _ k: CGFloat = 1, mouth: CGFloat = 1) {
            glow(50, 70, 40, Hue.apricot, 0.55)
            let b = blob([(50 - 41 * k, 90), (50 - 42 * k, 52), (50 - 24 * k, 90 - 72 * k), (50 + 24 * k, 90 - 72 * k), (50 + 42 * k, 52), (50 + 41 * k, 90)], tension: 0.45)
            shape(b, t) { if bricks { for r in 0..<9 { let y = 18 + CGFloat(r) * 9; line([(4, y), (96, y)], 0.45, t.deep); for c in 0..<9 { let x = 4 + CGFloat(c) * 12 + (r.isMultiple(of: 2) ? 0 : 6); line([(x, y), (x, y + 9)], 0.45, t.deep) } } } }
            shape(blob([(50 - 20 * mouth, 88), (50 - 20 * mouth, 64), (50 - 10 * mouth, 54), (50 + 10 * mouth, 54), (50 + 20 * mouth, 64), (50 + 20 * mouth, 88)], tension: 0.4), Hue.walnut.deep, shade: 0)
            flame(44, 80, 0.8); flame(57, 80, 0.7); flame(50, 76, 0.95)
        }
        switch tier {
        case 1: rotated(35, 50, 50) { tube([(50, 34), (50, 88)], 5, Hue.sand); shape(oval(50, 28, 7, 9), Hue.terracotta) }; glow(64, 26, 18, Hue.sunshine, 0.6)
        case 2: for (x, y) in [(30, 72), (54, 74), (42, 54)] as [(CGFloat, CGFloat)] { wood(box(x - 14, y - 11, 46, 22, 10), Hue.bark, grain: 1); shape(oval(x - 10, y, 9, 11), Hue.sand, shade: 0); outline(oval(x - 10, y, 5, 6), 0.5) }
        case 3: for (r, n) in [(0, 4), (1, 3), (2, 2)] { for c in 0..<n { shape(box(12 + CGFloat(r) * 10 + CGFloat(c) * 20, 70 - CGFloat(r) * 14, 19, 13, 2), (r + c).isMultiple(of: 2) ? Hue.terracotta : Hue.brick, shade: 0.12) } }
        case 4: dome(Hue.sand, bricks: false, 0.9); shape(box(43, 6, 14, 22, 2), Hue.sand.shade)
        case 5: dome(Hue.terracotta, bricks: true, 0.95); shape(box(43, 4, 14, 22, 2), Hue.brick)
        case 6: shape(box(58, 2, 16, 30, 2), Hue.brick); dome(Hue.terracotta, bricks: true, 1); wood(box(2, 84, 96, 9, 2), Hue.bark, grain: 1); moved(2, 58, scale: 0.28) { bakeItem(4) }; moved(72, 60, scale: 0.26) { bakeItem(3) }
        default:
            shape(box(62, 0, 16, 30, 2), Hue.brick); line([(68, -2), (72, -8)], 1, Hue.white); dome(tier == 8 ? Hue.cream : Hue.terracotta, bricks: true, 1, mouth: 1.1)
            for i in 0..<9 { let a = CGFloat(i) / 8 * .pi; shape(oval(50 - cos(a) * 27, 74 - sin(a) * 26, 5.5, 5), Hue.sand, shade: 0.1, line: 0.7) }
            wood(box(0, 84, 100, 10, 2), Hue.bark, grain: 1); moved(0, 56, scale: 0.3) { bakeItem(4) }; moved(71, 56, scale: 0.3) { bakeItem(6) }
            if tier == 8 { star(50, 34, 8, Hue.sunshine); bunting([(12, 30), (50, 22), (88, 30)], 5, 0.55) }
        }
    }

    func canProducer(_ tier: Int) {
        func can(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, daisies: Bool) {
            outline(blob([(x - 6 * k, y - 46 * k), (x + 8 * k, y - 66 * k), (x + 34 * k, y - 60 * k), (x + 36 * k, y - 24 * k)], closed: false), 2.6, t.shade)
            tube([(x - 22 * k, y - 16 * k), (x - 34 * k, y - 34 * k), (x - 42 * k, y - 54 * k)], 8 * k, t); shape(oval(x - 43 * k, y - 57 * k, 10 * k, 6 * k), t.light, shade: 0.1)
            shape(blob([(x - 23 * k, y - 46 * k), (x + 25 * k, y - 46 * k), (x + 28 * k, y), (x - 26 * k, y)], tension: 0.18), t); shape(oval(x + k, y - 46 * k, 24 * k, 6 * k), t.deep, shade: 0)
            if daisies { for (dx, dy) in [(-10, -26), (12, -30), (2, -12), (18, -10)] as [(CGFloat, CGFloat)] { flower(x + dx * k, y + dy * k, 7.5 * k, Hue.white, petals: 6) } }
        }
        switch tier {
        case 1: shape(blob([(50, 16), (64, 44), (70, 62), (50, 82), (30, 62), (36, 44)]), Hue.sky, shade: 0.14); paint(oval(42, 60, 4, 8), Hue.white.alpha(0.8))
        case 2: shape(blob([(12, 62), (28, 50), (54, 48), (84, 54), (90, 66), (66, 78), (30, 78)]), Hue.sky, shade: 0.08); outline(oval(50, 62, 18, 6), 0.6, Hue.white); shape(blob([(50, 30), (54, 38), (50, 43), (46, 38)]), Hue.sky, shade: 0, line: 0.8)
        case 3: outline(blob([(24, 36), (50, 4), (76, 36)], closed: false), 1.6, Hue.slate); shape(blob([(20, 36), (80, 36), (72, 86), (28, 86)], tension: 0.15), Hue.slate.light); shape(oval(50, 36, 30, 8), Hue.slate, shade: 0); paint(oval(50, 38, 25, 5), Hue.sky); line([(25, 56), (75, 56)], 0.6)
        case 4: can(52, 90, 1, Hue.slate.light, daisies: false)
        case 5: can(52, 90, 1, Hue.teal, daisies: true)
        case 6: wood(box(6, 60, 88, 9, 2), Hue.wood, grain: 1); for x in [12, 80] as [CGFloat] { wood(box(x, 69, 8, 23, 1), Hue.bark, grain: 0) }; can(30, 60, 0.6, Hue.teal, daisies: true); pot(64, 60, 22, 18); leafAt(64, 43, -60, 15); leafAt(64, 43, -120, 15); pot(84, 60, 16, 13, Hue.cream); flower(84, 41, 8, Hue.rose); line([(16, 82), (84, 82)], 1.5, Hue.bark)
        default:
            let best = tier == 8, top: CGFloat = best ? 6 : 26
            if best { shape(poly([(8, 38), (50, top), (92, 38)]), Tone(0xCBE3DC, 0.85), shade: 0.06) }
            shape(box(10, 38, 80, 50, 2), Tone(0xD8ECE4, 0.8), shade: 0.06)
            for (x, y, t) in [(24, 78, 4), (50, 78, 5), (74, 78, 3)] as [(CGFloat, CGFloat, Int)] { moved(x - 18, y - 33, scale: 0.36) { greenItem(t) } }
            for x in [10, 36, 63, 90] as [CGFloat] { line([(x, 38), (x, 88)], 1.5, Hue.cream); line([(x, 38), (x, 88)], 0.5) }
            line([(10, 38), (90, 38)], 1.8, Hue.cream); line([(10, 38), (90, 38)], 0.7)
            if best { for x in [8, 92] as [CGFloat] { line([(x, 38), (50, top)], 1.8, Hue.cream); line([(x, 38), (50, top)], 0.7) }; star(50, 24, 6.5, Hue.sunshine) } else { shape(poly([(10, 38), (18, 22), (96, 22), (90, 38)]), Tone(0xE8F4EE, 0.9), shade: 0.05) }
            wood(box(6, 84, 88, 10, 2), best ? Hue.teal : Hue.wood, grain: 1)
        }
    }

    func trunkProducer(_ tier: Int) {
        func trunk(_ t: Tone, open: Bool, stickers: Bool, trim: Tone) {
            if open { wood(blob([(12, 48), (14, 20), (50, 12), (86, 20), (88, 48)], tension: 0.3), t.shade, grain: 1); for (x, y, i) in [(30, 40, 3), (54, 36, 4), (70, 42, 2)] as [(CGFloat, CGFloat, Int)] { moved(x - 14, y - 16, scale: 0.3) { curioItem(i) } } } else { wood(blob([(10, 52), (12, 28), (50, 20), (88, 28), (90, 52)], tension: 0.35), t, grain: 2) }
            wood(box(9, 50, 82, 40, 4), t, grain: 2)
            for x in [20, 72] as [CGFloat] { shape(box(x, open ? 50 : 25, 8, open ? 40 : 65, 1), trim, shade: 0, line: 0.7) }
            shape(box(42, 47, 16, 17, 3), Hue.brass); dot(50, 55, 2.2); for (x, y) in [(10, 86), (84, 86)] as [(CGFloat, CGFloat)] { shape(box(x, y, 7, 7, 2), Hue.brass, shade: 0, line: 0.7) }
            if stickers { shape(oval(38, 76, 8, 6.5), Hue.rose, shade: 0, line: 0.6); rotated(-12, 62, 74) { shape(box(55, 69, 13, 10, 1), Hue.sky, shade: 0, line: 0.6) }; star(84, 60, 5, Hue.honey) }
        }
        switch tier {
        case 1: rotated(-16, 50, 50) { shape(blob([(34, 28), (50, 16), (66, 28), (66, 80), (34, 80)], tension: 0.2), Hue.sand); shape(oval(50, 29, 4, 4), Hue.walnut, shade: 0); for y in [46, 56, 66] as [CGFloat] { line([(41, y), (59, y)], 0.7) }; line([(50, 27), (44, 14), (56, 6)], 0.9, Hue.terracotta) }
        case 2: tube([(16, 70), (30, 40), (56, 34), (80, 22)], 10, Hue.bark); shape(box(40, 30, 17, 19, 3), Hue.brass); paint(box(45, 35, 7, 9, 1), Hue.bark); dot(70, 28, 1.6); dot(24, 54, 1.6)
        case 3: shape(box(20, 44, 60, 40, 4), Hue.rose) { for x in stride(from: CGFloat(20), to: 82, by: 12) { paint(box(x, 40, 5, 48, 0), Hue.cream) } }; shape(oval(50, 44, 34, 11), Hue.cream, shade: 0.08); shape(oval(50, 39, 34, 11), Hue.rose, shade: 0.06); tube([(36, 38), (50, 32), (64, 38)], 4, Hue.terracotta, line: 0.7)
        case 4: trunk(Hue.bark, open: false, stickers: false, trim: Hue.walnut)
        case 5: trunk(Hue.sea, open: false, stickers: true, trim: Hue.sand)
        case 6: trunk(Hue.terracotta, open: true, stickers: false, trim: Hue.sand)
        case 7: trunk(Hue.teal, open: true, stickers: true, trim: Hue.brass)
        default: trunk(Hue.plum, open: true, stickers: true, trim: Hue.brass); star(50, 7, 7, Hue.sunshine); glow(50, 34, 36, Hue.sunshine, 0.45)
        }
    }

    func funProducer(_ tier: Int) {
        func stripes(_ p: CGPath, _ a: Tone, _ b: Tone, _ step: CGFloat = 12) { let r = p.boundingBoxOfPath; shape(p, a) { for x in stride(from: r.minX, to: r.maxX, by: step) { paint(box(x, r.minY, step / 2, r.height, 0), b) } } }
        func streamers(_ y: CGFloat) { for (i, t) in [Hue.terracotta, Hue.teal, Hue.honey, Hue.lilac].enumerated() { let x = 24 + CGFloat(i) * 17; line([(x, y), (x - 6, y - 14), (x + 5, y - 24), (x - 2, y - 36)], 1.7, t) }; star(36, y - 30, 5, Hue.sunshine); dot(62, y - 36, 2.6, Hue.rose); dot(80, y - 20, 2.2, Hue.teal) }
        switch tier {
        case 1: outline(blob([(26, 76), (40, 50), (30, 32), (56, 24), (62, 48), (44, 60), (64, 78), (82, 62)], closed: false), 3.4, Hue.rose); outline(blob([(26, 79), (41, 51), (31, 34), (56, 27), (59, 47), (41, 60), (64, 82), (84, 63)], closed: false), 0.6)
        case 2: shape(blob([(28, 42), (72, 42), (76, 84), (24, 84)], tension: 0.25), Hue.cream); shape(box(26, 30, 48, 13, 4), Hue.terracotta); line([(58, 30), (68, 8)], 2, Hue.wood); shape(blob([(34, 43), (42, 43), (41, 60), (37, 63), (34, 58)]), Hue.white, shade: 0, line: 0.6); star(52, 64, 9, Hue.honey)
        case 3: shape(blob([(20, 46), (80, 46), (78, 84), (22, 84)], tension: 0.12), Hue.lilac); shape(oval(50, 46, 30, 8), Hue.plum, shade: 0); for (x, t) in [(34, Hue.terracotta), (46, Hue.teal), (58, Hue.honey), (68, Hue.rose)] as [(CGFloat, Tone)] { shape(box(x - 3, 20 + CGFloat(Int(x) % 3) * 4, 6, 28, 2), t, line: 0.7) }; for (x, y) in [(34, 64), (52, 70), (66, 62)] as [(CGFloat, CGFloat)] { star(x, y, 4.5, Hue.sunshine, line: 0.5) }
        case 4: streamers(50); shape(box(16, 50, 68, 40, 3), Hue.honey); shape(box(12, 44, 76, 12, 3), Hue.honey.light); paint(box(46, 50, 8, 40, 0), Hue.terracotta)
        case 5: streamers(50); stripes(box(16, 50, 68, 40, 3), Hue.terracotta, Hue.cream); shape(box(12, 44, 76, 12, 3), Hue.teal); star(50, 72, 9, Hue.sunshine)
        case 6: streamers(46); stripes(box(8, 46, 84, 44, 5), Hue.teal, Hue.cream, 16); shape(box(5, 42, 90, 11, 4), Hue.terracotta); shape(box(43, 46, 14, 14, 3), Hue.brass); bunting([(10, 62), (50, 74), (90, 62)], 6, 0.6)
        default:
            let best = tier == 8
            for x in [24, 76] as [CGFloat] { shape(oval(x, 84, 12, 12), Hue.bark); shape(oval(x, 84, 4.5, 4.5), Hue.honey, shade: 0); for k in 0..<4 { let a = CGFloat(k) * .pi / 4; line([(x - cos(a) * 11, 84 - sin(a) * 11), (x + cos(a) * 11, 84 + sin(a) * 11)], 0.7) } }
            stripes(box(8, 42, 84, 34, 4), best ? Hue.plum : Hue.teal, Hue.cream, 14); for x in [14, 86] as [CGFloat] { line([(x, 42), (x, 18)], 1.8, Hue.bark) }
            for i in 0..<6 { let x = 5 + CGFloat(i) * 15; shape(blob([(x, 8), (x + 15, 8), (x + 15, 20), (x + 7.5, 27), (x, 20)], tension: 0.4), i.isMultiple(of: 2) ? Hue.terracotta : Hue.honey, shade: 0.08) }
            present(34, 43, 17, 14, Hue.rose, Hue.cream); present(60, 43, 20, 17, Hue.honey, Hue.terracotta)
            if best { for (x, t) in [(14, Hue.terracotta), (88, Hue.teal)] as [(CGFloat, Tone)] { line([(x, 18), (x, 8)], 0.7); shape(oval(x, 1, 8, 9), t) }; star(50, 60, 9, Hue.sunshine); fairyLights([(8, 44), (50, 52), (92, 44)], 0.6) }
        }
    }
}
