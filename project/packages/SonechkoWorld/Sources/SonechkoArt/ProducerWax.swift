import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Wax pot: light. A round pot on a flame, and in the end a lighthouse: a candle standing in the pot

    func waxPot(_ tier: Int, _ rests: Bool) {
        let wax = PaintBox.light, oak = PaintBox.wood, copper: Tone = 0xC98A5A, pewter: Tone = 0xB7BDC4, honey: Tone = 0xEBAE3F, dusk: Tone = 0x5D6C96
        /// A round pot with two ears, its foot at (x, y).
        func pot(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, band: Tone? = nil, full: Bool = true, dent: Bool = false) {
            moved(x, y, scale: k) {
                for s in [-1, 1] as [CGFloat] { handle(s * 40, -29, 7, 8, 5, t.shade) }
                let side = dent ? [(39, -42), (39, -31), (29, -23), (34, -12), (20, 0)] : [(39, -42), (36, -15), (20, 0)] as [(CGFloat, CGFloat)]
                shape(blob([(-39, -42)] + side + [(-20, 0), (-36, -15)], tension: 0.5), t) {
                    if let band { paint(box(-45, -28, 90, 12, 0), band) }
                    paint(blob([(-31, -30), (-27, -30), (-25, -14), (-18, -5), (-28, -12)], tension: 0.6), t.light)
                }
                if rests {
                    shape(blob([(-40, -41), (-30, -52), (0, -57), (30, -52), (40, -41), (0, -37)], tension: 0.6), t.light, shade: 0.1); shape(oval(0, -59, 5, 4.4), Hue.brass)
                } else {
                    shape(oval(0, -42, 39, 11), t.light, shade: 0); paint(oval(0, -41, 33, 8), full ? wax.main : t.deep)
                    if full { shape(blob([(8, -36), (21, -38), (21, -20), (15, -11), (9, -20)]), wax.main, shade: 0, line: 0.8) }
                }
            }
        }
        func dipper(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ lean: CGFloat) {
            moved(x, y, scale: k) {
                rotated(lean, 0, 0) {
                    tube([(0, -66), (0, -20)], 7, oak.pale); shape(oval(0, -68, 5.5, 5.5), oak.pale)
                    for (d, w) in [(-18, 10), (-11, 15), (-3, 17), (5, 15), (12, 10)] as [(CGFloat, CGFloat)] { shape(box(-w, d - 4, w * 2, 8.5, 4), honey, shade: 0.16) }
                }
            }
        }
        func fire(_ xs: [CGFloat], _ y: CGFloat, _ k: CGFloat) { if !rests { for (i, x) in xs.enumerated() { flame(x, y, k * (i.isMultiple(of: 2) ? 1 : 1.2)) } } }
        func steam(_ x: CGFloat, _ y: CGFloat) { if !rests { line([(x, y), (x - 4, y - 7), (x + 2, y - 13), (x - 2, y - 20)], 1.1, Hue.white) } }
        /// Candles drying on their wicks, under a bar at `y`.
        func drying(_ y: CGFloat, _ list: [(CGFloat, CGFloat, Tone)]) {
            for (x, h, t) in list { line([(x, y), (x, y + 10)], 0.9); shape(blob([(x - 4, y + 9), (x + 4, y + 9), (x + 6, y + h - 5), (x, y + h), (x - 6, y + h - 5)], tension: 0.4), t, line: 0.9) }
        }
        func sign(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(oval(x, y, r, r), Hue.cream, shade: 0); if rests { line([(x, y + 4), (x, y - 2)], 1.2) } else { flame(x, y + 1, 0.6) } }
        func house() {
            shape(box(16, 40, 68, 52, 2), dusk, shade: 0.1)
            for x in [20, 70] as [CGFloat] { window(blob([(x, 78), (x, 58), (x + 5, 52), (x + 10, 58), (x + 10, 78)], tension: 0.35), dark: rests); line([(x + 5, 53), (x + 5, 78)], 0.7); line([(x, 66), (x + 10, 66)], 0.7) }
            let door = blob([(33, 92), (33, 62), (41, 51), (59, 51), (67, 62), (67, 92)], tension: 0.4)
            shape(door, rests ? dusk.deep : 0xFFDF95, shade: 0) { if !rests { glow(50, 76, 30, Hue.apricot, 0.8) }; fire([42, 50, 58], 90, 0.62); pot(50, 86, 0.36, copper) }
            shingles(poly([(7, 45), (50, 3), (93, 45)]), copper, 9); tube([(8, 45), (50, 4), (92, 45)], 5, Hue.cream)
            sign(50, 30, 8.5)
        }

        switch tier {
        case 1:
            shape(blob([(8, 89), (22, 84), (46, 85), (54, 90), (36, 95), (14, 94)]), honey, shade: 0.06); paint(oval(24, 88, 7, 1.8), wax.main)
            tube([(28, 72), (28, 88)], 5, honey, line: 0.8)
            dipper(34, 62, 1, 46)
        case 2:
            let cells = [(47, 49)] + (0..<6).map { k -> (CGFloat, CGFloat) in let a = CGFloat(k) * .pi / 3 + .pi / 6; return (47 + cos(a) * 27, 49 + sin(a) * 27) }
            for (i, (x, y)) in (cells as [(CGFloat, CGFloat)]).enumerated() {
                func six(_ r: CGFloat) -> CGPath { poly((0..<6).map { k in let a = CGFloat(k) * .pi / 3; return (x + cos(a) * r, y + sin(a) * r) }) }
                shape(six(16.4), 0xEFC357, shade: 0)
                shape(six(11), [0xB5762B, 0xF8DF96, 0x86521F][i % 3], shade: 0, line: 0.7)
            }
            shape(blob([(43, 89), (49, 89), (51, 95), (46, 99), (42, 95)], tension: 0.7), 0xB5762B, shade: 0, line: 0.8)
            for (x, a) in [(74, -24), (84, 18)] as [(CGFloat, CGFloat)] { rotated(a, x, 14) { shape(oval(x, 13, 5, 9), Hue.white, shade: 0, line: 0.8) } }
            rotated(-14, 79, 26) { shape(oval(79, 26, 13, 9.5), Hue.sunshine) { for x in [78, 86] as [CGFloat] { paint(box(x, 14, 4.5, 24, 0), Hue.walnut) } } }
            dot(70.5, 26, 1.7); line([(69, 20), (65, 14)], 0.8)
        case 3: rotated(-9, 50, 60) { pot(50, 90, 0.95, pewter, band: wax.deep, full: false, dent: true); line([(71, 71), (77, 67), (74, 61)], 0.8) }
        case 4:
            for x in [24, 76] as [CGFloat] { line([(x, 72), (x + (x < 50 ? -7 : 7), 92)], 3.2, Hue.iron) }
            shape(box(37, 86, 26, 7, 2), Hue.white, line: 0.9); fire([50], 80, 0.95)
            tube([(17, 70), (83, 70)], 4, Hue.iron, line: 0.8)
            pot(50, 69, 0.96, pewter, band: wax.deep, dent: true)
            if !rests { dipper(60, 30, 0.6, 22); steam(34, 18) }
        case 5:
            tube([(22, 93), (70, 85)], 8, oak.main); tube([(78, 93), (30, 85)], 8, oak.main)
            fire([27, 42, 57, 72], 82, 1)
            for s in [-1, 1] as [CGFloat] { line([(50 + s * 30, 68), (50 + s * 40, 92)], 3.4, Hue.iron) }
            tube([(14, 71), (86, 71)], 4.4, Hue.iron, line: 0.8)
            if !rests { glow(50, 70, 46, Hue.apricot, 0.5) }
            pot(50, 70, 1.1, copper)
            if !rests { dipper(64, 26, 0.64, 24); steam(32, 14); steam(42, 12) }
        case 6, 7:
            let stall = tier == 7
            for x in [5, 87] as [CGFloat] { wood(box(x, 6, 8, 87, 1), oak.main, grain: 0) }
            drying(stall ? 18 : 12, [(22, 36, wax.main), (36, 42, Hue.white), (50, stall ? 26 : 34, wax.deep), (64, 42, wax.main), (78, 36, Hue.white)])
            if stall {
                if !rests { glow(50, 50, 40, Hue.sunshine, 0.5) }
                pot(34, 66, 0.5, copper)
                moved(54, 36, scale: 0.32) { lightItem(6) }
                planks(box(4, 65, 92, 28, 2), oak.main, 6); wood(box(0, 61, 100, 8, 2), oak.pale, grain: 1)
                sign(50, 81, 8)
                if rests { tube([(2, 10), (98, 10)], 11, wax.deep); for x in [16, 50, 84] as [CGFloat] { paint(box(x - 5, 5, 10, 10, 0), Hue.white) } } else { awning(-1, 1, 102, 7, wax.deep, high: 22) }
            } else {
                shape(box(22, 84, 56, 9, 2), Hue.slate, line: 0.9); fire([36, 50, 64], 82, 0.75)
                pot(50, 80, 0.66, copper); steam(42, 50)
                wood(box(0, 4, 100, 10, 3), oak.main, grain: 1)
            }
        case 8: house()
        case 9, 10:
            let down: CGFloat = tier == 10 ? 27 : 13
            if tier == 10 {
                if !rests { glow(61, 18, 42, Hue.sunshine, 0.95) }
                shape(poly([(45, 36), (48, 12), (74, 12), (77, 36)]), rests ? Hue.unlit : 0xFFE38A, shade: 0.06); for x in [56, 66] as [CGFloat] { line([(x, 12), (x - (61 - x) * 0.2, 36)], 0.9) }; if !rests { flame(61, 24, 1.1) }
                shape(blob([(41, 13), (49, 3), (61, -2), (73, 3), (81, 13)], tension: 0.5), copper, shade: 0.12); shape(oval(61, -3, 3.4, 3.4), Hue.brass, shade: 0, line: 0.8)
                if !rests { for (x, y, a) in [(30, 17, -20), (92, 8, 24), (91, 32, -12)] as [(CGFloat, CGFloat, CGFloat)] { rotated(a, x, y) { for s in [-1, 1] as [CGFloat] { shape(blob([(x, y), (x + s * 8, y - 6), (x + s * 8, y + 3)], tension: 0.7), Hue.white, shade: 0, line: 0.8) } } } }
            }
            shape(box(3, 66, 36, 26, 2), dusk, shade: 0.1); window(blob([(13, 90), (13, 78), (21, 71), (29, 78), (29, 90)], tension: 0.4), dark: rests)
            if !rests { glow(20, 54, 34, Hue.sunshine, 0.7) }
            let shade = blob([(-3, 68), (2, 50), (12, 38), (28, 38), (38, 50), (43, 68), (36, 72), (28, 68), (20, 72), (12, 68), (4, 72)], tension: 0.5)
            let glass: [Tone] = [PaintBox.clay.main, PaintBox.party.main, wax.deep, PaintBox.green.main, PaintBox.bloom.main]
            shape(shade, Hue.white, shade: 0) {
                for (i, t) in glass.enumerated() {
                    let l = CGFloat(i) * 9.4 - 4, top = 13 + CGFloat(i) * 2.8
                    for (a, b, pale) in [(34, 55, true), (55, 74, false)] as [(CGFloat, CGFloat, Bool)] {
                        func at(_ x: CGFloat, _ up: CGFloat, _ y: CGFloat) -> (CGFloat, CGFloat) { (up + (x - up) * (y - 36) / 34, y) }
                        let pane = poly([at(l, top, a), at(l + 9.4, top + 2.8, a), at(l + 9.4, top + 2.8, b), at(l, top, b)])
                        let c = pale ? glass[(i + 2) % 5].light : t
                        paint(pane, rests ? c.mixed(Hue.unlit, 0.6) : c); outline(pane, 0.7)
                    }
                }
            }
            outline(shade); shape(oval(20, 37, 4, 3), Hue.brass, shade: 0, line: 0.8)
            moved(26, down, scale: 0.94 * (92 - down) / 92) { house() }
        default:
            if !rests {
                clipped(oval(50, 48, 50, 52)) { for s in [-1, 1] as [CGFloat] { paint(poly([(50, 14), (50 + s * 60, -8), (50 + s * 60, 30)]), Tone(0xFFE38A, 0.7)) } }
                glow(50, 14, 32, Hue.sunshine, 0.9)
            }
            shape(oval(50, 70, 35, 7.5), copper.light, shade: 0); paint(oval(50, 70.5, 30, 5.4), wax.main)
            let tower = poly([(34, 74), (39, 26), (61, 26), (66, 74), (50, 76)])
            shape(tower, Hue.white) { for (y, t) in [(38, wax.main), (52, wax.deep), (66, wax.main)] as [(CGFloat, Tone)] { paint(poly([(20, y + 5), (80, y - 5), (80, y + 3), (20, y + 13)]), t) } }
            window(oval(50, 46, 3.8, 3.8), dark: rests)
            shape(blob([(43, 73), (43, 63), (50, 57), (57, 63), (57, 73)], tension: 0.45), PaintBox.wool.main); dot(54, 66, 1.5, Hue.brass)
            shape(blob([(33, 23), (67, 23), (68, 29), (65, 41), (61, 32), (56, 31), (52, 38), (47, 32), (41, 32), (38, 45), (34, 39), (32, 29)], tension: 0.6), wax.main, shade: 0.06)
            shape(box(38, 5, 24, 18, 1), rests ? Hue.unlit : 0xFFE38A, shade: 0); if !rests { flame(50, 15, 0.85) }; for x in [43, 57] as [CGFloat] { line([(x, 5), (x, 23)], 0.8) }
            shape(blob([(33, 7), (41, -1), (50, -5), (59, -1), (67, 7)], tension: 0.5), copper, shade: 0.12)
            for s in [-1, 1] as [CGFloat] { handle(50 + s * 36, 80, 6, 7, 5, copper.shade) }
            shape(blob([(15, 70), (32, 76), (50, 77.5), (68, 76), (85, 70), (81, 85), (68, 96), (32, 96), (19, 85)], tension: 0.5), copper) { paint(blob([(21, 77), (25, 79), (27, 86), (33, 93), (25, 88)], tension: 0.6), copper.light) }
            stream(87)
            shape(poly([(6, 85), (26, 85), (22, 92), (10, 92)]), Hue.white, shade: 0.1, line: 0.9); shape(poly([(16, 84), (16, 73), (24, 84)]), Hue.white, shade: 0, line: 0.9)
        }
    }
}
