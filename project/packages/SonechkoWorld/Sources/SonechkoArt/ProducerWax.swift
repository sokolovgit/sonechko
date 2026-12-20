import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Wax pot: light. Candles over a round pot, and in the end one candle in that pot, big enough to live in

    func waxPot(_ tier: Int, _ rests: Bool) {
        let wax = PaintBox.light, oak = PaintBox.wood, cream: Tone = 0xFFF7E0, copper: Tone = 0xC98A5A, pewter: Tone = 0xB7BDC4, teal = PaintBox.wool
        /// A round pot with two ears, its foot at (x, y).
        func pot(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, band: Tone? = nil, full: Bool = true, dent: Bool = false, spilt: Bool = false) {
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
                    if spilt { melted(-38, -38, 76, top: 0, [16, 27, 12, 22, 34, 15, 25], wax.main); paint(oval(0, -41, 33, 8), wax.main) }
                }
            }
        }
        /// Wax that has run over an edge. Every number is how far down a drip has come.
        func melted(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, top: CGFloat, _ drips: [CGFloat], _ t: Tone) {
            let step = w / CGFloat(drips.count)
            shape(path { p in
                p.move(to: CGPoint(x: x, y: y))
                p.addCurve(to: CGPoint(x: x + w, y: y), control1: CGPoint(x: x + w * 0.04, y: y - top * 1.33), control2: CGPoint(x: x + w * 0.96, y: y - top * 1.33))
                for (i, d) in drips.enumerated().reversed() {
                    let l = x + CGFloat(i) * step
                    p.addCurve(to: CGPoint(x: l, y: y + (i == 0 ? 0 : 3)), control1: CGPoint(x: l + step, y: y + d * 1.33), control2: CGPoint(x: l, y: y + d * 1.33))
                }
                p.closeSubpath()
            }, t, shade: 0.06)
        }
        /// Candles hanging by their wicks from a stick, with their feet still in the wax at `foot`.
        func dipped(_ list: [(CGFloat, CGFloat, CGFloat)], foot: CGFloat, _ w: CGFloat) {
            for (i, (x, from, top)) in list.enumerated() {
                line([(x, from), (x, top + 2)], 1.3)
                shape(blob([(x - w * 0.22, top), (x + w * 0.22, top), (x + w * 0.4, foot - 16), (x + w * 0.5, foot), (x - w * 0.5, foot), (x - w * 0.4, foot - 16)], tension: 0.4), i.isMultiple(of: 2) ? wax.main : cream, shade: 0.14)
                paint(oval(x, foot + 0.6, w * 0.6, 2.2), wax.deep)
            }
        }
        func fire(_ xs: [CGFloat], _ y: CGFloat, _ k: CGFloat) { if !rests { for (i, x) in xs.enumerated() { flame(x, y, k * (i.isMultiple(of: 2) ? 1 : 1.2), halo: 15) } } }
        func steam(_ x: CGFloat, _ y: CGFloat) { if !rests { line([(x, y), (x - 4, y - 7), (x + 2, y - 13), (x - 2, y - 20)], 1.1, Hue.white) } }
        /// The light on the roof. When it rests there's a snuffer over it.
        func beacon(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, halo: CGFloat = 22) {
            line([(x, y), (x, y - 6 * k)], 1.8)
            if rests { shape(poly([(x - 7 * k, y - 2 * k), (x + 7 * k, y - 2 * k), (x, y - 17 * k)]), Hue.brass, shade: 0.14); shape(oval(x, y - 17 * k, 2.2 * k, 2.2 * k), Hue.brass, shade: 0, line: 0.8) } else { flame(x, y - 12 * k, k, halo: halo) }
        }
        func door(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { shape(arch(x - w / 2, y - h, w, h), teal.main, shade: 0.1); window(oval(x, y - h * 0.62, w * 0.17, w * 0.17), dark: rests); dot(x + w * 0.28, y - h * 0.34, 1.4, Hue.brass) }
        func pane(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { window(arch(x, y, w, h), dark: rests); line([(x + w / 2, y), (x + w / 2, y + h)], 0.7); line([(x, y + h * 0.56), (x + w, y + h * 0.56)], 0.7) }
        func moth(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat) { if !rests { rotated(turn, x, y) { for s in [-1, 1] as [CGFloat] { shape(blob([(x, y), (x + s * 8.5, y - 6.5), (x + s * 8.5, y + 3)], tension: 0.7), Hue.white, shade: 0, line: 0.85) } } } }

        switch tier {
        case 1:
            for (x, h, d) in [(24, 64, 3), (50, 74, -2), (76, 60, 3)] as [(CGFloat, CGFloat, CGFloat)] {
                tube([(x, 16), (x + d, 16 + h * 0.5), (x, 16 + h)], 4.4, Hue.white, line: 0.8)
                shape(blob([(x - 4, h - 22), (x + 4, h - 22), (x + 7, h + 6), (x + 5, h + 17), (x - 5, h + 17), (x - 7, h + 6)], tension: 0.5), wax.main, shade: 0.12)
            }
            wood(box(6, 10, 88, 10, 4), oak.pale, grain: 1)
            for x in [24, 50, 76] as [CGFloat] { shape(box(x - 4, 8, 8, 14, 3), Hue.white, shade: 0.1, line: 0.8) }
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
            if !rests {
                dipped([(35, -14, -7), (61, -19, -12)], foot: 29, 14)
                tube([(12, -11), (86, -25)], 5.4, oak.pale)
            }
        case 5:
            tube([(22, 93), (70, 85)], 8, oak.main); tube([(78, 93), (30, 85)], 8, oak.main)
            fire([27, 42, 57, 72], 82, 1)
            for s in [-1, 1] as [CGFloat] { line([(50 + s * 30, 68), (50 + s * 40, 92)], 3.4, Hue.iron) }
            tube([(14, 71), (86, 71)], 4.4, Hue.iron, line: 0.8)
            if !rests { glow(50, 70, 30, Hue.apricot, 0.6) }
            pot(50, 70, 1.1, copper, spilt: true)
            if !rests {
                dipped([(29, -11, -6), (50, -11, -5), (71, -11, -7)], foot: 24, 14.5)
                tube([(8, -11), (92, -11)], 5.4, oak.pale)
            }
        case 6:
            for x in [5, 87] as [CGFloat] { wood(box(x, 6, 8, 87, 1), oak.main, grain: 0) }
            for (x, h, t) in [(22, 36, wax.main), (36, 42, Hue.white), (50, 34, wax.deep), (64, 42, wax.main), (78, 36, Hue.white)] as [(CGFloat, CGFloat, Tone)] { line([(x, 12), (x, 22)], 0.9); shape(blob([(x - 4, 21), (x + 4, 21), (x + 6, 7 + h), (x, 12 + h), (x - 6, 7 + h)], tension: 0.4), t, line: 0.9) }
            shape(box(22, 84, 56, 9, 2), Hue.slate, line: 0.9); fire([36, 50, 64], 82, 0.75)
            pot(50, 80, 0.66, copper, spilt: true); steam(42, 50)
            wood(box(0, 4, 100, 10, 3), oak.main, grain: 1)
        case 7:
            for x in [4, 89] as [CGFloat] { wood(box(x, 14, 7, 79, 1), oak.main, grain: 0) }
            shape(box(10, 18, 80, 48, 0), rests ? Hue.unlit : 0xFFEFC0, shade: 0, line: 0.8)
            if rests { for x in [11, 50] as [CGFloat] { planks(box(x, 20, 39, 44, 1), wax.pale, 3) } } else {
                glow(50, 42, 40, Hue.sunshine, 0.6)
                moved(15, 18, scale: 0.47) { lightItem(6) }; moved(57, 17, scale: 0.34) { lightItem(5) }
            }
            planks(box(3, 66, 94, 27, 2), wax.pale, 6); wood(box(0, 61, 100, 8, 2), oak.pale, grain: 1)
            shape(oval(50, 81, 8.5, 8.5), Hue.white, shade: 0); if rests { line([(50, 85), (50, 79)], 1.2) } else { flame(50, 82, 0.6) }
            if rests { tube([(2, 10), (98, 10)], 11, wax.deep); for x in [16, 50, 84] as [CGFloat] { paint(box(x - 5, 5, 10, 10, 0), Hue.white) } } else { awning(-1, 1, 102, 7, wax.deep, high: 22) }
        case 8:
            beacon(64, 25, 1.15, halo: 20)
            shape(blob([(14, 42), (86, 42), (88, 68), (86, 93), (14, 93), (12, 68)], tension: 0.18), cream) { wash(box(0, 34, 100, 44, 0), wax.main, wax.main.alpha(0)) }
            pane(20, 60, 17, 21); pane(64, 60, 17, 21)
            door(50.5, 93, 20, 35)
            melted(5, 45, 90, top: 23, [14, 24, 10, 18, 12, 15, 9, 28, 15], wax.main)
            paint(blob([(16, 39), (24, 32), (40, 28), (34, 34), (22, 41)], tension: 0.7), wax.pale)
        case 9:
            if !rests { glow(50, 66, 34, Hue.sunshine, 0.9) }
            shape(box(33, 54, 34, 34, 3), cream, shade: 0.1); for x in [37, 58] as [CGFloat] { window(box(x, 64, 5, 9, 2), dark: rests) }
            door(50, 90, 14, 25)
            shape(oval(50, 91, 28, 4.4), Hue.brass, shade: 0.08)
            line([(80, 58), (80, 74)], 0.9, Hue.brass.deep); shape(heart(80, 78, 4.4), PaintBox.toy.main, shade: 0, line: 0.8)
            stainedShade(rests)
        case 10:
            for (x, y, a) in [(9, 30, -20), (93, 14, 24), (95, 46, -12)] as [(CGFloat, CGFloat, CGFloat)] { moth(x, y, a) }
            handle(50, 0, 8, 7, 4, Hue.brass)
            if !rests { glow(50, 44, 50, Hue.sunshine, 0.8) }
            shape(poly([(27, 24), (73, 24), (79, 70), (21, 70)]), rests ? Hue.unlit : 0xFFF0B8, shade: 0) {
                if !rests { glow(50, 46, 32, Hue.sunshine, 0.9) }
                shape(box(40, 58, 20, 20, 3), cream, shade: 0.1); melted(38, 61, 24, top: 3, [6, 9, 5, 8], wax.main)
            }
            beacon(50, 59, 1.7)
            for (a, b) in [((27, 24), (21, 70)), ((73, 24), (79, 70))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { tube([a, b], 4.4, Hue.brass, line: 0.9) }
            shape(blob([(15, 27), (28, 17), (40, 7), (60, 7), (72, 17), (85, 27)], tension: 0.3), Hue.brass, shade: 0.12)
            shape(blob([(16, 93), (19, 70), (81, 70), (84, 93)], tension: 0.12), cream); shape(box(13, 67, 74, 7, 3), Hue.brass, shade: 0.1); shape(box(10, 88, 80, 6, 2), Hue.brass, shade: 0.1)
            for x in [26, 66] as [CGFloat] { window(oval(x + 4, 81, 4.4, 4.4), dark: rests) }
            door(50, 93, 14, 19)
        default:
            beacon(50, 32, 1.45, halo: 15)
            shape(oval(50, 76, 37, 7), copper.light, shade: 0); paint(oval(50, 76.4, 32, 5.2), wax.main)
            shape(blob([(32, 34), (68, 34), (69, 60), (72, 81), (28, 81), (31, 60)], tension: 0.2), cream) { wash(box(20, 28, 60, 30, 0), wax.main, wax.main.alpha(0)) }
            pane(43, 44, 14, 15); melted(36, 60, 28, top: 2, [7, 10, 6, 9], wax.main)
            door(50, 83, 14, 16)
            melted(28, 35, 44, top: 6, [13, 22, 8, 7, 9, 15], wax.main)
            for s in [-1, 1] as [CGFloat] { handle(50 + s * 39, 83, 6, 6.5, 5, copper.shade) }
            shape(blob([(13, 75), (31, 81), (50, 82), (69, 81), (87, 75), (83, 87), (70, 94), (30, 94), (17, 87)], tension: 0.5), copper) { paint(blob([(19, 81), (24, 83), (26, 88), (32, 92), (24, 89)], tension: 0.6), copper.light) }
            for x in [46, 54] as [CGFloat] { line([(x, 80), (x, 95)], 1.7, oak.main) }; for y in [84, 89] as [CGFloat] { line([(46, y), (54, y)], 1.5, oak.main) }
            let cord: [(CGFloat, CGFloat)] = [(70, 40), (81, 54), (89, 76)]; line(cord, 0.8); line(cord.map { (100 - $0.0, $0.1) }, 0.8)
            lights([(77, 48), (83, 58), (87.5, 69), (23, 48), (17, 58), (12.5, 69)], lit: !rests)
        }
    }

    /// A lampshade of coloured glass, wide enough to be a roof.
    private func stainedShade(_ rests: Bool) {
        let wax = PaintBox.light, n = 6
        func at(_ i: CGFloat, _ t: CGFloat) -> (CGFloat, CGFloat) { (50 + (i / CGFloat(n) * 2 - 1) * 46 * sqrt(max(0, 1 - (1 - t) * (1 - t))), 6 + 50 * t) }
        let hem = (0...2 * n).reversed().map { i -> (CGFloat, CGFloat) in (4 + CGFloat(i) * 92 / CGFloat(2 * n), i.isMultiple(of: 2) ? 55 : 63) }
        let dome = blob((0...8).map { at(0, 1 - CGFloat($0) / 8) } + (1...8).map { at(CGFloat(n), CGFloat($0) / 8) } + hem.dropFirst().dropLast(), tension: 0.5)
        func lit(_ t: Tone) -> Tone { rests ? t.mixed(Hue.unlit, 0.6) : t }
        shape(dome, lit(wax.main), shade: 0) {
            let glass = [wax.main, PaintBox.clay.main, wax.main, PaintBox.party.main, wax.main, PaintBox.green.main]
            for i in 0..<n {
                for (a, b, t) in [(0.02, 0.36, wax.pale), (0.36, 0.8, glass[i]), (0.8, 1.3, i.isMultiple(of: 2) ? wax.deep : Hue.white)] as [(CGFloat, CGFloat, Tone)] {
                    let edge = stride(from: CGFloat(0), through: 1, by: 0.25).map { a + (b - a) * $0 }, l = CGFloat(i)
                    shape(poly(edge.map { at(l, min(1, $0)).0 }.enumerated().map { ($1, 6 + 50 * edge[$0]) } + edge.reversed().map { (at(l + 1, min(1, $0)).0, 6 + 50 * $0) }), lit(t), shade: 0, line: 0.85)
                }
            }
            if !rests { glow(50, 46, 40, Hue.white, 0.45) }
        }
        outline(dome)
        shape(oval(50, 6, 7, 3.4), Hue.brass, shade: 0); shape(oval(50, 1, 3.4, 3.6), Hue.brass, shade: 0.1)
    }
}
