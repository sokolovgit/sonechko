import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    /// Copper, so that it can't be taken for a sun or a star.
    func coin(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        let p = PaintBox.copper, notches = r > 16 ? 26 : 14
        shape(oval(x, y, r, r), p.deep, shade: 0.1) {
            for k in 0..<notches { let a = CGFloat(k) * 2 * .pi / CGFloat(notches); line([(x + cos(a) * r * 0.85, y + sin(a) * r * 0.85), (x + cos(a) * r * 1.04, y + sin(a) * r * 1.04)], r * 0.032, p.main) }
        }
        shape(oval(x, y, r * 0.79, r * 0.79), p.main, shade: 0, line: 0.5) {
            stamp(x + r * 0.03, y + r * 0.05, r, p.deep)
            stamp(x, y, r, p.pale)
            paint(poly([(x - r * 0.75, y + r * 0.05), (x + r * 0.05, y - r * 0.8), (x + r * 0.38, y - r * 0.8), (x - r * 0.75, y + r * 0.4)]), Hue.white.alpha(0.5))
        }
    }

    private func stamp(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        paint(oval(x, y, r * 0.25, r * 0.25), t)
        for k in 0..<8 { let a = CGFloat(k) * .pi / 4 + 0.2; paint(poly([(x + cos(a - 0.3) * r * 0.33, y + sin(a - 0.3) * r * 0.33), (x + cos(a) * r * 0.6, y + sin(a) * r * 0.6), (x + cos(a + 0.3) * r * 0.33, y + sin(a + 0.3) * r * 0.33)]), t) }
    }

    /// A coin lying flat, `w` from its middle to its edge.
    private func flatCoin(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) {
        let p = PaintBox.copper
        shape(oval(x, y, w, w * 0.34).union(box(x - w, y - w * 0.3, w * 2, w * 0.3, 0)), p.deep, shade: 0.06) { for d in stride(from: -w, through: w, by: w * 0.2) { line([(x + d, y - w * 0.2), (x + d, y + w * 0.5)], 0.7, p.main) } }
        shape(oval(x, y - w * 0.3, w, w * 0.34), p.main, shade: 0, line: 0.8) { paint(oval(x - w * 0.3, y - w * 0.36, w * 0.36, w * 0.1), p.pale) }
    }

    /// Experience: cream-white with a blue edge.
    func medal(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        star(x, y, r, Hue.starlight, line: 1)
        star(x, y + r * 0.02, r * 0.74, Hue.white, line: 0)
    }

    func sun(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, face: Bool = true) {
        glow(x, y, r * 1.75, Hue.sunshine, 0.7)
        for k in 0..<10 { let a = CGFloat(k) / 10 * 2 * .pi; shape(blob([(x + cos(a - 0.17) * r * 1.12, y + sin(a - 0.17) * r * 1.12), (x + cos(a) * r * 1.55, y + sin(a) * r * 1.55), (x + cos(a + 0.17) * r * 1.12, y + sin(a + 0.17) * r * 1.12)], tension: 0.4), Hue.honey, shade: 0, line: 0.7) }
        shape(oval(x, y, r, r), Hue.sunshine, shade: 0.1)
        if face { for s in [-1, 1] as [CGFloat] { line([(x + s * r * 0.5, y), (x + s * r * 0.34, y - r * 0.12), (x + s * r * 0.18, y)], 0.9); paint(oval(x + s * r * 0.56, y + r * 0.25, r * 0.16, r * 0.1), Hue.terracotta.alpha(0.5)) }; line([(x - r * 0.2, y + r * 0.26), (x, y + r * 0.38), (x + r * 0.2, y + r * 0.26)], 0.9) }
    }

    func dew(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(blob([(x, y - r * 1.35), (x + r * 0.72, y - r * 0.2), (x + r * 0.7, y + r * 0.55), (x, y + r), (x - r * 0.7, y + r * 0.55), (x - r * 0.72, y - r * 0.2)], tension: 0.7), 0x86C6E4, shade: 0.14); paint(oval(x - r * 0.28, y + r * 0.05, r * 0.14, r * 0.3), Hue.white.alpha(0.95)); dot(x + r * 0.3, y + r * 0.5, r * 0.09, Hue.white) }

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
        case ("coin", 2):
            for (i, x) in ([41, 46, 39, 43] as [CGFloat]).enumerated() { flatCoin(x, 82 - CGFloat(i) * 12, 29) }
            coin(43, 22, 14)
            coin(76, 73, 20)
        case ("coin", 3):
            for (x, y) in [(50, 22), (31, 32), (69, 32)] as [(CGFloat, CGFloat)] { coin(x, y, 15.5) }
            shape(blob([(30, 46), (70, 46), (89, 73), (71, 91), (29, 91), (11, 73)], tension: 0.7), Hue.slate) { paint(blob([(8, 67), (50, 75), (92, 67), (92, 73), (50, 81), (8, 73)]), Hue.cream) }
            shape(box(25, 37, 50, 12, 6), Hue.brass); for x in [44, 56] as [CGFloat] { shape(oval(x, 35, 5, 5), Hue.brass.light, shade: 0.1) }
        case ("coin", 4):
            shape(blob([(36, 24), (64, 24), (77, 38), (80, 64), (74, 92), (26, 92), (20, 64), (23, 38)], tension: 0.45), Tone(0x94CFE7, 0.95), shade: 0.06)
            for (x, y) in [(36, 62), (62, 61), (49, 67), (36, 79), (64, 79), (50, 81)] as [(CGFloat, CGFloat)] { coin(x, y, 13) }
            shape(box(30, 9, 40, 15, 4), PaintBox.toy.main); line([(27, 40), (24, 62)], 2, Hue.white)
            rotated(-6, 51, 41) { shape(box(36, 31, 32, 20, 2), Hue.white, shade: 0, line: 0.9); line([(40, 46), (46, 42.5), (53, 46), (63, 42.5)], 1.2, PaintBox.clay.deep); dot(52, 37, 3, Hue.sunshine) }
        case ("coin", _):
            shape(poly([(14, 44), (86, 44), (92, 12), (8, 12)]), Hue.slate, shade: 0.05); shape(poly([(21, 41), (79, 41), (84, 18), (16, 18)]), Hue.iron, shade: 0, line: 0.8)
            for (x, y) in [(40, 33), (62, 33), (25, 45), (76, 45), (51, 46)] as [(CGFloat, CGFloat)] { coin(x, y, 15) }
            shape(box(10, 52, 80, 38, 6), Hue.slate.light) { paint(box(8, 60, 84, 5, 0), Hue.slate); paint(box(8, 80, 84, 4, 0), Hue.slate) }
            coin(50, 71, 13)
        case ("sun", 1):
            sun(56, 40, 22, face: false)
            for s in [-1, 1] as [CGFloat] { line([(56 + s * 12, 35), (56 + s * 8, 37), (56 + s * 4, 35)], 1.1) }
            shape(blob([(12, 86), (6, 72), (17, 60), (29, 60), (38, 48), (55, 50), (63, 60), (80, 56), (92, 66), (93, 80), (84, 88), (48, 90)], tension: 0.85), PaintBox.clay.pale.mixed(PaintBox.clay.main, 0.35), shade: 0.12) { paint(blob([(10, 78), (30, 66), (44, 56), (58, 62), (74, 64), (90, 72), (70, 74), (40, 72)], tension: 0.8), Hue.white.alpha(0.6)) }
        case ("sun", 2):
            // The window's light lies on the floor, and somebody lies in it.
            glow(50, 64, 36, Hue.sunshine, 0.6)
            shape(poly([(3, 90), (21, 38), (97, 38), (87, 90)]), 0xFFDD8A, shade: 0)
            line([(13, 64), (92, 64)], 4.4, 0xE9C27A); line([(45, 90), (59, 38)], 4.4, 0xE9C27A)
            moved(5, -16, scale: 0.8) { cat(CatLook(coat: .black, marks: 0), .sleep, 0) }
        case ("sun", 3):
            sun(50, 36, 22)
            shape(blob([(24, 48), (76, 48), (84, 60), (80, 93), (20, 93), (16, 60)], tension: 0.35), Tone(0xA4D6EA, 0.94), shade: 0.06) {
                glow(50, 84, 44, Hue.sunshine, 1)
                for (x, y) in [(33, 68), (58, 82), (68, 65), (45, 60), (36, 84)] as [(CGFloat, CGFloat)] { star(x, y, 4, Hue.white, line: 0) }
            }
            shape(box(20, 43, 60, 9, 4), PaintBox.clay.deep); line([(24, 62), (24, 80)], 1.8, Hue.white)
        case ("sun", _):
            sun(50, 47, 28)
            let scarf = PaintBox.clay.deep
            shape(blob([(62, 68), (74, 66), (80, 95), (66, 97)], tension: 0.3), scarf, shade: 0.12) { for y in [76, 84] as [CGFloat] { paint(box(50, y, 40, 3.4, 0), Hue.white) } }
            shape(blob([(23, 62), (36, 70), (50, 72), (64, 70), (77, 62), (79, 72), (65, 81), (50, 83), (35, 81), (21, 72)], tension: 0.6), scarf, shade: 0.1) { for x in [32, 48, 64] as [CGFloat] { line([(x, 62), (x + 3, 86)], 3.4, Hue.white) } }
        case ("gem", 1): dew(50, 54, 25)
        case ("gem", 2): dew(36, 60, 19); dew(64, 52, 21)
        case ("gem", 3):
            let leaf = PaintBox.green
            tube([(22, 76), (12, 86), (5, 90)], 3.4, leaf.deep, line: 0.8)
            shape(blob([(95, 14), (92, 40), (76, 66), (50, 80), (21, 77), (20, 52), (38, 30), (66, 18)], tension: 0.75), leaf.main, shade: 0.12) {
                for (a, b, d) in [((36, 64), (34, 42), (40, 33)), ((50, 52), (50, 32), (58, 22)), ((65, 39), (68, 24), (76, 17)), ((40, 61), (60, 68), (70, 69)), ((55, 48), (74, 54), (84, 52))] as [((CGFloat, CGFloat), (CGFloat, CGFloat), (CGFloat, CGFloat))] { line([a, b, d], 1, leaf.deep) }
            }
            line([(22, 76), (50, 52), (90, 20)], 1.6, leaf.deep)
            dew(39, 58, 12); dew(64, 44, 14.5); dew(84, 31, 8)
        case ("gem", _):
            let leaf = PaintBox.green
            outline(oval(50, 53, 33, 31), 2.2, leaf.deep)
            for i in 0..<20 { let a = CGFloat(i) * 2 * .pi / 20, out = i.isMultiple(of: 2); leafAt(50 + cos(a) * 33, 53 + sin(a) * 31, a * 180 / .pi + (out ? 52 : 124), 19, out ? leaf.main : leaf.deep) }
            for (a, r) in [(-90, 11), (-150, 7.5), (-30, 7.5), (150, 7), (30, 7), (90, 8)] as [(CGFloat, CGFloat)] { let t = a * .pi / 180; dew(50 + cos(t) * 33, 53 + sin(t) * 31, r) }
        case ("star", 1): medal(50, 54, 31)
        case ("star", 2): medal(50, 53, 44); for s in [-1, 1] as [CGFloat] { dot(50 + s * 8, 50, 2.6); paint(oval(50 + s * 14, 56, 3.4, 2), PaintBox.cloth.deep) }; line([(45, 57), (50, 60.5), (55, 57)], 1.1)
        case ("star", 3):
            glow(50, 52, 48, Hue.white, 0.9)
            for k in 0..<5 { let a = CGFloat(k) * 72 - 54; rotated(a, 50, 53) { shape(blob([(72, 53), (79, 47.5), (95, 53), (79, 58.5)], tension: 0.6), PaintBox.clay.main, shade: 0, line: 0.9) } }
            medal(50, 53, 37); for s in [-1, 1] as [CGFloat] { line([(50 + s * 8 - 4, 50), (50 + s * 8, 47), (50 + s * 8 + 4, 50)], 1.1); paint(oval(50 + s * 13, 55, 3, 1.8), PaintBox.cloth.deep) }; shape(blob([(45, 55), (50, 56), (55, 55), (50, 61.5)], tension: 0.6), PaintBox.toy.main, shade: 0, line: 0.8)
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
            parcel(50, 94, 88, 46, PaintBox.bloom.deep)
            rotated(-4, 48, 44) { parcel(47, 47, 56, 35, Hue.sunshine) }
            for (x, y) in [(88, 34), (12, 30), (84, 14)] as [(CGFloat, CGFloat)] { star(x, y, 7, Hue.sunshine) }
        case ("joker", _): shape(box(35, 30, 30, 42, 4), Hue.cream) { for (i, t) in [Hue.terracotta, Hue.apricot, Hue.sunshine, Hue.leaf, Hue.sky, Hue.lilac].enumerated() { paint(box(30, 31 + CGFloat(i) * 6.8, 40, 7.4, 0), t) } }; wood(oval(50, 28, 23, 7.5), Hue.sand, grain: 0); dot(50, 27, 3, Hue.bark); wood(box(28, 69, 44, 11, 5), Hue.sand, grain: 1); for (x, y) in [(18, 26), (84, 40), (80, 18)] as [(CGFloat, CGFloat)] { star(x, y, 6, Hue.sunshine) }
        case ("scissors", _): for s in [-1, 1] as [CGFloat] { rotated(s * 20, 50, 54) { shape(blob([(47, 54), (50, 8), (54, 54)], tension: 0.2), Hue.slate.light, shade: 0.2) }; outline(oval(50 + s * 17, 76, 11, 13), 3.2, Hue.terracotta); outline(oval(50 + s * 17, 76, 13.5, 15.5), 0.8); outline(oval(50 + s * 17, 76, 8.5, 10.5), 0.8) }; dot(50, 55, 3, Hue.iron)
        case ("glass", _): for y in [12, 80] as [CGFloat] { wood(box(22, y, 56, 9, 3), Hue.bark, grain: 0) }; shape(blob([(30, 21), (70, 21), (68, 38), (54, 50), (68, 62), (70, 80), (30, 80), (32, 62), (46, 50), (32, 38)], tension: 0.45), Tone(0xDDEFEE, 0.85), shade: 0.08); paint(blob([(36, 34), (64, 34), (52, 48), (48, 48)], tension: 0.2), Hue.honey); paint(blob([(34, 79), (50, 64), (66, 79)], tension: 0.5), Hue.honey); line([(50, 48), (50, 66)], 0.8, Hue.honey.shade)
        default: // ladybug jar
            shape(blob([(24, 32), (76, 32), (84, 45), (82, 91), (18, 91), (16, 45)], tension: 0.35), Tone(0xCBE6EE, 0.9), shade: 0.05); leafAt(21, 87, -16, 58); moved(50, 64, scale: 0.54) { ladybug(0, open: 0) }; cloth(blob([(24, 22), (50, 17), (76, 22), (79, 36), (50, 40), (21, 36)]), Fabric(Hue.white, .dots, accent: PaintBox.toy.main), scale: 0.8); line([(26, 33), (50, 36), (74, 33)], 1, Hue.bark); line([(23, 48), (22, 76)], 1.8, Hue.white)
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
