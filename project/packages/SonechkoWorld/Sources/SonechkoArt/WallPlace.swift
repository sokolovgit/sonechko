import CoreGraphics
import Foundation
import HearthInk

extension Place {
    /// Behind the school: everybody stands on the line at `wallGround`, and the lawn goes on below it.
    public static let wallSize = CGSize(width: 402, height: 940)
    public static let wallGround: CGFloat = 420
    static let postcardTop: CGFloat = 168
    /// The line on a postcard where somebody's feet are, from 0 to 1.
    public static let postcardGround: CGFloat = (wallGround - 6 - postcardTop) / 268
}

/// The school, the wall, the tent and whatever has been dug free so far.
extension Pen {
    /// The part of it that fits on a postcard. Canvas 402 × 268.
    func postcardView(_ step: Int, _ season: Season) { clipped(box(0, 0, 402, 268, 0)) { moved(0, -Place.postcardTop) { behindTheSchool(step, season) } } }

    /// `step` counts finished pits, from 0 for a bit of wall in the grass to 5 for the whole kitchen. After that the children take over.
    func behindTheSchool(_ step: Int, _ season: Season) {
        weight = 1.5
        let lawn = Place.lawn(season, .day), sky = Place.sky(season, .day), w = Place.wallSize.width, isWinter = season == .winter
        wash(box(-4, -4, w + 8, 330, 0), sky.top, sky.horizon)
        glow(338, 112, 92, Hue.sunshine, 0.55); dot(338, 112, 21, Hue.sunshine)
        for (x, y, k) in [(96, 108, 0.62), (250, 150, 0.5), (200, 60, 0.7)] as [(CGFloat, CGFloat, CGFloat)] { paint(blob([(x - 60 * k, y + 12 * k), (x - 40 * k, y - 12 * k), (x - 12 * k, y - 24 * k), (x + 16 * k, y - 16 * k), (x + 42 * k, y - 8 * k), (x + 62 * k, y + 12 * k), (x, y + 18 * k)], tension: 0.9), Hue.white.alpha(0.85)) }
        paint(blob([(-20, 330), (-20, 268), (70, 246), (170, 266), (270, 242), (360, 262), (430, 250), (430, 330)], tension: 0.6), lawn.mixed(sky.horizon, 0.5))
        for (x, k) in [(196, 0.95), (236, 0.72), (392, 1.15)] as [(CGFloat, CGFloat)] { tree(x, 300, k, season) }
        school(isWinter)
        paint(blob([(-20, 960), (-20, 300), (90, 296), (210, 301), (320, 296), (430, 301), (430, 960)], tension: 0.5), lawn)
        fence(isWinter)
        bicycles()
        ruin(step, season)
        meadow(season, lawn)
        tent(isWinter)
        if step > 5 { flags() }
        football(134, 398, 11)
    }

    private func school(_ isWinter: Bool) {
        shape(box(8, 176, 168, 128, 2), 0xF8E6C6, shade: 0.05, line: 0.8)
        shape(poly([(-4, 180), (14, 144), (170, 144), (188, 180)]), Hue.terracotta, shade: 0, line: 0.8) { for y in [153, 162, 171] as [CGFloat] { line([(-4, y), (190, y)], 0.45, Hue.brick) } }
        if isWinter { paint(blob([(2, 170), (14, 141), (170, 141), (182, 168), (150, 160), (110, 166), (70, 158), (30, 166)], tension: 0.5), Hue.white) }
        shape(poly([(68, 178), (92, 146), (116, 178)]), 0xF8E6C6, shade: 0, line: 0.8)
        shape(oval(92, 166, 7, 7), Hue.white, shade: 0, line: 0.7); line([(92, 166), (92, 161.5)], 0.6); line([(92, 166), (95, 167.5)], 0.6)
        // Paper stars on the windows.
        for (i, x) in [20, 50, 116, 146].enumerated() {
            for (j, y) in [190, 236].enumerated() {
                let x = CGFloat(x), y = CGFloat(y)
                shape(box(x, y, 19, 28, 1.5), Hue.white, shade: 0, line: 0.6)
                paint(box(x + 2, y + 2, 15, 24, 1), Hue.sky); line([(x + 9.5, y + 2), (x + 9.5, y + 26)], 0.7, Hue.white); line([(x + 2, y + 13), (x + 17, y + 13)], 0.7, Hue.white)
                if (i + j * 3) % 4 == 1 { star(x + 5.5, y + 8, 3.2, Hue.sunshine, line: 0) } else if (i + j) % 3 == 0 { paint(oval(x + 13, y + 20, 2.6, 2.6), Hue.terracotta) }
            }
        }
        shape(blob([(82, 300), (82, 262), (92, 252), (102, 262), (102, 300)], tension: 0.5), Hue.teal, shade: 0.08, line: 0.8); dot(98, 280, 1.2, Hue.sunshine)
    }

    private func fence(_ isWinter: Bool) {
        for x in stride(from: CGFloat(182), to: 410, by: 12) { shape(poly([(x, 306), (x, 284), (x + 3.5, 279), (x + 7, 284), (x + 7, 306)]), isWinter ? Hue.white : Hue.oat, shade: 0, line: 0.5) }
        for y in [288, 298] as [CGFloat] { shape(box(178, y, 230, 3.4, 1), Hue.oat, shade: 0, line: 0.45) }
    }

    private func bicycles() {
        for (x, y, t) in [(22, 320, Hue.terracotta), (102, 316, Hue.sea)] as [(CGFloat, CGFloat, Tone)] {
            for dx in [-12, 12] as [CGFloat] { outline(oval(x + dx, y, 9, 9), 1.1); outline(oval(x + dx, y, 7.4, 7.4), 0.35, Hue.slate); dot(x + dx, y, 1.3) }
            line([(x - 12, y), (x - 5, y - 13), (x + 8, y - 13), (x, y), (x - 12, y)], 1.3, t, smooth: false); line([(x, y), (x - 5, y - 15)], 1.3, t); line([(x + 12, y), (x + 7, y - 17), (x + 12, y - 19)], 1.3, t, smooth: false); line([(x - 9, y - 16), (x - 1, y - 16)], 1.7)
        }
    }

    // MARK: The wall

    /// Rows of stones inside a shape, bottom up, with a brick here and there.
    func masonry(_ region: CGPath, _ seed: Int) {
        let b = region.boundingBoxOfPath, mortar: Tone = 0xC9B394
        shape(region, mortar, shade: 0, line: 0) {
            var row = 0, y = b.maxY
            while y > b.minY - 12 {
                let h = 11 + chance(seed, row) * 4
                var x = b.minX - 14 * chance(seed, row + 40), k = 0
                while x < b.maxX {
                    let w = 15 + chance(seed + row, k) * 16, roll = chance(seed + row, k + 60), stone: Tone = roll > 0.82 ? Hue.terracotta : roll > 0.7 ? Hue.brick : [0xD9CBB8, 0xCDBDAA, 0xE2D5C0, 0xC2B5A8][Int(roll * 23) % 4]
                    shape(box(x + 0.8, y - h + 0.8, w - 1.6, h - 1.6, 3.4), stone, shade: 0.14, line: 0.5)
                    (x, k) = (x + w, k + 1)
                }
                (y, row) = (y - h, row + 1)
            }
        }
        outline(region, 0.9)
    }

    private func ruin(_ step: Int, _ season: Season) {
        let high: CGFloat = [264, 240, 226, 222, 218][min(step, 4)], base: CGFloat = 348, left: CGFloat = step > 2 ? 104 : 116, right: CGFloat = step > 1 ? 312 : 286
        // Whoever found it wants to see everything.
        for (i, x) in ([152, 204, 256] as [CGFloat]).enumerated() where step > 5 || i != 1 || step > 0 { crowned(x, high + [2, -7, 1][i], i) }
        let top: [(CGFloat, CGFloat)] = [(left, high + 34), (left + 9, high + 18), (left + 28, high + 17), (left + 32, high + 4), (left + 62, high + 3), (left + 70, high - 2), (right - 92, high), (right - 84, high + 7), (right - 52, high + 5), (right - 44, high + 16), (right - 16, high + 18), (right - 10, high + 34), (right, high + 38)]
        paint(oval((left + right) / 2, base, (right - left) / 2 + 12, 9), Hue.walnut.alpha(0.22))
        masonry(poly(top + [(right + 2, base), (left - 2, base)]), 3)
        if step > 0 { hearth(x: 176, base: base, pot: step > 1) }
        if step > 1 { niche(264, 288, full: step > 2) }
        if step > 3 { cellar(128, base) }
        let grass = Place.lawn(season, .day)
        if season == .winter {
            paint(blob([(left - 2, high + 36), (left + 12, high + 14), (left + 34, high + 1), (left + 70, high - 6), (right - 84, high - 3), (right - 46, high + 8), (right - 12, high + 16), (right + 2, high + 38), (right - 16, high + 26), (right - 60, high + 14), (left + 74, high + 6), (left + 34, high + 14), (left + 12, high + 26)], tension: 0.5), Hue.white)
        } else {
            for (i, p) in top.dropFirst().dropLast().enumerated() where step < 2 || i.isMultiple(of: 3) {
                for d in [-5, -1, 3, 7] as [CGFloat] { line([(p.0 + d, p.1 + 1), (p.0 + d * 1.5, p.1 - 8 - chance(i, Int(d) + 9) * 6)], 0.9, i.isMultiple(of: 2) ? grass.deep : Hue.moss) }
            }
            if step < 3 { line([(left + 78, high + 2), (left + 79, high - 11)], 0.7, Hue.moss); flower(left + 79, high - 14, 4.6, Hue.white, petals: 6) }
        }
    }

    /// Where the fire was, everything is still black.
    private func hearth(x: CGFloat, base: CGFloat, pot: Bool) {
        c.saveGState()
        c.addPath(box(x - 46, base - 92, 92, 92, 0))
        c.clip()
        glow(x, base - 34, 56, 0x3E3238, 0.85); glow(x, base - 62, 40, 0x3E3238, 0.6)
        c.restoreGState()
        let arch = blob([(x - 23, base + 1), (x - 23, base - 28), (x - 15, base - 43), (x, base - 49), (x + 15, base - 43), (x + 23, base - 28), (x + 23, base + 1)], tension: 0.5)
        for k in 0..<9 { let a = CGFloat.pi + CGFloat(k) / 8 * .pi; rotated(a * 180 / .pi + 90, x + cos(a) * 26, base - 26 + sin(a) * 25) { shape(box(x + cos(a) * 26 - 4.6, base - 26 + sin(a) * 25 - 6, 9.2, 12, 2), k.isMultiple(of: 2) ? Hue.brick : Hue.terracotta, shade: 0.1, line: 0.55) } }
        shape(arch, 0x3A2E33, shade: 0, line: 0.8)
        for dx in [-11, 0, 10] as [CGFloat] { shape(box(x + dx - 6, base - 7, 13, 5, 2), Hue.walnut, shade: 0, line: 0.5) }
        guard pot else { return }
        tube([(x, base - 46), (x, base - 26)], 1.6, Hue.iron, line: 0.4)
        shape(blob([(x - 12, base - 25), (x + 12, base - 25), (x + 10, base - 11), (x, base - 7), (x - 10, base - 11)], tension: 0.6), Hue.iron, line: 0.7)
    }

    private func niche(_ x: CGFloat, _ y: CGFloat, full: Bool) {
        shape(box(x - 25, y - 24, 50, 46, 4), 0x5B463F, shade: 0, line: 0.8)
        wood(box(x - 27, y - 2, 54, 4.5, 1), Hue.wood, grain: 0); wood(box(x - 28, y + 20, 56, 5, 1), Hue.wood, grain: 0)
        shape(blob([(x - 19, y - 14), (x - 7, y - 14), (x - 5, y - 6), (x - 9, y - 2), (x - 17, y - 2), (x - 21, y - 6)], tension: 0.5), Hue.terracotta, line: 0.6)
        shape(poly([(x - 18, y + 20), (x - 11, y + 8), (x - 3, y + 20)]), Hue.terracotta, shade: 0, line: 0.6)
        guard full else { return }
        shape(blob([(x + 4, y - 17), (x + 16, y - 17), (x + 18, y - 7), (x + 14, y - 2), (x + 6, y - 2), (x + 2, y - 7)], tension: 0.5), Hue.teal, line: 0.6)
        shape(blob([(x + 3, y + 8), (x + 19, y + 8), (x + 16, y + 20), (x + 6, y + 20)], tension: 0.4), Hue.cream, line: 0.6)
    }

    private func cellar(_ x: CGFloat, _ base: CGFloat) {
        shape(blob([(x - 17, base + 2), (x - 17, base - 26), (x, base - 42), (x + 17, base - 26), (x + 17, base + 2)], tension: 0.55), 0x2F2730, shade: 0, line: 1)
        for k in 0..<3 { let y = base - 2 - CGFloat(k) * 8, d = 15 - CGFloat(k) * 2.5; shape(box(x - d, y - 4, d * 2, 5, 1), Tone(0xA79B94).mixed(0x2F2730, 0.15 + Double(k) * 0.22), shade: 0, line: 0.5) }
    }

    /// A child with a paper crown, who still hopes for a castle.
    private func crowned(_ x: CGFloat, _ y: CGFloat, _ i: Int) {
        let look = [PersonLook(build: .child, skin: 1, hair: 7, hairColor: 2, outfit: 4, color: 1), PersonLook(build: .child, skin: 4, hair: 4, hairColor: 0, outfit: 5, color: 2), PersonLook(build: .child, skin: 2, hair: 6, hairColor: 4, outfit: 0, color: 5)][i]
        moved(x, y, scale: 0.52) {
            head(look, 0, 0, 1, [Mood.happy, .surprised, .love][i], blink: false, turn: [0.4, 0, -0.4][i])
            shape(poly([(-23, -18), (-27, -44), (-13, -32), (0, -50), (13, -32), (27, -44), (23, -18)]), [Hue.sunshine, Hue.rose, Hue.sky][i], shade: 0.06, line: 0.55); dot(0, -29, 3.4, Hue.terracotta)
        }
        for s in [-1, 1] as [CGFloat] { shape(oval(x + s * 15, y + 17, 4, 4.6), look.skinTone, shade: 0, line: 0.6) }
    }

    // MARK: On the lawn

    private func tent(_ isWinter: Bool) {
        let x: CGFloat = 352, y: CGFloat = 352
        paint(oval(x, y, 58, 8), Hue.walnut.alpha(0.2))
        line([(x, y - 96), (x, y - 118)], 1.2, Hue.bark); shape(blob([(x + 1, y - 118), (x + 20, y - 114), (x + 13, y - 109), (x + 19, y - 104), (x + 1, y - 105)], tension: 0.3), Hue.terracotta, shade: 0, line: 0.7)
        shape(blob([(x, y - 100), (x + 24, y - 70), (x + 44, y - 46), (x + 54, y), (x - 54, y), (x - 44, y - 46), (x - 24, y - 70)], tension: 0.22), Hue.steel, shade: 0.08) {
            for (a, b) in [(-46, -30), (-14, -4), (22, 36)] as [(CGFloat, CGFloat)] { paint(poly([(x, y - 106), (x + a, y + 4), (x + b, y + 4)]), Hue.cream) }
        }
        shape(blob([(x, y - 70), (x + 17, y), (x - 17, y)], tension: 0.12), Hue.steelDeep.deep, shade: 0, line: 0.9)
        shape(blob([(x, y - 70), (x - 8, y - 26), (x - 27, y), (x - 13, y), (x - 2, y - 28)], tension: 0.35), Hue.cream, shade: 0.08, line: 0.8)
        shape(blob([(x - 25, y - 70), (x, y - 101), (x + 25, y - 70), (x + 46, y - 47), (x + 38, y - 39), (x + 28, y - 47), (x + 18, y - 40), (x + 9, y - 50), (x, y - 43), (x - 9, y - 50), (x - 18, y - 40), (x - 28, y - 47), (x - 38, y - 39), (x - 46, y - 47)], tension: 0.25), isWinter ? Hue.white : Hue.steel, shade: 0.05)
    }

    func football(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        paint(oval(x, y + r * 0.9, r * 1.1, r * 0.3), Hue.walnut.alpha(0.25))
        shape(oval(x, y, r, r), Hue.white, shade: 0.18) {
            func patch(_ dx: CGFloat, _ dy: CGFloat, _ k: CGFloat) { paint(poly((0..<5).map { i in let a = CGFloat(i) / 5 * 2 * .pi - .pi / 2; return (x + dx * r + cos(a) * r * k, y + dy * r + sin(a) * r * k) }), Hue.iron) }
            patch(-0.05, -0.05, 0.36); patch(0.85, -0.5, 0.3); patch(-0.95, -0.35, 0.3); patch(0.5, 0.88, 0.3); patch(-0.6, 0.85, 0.3); patch(0, -1.05, 0.3)
        }
    }

    private func flags() {
        let rope: [(CGFloat, CGFloat)] = [(96, 226), (204, 250), (312, 226)]
        line(rope, 0.7, Hue.bark)
        for k in 0..<9 { let t = (CGFloat(k) + 0.5) / 9, x = 96 + 216 * t, y = 226 + sin(t * .pi) * 24; shape(poly([(x - 8, y - 1), (x + 8, y - 1), (x, y + 13)]), [Hue.sunshine, Hue.sky, Hue.terracotta, Hue.white][k % 4], shade: 0, line: 0.6) }
    }

    /// Tufts and small flowers, all the way down past the pit.
    private func meadow(_ season: Season, _ lawn: Tone) {
        for i in 0..<150 {
            let x = chance(i, 1) * 402, y = 314 + chance(i, 2) * 620
            guard !(y < 350 && x > 100 && x < 320) else { continue }
            for d in [-3.5, 0, 4] as [CGFloat] { line([(x + d, y), (x + d * 1.5, y - 8)], 0.55, lawn.deep.alpha(0.5)) }
            switch season {
            case .spring, .summer: if i.isMultiple(of: 4) { flower(x + 13, y - 3, 3.6, [Hue.white, Hue.blush, Hue.sunshine][i / 4 % 3], petals: 5) }
            case .autumn: if i.isMultiple(of: 3) { leafAt(x + 10, y, CGFloat(i * 40), 8, i.isMultiple(of: 2) ? 0xC9743F : 0xE3B45C) }
            case .winter: if i.isMultiple(of: 5) { paint(oval(x, y, 22, 4), Hue.sky.alpha(0.35)) }
            }
        }
    }
}
