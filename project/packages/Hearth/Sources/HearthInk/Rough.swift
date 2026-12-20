import CoreGraphics
import Foundation

/// Smooth repeatable noise for hand-drawn wobble.
struct Wobble {
    let seed: UInt64

    private func corner(_ i: Int) -> Double {
        var z = seed &+ UInt64(bitPattern: Int64(i)) &* 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Double((z ^ (z >> 31)) >> 11) * 0x1p-53 * 2 - 1
    }
    /// -1 ... 1
    func at(_ x: Double) -> Double {
        let i = floor(x), f = x - i, u = f * f * (3 - 2 * f)
        return corner(Int(i)) * (1 - u) + corner(Int(i) + 1) * u
    }
}

public enum Rough {
    public struct Line { public var points: [CGPoint]; public var closed: Bool }

    /// Curves become evenly spaced points.
    public static func flatten(_ path: CGPath, step: CGFloat) -> [Line] {
        var lines: [Line] = []
        var current: [CGPoint] = []
        var start = CGPoint.zero
        func finish(_ closed: Bool) {
            if current.count > 1 { lines.append(Line(points: current, closed: closed)) }
            current = []
        }
        func segment(_ from: CGPoint, _ to: CGPoint) {
            curve(hypot(to.x - from.x, to.y - from.y)) { t in CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t) }
        }
        func curve(_ length: CGFloat, _ at: (CGFloat) -> CGPoint) {
            let n = max(2, Int(length / step))
            for i in 1...n { current.append(at(CGFloat(i) / CGFloat(n))) }
        }
        path.applyWithBlock { e in
            let p = e.pointee.points
            let from = current.last ?? start
            switch e.pointee.type {
            case .moveToPoint:
                finish(false)
                start = p[0]
                current = [p[0]]
            case .addLineToPoint:
                segment(from, p[0])
            case .addQuadCurveToPoint:
                let c = p[0], to = p[1]
                let length: CGFloat = hypot(c.x - from.x, c.y - from.y) + hypot(to.x - c.x, to.y - c.y)
                curve(length) { t in
                    let u = 1 - t
                    let w0 = u * u, w1 = 2 * u * t, w2 = t * t
                    return CGPoint(x: w0 * from.x + w1 * c.x + w2 * to.x, y: w0 * from.y + w1 * c.y + w2 * to.y)
                }
            case .addCurveToPoint:
                let a = p[0], b = p[1], to = p[2]
                let first: CGFloat = hypot(a.x - from.x, a.y - from.y), second: CGFloat = hypot(b.x - a.x, b.y - a.y), third: CGFloat = hypot(to.x - b.x, to.y - b.y)
                curve(first + second + third) { t in
                    let u: CGFloat = 1 - t
                    let w0: CGFloat = u * u * u, w1: CGFloat = 3 * u * u * t, w2: CGFloat = 3 * u * t * t, w3: CGFloat = t * t * t
                    let x: CGFloat = w0 * from.x + w1 * a.x + w2 * b.x + w3 * to.x
                    let y: CGFloat = w0 * from.y + w1 * a.y + w2 * b.y + w3 * to.y
                    return CGPoint(x: x, y: y)
                }
            case .closeSubpath:
                if hypot(from.x - start.x, from.y - start.y) > step * 0.5 {
                    segment(from, start)
                }
                finish(true)
                current = []
            @unknown default: break
            }
        }
        finish(false)
        return lines
    }

    /// A pen line as a filled ribbon: wandering a little, thick and thin, tapered at the ends.
    public static func ribbon(_ line: Line, width: CGFloat, wander: CGFloat, seed: UInt64) -> CGPath? {
        var pts = line.points
        guard pts.count > 1 else { return nil }
        let side = Wobble(seed: seed), weight = Wobble(seed: seed ^ 0xA5A5), start = Wobble(seed: seed ^ 0x77)
        if line.closed, pts.count > 8 {
            // Start somewhere else on the loop and run past the start a little, like a real pen.
            let k = Int((start.at(0.5) * 0.5 + 0.5) * Double(pts.count - 1))
            pts = Array(pts[k...] + pts[..<k])
            pts += pts.prefix(min(4, pts.count / 4))
        }
        var length: CGFloat = 0
        var along: [CGFloat] = [0]
        for i in 1..<pts.count {
            length += hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)
            along.append(length)
        }
        guard length > 0.01 else { return nil }
        var left: [CGPoint] = [], right: [CGPoint] = []
        let taper = min(length * 0.2, width * 3.2)
        for i in pts.indices {
            let a = pts[max(0, i - 1)], b = pts[min(pts.count - 1, i + 1)]
            let d = max(0.0001, hypot(b.x - a.x, b.y - a.y))
            let nx = -(b.y - a.y) / d, ny = (b.x - a.x) / d
            let s = Double(along[i])
            let off = (CGFloat(side.at(s / 15)) + CGFloat(side.at(s / 4.2 + 91)) * 0.28) * wander
            let edge = min(1, min(along[i], length - along[i]) / max(0.01, taper))
            let w = width * 0.5 * (0.95 + 0.42 * CGFloat(weight.at(s / 11))) * (0.3 + 0.7 * edge)
            let p = CGPoint(x: pts[i].x + nx * off, y: pts[i].y + ny * off)
            left.append(CGPoint(x: p.x + nx * w, y: p.y + ny * w))
            right.append(CGPoint(x: p.x - nx * w, y: p.y - ny * w))
        }
        let out = CGMutablePath()
        out.addLines(between: left + right.reversed())
        out.closeSubpath()
        return out
    }

    /// The same shape with a slightly uneven edge.
    public static func loosen(_ path: CGPath, wander: CGFloat, seed: UInt64) -> CGPath {
        let out = CGMutablePath()
        for (k, line) in flatten(path, step: 2.2).enumerated() {
            let w = Wobble(seed: seed &+ UInt64(k) &* 31), n = line.points.count
            let moved = line.points.enumerated().map { i, p in
                // Fades to nothing where the loop closes, so there's no notch.
                let fade = line.closed ? min(1, CGFloat(min(i, n - i)) / 4) : 1
                return CGPoint(x: p.x + CGFloat(w.at(Double(p.y + p.x) / 13)) * wander * fade, y: p.y + CGFloat(w.at(Double(p.x - p.y) / 13 + 50)) * wander * fade)
            }
            out.addLines(between: moved)
            if line.closed { out.closeSubpath() }
        }
        return out
    }
}
