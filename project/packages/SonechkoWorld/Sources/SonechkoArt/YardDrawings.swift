import CoreGraphics
import Foundation
import HearthInk

/// Around the closed house: old trees behind it, the path to its door and whatever the season leaves on the lawn.
extension Pen {
    func yard(_ stage: Int, _ season: Season, _ light: Daylight) {
        let plan = FrontPlan(stage: stage), f = plan.yard, x = plan.door.x
        moved(-f.minX, -f.minY) {
            // Their trunks are behind the house or beyond the edge of the title.
            let beside: [(CGFloat, CGFloat, CGFloat)] = stage > 0 ? [(4, 120, 1.02), (794, 96, 1.16)] : [(-78, 92, 0.95), (482, -42, 1.1)]
            let trees = beside + (stage == 1 ? [(168, -164, 1.15), (574, -132, 0.9)] : stage == 2 ? [(640, -130, 1.05)] : [])
            for (tx, ty, k) in trees { if season == .winter { fir(tx, ty + 330, 560 * k) } else { oldTree(tx, ty, k, season) } }
            if stage < 4 {
                path(to: x, season)
                weight = 1.8
                lawn(x, season, isWide: stage > 0)
            }
            moved(f.minX, f.minY) { dusk(light, f.height) }
            // Lamplight on the ground in front of the door.
            if light != .day {
                c.saveGState()
                c.translateBy(x: 0, y: 490)
                c.scaleBy(x: 1, y: 0.42)
                glow(x, 0, 230, 0xFFCF7E, light == .night ? 0.6 : 0.4)
                c.restoreGState()
            }
        }
    }

    private func path(to x: CGFloat, _ season: Season) {
        let t: Tone = season == .winter ? 0xDDD9CF : 0xE5CFA8
        shape(blob([(x - 46, 456), (x + 46, 456), (x + 52, 540), (x + 92, 660), (x + 160, 800), (x + 206, 980), (x + 226, 1330), (x + 20, 1330), (x + 26, 1010), (x - 14, 820), (x - 52, 660), (x - 56, 540)], tension: 0.6), t, shade: 0, line: 0.6)
        for (dx, y, r) in [(-8, 498, 21), (10, 540, 23), (-4, 590, 25), (34, 640, 26), (32, 700, 28), (76, 758, 30), (80, 832, 32), (122, 904, 34), (114, 992, 36), (136, 1088, 38), (120, 1196, 40)] as [(CGFloat, CGFloat, CGFloat)] { shape(oval(x + dx, y, r, r * 0.44), season == .winter ? 0xF3F0EA : t.shade.light, shade: 0.1, line: 0.5) }
    }

    /// A big tree behind the house: in blossom, with apples, or turning.
    private func oldTree(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ season: Season) {
        tube([(x, y), (x + 3, 270), (x - 2, 424)], 38 * k, Hue.bark)
        let t: Tone = switch season { case .spring: 0xF3D2C8; case .summer: 0x92AE75; default: 0xE0A052 }
        foliage(x, y, 148 * k, 124 * k, t, tufts: 12) {
            for i in 0..<44 {
                let a = CGFloat(i) * 2.4, r = (CGFloat(i) / 44).squareRoot(), at = (x: x + cos(a) * r * 134 * k, y: y + sin(a) * r * 110 * k)
                switch season {
                case .spring: if i % 5 == 1 { leafAt(at.x, at.y, a * 50, 15, Hue.leaf) } else { flower(at.x, at.y, 8, i.isMultiple(of: 3) ? Hue.rose : Hue.white, petals: 5) }
                case .summer: if i % 4 == 1 { apple(at.x, at.y, 8) }
                default: leaf(at.x, at.y, a * 50, 17, [0xC9743F, 0xF0CB7C, 0xD98B4E][i % 3])
                }
            }
        }
    }

    private func apple(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        line([(x, y - r * 0.7), (x + r * 0.3, y - r * 1.5)], 0.7)
        shape(oval(x, y, r, r * 0.94), 0xD4614F, shade: 0.2, line: 0.7)
        dot(x - r * 0.35, y - r * 0.3, r * 0.2, Hue.white.alpha(0.8))
    }

    /// Every row of branches carries snow, and it shows under the row above.
    private func fir(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat) {
        for k in 0..<5 {
            let low = y - h * (0.12 + 0.16 * CGFloat(k)), w = h * 0.3 * (1 - CGFloat(k) * 0.16)
            let edge = (0...8).map { i in (x + w - CGFloat(i) / 4 * w, low + (i.isMultiple(of: 2) ? 10 : -8)) }
            shape(poly([(x - w * 0.14, low - h * 0.25), (x + w * 0.14, low - h * 0.25)] + edge), k.isMultiple(of: 2) ? 0x6F8F78 : 0x7C9B83, shade: 0.06) { snow(x - w, x + w, low - h * (k == 4 ? 0.2 : 0.145), h * 0.03) }
        }
    }

    // MARK: On the lawn

    /// Even, but never in rows: a number from 0 to 1 for everything in a crowd.
    private func spread(_ i: Int, _ k: CGFloat) -> CGFloat { (CGFloat(i) * k).truncatingRemainder(dividingBy: 1) }

    /// Spots all over the lawn, none of them on the path to `x`.
    private func scattered(_ n: Int, off x: CGFloat) -> [CGPoint] {
        (1...n).map { CGPoint(x: -290 + spread($0, 0.7549) * 1380, y: 484 + spread($0, 0.5698) * 680) }.filter { abs($0.x - x - ($0.y - 480) * 0.2) > 84 }
    }

    private func lawn(_ x: CGFloat, _ season: Season, isWide: Bool) {
        let blade = Place.lawn(season, .day).deep.alpha(0.62)
        for at in scattered(season == .winter ? 24 : 84, off: x) { tuft(at.x, at.y, 1, blade) }
        // Beside the path, so that nothing is in the way. The first house has less room on the left.
        let left: CGFloat = isWide ? x - 400 : x - 320
        switch season {
        case .spring:
            for (dx, y) in [(34, 548), (150, 606), (62, 694), (200, 742), (560, 560), (700, 640), (610, 770)] as [(CGFloat, CGFloat)] { tulips(left + dx, y) }
            bird(left + 208, 556, 1, Hue.sky)
            bird(left + 236, 572, -1, Hue.apricot)
        case .summer:
            for (i, at) in scattered(40, off: x).enumerated() { wildflower(at.x, at.y, at.x + 2, i) }
            for (i, (dx, y)) in ([(40, 540), (212, 566), (126, 634), (300, 690), (40, 730), (600, 560), (752, 590), (664, 676), (800, 740)] as [(CGFloat, CGFloat)]).enumerated() {
                for j in 0..<3 + i % 3 { wildflower(left + dx + CGFloat(j * 5 % 4) * 9, y + CGFloat(j) * 3, left + dx + CGFloat(j * 3 % 5) * 15 - 20, i) }
            }
            butterfly(left + 262, 512, 24, Hue.sunshine)
            butterfly(left + 690, 524, -28, Hue.white)
        case .autumn:
            for (i, at) in scattered(58, off: x).enumerated() { fallen(at.x, at.y, CGFloat(i * 47), i) }
            heap(left + 128, 628)
            for (dx, y, k) in [(262, 508, 0.9), (306, 520, 1.25), (340, 528, 0.7)] as [(CGFloat, CGFloat, CGFloat)] { pumpkin(left + dx, y, k) }
        case .winter:
            for (dx, y, w) in [(30, 560, 120), (640, 566, 130), (790, 650, 150), (120, 742, 170), (690, 776, 150)] as [(CGFloat, CGFloat, CGFloat)] { line([(left + dx - w / 2, y + 8), (left + dx - w * 0.2, y - 6), (left + dx + w * 0.2, y - 4), (left + dx + w / 2, y + 8)], 0.7, 0xB9C4CC) }
            snowman(left + 168, 616)
            for i in 0..<9 { pawprint(x + 96 + CGFloat(i) * 25 + (i.isMultiple(of: 2) ? 0 : 5), 610 + CGFloat(i) * 22 + (i.isMultiple(of: 2) ? -5 : 5)) }
        }
    }

    private func tulips(_ x: CGFloat, _ y: CGFloat) {
        for (i, dx) in ([-26, 24, -10, 10, -2] as [CGFloat]).enumerated() {
            let low = y + CGFloat(i) * 2, top = low - 34 - CGFloat(i * 3 % 4) * 4, t = [Hue.rose, Hue.honey, Hue.terracotta, Hue.white, Hue.rose][i]
            line([(x + dx * 0.6, low), (x + dx, top)], 1, Hue.moss)
            leafAt(x + dx * 0.6, low, dx < 0 ? -118 : -62, 24, Hue.leaf)
            shape(blob([(x + dx - 7, top - 12), (x + dx - 3, top - 7), (x + dx, top - 14), (x + dx + 3, top - 7), (x + dx + 7, top - 12), (x + dx + 6, top), (x + dx, top + 4), (x + dx - 6, top)], tension: 0.5), t, shade: 0.14, line: 0.75)
        }
    }

    /// A daisy, a poppy or a cornflower that grows from `x` and leans to `top`.
    private func wildflower(_ x: CGFloat, _ y: CGFloat, _ top: CGFloat, _ kind: Int) {
        let up = y - 25 - CGFloat(Int(top) % 4) * 4
        line([(x, y), ((x + top) / 2, (y + up) / 2 - 2), (top, up)], 0.9, Hue.forest)
        leafAt(x, y, top < x ? -125 : -55, 14, Hue.forest)
        switch kind % 3 {
        case 0: flower(top, up, 10, Hue.white, petals: 9)
        case 1: flower(top, up, 10.5, 0xD4614F, petals: 4, heart: Hue.walnut)
        default: flower(top, up, 8.5, 0x8FA9CF, petals: 8, heart: Hue.plum)
        }
    }

    private func butterfly(_ x: CGFloat, _ y: CGFloat, _ turn: CGFloat, _ t: Tone) {
        rotated(turn, x, y) {
            for s in [-1, 1] as [CGFloat] {
                shape(blob([(x, y - 2), (x + s * 5, y - 14), (x + s * 17, y - 18), (x + s * 20, y - 8), (x + s * 10, y)], tension: 0.7), t, shade: 0.1, line: 0.75)
                shape(blob([(x, y), (x + s * 10, y + 1), (x + s * 13, y + 9), (x + s * 5, y + 13)], tension: 0.7), t.shade.mixed(t, 0.5), shade: 0, line: 0.75)
                line([(x, y - 7), (x + s * 2, y - 14), (x + s * 6, y - 18)], 0.5)
            }
            tube([(x, y - 7), (x, y + 8)], 3.4, Hue.walnut, line: 0)
        }
    }

    private func fallen(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ i: Int) { leaf(x, y, angle, 21, [0xC9743F, 0xEBC068, 0xB9583C, 0xD98B4E][i % 4]) }

    /// Somebody has raked them together. It won't last.
    private func heap(_ x: CGFloat, _ y: CGFloat) {
        tube([(x + 34, y - 12), (x + 78, y - 108)], 5, Hue.wood)
        paint(oval(x, y + 2, 66, 9), Hue.walnut.alpha(0.14))
        shape(blob([(x - 60, y + 2), (x - 44, y - 22), (x - 14, y - 44), (x + 16, y - 42), (x + 44, y - 20), (x + 60, y + 2), (x, y + 7)], tension: 0.7), 0xC9743F, shade: 0.12)
        for i in 0..<26 {
            let u = spread(i, 0.7549) * 2 - 1, v = spread(i, 0.5698)
            fallen(x + u * 50, y + 2 - v * 42 * (1 - u * u * 0.7), CGFloat(i * 61), i + 1)
        }
    }

    private func pumpkin(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        moved(x, y, scale: k) {
            paint(oval(0, 0, 26, 5), Hue.walnut.alpha(0.16))
            tube([(0, -28), (2, -36), (7, -39)], 5, Hue.moss, line: 0.8)
            for dx in [-15, 15, -8, 8, 0] as [CGFloat] { shape(oval(dx, -15, 11, 15 - abs(dx) * 0.14), 0xE39A50, shade: 0.1, line: 0.8) }
        }
    }

    /// Somebody gave it their flowerpot for a hat.
    private func snowman(_ x: CGFloat, _ y: CGFloat) {
        moved(x, y) {
            paint(oval(6, 0, 52, 9), 0xC9D3DA)
            for s in [-1, 1] as [CGFloat] { line([(s * 24, -74), (s * 46, -92), (s * 60, -94)], 1.8, Hue.bark); line([(s * 46, -92), (s * 54, -104)], 1.4, Hue.bark) }
            for (dy, r) in [(-32, 37), (-82, 27), (-122, 20)] as [(CGFloat, CGFloat)] { shape(oval(0, dy, r, r * 0.94), Hue.white, shade: 0.12) }
            for dy in [-92, -78, -64] as [CGFloat] { dot(1, dy, 2.6, Hue.walnut) }
            for s in [-1, 1] as [CGFloat] { dot(s * 7, -126, 2.2, Hue.walnut); paint(oval(s * 12, -118, 3.6, 2.2), Hue.rose.alpha(0.6)) }
            line([(-6, -113), (0, -110), (7, -114)], 0.8)
            shape(poly([(-1, -123), (19, -118), (0, -117)]), Hue.apricot, shade: 0, line: 0.7)
            shape(blob([(8, -104), (18, -102), (22, -72), (12, -70)], tension: 0.4), Hue.teal.light, shade: 0.1)
            tube([(-18, -106), (0, -101), (18, -106)], 9, Hue.teal)
            shape(poly([(-12, -162), (12, -162), (16, -140), (-16, -140)]), Hue.terracotta)
            shape(box(-19, -144, 38, 8, 2), Hue.terracotta.light)
        }
    }

    private func pawprint(_ x: CGFloat, _ y: CGFloat) {
        let t: Tone = 0xB4C0CA
        paint(oval(x, y, 4.6, 3.4), t)
        for (dx, dy) in [(-5, -3.6), (-1.8, -6), (2, -6), (5.2, -3.6)] as [(CGFloat, CGFloat)] { dot(x + dx, y + dy, 1.7, t) }
    }
}
