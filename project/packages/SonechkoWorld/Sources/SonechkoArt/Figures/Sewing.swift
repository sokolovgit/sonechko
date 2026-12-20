import CoreGraphics
import Foundation
import HearthFigure
import HearthInk

/// What many garments need: buttons, pockets, ruffles, stitches.
extension Pen {
    typealias Spot = (CGFloat, CGFloat)

    func button(_ p: Spot, _ r: CGFloat = 1.7, _ tone: Tone) {
        shape(oval(p.0, p.1, r, r * 0.92), tone, shade: 0, line: 0.42)
        for k in [-1, 1] as [CGFloat] { dot(p.0 + k * r * 0.32, p.1, r * 0.17) }
    }

    /// A patch pocket with a hem. `p` is the middle of its upper edge.
    func pocket(_ p: Spot, _ wide: CGFloat, _ tall: CGFloat, _ tone: Tone, flap: Bool = false) {
        let w = wide / 2
        shape(blob([(p.0 - w, p.1), (p.0 + w, p.1), (p.0 + w * 0.96, p.1 + tall * 0.8), (p.0 + w * 0.55, p.1 + tall), (p.0 - w * 0.55, p.1 + tall), (p.0 - w * 0.96, p.1 + tall * 0.8)], tension: 0.25), tone, shade: 0, line: 0.55)
        if flap {
            shape(blob([(p.0 - w - 0.6, p.1 - 0.6), (p.0 + w + 0.6, p.1 - 0.6), (p.0 + w + 0.4, p.1 + tall * 0.34), (p.0, p.1 + tall * 0.52), (p.0 - w - 0.4, p.1 + tall * 0.34)], tension: 0.2), tone, shade: 0, line: 0.6)
        } else {
            line([(p.0 - w + 0.6, p.1 + tall * 0.24), (p.0 + w - 0.6, p.1 + tall * 0.24)], 0.4, tone.deep)
        }
    }

    /// A strap over a shoulder, to a point in front or behind. A negative `end` is on the other side. Both halves meet on top of the shoulder.
    func strap(_ c: Unrolled, _ side: CGFloat, to end: Spot, wide: CGFloat, back: Bool = false) {
        let edges = [-1, 1].map { (e: CGFloat) -> [Spot] in
            let x: CGFloat = 11.4 + e * wide / 2, foot: CGFloat = end.0 + e * wide / 2, y = c.below(x)
            return (0...6).map { k in let t = CGFloat(k) / 6; return c.at(side * (x + (foot - x) * t), y + (end.1 - y) * t, back: back) }
        }
        c.cover(poly(edges[0] + edges[1].reversed()), self)
        for edge in edges + [edges.map { $0[6] }] { line(edge, 0.75) }
    }

    /// Covers all of it but an opening in front, given by its right side from the neck down. Or only the line along it.
    func open(_ c: Unrolled, _ side: [Spot], line edge: Bool = false) {
        let left = side.map { (-$0.0, $0.1) }, half = c.around / 2 + 2
        if edge { for s in [left, side] { line(s, 0.95) } } else { c.cover(poly([(-half, -2)] + left + side.reversed() + [(half, -2), (half, c.height + 2), (-half, c.height + 2)]), self) }
    }

    /// A line once round, like a seam.
    func round(_ c: Unrolled, _ y: CGFloat, _ scale: CGFloat = 0.6, _ tone: Tone? = nil) { line((-1...15).map { ((CGFloat($0) / 14 - 0.5) * c.around, y) }, scale, tone) }
    func band(_ c: Unrolled, _ y: CGFloat, _ tall: CGFloat, _ tone: Tone) { paint(box(-c.around / 2 - 1, y, c.around + 2, tall, 0), tone) }

    /// Knitted ribs between two heights.
    func ribs(_ c: Unrolled, _ from: CGFloat, _ to: CGFloat, every: CGFloat = 4, _ tone: Tone? = nil) {
        let n = (c.around / every).rounded()
        for k in 0..<Int(n) { let x = (CGFloat(k) / n - 0.5) * c.around; line([(x, from), (x, to)], 0.42, tone ?? c.tone.deep) }
    }

    /// Short folds, longer and shorter by turns.
    func folds(_ c: Unrolled, _ from: CGFloat, _ long: CGFloat, every: CGFloat, up: Bool = false, _ tone: Tone? = nil) {
        let n = (c.around / every).rounded()
        for k in 0..<Int(n) {
            let x = (CGFloat(k) / n - 0.5) * c.around + every * 0.3, l = long * [1, 0.6, 0.85, 0.5][k % 4] * (up ? -1 : 1)
            line([(x, from), (x + (k.isMultiple(of: 2) ? 0.6 : -0.6), from + l / 2), (x, from + l)], 0.5, tone ?? c.tone.deep)
        }
    }

    /// A scalloped edge once round: the cloth above it, its line, and a fold in every dip. Nothing below.
    func scallops(_ c: Unrolled, from: CGFloat, to low: CGFloat, waves: Int, deep: CGFloat = 2.2, _ tone: Tone? = nil) {
        let step = c.around / CGFloat(waves), start = -CGFloat(waves) / 2
        var hem: [Spot] = []
        for k in -1...waves {
            let x: CGFloat = (CGFloat(k) + start) * step, side: CGFloat = low - deep * 0.15
            hem += [(x, low - deep), (x + step * 0.22, side), (x + step * 0.5, low), (x + step * 0.78, side)]
        }
        let cloth = blob(hem, closed: false, tension: 0.8), whole = CGMutablePath()
        whole.addPath(cloth)
        whole.addLine(to: CGPoint(x: c.around, y: from))
        whole.addLine(to: CGPoint(x: -c.around, y: from))
        whole.closeSubpath()
        if let tone { paint(whole, tone) } else { c.cover(whole, self) }
        outline(cloth, 0.95)
        for k in 0..<waves {
            let x: CGFloat = (CGFloat(k) + start) * step, dip: CGFloat = low - deep
            line([(x, dip - 0.4), (x + 0.5, dip - (dip - from) * 0.5)], 0.5, (tone ?? c.tone).deep)
        }
    }

    /// A pattern in little crosses, written down row by row. A dot is bare cloth, every other sign has a colour.
    func stitches(_ rows: [String], _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ tones: [Character: Tone]) {
        var all: [Character: CGMutablePath] = [:]
        let r = size * 0.56, t = size * 0.24
        let cross = [(-r, -r + t), (-r + t, -r), (0, -t), (r - t, -r), (r, -r + t), (t, 0), (r, r - t), (r - t, r), (0, t), (-r + t, r), (-r, r - t), (-t, 0)].map { (p: Spot) in CGPoint(x: p.0, y: p.1) }
        for (j, row) in rows.enumerated() {
            for (i, sign) in row.enumerated() where tones[sign] != nil {
                let path = all[sign] ?? CGMutablePath()
                path.addLines(between: cross, transform: CGAffineTransform(translationX: x + (CGFloat(i) + 0.5) * size, y: y + (CGFloat(j) + 0.5) * size))
                path.closeSubpath()
                all[sign] = path
            }
        }
        for (sign, path) in all {
            c.addPath(path)
            c.setFillColor(tones[sign]!.cg)
            c.fillPath()
        }
    }
    /// The same over and over, once round.
    func stitches(_ rows: [String], round cloth: Unrolled, _ y: CGFloat, _ size: CGFloat, _ tones: [Character: Tone]) {
        let long = CGFloat(rows[0].count), n = max(1, (cloth.around / (long * size)).rounded()), own = cloth.around / (n * long)
        c.saveGState()
        c.translateBy(x: -cloth.around / 2, y: y)
        c.scaleBy(x: own / size, y: 1)
        stitches(rows.map { String(repeating: $0, count: Int(n)) }, 0, 0, size, tones)
        c.restoreGState()
    }

    /// A rose as it's painted on chests and printed on kerchiefs, with two leaves.
    func rose(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ tone: Tone, leaves: CGFloat = 0) {
        rotated(leaves, x, y) {
            for k in [-1, 1] as [CGFloat] { shape(blob([(x + k * r * 0.6, y + r * 0.3), (x + k * r * 1.5, y - r * 0.2), (x + k * r * 2, y + r * 0.3), (x + k * r * 1.3, y + r * 0.8)], tension: 0.7), Hue.moss, shade: 0, line: 0.28) }
        }
        for k in 0..<5 {
            let a = (CGFloat(k) / 5 * 360 - 90) * .pi / 180
            shape(oval(x + cos(a) * r * 0.55, y + sin(a) * r * 0.52, r * 0.62, r * 0.6), tone, shade: 0, line: 0.3)
        }
        paint(oval(x, y, r * 0.62, r * 0.6), tone)
        line([(x + r * 0.42, y - r * 0.1), (x, y - r * 0.42), (x - r * 0.4, y), (x, y + r * 0.34), (x + r * 0.22, y + r * 0.04), (x, y - r * 0.1)], 0.42, tone.deep)
    }

    /// The middle of a flower that's 16 wide.
    func bloom(_ b: Garment.Bloom, _ heart: Tone) {
        let turn = 360 / CGFloat(b.petals)
        for k in 0..<b.petals {
            rotated(CGFloat(k) * turn, 0, 0) {
                paint(oval(0, -5.4, 1.5, 1.9), b.tone.light)
                line([(0, -2.6), (0, -5)], 0.4, b.tone.deep)
            }
            rotated((CGFloat(k) + 0.5) * turn, 0, 0) { line([(0, -2.8), (0, -6)], 0.55, b.tone.deep) }
        }
        shape(oval(0, 0, 2.7, 2.7), heart, shade: 0.2, line: 0.45)
        for k in 0..<4 { let a = CGFloat(k) * 1.6; dot(cos(a) * 1.2, sin(a) * 1.2, 0.3, heart.deep) }
    }
}

extension Tone {
    /// How different two colours look, from 0 to about 1.7.
    func apart(from o: Tone) -> Double { ((r - o.r) * (r - o.r) + (g - o.g) * (g - o.g) + (b - o.b) * (b - o.b)).squareRoot() }
    /// The one of them that can be seen best on this colour.
    func clearest(_ others: [Tone]) -> Tone { others.max { apart(from: $0) < apart(from: $1) }! }
}

extension Garment {
    /// Nobody wears a hat over a hood. It lies on the back then.
    static func hoodsDown(_ worn: [Garment]) -> [Garment] {
        guard worn.contains(where: { $0.slot == .hat }) else { return worn }
        return worn.map { g in
            guard g.slot == .coat, g.shell != nil else { return g }
            var g = g
            g.shell = nil
            g.trims.append(Body(widths: [V2(13, 70.5), V2(20, 67), V2(21.5, 62), V2(17.5, 56.5)], depth: 0.95, shade: 3) { pen, c in
                c.cover(pen)
                pen.round(c, c.height * 0.45, 0.5, c.tone.deep)
            })
            return g
        }
    }

    /// What goes round the back of the neck, from one side in front to the other. `end` is the one on our right.
    static func round(neck end: V3, wide: Float) -> Strand {
        let half = [end, V3(9.8, 69.4, -5)]
        return Strand(path: half.map { V3(-$0.x, $0.y, $0.z) } + [V3(0, 70.6, -10.4)] + half.reversed(), wide: Array(repeating: wide, count: 5), stiff: true, turn: 180, draw: { pen, c in if wide > 1 { pen.band(c, -1, c.height + 2, c.tone.light) } })
    }

    /// Two loops, a knot and two ends that swing, tied at a point in front of somebody or behind them.
    static func bow(at p: V3, wide: Float, tall: Float, long: Float, tone: Tone? = nil, dye: (@Sendable (Tone, Tone) -> Tone)? = nil) -> [Strand] {
        let z = p.z + (p.z < 0 ? -1.5 : 1.5)
        let ends = [-1, 1].map { (s: Float) in
            Strand(path: [V3(p.x + s, p.y - 1, p.z), V3(p.x + s * 3, p.y - long * 0.5, z), V3(p.x + s * 4.5, p.y - long, z)], wide: [tall * 0.16, tall * 0.24, tall * 0.3], depth: 0.3, tone: tone, dye: dye)
        }
        let loops = [-1, 1].map { (s: Float) in
            Strand(path: [V3(p.x + s * tall * 0.12, p.y, p.z), V3(p.x + s * wide * 0.5, p.y + tall * 0.2, z), V3(p.x + s * wide, p.y + tall * 0.1, z)], wide: [tall * 0.22, tall * 0.5, tall * 0.46], depth: 0.45, tone: tone, dye: dye, tie: s > 0 ? .start : nil, knot: tall * 0.27, stiff: true)
        }
        return ends + loops
    }
}
