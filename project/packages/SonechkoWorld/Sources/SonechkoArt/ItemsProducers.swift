import CoreGraphics
import Foundation
import HearthInk

/// Tiers 1 to 3 are parts. Tiers 4 to 8 work, and each has one clear part more than the last.
extension Pen {
    func producer(_ chain: String, _ tier: Int) {
        func draw() {
            switch chain {
            case "sew": sewing(tier)
            case "bench": bench(tier)
            case "pot": waxPot(tier)
            case "hutch": hutch(tier)
            case "oven": oven(tier)
            case "can": wateringCan(tier)
            case "trunk": trunk(tier)
            default: partyBox(tier)
            }
        }
        // Working ones leave the rim of their mat in sight.
        if tier < 4 { draw() } else { moved(8, 9, scale: 0.84, draw) }
    }

    private func knob(_ x: CGFloat, _ y: CGFloat) { shape(oval(x, y, 2.6, 2.6), Hue.brass, shade: 0, line: 0.6) }

    private func wicker(_ p: CGPath, fresh: Bool = false) {
        let b = p.boundingBoxOfPath
        shape(p, fresh ? 0xDDD6A4 : Hue.straw, shade: 0.15) {
            for r in 0..<6 { for c in 0..<12 where (r + c).isMultiple(of: 2) { paint(box(b.minX + CGFloat(c) * 7.6, b.minY + CGFloat(r) * 7.6, 7, 6.6, 2), fresh ? 0x9FA368 : Hue.bark.alpha(0.33)) } }
        }
    }

    /// An awning of `n` scallops, from `x` to `x + w`.
    private func awning(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ n: Int, _ a: Tone, _ b: Tone = Hue.white) {
        let k = w / CGFloat(n)
        for i in 0..<n { let l = x + CGFloat(i) * k; shape(blob([(l, y), (l + k, y), (l + k, y + 13), (l + k / 2, y + 20), (l, y + 13)], tension: 0.4), i.isMultiple(of: 2) ? a : b, shade: 0.08) }
    }

    // MARK: Sewing: cloth and wool

    private func sewing(_ tier: Int) {
        let rose = PaintBox.cloth, sea = PaintBox.wool
        func basket(_ fill: () -> Void) {
            tube([(17, 50), (26, 20), (50, 8), (74, 20), (83, 50)], 6, PaintBox.wood.pale)
            fill()
            wicker(blob([(10, 50), (50, 54), (90, 50), (84, 74), (76, 91), (50, 94), (24, 91), (16, 74)], tension: 0.6))
        }
        func spool(_ x: CGFloat, _ y: CGFloat, _ t: Tone) {
            shape(box(x - 5, y - 7, 10, 12, 2), t, shade: 0.2, line: 0.8)
            for d in [-10, 4] as [CGFloat] { shape(box(x - 6.5, y + d, 13, 4, 2), Hue.cream, shade: 0, line: 0.8) }
        }
        switch tier {
        case 1:
            for (a, b) in [((46, 94), (22, 34)), ((54, 94), (84, 40))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { shape(blob([a, (b.0 * 0.55 + a.0 * 0.45 - 4, 62), b, (b.0 * 0.5 + a.0 * 0.5 + 5, 64)], tension: 0.5), PaintBox.green.pale, shade: 0, line: 0.8) }
            for (x, y, a) in [(36, 35, -9), (52, 25, 2), (67, 37, 12)] as [(CGFloat, CGFloat, CGFloat)] {
                line([(50, 94), (50 + (x - 50) * 0.6, 60), (x, y)], 2, Hue.straw.deep)
                rotated(a, x, y) { line([(x, y - 14), (x, y - 22)], 1.2); tube([(x, y - 10), (x, y + 12)], 9, PaintBox.wood.main, line: 0.9) }
            }
        case 2:
            for i in 0..<7 { let d = CGFloat(i - 3); tube([(50 + d * 6.5, 92), (50 + d * 3.6, 54), (50 + d * 10, 14 + abs(d) * 3)], 6, i.isMultiple(of: 2) ? Hue.straw : PaintBox.green.pale, line: 0.8) }
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 54), (50 + s * 20, 44), (50 + s * 20, 64)], tension: 0.8), rose.deep, shade: 0.1) }
            shape(box(35, 49, 30, 10, 4), rose.deep)
        case 3:
            tube([(17, 52), (26, 20), (50, 8), (74, 20), (83, 52)], 6, 0xC6BE86)
            shape(oval(50, 52, 40, 9), 0x8C8355, shade: 0)
            wicker(blob([(10, 52), (50, 61), (90, 52), (84, 74), (76, 91), (50, 94), (24, 91), (16, 74)], tension: 0.6), fresh: true)
        case 4:
            basket {
                cloth(oval(32, 42, 18, 15), Fabric(rose.main, .flowers), scale: 0.9)
                cloth(oval(66, 41, 19, 15), Fabric(Hue.white, .gingham, accent: rose.deep), scale: 0.9)
            }
            tube([(10, 50), (50, 54), (90, 50)], 6, PaintBox.wood.pale)
        case 5:
            basket {
                cloth(oval(30, 40, 18, 15), Fabric(rose.main, .flowers), scale: 0.9)
                line([(76, 12), (56, 46)], 2.4, Hue.straw.deep); line([(50, 8), (66, 46)], 2.4, Hue.straw.deep)
                yarnBall(62, 34, 19, sea.main)
            }
            cloth(blob([(6, 48), (50, 52), (94, 48), (92, 62), (80, 59), (70, 69), (58, 61), (46, 70), (34, 61), (22, 68), (9, 60)]), Fabric(rose.main, .dots), scale: 0.8)
        case 6:
            for s in [-1, 1] as [CGFloat] {
                line([(50 + s * 16, 58), (50 + s * 34, 36)], 1.8, Hue.brass.deep)
                for (i, t) in [rose.deep, Hue.brass].enumerated() { spool(50 + s * (24 + CGFloat(i) * 14), 25, t) }
                wood(box(s < 0 ? 4 : 56, 30, 40, 15, 3), PaintBox.wood.pale, grain: 1)
            }
            yarnBall(50, 42, 16, sea.main)
            wood(box(12, 54, 76, 38, 5), PaintBox.wood.pale, grain: 0)
            paint(box(13, 66, 74, 14, 0), rose.main); for y in [66, 80] as [CGFloat] { line([(13, y), (87, y)], 0.7) }
            shape(box(43, 60, 14, 14, 3), Hue.brass)
        case 7:
            for (i, t) in [rose.deep, sea.main, Hue.brass, sea.pale].enumerated() { spool(25 + CGFloat(i) * 16.5, 15, t) }
            for x in [20, 72] as [CGFloat] { shape(box(x, 88, 8, 7, 2), PaintBox.wood.main, shade: 0) }
            shape(box(12, 20, 76, 70, 4), rose.main)
            for r in 0..<3 { shape(box(19, 27 + CGFloat(r) * 20, 62, 16, 3), Hue.cream, shade: 0.1); knob(50, 35 + CGFloat(r) * 20) }
            cloth(blob([(60, 45), (80, 45), (86, 70), (74, 66), (64, 73)]), Fabric(sea.main, .dots), scale: 0.8)
            rotated(5, 30, 56) {
                shape(box(26, 54, 9, 30, 1), Hue.sunshine, shade: 0, line: 0.8)
                for y in stride(from: CGFloat(59), to: 84, by: 5) { line([(26.5, y), (30.5, y)], 0.6) }
            }
        default:
            wood(box(4, 74, 92, 18, 4), PaintBox.wood.main); shape(box(14, 79, 24, 9, 2), Hue.straw, shade: 0, line: 0.8); knob(26, 83.5)
            shape(blob([(14, 74), (14, 32), (24, 22), (72, 20), (82, 28), (82, 50), (70, 50), (68, 40), (38, 40), (36, 74)], tension: 0.35), sea.main)
            shape(oval(87, 34, 8, 13), Hue.brass); shape(oval(87, 34, 3, 5), Hue.cream, shade: 0, line: 0.6)
            line([(76, 50), (76, 70)], 1.4, Hue.slate); shape(box(70, 46, 12, 8, 2), Hue.brass)
            cloth(blob([(38, 70), (74, 66), (97, 70), (99, 84), (72, 78), (44, 80)]), Fabric(rose.main, .flowers), scale: 0.9)
            for (x, t) in [(25, rose.main), (44, Hue.brass), (60, rose.main)] as [(CGFloat, Tone)] { flower(x, 30, 5.5, t, petals: 5, heart: Hue.white) }
            spool(40, 12, rose.deep)
        }
    }

    // MARK: Workbench: wood and toys

    private func bench(_ tier: Int) {
        let oak = PaintBox.wood, red = PaintBox.toy
        func tool(_ x: CGFloat, _ y: CGFloat, _ kind: Int) {
            switch kind {
            case 0: line([(x, y + 24), (x, y)], 2.4, oak.pale); shape(box(x - 9, y - 7, 18, 9, 2), Hue.slate, line: 0.8)
            case 1: shape(poly([(x - 4, y - 6), (x + 6, y - 6), (x + 3, y + 24), (x - 5, y + 14)]), Hue.silver, shade: 0, line: 0.8); shape(box(x - 6, y - 16, 13, 11, 3), red.main, line: 0.8)
            default: line([(x, y + 24), (x, y + 6)], 1.6, Hue.slate); shape(box(x - 4, y - 10, 8, 18, 3), Hue.brass, line: 0.8)
            }
        }
        func table(_ top: CGFloat, drawers: Int = 0) {
            for x in [13, 76] as [CGFloat] { wood(box(x, top + 8, 11, 84 - top, 1), oak.deep, grain: 0) }
            line([(24, 80), (77, 80)], 2, oak.deep)
            for i in 0..<drawers { shape(box(27 + CGFloat(i) * 24, top + 11, 22, 14, 2), Hue.straw, shade: 0.1, line: 0.8); knob(38 + CGFloat(i) * 24, top + 18) }
            wood(box(4, top, 92, 12, 3), oak.main, grain: 1)
        }
        /// The rocking horse in the making, its rockers on the table at `y`.
        func horse(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) { moved(x - 50 * k, y - 91 * k, scale: k) { toyItem(7) } }
        switch tier {
        case 1:
            for (x, y, a) in [(34, 54, -12), (62, 62, 52)] as [(CGFloat, CGFloat, CGFloat)] {
                rotated(a, x, y) {
                    shape(poly([(x - 8, y - 38), (x + 8, y - 38), (x + 13, y - 30), (x + 13, y + 26), (x + 8, y + 34), (x - 8, y + 34), (x - 13, y + 26), (x - 13, y - 30)]), oak.pale) {
                        for d in [-8, -2.5, 3, 8.5] as [CGFloat] { line([(x + d, y - 28), (x + d, y + 24)], 1.5, oak.deep) }
                        paint(box(x - 14, y - 40, 28, 10, 0), Hue.straw); paint(box(x - 14, y + 26, 28, 10, 0), Hue.straw)
                        for e in [-30, 26] as [CGFloat] { line([(x - 14, y + e), (x + 14, y + e)], 0.7) }
                    }
                }
            }
        case 2:
            rotated(-34, 50, 50) {
                tube([(50, 44), (50, 96)], 8, oak.pale)
                wood(box(20, 12, 60, 33, 7), oak.main, grain: 1)
                for x in [21, 70] as [CGFloat] { shape(box(x, 12, 9, 33, 4), red.main, shade: 0.1) }
            }
        case 3:
            for s in [-1, 1] as [CGFloat] { for d in [0, 1] as [CGFloat] { tube([(50 + s * 24, 48), (50 + s * (30 + d * 12), 92)], 6.5, d == 0 ? oak.deep : oak.main) } }
            line([(24, 74), (76, 74)], 1.8, oak.deep)
            wood(box(7, 38, 86, 14, 3), oak.pale, grain: 1)
        case 4:
            tool(28, 30, 0); wood(box(46, 45, 40, 10, 2), Hue.straw, grain: 1)
            table(54)
        case 5:
            tool(22, 31, 0); tool(40, 32, 1)
            shape(box(64, 36, 22, 19, 3), Hue.slate); shape(box(60, 30, 30, 8, 3), Hue.slate.light); line([(92, 46), (56, 46)], 2, Hue.iron)
            table(54, drawers: 2)
        case 6:
            shape(box(6, 3, 88, 48, 3), Hue.cream); outline(box(10, 7, 80, 40, 2), 0.6, oak.pale)
            tool(20, 20, 0); tool(36, 25, 1); tool(50, 22, 2)
            table(54, drawers: 2); horse(75, 55, 0.38)
        case 7, 8:
            let best = tier == 8
            wood(box(11, 36, 78, 56, 2), Hue.straw, grain: 0); paint(box(17, 40, 66, 32, 2), oak.deep.alpha(0.55))
            tool(27, 50, 0); tool(75, 53, 1)
            shape(poly([(2, 38), (50, 4), (98, 38)]), best ? red.main : oak.pale) {
                for r in 0..<4 { let y = 12 + CGFloat(r) * 8; line([(0, y), (100, y)], 0.7, best ? red.deep : oak.deep); for c in 0..<10 { let x = CGFloat(c) * 11 + CGFloat(r % 2) * 5.5; line([(x, y), (x, y + 8)], 0.6, best ? red.deep : oak.deep) } }
            }
            wood(box(3, 68, 94, 11, 2), oak.main, grain: 1)
            for x in [11, 79] as [CGFloat] { wood(box(x, 79, 10, 14, 1), oak.deep, grain: 0) }
            horse(51, 69, 0.32)
            if best {
                line([(50, 5), (50, -8)], 1.6); shape(poly([(50, -8), (70, -3), (50, 3)]), Hue.brass, shade: 0.06, line: 0.9)
                shape(oval(50, 25, 8.5, 8.5), Hue.cream, shade: 0); star(50, 25.5, 6, Hue.brass)
                for i in 0..<7 { shape(oval(9.5 + CGFloat(i) * 13.5, 40, 6.8, 5.5), i.isMultiple(of: 2) ? Hue.white : red.main, shade: 0, line: 0.8) }
            } else { shape(oval(50, 25, 6.5, 6.5), Hue.cream, shade: 0) }
        default: break
        }
    }

    // MARK: Wax pot: light

    private func waxPot(_ tier: Int) {
        let wax = PaintBox.light, copper: Tone = 0xC98A5A
        func pan(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, band: Tone? = nil) {
            glow(x, y + 4, 36 * k, Hue.apricot, 0.6)
            tube([(x + 34 * k, y - 32 * k), (x + 48 * k, y - 40 * k)], 8 * k, t.shade)
            shape(blob([(x - 39 * k, y - 42 * k), (x + 39 * k, y - 42 * k), (x + 36 * k, y - 15 * k), (x + 20 * k, y), (x - 20 * k, y), (x - 36 * k, y - 15 * k)], tension: 0.5), t) { if let band { paint(box(x - 45 * k, y - 24 * k, 90 * k, 8 * k, 0), band) } }
            shape(oval(x, y - 42 * k, 39 * k, 11 * k), t.light, shade: 0); paint(oval(x, y - 41 * k, 33 * k, 8 * k), wax.main)
            shape(blob([(x - 30 * k, y - 38 * k), (x - 18 * k, y - 36 * k), (x - 18 * k, y - 18 * k), (x - 24 * k, y - 10 * k), (x - 30 * k, y - 20 * k)]), wax.main, shade: 0, line: 0.8)
            line([(x + 6 * k, y - 42 * k), (x + 20 * k, y - 76 * k)], 2.6, PaintBox.wood.pale)
            line([(x - 10 * k, y - 58 * k), (x - 14 * k, y - 66 * k), (x - 9 * k, y - 74 * k)], 1, Hue.white)
        }
        func candle(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, _ t: Tone) { shape(box(x - 5, y - h, 10, h, 2), t, line: 0.8); flame(x, y - h - 8, 0.55) }
        func shop(_ t: Tone) {
            shape(box(9, 34, 82, 58, 3), t); shape(box(16, 40, 68, 32, 2), 0xFFE7B0, shade: 0, line: 0.8); glow(50, 56, 40, Hue.sunshine, 0.5)
            candle(27, 72, 14, Hue.white); moved(38, 46, scale: 0.28) { lightItem(6) }; candle(76, 72, 18, wax.main)
            wood(box(5, 70, 90, 10, 2), PaintBox.wood.pale, grain: 0)
            awning(4, 22, 92, 6, wax.deep)
        }
        switch tier {
        case 1:
            for (x, h, d) in [(24, 66, 3), (50, 74, -2), (76, 62, 3)] as [(CGFloat, CGFloat, CGFloat)] {
                tube([(x, 16), (x + d, 16 + h * 0.5), (x, 16 + h)], 4.4, Hue.white, line: 0.8)
                shape(blob([(x - 3, h - 18), (x + 3, h - 18), (x + 6, h + 8), (x + 4, h + 17), (x - 4, h + 17), (x - 6, h + 8)], tension: 0.5), wax.main, shade: 0.1)
            }
            wood(box(6, 10, 88, 10, 4), PaintBox.wood.pale, grain: 1)
            for x in [24, 50, 76] as [CGFloat] { shape(box(x - 4, 8, 8, 14, 3), Hue.white, shade: 0.1, line: 0.8) }
        case 2:
            let cells = [(50, 47)] + (0..<6).map { k -> (CGFloat, CGFloat) in let a = CGFloat(k) * .pi / 3 + .pi / 6; return (50 + cos(a) * 27, 47 + sin(a) * 27) }
            for (i, (x, y)) in (cells as [(CGFloat, CGFloat)]).enumerated() {
                func six(_ r: CGFloat) -> CGPath { poly((0..<6).map { k in let a = CGFloat(k) * .pi / 3; return (x + cos(a) * r, y + sin(a) * r) }) }
                shape(six(16.4), 0xEFC357, shade: 0)
                shape(six(11), [0xB5762B, 0xF8DF96, 0x86521F][i % 3], shade: 0, line: 0.7)
            }
            shape(blob([(46, 87), (52, 87), (54, 93), (49, 97), (45, 93)], tension: 0.7), 0xB5762B, shade: 0, line: 0.8)
        case 3:
            rotated(-16, 70, 44) { shape(oval(70, 44, 27, 22), Hue.silver); shape(oval(70, 44, 20, 16), wax.deep, shade: 0, line: 0.7); outline(poly((0..<6).map { k in let a = CGFloat(k) * .pi / 3; return (70 + cos(a) * 10, 44 + sin(a) * 8.5) }), 1, Hue.white) }
            shape(blob([(8, 64), (74, 64), (72, 90), (10, 90)], tension: 0.12), Hue.silver) { paint(box(0, 72, 100, 9, 0), wax.deep) }
            shape(oval(41, 64, 33, 8), Hue.white, shade: 0); paint(oval(41, 65, 27, 5), Hue.iron)
            shape(blob([(20, 80), (28, 76), (31, 84), (23, 87)]), Hue.silver.shade, shade: 0, line: 0.6)
        case 4: pan(46, 90, 1, Hue.white, band: PaintBox.clay.main)
        case 5: for i in 0..<4 { flame(20 + CGFloat(i) * 18, 88, 0.85) }; pan(46, 80, 0.98, copper)
        case 6:
            wood(box(3, 70, 94, 22, 3), PaintBox.wood.main, grain: 1)
            pan(32, 70, 0.72, copper); candle(70, 70, 24, wax.main); candle(82, 70, 16, Hue.white); candle(92, 70, 28, wax.main)
        case 7: shop(PaintBox.wood.main); moved(37, 0, scale: 0.26) { lightItem(5) }
        default:
            shop(PaintBox.wool.main)
            for s in [-1, 1] as [CGFloat] { moved(50 + s * 38 - 14, -6, scale: 0.28) { lightItem(5) } }
            shape(poly([(28, 22), (50, 2), (72, 22)]), wax.deep); star(50, 15, 6.5, Hue.white)
            for i in 0..<8 { let x = 8 + CGFloat(i) * 12; glow(x, 86, 8, Hue.sunshine, 0.7); shape(oval(x, 86, 3, 4.4), i.isMultiple(of: 2) ? Hue.sunshine : Hue.white, shade: 0, line: 0.7) }
        }
    }

    // MARK: Crockery crate

    private func hutch(_ tier: Int) {
        let blue = PaintBox.clay
        func crate(_ y: CGFloat, _ k: CGFloat = 1) {
            wood(box(50 - 42 * k, y, 84 * k, 93 - y, 2), k < 1 ? Hue.cream : PaintBox.wood.pale, grain: 0)
            for i in 1..<3 { let h = y + (93 - y) * CGFloat(i) / 3; line([(50 - 42 * k, h), (50 + 42 * k, h)], 0.9) }
            shape(box(50 - 12 * k, y + 5, 24 * k, 7, 3), PaintBox.wood.deep, shade: 0, line: 0.6)
        }
        func straw(_ y: CGFloat) { for i in 0..<14 { let x = 13 + CGFloat(i) * 5.7; line([(x, y + 6), (x + sin(CGFloat(i) * 2.1) * 7, y - 9 - CGFloat(i % 3) * 3)], 1.3, i.isMultiple(of: 2) ? Hue.brass : Hue.straw.deep) } }
        func plate(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) { shape(oval(x, y, r, r), t, shade: 0, line: 0.8); outline(oval(x, y, r * 0.6, r * 0.6), 0.6, t == Hue.white ? blue.deep : Hue.white) }
        switch tier {
        case 1:
            for i in 0..<11 { let a = CGFloat(i - 5); line([(50 + a * 2.4, 92), (50 + a * 2.6, 56), (50 + a * 8, 18 + abs(a) * 3)], 2.2, [Hue.brass, Hue.straw, 0xF0DC9C][i % 3]) }
            shape(box(33, 56, 34, 10, 4), blue.main, shade: 0.1)
        case 2:
            shape(blob([(30, 22), (70, 22), (64, 86), (36, 86)], tension: 0.2), 0xCDA47E) { for (x, y) in [(40, 38), (56, 44), (46, 58), (58, 66), (42, 74), (52, 80), (62, 34)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.6, 1.8), PaintBox.wood.main) } }
            shape(oval(50, 22, 20, 7), 0xE6C8A4, shade: 0); for (x, y) in [(44, 21), (56, 24)] as [(CGFloat, CGFloat)] { paint(oval(x, y, 2.4, 1.2), PaintBox.wood.pale) }
        case 3: straw(60); crate(60, 0.94); shape(box(40, 79, 20, 11, 1), Hue.white, shade: 0, line: 0.7); line([(44, 84), (56, 84)], 1.2, blue.deep)
        case 4:
            straw(50); cup(32, 60, 0.62, blue.main, Hue.white); moved(46, 10, scale: 0.5) { clayItem(5) }
            straw(58); crate(56)
        case 5:
            moved(2, 12, scale: 0.52) { clayItem(6) }; moved(50, 2, scale: 0.5) { clayItem(5) }
            crate(52)
            cloth(blob([(3, 50), (50, 54), (97, 50), (95, 74), (80, 69), (66, 82), (51, 71), (36, 82), (21, 70), (5, 75)], tension: 0.5), Fabric(blue.main, .gingham), scale: 0.9)
        case 6:
            wood(box(8, 3, 84, 54, 3), PaintBox.wood.pale, grain: 0); for y in [9, 33] as [CGFloat] { paint(box(14, y, 72, 20, 1), PaintBox.wood.deep) }
            for (i, t) in [blue.main, Hue.white, blue.deep, blue.main].enumerated() { plate(24 + CGFloat(i) * 17.4, 19, 8, t) }
            cup(27, 53, 0.4, blue.main, Hue.white); cup(50, 53, 0.4, Hue.white, blue.main); cup(73, 53, 0.4, blue.deep, Hue.white)
            wood(box(5, 56, 90, 36, 3), PaintBox.wood.pale, grain: 0); for x in [13, 52] as [CGFloat] { wood(box(x, 64, 35, 23, 3), Hue.straw, grain: 1); knob(x == 13 ? 43 : 57, 75) }
        default:
            let best = tier == 8, body = best ? blue.main : Hue.white, door = best ? Hue.white : blue.main
            if best { shape(blob([(8, 12), (14, 4), (34, 3), (50, -8), (66, 3), (86, 4), (92, 12)], tension: 0.5), blue.deep); shape(heart(50, 4, 5), Hue.white, shade: 0, line: 0.7) } else { moved(10, -10, scale: 0.21) { clayItem(5) }; moved(62, -13, scale: 0.24) { clayItem(8) } }
            shape(box(8, 9, 84, 48, 3), body); for y in [14, 35] as [CGFloat] { paint(box(14, y, 72, 18, 1), best ? Hue.cream : blue.pale) }
            for (i, t) in [blue.deep, Hue.white, blue.main, Hue.white].enumerated() { plate(24 + CGFloat(i) * 17.4, 23, 7.6, t) }
            cup(27, 53, 0.38, blue.deep, Hue.white); moved(38, 27, scale: 0.28) { clayItem(6) }; cup(74, 53, 0.38, Hue.white, blue.deep)
            shape(box(5, 59, 90, 33, 3), body); shape(box(2, 55, 96, 8, 3), best ? blue.deep : PaintBox.wood.pale)
            for x in [12, 53] as [CGFloat] { shape(box(x, 67, 35, 21, 3), door, shade: 0.08, line: 0.8); knob(x == 12 ? 42.5 : 57.5, 77); if best { flower(x + 17, 77.5, 6.5, PaintBox.toy.main, petals: 5, heart: Hue.brass) } }
        }
    }

    // MARK: Oven: baking

    private func oven(_ tier: Int) {
        let crust = PaintBox.bake
        func dome(_ t: Tone, bricks: Tone? = nil, _ k: CGFloat = 1, painted: () -> Void = {}) {
            glow(50, 72, 42, Hue.apricot, 0.5)
            let b = blob([(50 - 43 * k, 91), (50 - 44 * k, 52), (50 - 25 * k, 91 - 73 * k), (50 + 25 * k, 91 - 73 * k), (50 + 44 * k, 52), (50 + 43 * k, 91)], tension: 0.45)
            shape(b, t) {
                if let bricks { for r in 0..<8 { let y = 18 + CGFloat(r) * 10; line([(4, y), (96, y)], 0.7, bricks); for c in 0..<8 { let x = 4 + CGFloat(c) * 14 + (r.isMultiple(of: 2) ? 0 : 7); line([(x, y), (x, y + 10)], 0.7, bricks) } } }
                painted()
            }
            shape(blob([(29, 89), (29, 66), (40, 55), (60, 55), (71, 66), (71, 89)], tension: 0.4), Hue.walnut.deep, shade: 0)
            flame(42, 80, 0.95); flame(59, 80, 0.85); flame(50, 75, 1.15)
        }
        func chimney(_ x: CGFloat, _ t: Tone) { shape(box(x, 2, 17, 26, 2), t); shape(box(x - 2, -1, 21, 6, 2), t.light, shade: 0) ; line([(x + 24, 12), (x + 28, 5), (x + 22, 0), (x + 26, -7)], 1.1, Hue.white) }
        func shelf() { wood(box(0, 85, 100, 10, 2), PaintBox.wood.main, grain: 1) }
        switch tier {
        case 1: glow(66, 24, 22, Hue.sunshine, 0.6); rotated(36, 50, 50) { tube([(50, 34), (50, 94)], 7, Hue.straw); flame(50, 10, 1.1); shape(oval(50, 25, 9, 11), PaintBox.berry.main) }
        case 2:
            for (x, y) in [(30, 78), (58, 80), (43, 56)] as [(CGFloat, CGFloat)] {
                shape(box(x - 18, y - 13, 56, 26, 12), Hue.silver) { for (a, b) in [(4, -7), (17, 2), (27, -6), (9, 8), (29, 8)] as [(CGFloat, CGFloat)] { paint(blob([(x + a, y + b), (x + a + 5, y + b - 2.6), (x + a + 11, y + b), (x + a + 5, y + b + 2.6)], tension: 0.7), Hue.iron) } }
                shape(oval(x - 11, y, 11, 13), Hue.straw, shade: 0); for k in [0.65, 0.3] as [CGFloat] { outline(oval(x - 11, y, 11 * k, 13 * k), 0.6, PaintBox.wood.pale) }
            }
            leafAt(70, 46, -40, 16, PaintBox.green.main)
        case 3: for (r, n) in [(0, 4), (1, 3), (2, 2)] { for c in 0..<n { let x = 6 + CGFloat(r) * 11 + CGFloat(c) * 22.5, y = 75 - CGFloat(r) * 17; shape(box(x, y, 21, 15, 2), [0xC27F6A, 0xE6CDB6, 0xD9A591][(r + c) % 3], shade: 0.12) } }
            line([(80, 50), (90, 24)], 2.6, PaintBox.wood.main); shape(poly([(68, 46), (88, 52), (70, 74)]), Hue.slate.light, shade: 0.1)
        case 4: chimney(42, Hue.straw.shade); dome(Hue.straw, 0.92) { for (x, y) in [(24, 40), (72, 34), (80, 62)] as [(CGFloat, CGFloat)] { line([(x, y), (x + 4, y + 5), (x + 2, y + 10)], 0.9, Hue.straw.deep) } }
        case 5: chimney(42, crust.deep); dome(crust.main, bricks: crust.deep, 0.96)
        case 6:
            chimney(60, crust.deep); dome(crust.main, bricks: crust.deep)
            cup(24, 41, 0.36, PaintBox.clay.main, Hue.white); moved(38, 14, scale: 0.28) { clayItem(5) }; moved(62, 16, scale: 0.26) { greenItem(3) }
            wood(box(6, 39, 88, 9, 3), PaintBox.wood.main, grain: 0)
            shelf(); moved(-3, 54, scale: 0.36) { bakeItem(4) }; moved(70, 58, scale: 0.34) { bakeItem(3) }
        default:
            let best = tier == 8
            chimney(62, best ? Hue.cream : crust.deep)
            dome(best ? Hue.white : crust.pale, bricks: best ? nil : crust.main) {
                guard best else { return }
                for s in [-1, 1] as [CGFloat] {
                    line([(50 + s * 5, 34), (50 + s * 22, 40), (50 + s * 34, 60)], 1.4, PaintBox.green.deep)
                    for (a, b, r) in [(20, 38, -20), (29, 50, 30), (33, 62, -10)] as [(CGFloat, CGFloat, CGFloat)] { leafAt(50 + s * a, b, s > 0 ? r : 180 - r, 11, PaintBox.green.main) }
                    flower(50 + s * 24, 41, 7, PaintBox.toy.main, petals: 5, heart: Hue.brass); flower(50 + s * 36, 64, 5.5, PaintBox.clay.deep, petals: 5, heart: Hue.brass)
                }
                flower(50, 33, 10, PaintBox.toy.main, petals: 6, heart: Hue.brass)
            }
            for i in 0..<9 { let a = CGFloat(i) / 8 * .pi; shape(oval(50 - cos(a) * 26, 76 - sin(a) * 26, 6, 5.4), best ? crust.main : Hue.silver, shade: 0.1, line: 0.8) }
            shelf(); moved(-4, 54, scale: 0.36) { bakeItem(4) }; moved(68, 52, scale: 0.38) { bakeItem(best ? 5 : 6) }
        }
    }

    // MARK: Watering can: green things and flowers

    private func wateringCan(_ tier: Int) {
        let green = PaintBox.green, lavender = PaintBox.bloom
        func can(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, painted: Bool) {
            tube([(x - 8 * k, y - 50 * k), (x + 6 * k, y - 73 * k), (x + 34 * k, y - 68 * k), (x + 41 * k, y - 42 * k), (x + 29 * k, y - 20 * k)], 6.4 * k, t.deep, line: 0.9)
            tube([(x - 24 * k, y - 16 * k), (x - 38 * k, y - 36 * k), (x - 46 * k, y - 58 * k)], 9 * k, t); shape(oval(x - 47 * k, y - 62 * k, 12 * k, 7 * k), t.light, shade: 0.1)
            shape(blob([(x - 26 * k, y - 52 * k), (x + 28 * k, y - 52 * k), (x + 32 * k, y), (x - 30 * k, y)], tension: 0.18), t) { if !painted { for d in [-40, -10] as [CGFloat] { line([(x - 40 * k, y + d * k), (x + 40 * k, y + d * k)], 1, t.deep) } } }
            shape(oval(x + k, y - 52 * k, 27 * k, 7 * k), t.deep, shade: 0)
            if painted { for (dx, dy, p) in [(-12, -30, Hue.white), (14, -34, lavender.main), (2, -13, lavender.main), (21, -12, Hue.white)] as [(CGFloat, CGFloat, Tone)] { flower(x + dx * k, y + dy * k, 9 * k, p, petals: 5, heart: Hue.brass) } }
        }
        func pane(_ p: CGPath) { shape(p, Tone(0xD8ECE4, 0.85), shade: 0.06) }
        func bars(_ list: [((CGFloat, CGFloat), (CGFloat, CGFloat))], _ t: Tone) { for (a, b) in list { tube([a, b], 3.6, t, line: 0.75) } }
        func plants() {
            pot(26, 84, 18, 13, 0xD9B08C); shape(wavy(26, 60, 13, 12, 8), green.main, shade: 0.12)
            pot(50, 84, 18, 13, 0xD9B08C); line([(50, 71), (50, 56)], 1.6, green.deep); flower(50, 52, 12, lavender.main, petals: 6, heart: Hue.brass)
            pot(74, 84, 18, 13, 0xD9B08C); for a in [-150, -90, -30] as [CGFloat] { leafAt(74, 71, a, 18, a == -90 ? green.main : green.deep) }
        }
        switch tier {
        case 1:
            for (x, y) in [(32, 80), (50, 86), (68, 80)] as [(CGFloat, CGFloat)] { tube([(x + 2, y - 5), (x - 2, y + 6)], 5, PaintBox.clay.main, line: 0.8) }
            let cloud = [(50, 44, 22), (68, 52, 16), (34, 60, 12), (52, 60, 14), (74, 60, 11)].reduce(oval(30, 54, 16, 16)) { $0.union(oval($1.0, $1.1, $1.2, $1.2)) }
            shape(cloud, Hue.white, shade: 0.1) { paint(blob([(8, 64), (40, 60), (92, 62), (92, 80), (8, 80)]), Hue.silver) }
        case 2:
            shape(blob([(6, 72), (20, 58), (48, 60), (72, 54), (94, 64), (90, 80), (66, 88), (38, 84), (16, 88)]), PaintBox.clay.deep, shade: 0.06) { paint(blob([(18, 70), (40, 66), (70, 64), (84, 70), (60, 78), (32, 76)]), PaintBox.clay.main) }
            outline(oval(52, 71, 16, 5), 1, Hue.white)
            for s in [-1, 1] as [CGFloat] { line([(52 + s * 5, 58), (52 + s * 9, 46), (52 + s * 18, 42)], 2, PaintBox.clay.deep); shape(oval(52 + s * 21, 37, 4, 5), PaintBox.clay.main, shade: 0, line: 0.8) }
            shape(blob([(52, 22), (59, 36), (52, 43), (45, 36)], tension: 0.6), PaintBox.clay.main, shade: 0, line: 0.9)
        case 3:
            tube([(20, 38), (50, 3), (80, 38)], 3, Hue.iron, line: 0.7); tube([(40, 10), (60, 10)], 6, PaintBox.wood.main)
            shape(blob([(16, 38), (84, 38), (74, 92), (26, 92)], tension: 0.15), Hue.silver) { paint(box(0, 56, 100, 14, 0), green.main) }
            for y in [56, 70] as [CGFloat] { line([(19, y), (81, y)], 0.8) }
            shape(oval(50, 38, 34, 9), Hue.silver.shade, shade: 0); paint(oval(50, 40, 28, 6), PaintBox.clay.main)
        case 4: can(54, 92, 1, Hue.silver, painted: false)
        case 5: can(54, 92, 1, green.main, painted: true)
        case 6:
            can(34, 62, 0.66, green.main, painted: true)
            pot(66, 62, 22, 18, 0xD9B08C); for a in [-140, -90, -40] as [CGFloat] { leafAt(66, 45, a, 18, green.deep) }
            pot(87, 62, 18, 14, 0xD9B08C); line([(87, 48), (87, 38)], 1.6, green.deep); flower(87, 34, 10, lavender.main, petals: 6, heart: Hue.brass)
            for x in [10, 80] as [CGFloat] { wood(box(x, 70, 10, 23, 1), PaintBox.wood.deep, grain: 0) }
            wood(box(2, 61, 96, 11, 2), PaintBox.wood.main, grain: 1)
            shape(blob([(34, 92), (36, 78), (62, 78), (64, 92)], tension: 0.3), PaintBox.wood.pale); paint(oval(49, 78, 12, 3), Hue.walnut)
        case 7:
            pane(box(8, 42, 84, 46, 2)); plants()
            bars([((8, 42), (8, 88)), ((36, 42), (36, 88)), ((64, 42), (64, 88)), ((92, 42), (92, 88)), ((8, 42), (92, 42))], PaintBox.wood.pale)
            pane(poly([(8, 42), (18, 20), (98, 14), (92, 42)])); bars([((8, 42), (18, 20)), ((18, 20), (98, 14)), ((98, 14), (92, 42)), ((8, 42), (92, 42))], PaintBox.wood.pale)
            wood(box(3, 84, 94, 10, 2), PaintBox.wood.main, grain: 1)
        default:
            pane(poly([(5, 40), (50, 4), (95, 40)])); pane(box(8, 40, 84, 48, 2)); plants()
            bars([((8, 40), (8, 88)), ((36, 40), (36, 88)), ((64, 40), (64, 88)), ((92, 40), (92, 88)), ((36, 40), (50, 4)), ((64, 40), (50, 4))], Hue.white)
            bars([((3, 41), (50, 4)), ((97, 41), (50, 4)), ((5, 41), (95, 41))], green.deep)
            for (x, y, t) in [(12, 36, lavender.main), (24, 26, lavender.pale), (36, 17, lavender.main), (88, 36, lavender.main), (76, 26, lavender.pale), (64, 17, lavender.main)] as [(CGFloat, CGFloat, Tone)] { flower(x, y, 7, t, petals: 5, heart: Hue.brass) }
            shape(oval(50, 4, 5, 5), Hue.brass); shape(box(3, 84, 94, 10, 2), green.deep)
        }
    }

    // MARK: Trunk: curiosities and paper

    private func trunk(_ tier: Int) {
        let dusk = PaintBox.curio, ink = PaintBox.paper
        func chest(_ t: Tone, trim: Tone, stickers: Bool = false, open: Bool = false, fill: () -> Void = {}) {
            if open {
                wood(blob([(9, 50), (11, 18), (50, 8), (89, 18), (91, 50)], tension: 0.3), t.shade, grain: 0); paint(blob([(16, 50), (18, 24), (50, 16), (82, 24), (84, 50)], tension: 0.3), t.deep)
                fill()
            } else { wood(blob([(7, 54), (9, 28), (50, 18), (91, 28), (93, 54)], tension: 0.35), t, grain: 2) }
            wood(box(6, 51, 88, 42, 4), t, grain: 2)
            for x in [18, 73] as [CGFloat] { shape(box(x, open ? 51 : 24, 9, open ? 42 : 69, 1), trim, shade: 0, line: 0.8) }
            shape(box(41, 47, 18, 19, 3), Hue.brass); dot(50, 56, 2.6); for x in [5, 87] as [CGFloat] { shape(box(x, 86, 8, 8, 2), Hue.brass, shade: 0, line: 0.8) }
            if stickers { shape(oval(36, 78, 9, 7), PaintBox.toy.main, shade: 0, line: 0.7); rotated(-12, 64, 78) { shape(box(57, 72, 14, 11, 1), Hue.white, shade: 0, line: 0.7); line([(59, 80), (63, 75), (67, 80)], 0.9, ink.main) } }
        }
        func books() { for (i, (h, t)) in ([(22, ink.main), (27, Hue.cream), (20, PaintBox.toy.main)] as [(CGFloat, Tone)]).enumerated() { book(62 + CGFloat(i) * 8, 54 - h, 8, h, t) } }
        switch tier {
        case 1:
            rotated(-16, 50, 54) {
                shape(blob([(30, 28), (50, 14), (70, 28), (70, 92), (30, 92)], tension: 0.2), Hue.cream) { paint(box(20, 78, 60, 6, 0), ink.main) }
                shape(oval(50, 30, 5, 5), dusk.main, shade: 0); for (y, w) in [(50, 24), (60, 24), (69, 14)] as [(CGFloat, CGFloat)] { line([(38, y), (38 + w, y)], 1.1, ink.main) }
                line([(50, 28), (42, 12), (58, 2)], 1.6, PaintBox.toy.main)
            }
        case 2:
            let hide: Tone = 0x7D4C33
            tube([(58, 74), (78, 76), (92, 87)], 12, hide)
            handle(48, 46, 36, 27, 14, hide)
            paint(blob([(20, 34), (34, 23), (50, 19), (64, 22), (52, 24), (36, 28)]), hide.light)
            for x in [72, 82] as [CGFloat] { dot(x, 76 + (x - 72) * 0.35, 2, Hue.straw) }
            shape(box(33, 58, 28, 29, 5), Hue.brass); shape(box(40, 65, 14, 15, 2), hide.shade, shade: 0, line: 0.8); tube([(37, 72), (58, 72)], 3.4, Hue.brass.light, line: 0.7)
        case 3:
            shape(blob([(14, 48), (86, 48), (82, 90), (18, 90)], tension: 0.12), Hue.white) { for x in stride(from: CGFloat(14), to: 88, by: 14) { paint(box(x, 40, 7, 60, 0), 0xAFAE76) } }
            shape(oval(50, 47, 42, 12), 0x8F8F5E, shade: 0.08); shape(oval(50, 40, 42, 12), 0xAFAE76, shade: 0.06)
            for s in [-1, 1] as [CGFloat] { shape(blob([(50, 38), (50 + s * 24, 25), (50 + s * 24, 43)], tension: 0.8), dusk.main, shade: 0.1) }; shape(oval(50, 37, 5, 4.5), dusk.main, shade: 0)
        case 4: chest(dusk.main, trim: PaintBox.wood.pale)
        case 5: chest(ink.main, trim: Hue.straw, stickers: true)
        case 6: chest(PaintBox.wood.main, trim: Hue.straw, open: true) { moved(14, 14, scale: 0.4) { curioItem(3) }; books() }
        case 7: chest(dusk.main, trim: Hue.brass, stickers: true, open: true) { moved(10, 10, scale: 0.44) { curioItem(3) }; moved(34, 6, scale: 0.46) { curioItem(6) }; books() }
        default:
            glow(50, 30, 44, Hue.sunshine, 0.6)
            chest(ink.main, trim: Hue.brass, stickers: true, open: true) { glow(50, 36, 40, Hue.sunshine, 0.8); moved(2, -2, scale: 0.5) { curioItem(8) }; moved(40, 10, scale: 0.42) { curioItem(3) }; books() }
            star(50, 4, 9, Hue.brass); for x in [12, 88] as [CGFloat] { star(x, 14, 5.5, Hue.white) }
        }
    }

    // MARK: Party box

    private func partyBox(_ tier: Int) {
        let pink = PaintBox.party
        func striped(_ p: CGPath, _ a: Tone, _ b: Tone, _ step: CGFloat) { let r = p.boundingBoxOfPath; shape(p, a) { for x in stride(from: r.minX, to: r.maxX, by: step) { paint(box(x, r.minY, step / 2, r.height, 0), b) } } }
        func streamers(_ y: CGFloat) {
            for (i, t) in [pink.main, Hue.brass, pink.deep, Hue.white].enumerated() { let x = 22 + CGFloat(i) * 19; line([(x, y), (x - 8, y - 14), (x + 6, y - 24), (x - 3, y - 38)], 2.8, t) }
            star(38, y - 34, 6.5, Hue.brass); for (x, d, t) in [(64, -40, pink.main), (84, -24, Hue.brass), (12, -22, pink.deep)] as [(CGFloat, CGFloat, Tone)] { dot(x, y + d, 2.8, t) }
        }
        func flags(_ y: CGFloat, _ n: Int) { let w = 84 / CGFloat(n); line([(8, y), (50, y + 5), (92, y)], 1); for i in 0..<n { let x = 8 + (CGFloat(i) + 0.5) * w, t = y + sin(CGFloat(i) / CGFloat(n - 1) * .pi) * 4; shape(poly([(x - w * 0.4, t), (x + w * 0.4, t), (x, t + 13)]), i.isMultiple(of: 2) ? Hue.white : Hue.brass, shade: 0, line: 0.8) } }
        func wheel(_ x: CGFloat) { shape(oval(x, 82, 12.5, 12.5), Hue.brass); shape(oval(x, 82, 8.5, 8.5), Hue.cream, shade: 0, line: 0.7); for k in 0..<4 { let a = CGFloat(k) * .pi / 4; line([(x - cos(a) * 8, 82 - sin(a) * 8), (x + cos(a) * 8, 82 + sin(a) * 8)], 0.9) } }
        switch tier {
        case 1:
            for s in [-1, 1] as [CGFloat] {
                let tail = [(50, 50), (50 + s * 14, 64), (50 + s * 12, 80), (50 + s * 24, 90), (50 + s * 36, 82), (50 + s * 31, 71)] as [(CGFloat, CGFloat)]
                tube(tail, 10, s < 0 ? pink.main : pink.deep, line: 0.9)
                shape(blob([(50, 44), (50 + s * 14, 22), (50 + s * 36, 14), (50 + s * 46, 28), (50 + s * 42, 50), (50 + s * 18, 56)], tension: 0.8), pink.main) {
                    for y in [0, 8] as [CGFloat] { line([(50 + s * 10, 30 + y * 1.6), (50 + s * 30, 20 + y * 1.6), (50 + s * 48, 24 + y * 2.4)], 1.5, Hue.white) }
                    paint(blob([(50 + s * 12, 44), (50 + s * 30, 37), (50 + s * 37, 43), (50 + s * 28, 50)], tension: 0.8), pink.deep)
                }
            }
            shape(box(40, 33, 20, 24, 8), pink.main); line([(46, 37), (45, 45), (46, 53)], 0.8, pink.deep)
        case 2:
            line([(60, 30), (74, 4)], 3, PaintBox.wood.pale)
            shape(blob([(26, 42), (74, 42), (78, 91), (22, 91)], tension: 0.25), Hue.white); shape(box(22, 28, 56, 16, 5), Hue.slate)
            shape(blob([(30, 43), (41, 43), (40, 66), (35, 72), (30, 64)]), Hue.cream, shade: 0, line: 0.8)
            shape(heart(56, 67, 12), pink.main, shade: 0, line: 0.8)
        case 3:
            for (x, y, t, a) in [(30, 38, Hue.brass, -12), (46, 35, pink.main, -3), (62, 36, PaintBox.clay.main, 5), (74, 41, PaintBox.green.main, 14)] as [(CGFloat, CGFloat, Tone, CGFloat)] { rotated(a, x, y) { shape(box(x - 5, y - 22, 10, 44, 2), t, line: 0.8); shape(poly([(x - 5, y - 22), (x + 5, y - 22), (x, y - 32)]), Hue.cream, shade: 0, line: 0.8) } }
            shape(blob([(15, 50), (85, 50), (82, 92), (18, 92)], tension: 0.12), Hue.silver) { paint(box(0, 64, 100, 15, 0), pink.main) }
            shape(box(12, 46, 76, 9, 4), Hue.slate); for x in [28, 50, 72] as [CGFloat] { star(x, 71.5, 5.5, Hue.white) }
        case 4: streamers(52); shape(box(14, 54, 72, 38, 3), Hue.straw); shape(box(9, 46, 82, 13, 3), Hue.straw.light); shape(box(44, 46, 12, 46, 0), pink.main, shade: 0, line: 0.7)
        case 5: streamers(52); striped(box(14, 54, 72, 38, 3), Hue.white, pink.main, 14.4); shape(box(9, 46, 82, 13, 3), pink.deep); star(50, 75, 12, Hue.brass)
        case 6: streamers(46); shape(box(5, 50, 90, 43, 5), pink.main); shape(box(2, 42, 96, 13, 4), pink.deep); for x in [17, 75] as [CGFloat] { shape(box(x, 42, 8, 51, 1), Hue.brass, shade: 0, line: 0.8) }; flags(62, 5); shape(box(42, 46, 16, 15, 3), Hue.brass)
        default:
            let best = tier == 8
            wheel(24); wheel(76)
            for x in [13, 87] as [CGFloat] { line([(x, 46), (x, 18)], 2.6, best ? Hue.brass.deep : Hue.straw.deep) }
            present(32, 47, 20, 16, Hue.white, pink.deep); present(64, 47, 24, 20, pink.pale, Hue.brass)
            if best { shape(box(5, 46, 90, 33, 5), pink.deep); for y in [49, 76] as [CGFloat] { line([(5, y), (95, y)], 2.2, Hue.brass) }; star(50, 62.5, 10.5, Hue.brass); for x in [20, 80] as [CGFloat] { star(x, 62.5, 6, Hue.white) } } else { striped(box(5, 46, 90, 33, 5), Hue.white, pink.main, 15) }
            if best {
                for (x, y, t) in [(21, 2, pink.pale), (79, 2, Hue.white), (6, 8, Hue.brass), (94, 8, pink.main)] as [(CGFloat, CGFloat, Tone)] { shape(oval(x, y, 8.5, 10), t) }
                line([(50, 14), (50, -8)], 1.6); shape(poly([(50, -8), (68, -3), (50, 3)]), Hue.brass, shade: 0, line: 0.9)
            }
            awning(3, best ? 14 : 8, 94, 6, pink.main)
        }
    }
}
