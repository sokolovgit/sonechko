import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    /// Copper, so that it can't be taken for a sun or a star.
    func coin(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        shape(oval(x, y, r, r), PaintBox.copper.deep, shade: 0.1)
        shape(oval(x, y, r * 0.78, r * 0.78), PaintBox.copper.main, shade: 0, line: 0.5) {
            paint(blob([(x - r * 0.62, y + r * 0.1), (x - r * 0.4, y - r * 0.5), (x + r * 0.1, y - r * 0.68), (x - r * 0.2, y - r * 0.36), (x - r * 0.42, y)], tension: 0.8), PaintBox.copper.pale)
        }
        shape(heart(x, y + r * 0.04, r * 0.42), 0x9A5230, shade: 0, line: 0)
    }

    /// Experience: cream-white with a blue edge.
    func medal(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        star(x, y, r, Hue.starlight, line: 1)
        star(x, y + r * 0.02, r * 0.74, Hue.white, line: 0)
    }

    func sun(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, face: Bool = true) {
        glow(x, y, r * 2.2, Hue.sunshine, 0.6)
        for k in 0..<10 { let a = CGFloat(k) / 10 * 2 * .pi; shape(blob([(x + cos(a - 0.17) * r * 1.12, y + sin(a - 0.17) * r * 1.12), (x + cos(a) * r * 1.55, y + sin(a) * r * 1.55), (x + cos(a + 0.17) * r * 1.12, y + sin(a + 0.17) * r * 1.12)], tension: 0.4), Hue.honey, shade: 0, line: 0.7) }
        shape(oval(x, y, r, r), Hue.sunshine, shade: 0.1)
        if face { for s in [-1, 1] as [CGFloat] { line([(x + s * r * 0.5, y), (x + s * r * 0.34, y - r * 0.12), (x + s * r * 0.18, y)], 0.9); paint(oval(x + s * r * 0.56, y + r * 0.25, r * 0.16, r * 0.1), Hue.terracotta.alpha(0.5)) }; line([(x - r * 0.2, y + r * 0.26), (x, y + r * 0.38), (x + r * 0.2, y + r * 0.26)], 0.9) }
    }

    func dew(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(blob([(x, y - r * 1.35), (x + r * 0.72, y - r * 0.2), (x + r * 0.7, y + r * 0.55), (x, y + r), (x - r * 0.7, y + r * 0.55), (x - r * 0.72, y - r * 0.2)], tension: 0.7), 0x9AD4DE, shade: 0.14); paint(oval(x - r * 0.28, y + r * 0.05, r * 0.14, r * 0.3), Hue.white.alpha(0.95)); dot(x + r * 0.3, y + r * 0.5, r * 0.09, Hue.white) }

    /// White paper with an airmail edge. Brown paper would look like a crate or a loaf at this size.
    func parcel(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ ribbon: Tone) {
        let side = box(x - w / 2, y - h, w, h, 3), edge: CGFloat = 6.5
        shape(side, Hue.white) {
            clipped(side.subtracting(box(x - w / 2 + edge, y - h + edge, w - edge * 2, h - edge * 2, 0))) {
                for (i, d) in stride(from: -h, to: w + h, by: 9.5).enumerated() { let a = x - w / 2 + d; paint(poly([(a, y), (a + 5.4, y), (a + 5.4 + h * 0.6, y - h), (a + h * 0.6, y - h)]), i.isMultiple(of: 2) ? PaintBox.toy.main : PaintBox.paper.main) }
            }
            shape(box(x - 5, y - h - 2, 10, h + 4, 0), ribbon, shade: 0, line: 0.6)
            shape(box(x - w / 2 - 2, y - h * 0.5 - 5, w + 4, 10, 0), ribbon, shade: 0, line: 0.6)
        }
        outline(side)
        for s in [-1, 1] as [CGFloat] { shape(blob([(x, y - h * 0.5), (x + s * 14, y - h * 0.5 - 12), (x + s * 18, y - h * 0.5 + 1)], tension: 0.9), ribbon, shade: 0.1, line: 0.9) }
        shape(oval(x, y - h * 0.5, 4.4, 4), ribbon, shade: 0, line: 0.8)
    }

    func special(_ chain: String, _ tier: Int) {
        switch (chain, tier) {
        case ("coin", 1): coin(50, 54, 30)
        case ("coin", 2): coin(31, 66, 21); coin(69, 68, 21); coin(50, 36, 21)
        case ("coin", 3):
            coin(40, 33, 11); coin(59, 31, 11)
            shape(blob([(30, 46), (70, 46), (89, 73), (71, 91), (29, 91), (11, 73)], tension: 0.7), Hue.slate) { paint(blob([(8, 67), (50, 75), (92, 67), (92, 73), (50, 81), (8, 73)]), Hue.cream) }
            shape(box(25, 37, 50, 12, 6), Hue.brass); for x in [44, 56] as [CGFloat] { shape(oval(x, 35, 5, 5), Hue.brass.light, shade: 0.1) }
        case ("coin", 4):
            shape(blob([(36, 24), (64, 24), (77, 38), (80, 64), (74, 92), (26, 92), (20, 64), (23, 38)], tension: 0.45), Tone(0xC4E0E8, 0.9), shade: 0.06)
            for (x, y) in [(33, 82), (51, 83), (68, 81), (31, 67), (49, 68), (67, 66), (41, 54), (58, 53)] as [(CGFloat, CGFloat)] { coin(x, y, 11) }
            shape(box(30, 9, 40, 15, 4), Hue.slate); line([(28, 40), (26, 58)], 1.8, Hue.white)
            rotated(-5, 56, 42) { shape(box(42, 32, 28, 19, 2), Hue.white, shade: 0, line: 0.8); line([(46, 46), (52, 43), (58, 46), (66, 43)], 1, PaintBox.clay.deep); dot(57, 38, 2.8, Hue.sunshine) }
        case ("coin", _):
            shape(poly([(14, 44), (86, 44), (92, 12), (8, 12)]), Hue.slate, shade: 0.05); shape(poly([(21, 41), (79, 41), (84, 18), (16, 18)]), Hue.iron, shade: 0, line: 0.8)
            for (x, y) in [(24, 44), (40, 36), (58, 35), (75, 43), (49, 46), (65, 48), (32, 50)] as [(CGFloat, CGFloat)] { coin(x, y, 12) }
            shape(box(10, 52, 80, 38, 6), Hue.slate.light) { paint(box(8, 60, 84, 5, 0), Hue.slate); paint(box(8, 80, 84, 4, 0), Hue.slate) }
            coin(50, 71, 13)
        case ("sun", 1): glow(50, 50, 46, Hue.sunshine, 0.7); for (a, l) in [(-60, 26), (-20, 34), (20, 34), (60, 26)] as [(CGFloat, CGFloat)] { rotated(a, 50, 78) { shape(blob([(46, 60), (50, 60 - l), (54, 60), (50, 66)], tension: 0.5), Hue.sunshine, shade: 0, line: 0.8) } }; shape(blob([(32, 80), (40, 66), (60, 66), (68, 80)], tension: 0.7), Hue.honey, shade: 0.1)
        case ("sun", 2):
            shape(poly([(6, 92), (26, 52), (94, 52), (80, 92)]), 0xFFD782, shade: 0)
            line([(17, 71), (87, 71)], 2.6, Hue.white); line([(43, 92), (59, 52)], 2.6, Hue.white)
            sun(38, 32, 17)
        case ("sun", 3):
            sun(50, 38, 21)
            shape(blob([(24, 48), (76, 48), (84, 60), (80, 92), (20, 92), (16, 60)], tension: 0.35), Tone(0xFFC84F, 0.82), shade: 0.06) { for (x, y) in [(34, 72), (58, 80), (66, 66), (44, 60)] as [(CGFloat, CGFloat)] { star(x, y, 4, Hue.white, line: 0) } }
            shape(box(20, 43, 60, 9, 4), PaintBox.clay.pale); line([(24, 62), (24, 80)], 1.8, Hue.white)
        case ("sun", _): sun(50, 52, 27)
        case ("gem", 1): dew(50, 54, 25)
        case ("gem", 2): dew(36, 60, 19); dew(64, 52, 21)
        case ("gem", 3): leafAt(10, 70, -18, 84); dew(36, 54, 10); dew(56, 46, 13); dew(72, 42, 8)
        case ("gem", _): shape(blob([(14, 74), (12, 40), (30, 54), (50, 28), (70, 54), (88, 40), (86, 74)], tension: 0.25), Hue.leaf); shape(box(14, 70, 72, 13, 5), Hue.moss); dew(50, 26, 11); dew(14, 38, 8); dew(86, 38, 8); dew(34, 68, 6.5); dew(66, 68, 6.5)
        case ("star", 1): medal(50, 54, 31)
        case ("star", 2): medal(50, 53, 42); for s in [-1, 1] as [CGFloat] { dot(50 + s * 8, 50, 2.6); paint(oval(50 + s * 14, 56, 3.4, 2), PaintBox.cloth.deep) }; line([(45, 57), (50, 60.5), (55, 57)], 1.1)
        case ("star", 3): medal(47, 56, 40); for s in [-1, 1] as [CGFloat] { line([(47 + s * 9 - 4, 53), (47 + s * 9, 50), (47 + s * 9 + 4, 53)], 1.1) }; line([(42, 59), (47, 63), (52, 59)], 1.1); for (x, y, r) in [(86, 22, 11), (14, 22, 8), (88, 84, 8)] as [(CGFloat, CGFloat, CGFloat)] { medal(x, y, r) }
        case ("star", _):
            for (a, b, w, t) in [(52, 20, 5, Hue.white), (46, 38, 7, Hue.starlight), (60, 56, 6, PaintBox.clay.pale)] as [(CGFloat, CGFloat, CGFloat, Tone)] { shape(blob([(a, b - w), (a + w, b + w), (a - 20, b + 20), (a - 44, b + 37), (a - 24, b + 14)], tension: 0.35), t, shade: 0, line: 0.8) }
            medal(67, 35, 31)
        case ("parcel", 1): parcel(50, 88, 64, 50, PaintBox.toy.main)
        case ("parcel", 2):
            parcel(50, 90, 86, 52, PaintBox.clay.main)
            rotated(8, 76, 53) { shape(wavy(76, 53, 10, 8, 10, dip: 0.9), PaintBox.berry.pale, shade: 0, line: 0.7); paint(heart(76, 53, 3.4), Hue.white) }
        case ("parcel", 3):
            rotated(9, 80, 90) {
                shape(box(72, 20, 14, 71, 2), PaintBox.clay.main) { for y in stride(from: CGFloat(10), to: 96, by: 15) { paint(poly([(70, y + 8), (88, y), (88, y + 6), (70, y + 14)]), Hue.white) } }
                shape(oval(79, 20, 8, 4), Hue.brass, shade: 0, line: 0.8)
            }
            parcel(35, 93, 62, 72, PaintBox.wood.main)
            for x in [49, 57] as [CGFloat] { line([(x, 84), (x, 70)], 1.6, PaintBox.toy.main); line([(x - 3.5, 75), (x, 69), (x + 3.5, 75)], 1.6, PaintBox.toy.main, smooth: false) }
        case ("parcel", _):
            parcel(50, 94, 88, 46, PaintBox.paper.main)
            rotated(-4, 48, 44) { parcel(47, 47, 56, 35, Hue.sunshine) }
            for (x, y) in [(88, 34), (12, 30), (84, 14)] as [(CGFloat, CGFloat)] { star(x, y, 7, Hue.sunshine) }
        case ("joker", _): shape(box(35, 30, 30, 42, 4), Hue.cream) { for (i, t) in [Hue.terracotta, Hue.apricot, Hue.sunshine, Hue.leaf, Hue.sky, Hue.lilac].enumerated() { paint(box(30, 31 + CGFloat(i) * 6.8, 40, 7.4, 0), t) } }; wood(oval(50, 28, 23, 7.5), Hue.sand, grain: 0); dot(50, 27, 3, Hue.bark); wood(box(28, 69, 44, 11, 5), Hue.sand, grain: 1); for (x, y) in [(18, 26), (84, 40), (80, 18)] as [(CGFloat, CGFloat)] { star(x, y, 6, Hue.sunshine) }
        case ("scissors", _): for s in [-1, 1] as [CGFloat] { rotated(s * 20, 50, 54) { shape(blob([(47, 54), (50, 8), (54, 54)], tension: 0.2), Hue.slate.light, shade: 0.2) }; outline(oval(50 + s * 17, 76, 11, 13), 3.2, Hue.terracotta); outline(oval(50 + s * 17, 76, 13.5, 15.5), 0.8); outline(oval(50 + s * 17, 76, 8.5, 10.5), 0.8) }; dot(50, 55, 3, Hue.iron)
        case ("glass", _): for y in [12, 80] as [CGFloat] { wood(box(22, y, 56, 9, 3), Hue.bark, grain: 0) }; shape(blob([(30, 21), (70, 21), (68, 38), (54, 50), (68, 62), (70, 80), (30, 80), (32, 62), (46, 50), (32, 38)], tension: 0.45), Tone(0xDDEFEE, 0.85), shade: 0.08); paint(blob([(36, 34), (64, 34), (52, 48), (48, 48)], tension: 0.2), Hue.honey); paint(blob([(34, 79), (50, 64), (66, 79)], tension: 0.5), Hue.honey); line([(50, 48), (50, 66)], 0.8, Hue.honey.shade)
        default: // ladybug jar
            shape(blob([(26, 32), (74, 32), (80, 44), (78, 90), (22, 90), (20, 44)], tension: 0.35), Tone(0xDDF0E4, 0.75), shade: 0); leafAt(28, 84, -20, 44); moved(50, 64, scale: 0.42) { ladybug(0, open: 0) }; cloth(blob([(24, 22), (50, 17), (76, 22), (79, 36), (50, 40), (21, 36)]), Fabric(Hue.white, .dots, accent: PaintBox.toy.main), scale: 0.8); line([(26, 33), (50, 36), (74, 33)], 1, Hue.bark); line([(27, 48), (26, 74)], 1.6, Hue.white)
        }
    }

    /// Centred on 0, 0; about 80 wide. `open` spreads the wings.
    func ladybug(_ t: CGFloat, open: CGFloat) {
        let red: Tone = 0xD9604A, wave = sin(t * 2 * .pi)
        for (a, y) in [(-1, -14), (-1, 2), (-1, 18), (1, -14), (1, 2), (1, 18)] as [(CGFloat, CGFloat)] { line([(a * 26, y), (a * (40 + wave * 2), y + (y < 0 ? -8 : 7))], 1.5) }
        for s in [-1, 1] as [CGFloat] { line([(s * 7, -36), (s * 13, -46), (s * 19 + wave, -48)], 0.9); dot(s * 19 + wave, -48, 2.4) }
        shape(oval(0, -26, 19, 14), Hue.walnut.deep, shade: 0)
        for s in [-1, 1] as [CGFloat] { shape(oval(s * 7.5, -29, 4.2, 4.6), Hue.white, shade: 0, line: 0.5); dot(s * 7, -28.5, 2.1); paint(oval(s * 12, -21, 3, 1.8), Hue.rose.alpha(0.8)) }
        if open > 0 { for s in [-1, 1] as [CGFloat] { rotated(s * (28 + wave * 16) * open, 0, -12) { shape(oval(s * 26, 14, 15, 30), Tone(0xFFFFFF, 0.65), shade: 0, line: 0.6) } } }
        for s in [-1, 1] as [CGFloat] {
            rotated(s * -30 * open, 0, -16) {
                let half = path { p in p.move(to: CGPoint(x: 0, y: -18)); p.addCurve(to: CGPoint(x: 0, y: 34), control1: CGPoint(x: s * 42, y: -20), control2: CGPoint(x: s * 42, y: 32)); p.closeSubpath() }
                shape(half, red, shade: s > 0 ? 0.14 : 0.04) { for (x, y, r) in [(13, -6, 4.4), (20, 10, 4.2), (9, 20, 3.8)] as [(CGFloat, CGFloat, CGFloat)] { dot(s * x, y, r, Hue.walnut.deep) } }
            }
        }
    }

    // MARK: The board's own pieces

    /// An unopened moving box hiding whatever is in the cell.
    func cover(_ variant: Int) {
        let card: Tone = [0xDDBB8E, 0xD8B487, 0xE1C197, 0xD5B289][variant % 4], tape: Tone = [0xF3E6CB, 0xE9B9A6, 0xBFD3CC, 0xF0D592][variant / 4 % 4]
        shape(box(8, 12, 84, 80, 6), card, shade: 0.09, line: 1.05)
        line([(10, 40), (50, 41), (90, 40)], 0.75, card.deep)
        shape(box(41, 12, 18, 80, 0), tape, shade: 0, line: 0.55)
        line([(50, 13), (50, 39)], 0.55, card.deep)
        func ink(_ draw: () -> Void) { draw() }
        let mark = card.deep
        switch variant % 10 {
        case 1: shape(box(62, 52, 23, 18, 2), Hue.white, shade: 0, line: 0.7); line([(66, 58), (81, 58)], 0.6); line([(66, 64), (76, 64)], 0.6)
        case 3: for x in [18, 28] as [CGFloat] { line([(x, 78), (x, 58)], 1, mark); line([(x - 4, 64), (x, 57), (x + 4, 64)], 1, mark, smooth: false) }
        case 4: shape(blob([(25, 78), (14, 66), (19, 56), (25, 62), (31, 56), (36, 66)], tension: 0.7), Hue.terracotta.mixed(card, 0.25), shade: 0, line: 0)
        case 6: outline(blob([(18, 54), (32, 54), (30, 64), (25, 67), (20, 64)], tension: 0.4), 0.9, mark); line([(25, 67), (25, 77)], 0.9, mark); line([(19, 78), (31, 78)], 0.9, mark)
        case 8: star(74, 66, 9, Hue.honey.mixed(card, 0.2), line: 0)
        default: break
        }
    }

    /// Paper around an item that's waiting for its match, twisted at the top. It's thin in the middle, so the item shows through.
    func tissue() {
        let paper: Tone = 0xFFF9EA, fold: Tone = 0xC9AE88
        shape(blob([(47, 15), (33, 9), (31, 2), (41, 4), (47, 0.5), (53, 3), (61, 1), (68, 5), (65, 11), (53, 15)], tension: 0.5), paper, shade: 0.1, line: 0.85)
        line([(49, 13), (44, 6)], 0.6, fold); line([(51, 13), (57, 6)], 0.6, fold)
        let bundle = blob([(45, 15), (55, 15), (70, 20), (87, 30), (93, 52), (91, 80), (78, 93), (50, 96), (22, 93), (9, 80), (7, 52), (13, 30), (30, 20)], tension: 0.55)
        clipped(bundle) {
            let sheer = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [paper.alpha(0.1).cg, paper.alpha(0.2).cg, paper.alpha(0.85).cg] as CFArray, locations: [0, 0.6, 1])!
            c.drawRadialGradient(sheer, startCenter: CGPoint(x: 50, y: 58), startRadius: 0, endCenter: CGPoint(x: 50, y: 58), endRadius: 47, options: .drawsAfterEndLocation)
        }
        for (a, b) in [([(45, 18), (27, 31), (15, 52)], [(47, 18), (31, 33), (20, 54)]), ([(55, 18), (74, 32), (85, 55)], [(53, 18), (70, 34), (80, 57)]), ([(12, 78), (22, 84), (31, 93)], [(14, 75), (25, 81), (35, 92)]), ([(89, 76), (79, 83), (70, 93)], [(87, 73), (76, 80), (66, 92)])] as [([(CGFloat, CGFloat)], [(CGFloat, CGFloat)])] {
            line(a, 0.75, fold)
            line(b, 1, Hue.white)
        }
        outline(bundle, 0.85)
        for s in [-1, 1] as [CGFloat] { outline(blob([(50, 15.5), (50 + s * 8, 11), (50 + s * 10, 17)], tension: 0.8), 0.8, PaintBox.toy.main); line([(50, 16), (50 + s * 6, 23)], 0.9, PaintBox.toy.main) }
        line([(44.5, 15.5), (50, 17), (55.5, 15.5)], 1.6, PaintBox.toy.main)
    }

    func bubble() {
        glow(50, 50, 48, Hue.sky, 0.25)
        outline(oval(50, 50, 44, 44), 1.1, Tone(0x8FC3D6)); outline(oval(50, 50, 41, 41), 0.6, Tone(0xE7A9C4, 0.8))
        line([(18, 40), (26, 24), (40, 15)], 2, Hue.white); dot(72, 78, 3, Hue.white.alpha(0.9)); line([(78, 70), (83, 60)], 1.2, Hue.white)
    }
}
