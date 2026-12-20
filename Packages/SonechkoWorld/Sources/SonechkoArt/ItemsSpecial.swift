import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    func coin(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(oval(x, y, r, r), Hue.honey, shade: 0.12); outline(oval(x, y, r * 0.76, r * 0.76), 0.6, Hue.brass.deep); shape(blob([(x, y + r * 0.42), (x - r * 0.42, y), (x - r * 0.22, y - r * 0.38), (x, y - r * 0.14), (x + r * 0.22, y - r * 0.38), (x + r * 0.42, y)], tension: 0.7), Hue.brass.shade, shade: 0, line: 0.5) }

    func sun(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, face: Bool = true) {
        glow(x, y, r * 2.2, Hue.sunshine, 0.6)
        for k in 0..<10 { let a = CGFloat(k) / 10 * 2 * .pi; shape(blob([(x + cos(a - 0.17) * r * 1.12, y + sin(a - 0.17) * r * 1.12), (x + cos(a) * r * 1.55, y + sin(a) * r * 1.55), (x + cos(a + 0.17) * r * 1.12, y + sin(a + 0.17) * r * 1.12)], tension: 0.4), Hue.honey, shade: 0, line: 0.7) }
        shape(oval(x, y, r, r), Hue.sunshine, shade: 0.1)
        if face { for s in [-1, 1] as [CGFloat] { line([(x + s * r * 0.5, y), (x + s * r * 0.34, y - r * 0.12), (x + s * r * 0.18, y)], 0.9); paint(oval(x + s * r * 0.56, y + r * 0.25, r * 0.16, r * 0.1), Hue.terracotta.alpha(0.5)) }; line([(x - r * 0.2, y + r * 0.26), (x, y + r * 0.38), (x + r * 0.2, y + r * 0.26)], 0.9) }
    }

    func dew(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(blob([(x, y - r * 1.35), (x + r * 0.72, y - r * 0.2), (x + r * 0.7, y + r * 0.55), (x, y + r), (x - r * 0.7, y + r * 0.55), (x - r * 0.72, y - r * 0.2)], tension: 0.7), 0x9AD4DE, shade: 0.14); paint(oval(x - r * 0.28, y + r * 0.05, r * 0.14, r * 0.3), Hue.white.alpha(0.95)); dot(x + r * 0.3, y + r * 0.5, r * 0.09, Hue.white) }

    func parcel(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone, _ string: Tone) {
        shape(box(x - w / 2, y - h, w, h, 3), t) { line([(x - w * 0.36, y - h * 0.3), (x - w * 0.2, y - h * 0.34)], 0.5, t.deep); line([(x + w * 0.2, y - h * 0.7), (x + w * 0.38, y - h * 0.66)], 0.5, t.deep) }
        line([(x - w / 2, y - h * 0.5), (x + w / 2, y - h * 0.5)], 1.4, string); line([(x, y - h), (x, y)], 1.4, string)
        for s in [-1, 1] as [CGFloat] { outline(blob([(x, y - h * 0.5), (x + s * w * 0.18, y - h * 0.5 - 11), (x + s * w * 0.24, y - h * 0.5 - 1)], tension: 1), 1.3, string) }
    }

    func special(_ chain: String, _ tier: Int) {
        switch (chain, tier) {
        case ("coin", 1): coin(50, 52, 23)
        case ("coin", 2): coin(34, 62, 18); coin(64, 64, 18); coin(50, 42, 18)
        case ("coin", 3): shape(blob([(30, 44), (70, 44), (86, 70), (70, 88), (30, 88), (14, 70)], tension: 0.7), Hue.terracotta); shape(box(28, 35, 44, 12, 5), Hue.brick); for x in [44, 56] as [CGFloat] { shape(oval(x, 31, 6, 6), Hue.brass, shade: 0.1) }; coin(50, 68, 11)
        case ("coin", 4): shape(blob([(26, 30), (74, 30), (80, 42), (78, 88), (22, 88), (20, 42)], tension: 0.35), Tone(0xD5E8E6, 0.7), shade: 0); for (x, y) in [(36, 78), (52, 80), (66, 77), (42, 64), (60, 63), (50, 52)] as [(CGFloat, CGFloat)] { coin(x, y, 10.5) }; shape(box(26, 18, 48, 13, 4), Hue.terracotta); line([(27, 44), (26, 70)], 1.6, Hue.white)
        case ("coin", _): for (x, y) in [(28, 46), (44, 38), (60, 38), (74, 46), (50, 48)] as [(CGFloat, CGFloat)] { coin(x, y, 12) }; shape(box(12, 50, 76, 38, 6), Hue.teal); shape(box(12, 58, 76, 9, 0), Hue.teal.light, shade: 0, line: 0.6); shape(box(42, 60, 16, 16, 3), Hue.brass); star(26, 78, 6, Hue.sunshine); star(74, 78, 6, Hue.sunshine)
        case ("sun", 1): glow(50, 50, 46, Hue.sunshine, 0.7); for (a, l) in [(-60, 26), (-20, 34), (20, 34), (60, 26)] as [(CGFloat, CGFloat)] { rotated(a, 50, 78) { shape(blob([(46, 60), (50, 60 - l), (54, 60), (50, 66)], tension: 0.5), Hue.sunshine, shade: 0, line: 0.8) } }; shape(blob([(32, 80), (40, 66), (60, 66), (68, 80)], tension: 0.7), Hue.honey, shade: 0.1)
        case ("sun", 2): shape(blob([(12, 66), (30, 50), (72, 48), (90, 62), (74, 82), (28, 84)]), 0xFFE39A, shade: 0.06); sun(50, 46, 17)
        case ("sun", 3): shape(blob([(26, 34), (74, 34), (80, 46), (78, 90), (22, 90), (20, 46)], tension: 0.35), Tone(0xFFF0C0, 0.8), shade: 0); sun(50, 64, 14); shape(box(27, 22, 46, 13, 4), Hue.sand); line([(27, 48), (26, 74)], 1.6, Hue.white)
        case ("sun", _): sun(50, 52, 27)
        case ("gem", 1): dew(50, 54, 25)
        case ("gem", 2): dew(36, 60, 19); dew(64, 52, 21)
        case ("gem", 3): leafAt(10, 70, -18, 84); dew(36, 54, 10); dew(56, 46, 13); dew(72, 42, 8)
        case ("gem", _): shape(blob([(14, 74), (12, 40), (30, 54), (50, 28), (70, 54), (88, 40), (86, 74)], tension: 0.25), Hue.leaf); shape(box(14, 70, 72, 13, 5), Hue.moss); dew(50, 26, 11); dew(14, 38, 8); dew(86, 38, 8); dew(34, 68, 6.5); dew(66, 68, 6.5)
        case ("star", 1): glow(50, 50, 34, Hue.sunshine, 0.5); star(50, 52, 23, Hue.sunshine, line: 1)
        case ("star", 2): glow(50, 50, 44, Hue.sunshine, 0.5); star(50, 53, 32, Hue.sunshine, line: 1); for s in [-1, 1] as [CGFloat] { dot(50 + s * 6, 51, 1.9) }; line([(46, 58), (50, 60.5), (54, 58)], 0.8)
        case ("star", 3): glow(50, 50, 52, Hue.sunshine, 0.7); star(50, 53, 36, Hue.honey, line: 1); star(50, 53, 24, Hue.sunshine, line: 0.6); for (x, y) in [(16, 22), (86, 30), (80, 84)] as [(CGFloat, CGFloat)] { star(x, y, 6, Hue.sunshine) }
        case ("star", _): for (i, t) in [Hue.rose, Hue.sunshine, Hue.teal].enumerated() { line([(60 - CGFloat(i) * 8, 46 + CGFloat(i) * 8), (34 - CGFloat(i) * 8, 62 + CGFloat(i) * 8), (12 + CGFloat(i) * 2, 70 + CGFloat(i) * 10)], 2.6, t) }; glow(66, 36, 36, Hue.sunshine, 0.7); star(66, 36, 27, Hue.sunshine, line: 1)
        case ("parcel", 1): parcel(50, 78, 44, 38, Hue.sand, Hue.terracotta)
        case ("parcel", 2): parcel(50, 82, 62, 48, Hue.sand, Hue.teal); shape(box(58, 64, 15, 11, 1), Hue.rose, shade: 0, line: 0.6)
        case ("parcel", 3): parcel(50, 88, 78, 60, 0xE4B88A, Hue.brick); shape(box(16, 36, 18, 13, 1), Hue.cream, shade: 0, line: 0.6); star(74, 76, 6, Hue.honey)
        case ("parcel", _): glow(50, 50, 52, Hue.sunshine, 0.5); parcel(50, 92, 84, 50, Hue.rose, Hue.cream); parcel(50, 44, 54, 30, Hue.teal, Hue.sunshine); star(20, 80, 6, Hue.sunshine); star(80, 80, 6, Hue.sunshine)
        case ("joker", _): shape(box(35, 30, 30, 42, 4), Hue.cream) { for (i, t) in [Hue.terracotta, Hue.apricot, Hue.sunshine, Hue.leaf, Hue.sky, Hue.lilac].enumerated() { paint(box(30, 31 + CGFloat(i) * 6.8, 40, 7.4, 0), t) } }; wood(oval(50, 28, 23, 7.5), Hue.sand, grain: 0); dot(50, 27, 3, Hue.bark); wood(box(28, 69, 44, 11, 5), Hue.sand, grain: 1); for (x, y) in [(18, 26), (84, 40), (80, 18)] as [(CGFloat, CGFloat)] { star(x, y, 6, Hue.sunshine) }
        case ("scissors", _): for s in [-1, 1] as [CGFloat] { rotated(s * 20, 50, 54) { shape(blob([(47, 54), (50, 8), (54, 54)], tension: 0.2), Hue.slate.light, shade: 0.2) }; outline(oval(50 + s * 17, 76, 11, 13), 3.2, Hue.terracotta); outline(oval(50 + s * 17, 76, 13.5, 15.5), 0.8); outline(oval(50 + s * 17, 76, 8.5, 10.5), 0.8) }; dot(50, 55, 3, Hue.iron)
        case ("glass", _): for y in [12, 80] as [CGFloat] { wood(box(22, y, 56, 9, 3), Hue.bark, grain: 0) }; shape(blob([(30, 21), (70, 21), (68, 38), (54, 50), (68, 62), (70, 80), (30, 80), (32, 62), (46, 50), (32, 38)], tension: 0.45), Tone(0xDDEFEE, 0.85), shade: 0.08); paint(blob([(36, 34), (64, 34), (52, 48), (48, 48)], tension: 0.2), Hue.honey); paint(blob([(34, 79), (50, 64), (66, 79)], tension: 0.5), Hue.honey); line([(50, 48), (50, 66)], 0.8, Hue.honey.shade)
        default: // ladybug jar
            shape(blob([(26, 32), (74, 32), (80, 44), (78, 90), (22, 90), (20, 44)], tension: 0.35), Tone(0xDDF0E4, 0.75), shade: 0); leafAt(28, 84, -20, 44); moved(50, 64, scale: 0.42) { ladybug(0, open: 0) }; cloth(blob([(24, 22), (50, 17), (76, 22), (79, 36), (50, 40), (21, 36)]), .rose, scale: 0.6); line([(26, 33), (50, 36), (74, 33)], 1, Hue.bark); line([(27, 48), (26, 74)], 1.6, Hue.white)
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

    /// Tissue paper over an item that's waiting for its match. The item shows through.
    func tissue() {
        let p = blob([(7, 80), (8, 30), (20, 10), (50, 6), (80, 10), (92, 30), (93, 80), (78, 93), (50, 95), (22, 93)], tension: 0.5)
        paint(p, Tone(0xFFFDF6, 0.4))
        for l in [[(8, 46), (24, 30), (30, 9)], [(92, 52), (78, 34), (72, 9)], [(9, 70), (22, 76), (30, 93)], [(92, 72), (80, 78), (70, 94)]] as [[(CGFloat, CGFloat)]] { line(l, 0.7, Hue.white) }
        outline(p, 0.9, Tone(0xB99D80))
        for (x, y, a) in [(8, 22, -42), (92, 22, 42)] as [(CGFloat, CGFloat, CGFloat)] { rotated(a, x, y) { shape(box(x - 11, y - 5, 22, 9, 1), Tone(0xF2C9BC, 0.95), shade: 0, line: 0.5) } }
    }

    /// The woven mat under every producer. `state` 0 resting, 1 ready.
    func mat(ready: Bool) {
        let t = ready ? Hue.honey : Hue.sand
        shape(oval(50, 50, 47, 47), t, shade: 0.06)
        for r in [38, 28, 18] as [CGFloat] { outline(oval(50, 50, r, r), 0.8, t.deep.alpha(0.55)) }
        for k in 0..<24 { let a = CGFloat(k) / 24 * 2 * .pi; line([(50 + cos(a) * 41, 50 + sin(a) * 41), (50 + cos(a) * 46, 50 + sin(a) * 46)], 0.6, t.deep) }
    }

    func bubble() {
        glow(50, 50, 48, Hue.sky, 0.25)
        outline(oval(50, 50, 44, 44), 1.1, Tone(0x8FC3D6)); outline(oval(50, 50, 41, 41), 0.6, Tone(0xE7A9C4, 0.8))
        line([(18, 40), (26, 24), (40, 15)], 2, Hue.white); dot(72, 78, 3, Hue.white.alpha(0.9)); line([(78, 70), (83, 60)], 1.2, Hue.white)
    }
}
