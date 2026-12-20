import CoreGraphics
import Foundation
import HearthInk

/// The ground: a pit in the lawn, and the earth that's still in it.
enum Soil {
    /// Units of the canvas around a cell of 100: room above for high earth, below for its front.
    static let side: CGFloat = 12, top: CGFloat = 20, bottom: CGFloat = 18
    static let canvas = CGSize(width: 100 + side * 2, height: 100 + top + bottom)
    /// How much wider than its cells the pit is drawn, with a cell of 50.
    static let rim: CGFloat = 22

    /// From one layer to five: the deeper, the darker.
    static let tones: [Tone] = [0xC79F70, 0xA97E54, 0x8A6244, 0x6C4A38, 0x51382F]
    static func tone(_ layers: Int) -> Tone { tones[min(max(layers, 1), tones.count) - 1] }
    /// Bits of old pots. They're the lightest thing in any earth, so they can be told by brightness alone.
    static let crumb: Tone = 0xFFF4DC

    /// A number from 0 to 1 that's always the same for the same two.
    static func chance(_ variant: Int, _ k: Int) -> CGFloat {
        var z = UInt64(truncatingIfNeeded: variant &* 7919 &+ k &* 104_729 &+ 17) &* 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z ^= z >> 27
        return CGFloat(z >> 40) / CGFloat(1 << 24)
    }

    /// What lies on top of this earth, from 0 to 11.
    static func turf(_ variant: Int) -> Int { Int(chance(variant, 60) * 11.99) }
    /// One drawing has somebody living there. More than one or two of them in a pit, and nobody's surprised any more.
    static func hasWorm(_ layers: Int, _ variant: Int) -> Bool { variant == 16 && (2...4).contains(layers) }
}

extension Pen {
    func chance(_ variant: Int, _ k: Int) -> CGFloat { Soil.chance(variant, k) }

    /// One cell of earth. High earth reaches up behind its cell and shows its front, so the pit looks like steps.
    func earth(_ layers: Int, variant: Int, crumbs: Int, hole: Bool) {
        let tone = Soil.tone(layers), lift = CGFloat(min(layers, 5) - 1) * 3.4
        func r(_ k: Int, _ low: CGFloat, _ high: CGFloat) -> CGFloat { low + (high - low) * chance(variant, k) }
        func lump(_ dy: CGFloat, _ grow: CGFloat = 0) -> CGPath {
            let j = (0..<12).map { r($0, -2.4, 2.4) }, a = -2 - grow, b = 102 + grow
            return blob([(a + 14, a + j[0]), (36, a - 1 + j[1]), (66, a + j[2]), (b - 14, a + j[3]), (b + j[4] * 0.6, a + 15), (b + j[5] * 0.6, 50), (b + j[6] * 0.6, b - 15), (b - 14, b + j[7]), (64, b + 1 + j[8]), (34, b + j[9]), (a + 14, b + j[10]), (a + j[11] * 0.6, b - 15), (a + j[4] * 0.6, 50), (a + j[5] * 0.6, a + 15)]
                .map { ($0.0, $0.1 + dy) }, tension: 0.72)
        }
        moved(Soil.side, Soil.top) {
            c.beginTransparencyLayer(auxiliaryInfo: nil)
            defer { c.endTransparencyLayer() }
            paint(lump(12, -1), Hue.walnut.alpha(0.2))
            // Its front: one stripe for every layer.
            let front = lump(6)
            shape(front, tone.deep, shade: 0, line: 0) {
                for k in 0..<layers { paint(box(-10, 104 - CGFloat(k + 1) * 3.4 - 1.5, 130, 1.5, 0), Soil.tone(k + 1).mixed(tone.deep, 0.35)) }
            }
            outline(front, 0.75, tone.deep.mixed(Hue.ink, 0.5))
            let top = lump(-lift)
            shape(top, tone, shade: 0.05, line: 0) {
                moved(0, -lift) { turf(layers, variant, tone, r) }
            }
            outline(top, 0.7, tone.deep.mixed(Hue.ink, 0.4))
            if hole { moved(0, -lift) { gap(tone, r) } }
            moved(0, -lift) { for i in 0..<[0, 2, 6][min(crumbs, 2)] { crumb(i, strong: crumbs > 1, hole: hole, r) } }
        }
    }

    /// What can be seen on top: stones, cracks, roots, and now and then somebody who lives there.
    private func turf(_ layers: Int, _ variant: Int, _ tone: Tone, _ r: (Int, CGFloat, CGFloat) -> CGFloat) {
        for k in 0..<7 { let x = r(20 + k, 4, 96), y = r(30 + k, 6, 94); dot(x, y, r(40 + k, 1.1, 2.4), k.isMultiple(of: 2) ? tone.deep.alpha(0.55) : tone.light.alpha(0.6)) }
        for k in 0..<2 { let x = r(50 + k, 10, 70), y = r(54 + k, 12, 88); line([(x, y), (x + 9, y - 2), (x + 19, y + 1)], 0.55, tone.deep.alpha(0.6)) }
        let kind = Soil.turf(variant), x = r(61, 26, 74), y = r(62, 30, 70)
        if Soil.hasWorm(layers, variant) { return worm(x, y + 8, 1) }
        switch (kind, layers) {
        case (0, _), (1, _), (2, 2...):
            let k = r(63, 0.75, 1.1) * (layers > 2 ? 1.15 : 0.85), stone: Tone = [0xB9ADA3, 0xA59B98, 0xC7B8A2][kind]
            shape(blob([(x - 15 * k, y + 3), (x - 9 * k, y - 9 * k), (x + 5 * k, y - 11 * k), (x + 16 * k, y - 2), (x + 11 * k, y + 9 * k), (x - 7 * k, y + 10 * k)], tension: 0.6), stone.mixed(tone, 0.18), shade: 0.2, line: 0.75)
            if kind == 0 { shape(oval(x + 20 * k, y + 11 * k, 5.5 * k, 4.4 * k), stone.mixed(tone, 0.3), shade: 0.15, line: 0.65) }
        case (3, 2...), (4, 3...):
            let root: Tone = Tone(0xD9BE93).mixed(tone, 0.25)
            tube([(-6, y - 14), (18, y - 4), (42, y - 12), (66, y + 2)], 4.4, root, line: 0.6); tube([(42, y - 12), (54, y - 24), (72, y - 26)], 2.8, root, line: 0.5); tube([(22, y - 4), (28, y + 10)], 2.4, root, line: 0.5)
        case (5, 2...): for (dx, dy) in [(-14, -8), (4, 8), (16, -12)] as [(CGFloat, CGFloat)] { shape(oval(x + dx, y + dy, 5.4, 4.2), Tone(0xBDB0A4).mixed(tone, 0.25), shade: 0.15, line: 0.6) }
        case (7, 2...):
            let shell = Tone(0xE3C08C).mixed(tone, 0.15)
            shape(oval(x, y, 11, 10), shell, shade: 0.16, line: 0.75)
            line([(x + 9, y + 2), (x + 2, y + 7), (x - 6, y + 2), (x - 3, y - 5), (x + 4, y - 3), (x + 2, y + 2), (x - 1, y)], 0.8, shell.deep)
        default: break
        }
    }

    /// It had no idea that anybody was up here.
    func worm(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        let pink: Tone = 0xEBA59A
        paint(oval(x, y + 5 * k, 22 * k, 6 * k), Hue.walnut.alpha(0.45))
        tube([(x - 15 * k, y + 4 * k), (x - 13 * k, y - 9 * k), (x - 3 * k, y - 9 * k), (x, y + 2 * k)], 8.5 * k, pink, line: 0.75)
        tube([(x + 10 * k, y + 4 * k), (x + 9 * k, y - 12 * k), (x + 11 * k, y - 24 * k)], 10 * k, pink, line: 0.8)
        for dy in [-4, -9] as [CGFloat] { line([(x + 5 * k, y + dy * k), (x + 13.5 * k, y + (dy + 1) * k)], 0.5, pink.deep) }
        for s in [-1, 1] as [CGFloat] { shape(oval(x + 11 * k + s * 4 * k, y - 26 * k, 3.3 * k, 3.7 * k), Hue.white, shade: 0, line: 0.5); dot(x + 11 * k + s * 4 * k, y - 25.6 * k, 1.6 * k, Hue.ink.deep) }
        shape(oval(x + 11 * k, y - 18.5 * k, 1.9 * k, 2.4 * k), Hue.brick, shade: 0, line: 0.4)
    }

    /// Right above a find they lie thick, so its shape can be seen. Beside it there are only two small ones.
    private func crumb(_ i: Int, strong: Bool, hole: Bool, _ r: (Int, CGFloat, CGFloat) -> CGFloat) {
        // Spread over the cell, around the hole if there is one.
        let spots: [(CGFloat, CGFloat)] = hole ? [(16, 20), (84, 24), (14, 80), (86, 82), (50, 12), (52, 91)] : [(26, 30), (74, 64), (42, 74), (70, 24), (20, 62), (52, 46)]
        let x = spots[i].0 + r(70 + i, -7, 7), y = spots[i].1 + r(80 + i, -6, 6), k = (strong ? 1.2 : 0.72) * r(90 + i, 0.85, 1.15)
        rotated(r(100 + i, 0, 360), x, y) {
            let chip = poly([(x - 8 * k, y + 5 * k), (x - 1 * k, y - 8 * k), (x + 9 * k, y + 3 * k), (x + 2 * k, y + 8 * k)])
            shape(chip, i % 3 == 1 ? Hue.terracotta.light : Soil.crumb, shade: 0, line: 0.95)
        }
    }

    /// A ragged hole in the last layer, so that what's below can be seen.
    private func gap(_ tone: Tone, _ r: (Int, CGFloat, CGFloat) -> CGFloat) {
        let edge = (0..<9).map { i -> (CGFloat, CGFloat) in
            let a = CGFloat(i) / 9 * 2 * .pi, d = r(110 + i, 0.82, 1.14)
            return (50 + cos(a) * 33 * d, 51 + sin(a) * 28 * d)
        }
        let rim = blob(edge, tension: 0.55)
        outline(rim, 5, tone.deep)
        c.saveGState()
        c.setBlendMode(.clear)
        c.addPath(rim)
        c.fillPath()
        c.restoreGState()
        // It's a little dark down there.
        paint(rim, Hue.walnut.alpha(0.3))
        clipped(rim) { outline(blob(edge.map { ($0.0 + 2, $0.1 + 5) }, tension: 0.55), 6, Hue.walnut.alpha(0.4)) }
        outline(rim, 0.8, tone.deep.mixed(Hue.ink, 0.6))
    }

    // MARK: The pit

    /// Cut into the lawn, with pegs and string around it like on a proper dig. A cell is 50 wide.
    func pit(columns: Int, rows: Int, lawn: Tone) {
        let rim = Soil.rim, w = CGFloat(columns) * 50, h = CGFloat(rows) * 50
        weight = 1.5
        moved(rim, rim) {
            func wall(_ d: CGFloat, _ seed: Int) -> CGPath {
                var pts: [(CGFloat, CGFloat)] = []
                let n = columns * 2, m = rows * 2
                func j(_ k: Int) -> CGFloat { chance(seed, k) * 3 - 1.5 }
                for i in 0...n { pts.append((-d + (w + 2 * d) * CGFloat(i) / CGFloat(n), -d + j(i))) }
                for i in 1...m { pts.append((w + d + j(40 + i), -d + (h + 2 * d) * CGFloat(i) / CGFloat(m))) }
                for i in 1...n { pts.append((w + d - (w + 2 * d) * CGFloat(i) / CGFloat(n), h + d + j(80 + i))) }
                for i in 1..<m { pts.append((-d + j(120 + i), h + d - (h + 2 * d) * CGFloat(i) / CGFloat(m))) }
                return blob(pts, tension: 0.6)
            }
            paint(wall(15, 3), lawn.deep.alpha(0.35))
            shape(wall(10, 5), 0x9C7350, shade: 0, line: 0.8)
            let floor = wall(3.5, 9)
            shape(floor, 0xF0DDB8, shade: 0, line: 0.6) {
                for i in 0..<(columns * rows) {
                    let x = CGFloat(i % columns) * 50, y = CGFloat(i / columns) * 50
                    paint(box(x + 1.4, y + 1.4, 47.2, 47.2, 8), (i % columns + i / columns).isMultiple(of: 2) ? 0xE6CDA1 : 0xEDD8B0)
                    for k in 0..<3 { dot(x + 6 + chance(i, k) * 38, y + 6 + chance(i, k + 5) * 38, 0.5 + chance(i, k + 9) * 0.6, Tone(0xB98F62, 0.5)) }
                }
                // The edge throws its shadow on the floor.
                wash(box(-6, -6, w + 12, 18, 0), Hue.walnut.alpha(0.42), Hue.walnut.alpha(0))
                outline(floor, 5, Hue.walnut.alpha(0.3))
            }
            for i in 0...columns { let x = CGFloat(i) * 50; line([(x, -2), (x + 0.4, h + 2)], 0.5, Tone(0xFFF9E8, 0.75)) }
            for i in 0...rows { let y = CGFloat(i) * 50; line([(-2, y), (w + 2, y + 0.4)], 0.5, Tone(0xFFF9E8, 0.75)) }
            for (x, y) in [(-8, -6), (w + 8, -6), (-8, h + 6), (w + 8, h + 6)] as [(CGFloat, CGFloat)] { wood(box(x - 3.4, y - 13, 6.8, 17, 2), Hue.wood, grain: 0); line([(x - 4, y - 8), (x + 4, y - 7)], 1, Tone(0xFFF9E8)) }
        }
    }
}
