import CoreGraphics
import Foundation
import HearthInk

/// Tiers 1 to 3 are loose pieces. Tiers 4 to 11 are the eight looks of a producer.
/// Looks 3, 5 and 8 have an outline of their own, the others add one clear part to the look before.
extension Pen {
    /// When it `rests`, lids are closed, fires are out and shutters are shut.
    func producer(_ chain: String, _ tier: Int, rests: Bool = false) {
        func draw() {
            switch chain {
            case "sew": sewing(tier, rests)
            case "bench": workbench(tier, rests)
            case "pot": waxPot(tier, rests)
            case "hutch": hutch(tier, rests)
            case "oven": oven(tier, rests)
            case "can": wateringCan(tier, rests)
            case "trunk": trunk(tier, rests)
            default: partyBox(tier, rests)
            }
        }
        guard tier > 3 else { return draw() }
        // It starts as a small thing and ends as big as its mat.
        let k = [0.76, 0.82, 0.86, 0.86, 0.88, 0.9, 0.91, 0.93][min(tier, 11) - 4] as CGFloat
        moved(50 - 50 * k, 94 - 94 * k, scale: k) {
            paint(oval(50, 92, 44, 5), Hue.ink.alpha(0.13))
            draw()
        }
    }

    // MARK: What several of them are made of

    func knob(_ x: CGFloat, _ y: CGFloat) { shape(oval(x, y, 2.6, 2.6), Hue.brass, shade: 0, line: 0.6) }

    /// Woven willow, green while it's fresh. `rim` runs along its edge.
    func wicker(_ p: CGPath, rim: [(CGFloat, CGFloat)] = [], fresh: Bool = false) {
        let b = p.boundingBoxOfPath
        shape(p, fresh ? 0xDDD6A4 : Hue.straw, shade: 0.15) {
            for r in 0..<7 { for c in 0..<14 where (r + c).isMultiple(of: 2) { paint(box(b.minX + CGFloat(c) * 7, b.minY + CGFloat(r) * 7, 6.4, 6, 2), fresh ? 0x9FA368 : Hue.bark.alpha(0.33)) } }
        }
        if !rim.isEmpty { tube(rim, 6, fresh ? 0xC6BE86 : PaintBox.wood.pale) }
    }

    /// A reel of thread standing at (x, y).
    func reel(_ x: CGFloat, _ y: CGFloat, _ t: Tone, _ k: CGFloat = 1) {
        shape(box(x - 5 * k, y - 15 * k, 10 * k, 13 * k, 2), t, shade: 0.2, line: 0.8)
        for d in [-18, -4] as [CGFloat] { shape(box(x - 6.5 * k, y + d * k, 13 * k, 4 * k, 2), Hue.cream, shade: 0, line: 0.8) }
    }

    /// Straight sides under a round top that rises by `rise`. Its foot is at `y + h`.
    func arch(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, rise: CGFloat? = nil) -> CGPath {
        let r = rise ?? w / 2, k: CGFloat = 0.552
        return path { p in
            p.move(to: CGPoint(x: x, y: y + h))
            p.addLine(to: CGPoint(x: x, y: y + r))
            p.addCurve(to: CGPoint(x: x + w / 2, y: y), control1: CGPoint(x: x, y: y + r * (1 - k)), control2: CGPoint(x: x + w / 2 * (1 - k), y: y))
            p.addCurve(to: CGPoint(x: x + w, y: y + r), control1: CGPoint(x: x + w / 2 * (1 + k), y: y), control2: CGPoint(x: x + w, y: y + r * (1 - k)))
            p.addLine(to: CGPoint(x: x + w, y: y + h))
            p.closeSubpath()
        }
    }

    /// An awning of `n` scallops, from `x` to `x + w`.
    func awning(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ n: Int, _ a: Tone, _ b: Tone = Hue.white, high: CGFloat = 20) {
        let k = w / CGFloat(n)
        for i in 0..<n { let l = x + CGFloat(i) * k; shape(blob([(l, y), (l + k, y), (l + k, y + high * 0.65), (l + k / 2, y + high), (l, y + high * 0.65)], tension: 0.4), i.isMultiple(of: 2) ? a : b, shade: 0.08) }
    }

    /// A window with warm light in it, or with its curtains drawn.
    func window(_ p: CGPath, dark: Bool, inside: () -> Void = {}) {
        let b = p.boundingBoxOfPath
        shape(p, dark ? Hue.unlit : Hue.lamplight, shade: 0, line: 0.9) {
            if dark {
                for s in [-1, 1] as [CGFloat] { let x = b.midX + s * b.width * 0.5; shape(blob([(x, b.minY - 3), (b.midX + s * b.width * 0.06, b.minY - 3), (b.midX + s * b.width * 0.16, b.midY), (b.midX + s * b.width * 0.08, b.maxY + 3), (x, b.maxY + 3)], tension: 0.5), Hue.cream, shade: 0.1, line: 0.7) }
            } else {
                glow(b.midX, b.midY, max(b.width, b.height) * 0.75, Hue.sunshine, 0.6)
                inside()
            }
        }
    }

    func note(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) { paint(oval(x, y, 3.2 * k, 2.5 * k), ink); line([(x + 2.6 * k, y), (x + 2.6 * k, y - 12 * k), (x + 8 * k, y - 9 * k)], 1, smooth: false) }

    /// Small bulbs, for evenings.
    func lights(_ pts: [(CGFloat, CGFloat)], lit: Bool) {
        for (x, y) in pts { if lit { glow(x, y, 9, Hue.sunshine, 0.8) }; shape(oval(x, y, 2.8, 2.8), lit ? 0xFFE993 : Hue.silver, shade: 0, line: 0.6) }
    }

    /// Boards nailed side by side.
    func planks(_ p: CGPath, _ t: Tone, _ n: Int) {
        let b = p.boundingBoxOfPath
        shape(p, t, shade: 0.1) { for i in 1..<n { let x = b.minX + b.width * CGFloat(i) / CGFloat(n); line([(x, b.minY), (x, b.maxY)], 0.6, t.deep) } }
    }

    /// A roof of overlapping shingles.
    func shingles(_ p: CGPath, _ t: Tone, _ size: CGFloat = 8) {
        let b = p.boundingBoxOfPath
        shape(p, t, shade: 0.08) {
            for (r, y) in stride(from: b.maxY, to: b.minY - size, by: -size * 0.8).enumerated() {
                for x in stride(from: b.minX - (r.isMultiple(of: 2) ? size : size / 2), to: b.maxX + size, by: size) { line([(x, y - size * 0.8), (x + size * 0.06, y - size * 0.2), (x + size / 2, y), (x + size * 0.94, y - size * 0.2), (x + size, y - size * 0.8)], 0.55, t.deep) }
            }
        }
    }

    /// Water under a mill, around a lighthouse.
    func stream(_ y: CGFloat) {
        shape(blob([(2, y + 2), (15, y - 2), (30, y + 2), (48, y - 2), (66, y + 2), (84, y - 2), (98, y + 2), (95, y + 11), (50, y + 12), (5, y + 11)], tension: 0.6), PaintBox.clay.main, shade: 0.06) {
            for (x, d) in [(16, 6), (46, 5), (74, 7)] as [(CGFloat, CGFloat)] { line([(x - 7, y + d), (x, y + d - 2), (x + 7, y + d)], 1, Hue.white) }
        }
    }

    /// Bricks in rows, laid into a shape.
    func bricks(_ p: CGPath, _ t: Tone, _ high: CGFloat = 9) {
        let b = p.boundingBoxOfPath
        shape(p, t, shade: 0.14) {
            for (r, y) in stride(from: b.maxY, to: b.minY - high, by: -high).enumerated() {
                line([(b.minX, y), (b.maxX, y)], 0.6, t.deep)
                for x in stride(from: b.minX + (r.isMultiple(of: 2) ? high * 0.4 : high * 1.15), to: b.maxX, by: high * 1.5) { line([(x, y), (x, y - high)], 0.6, t.deep) }
            }
        }
    }
}
