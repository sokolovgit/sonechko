import CoreGraphics
import Foundation

/// Draws on a canvas with a top-left origin, in an inked storybook style:
/// thin rough outlines, flat dusty fills and one soft shadow on the lower right.
public final class Pen {
    public let c: CGContext
    public var ink: Tone
    /// Width of a normal outline in canvas units.
    public var weight: CGFloat
    public var wander: CGFloat
    /// Takes the place of whatever colour a thing is usually made in. For things somebody painted themselves.
    public var ownColour: Tone?
    private var seed: UInt64
    private var count: UInt64 = 0

    /// - Parameter boil: change it to redraw the same picture with a fresh wobble.
    public init(_ context: CGContext, ink: Tone = 0x6A4638, weight: CGFloat = 1.9, wander: CGFloat = 0.55, seed: UInt64 = 1, boil: Int = 0) {
        c = context
        self.ink = ink
        self.weight = weight
        self.wander = wander
        self.seed = seed &* 1_000_003 &+ UInt64(boil) &* 7919
    }

    private func nextSeed() -> UInt64 {
        count += 1
        return seed &+ count &* 0x9E37_79B9
    }

    // MARK: Paths

    public func path(_ build: (CGMutablePath) -> Void) -> CGPath {
        let p = CGMutablePath()
        build(p)
        return p
    }

    public func poly(_ pts: [(CGFloat, CGFloat)], closed: Bool = true) -> CGPath {
        path { p in
            p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
            if closed { p.closeSubpath() }
        }
    }

    /// A smooth closed (or open) curve through all the points.
    public func blob(_ pts: [(CGFloat, CGFloat)], closed: Bool = true, tension: CGFloat = 0.5) -> CGPath {
        path { p in
            let n = pts.count
            guard n > 2 else { return p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) }) }
            func at(_ i: Int) -> CGPoint {
                let k = closed ? (i % n + n) % n : min(max(i, 0), n - 1)
                return CGPoint(x: pts[k].0, y: pts[k].1)
            }
            p.move(to: at(0))
            for i in 0..<(closed ? n : n - 1) {
                let p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2), k = tension / 3
                p.addCurve(
                    to: p2, control1: CGPoint(x: p1.x + (p2.x - p0.x) * k, y: p1.y + (p2.y - p0.y) * k),
                    control2: CGPoint(x: p2.x - (p3.x - p1.x) * k, y: p2.y - (p3.y - p1.y) * k)
                )
            }
            if closed { p.closeSubpath() }
        }
    }

    public func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    public func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 3) -> CGPath {
        let r = max(0, min(r, w / 2, h / 2))
        return CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
    }

    // MARK: Ink and paint

    /// The main brush: a flat fill, a soft shadow on the lower right, and an inked outline.
    public func shape(_ p: CGPath, _ color: Tone, shade: CGFloat = 0.16, line: CGFloat = 1, inside: () -> Void = {}) {
        paint(p, color)
        clipped(p, inside)
        if shade > 0 { shadow(p, color, shade) }
        if line > 0 { outline(p, line) }
    }

    public func paint(_ p: CGPath, _ color: Tone) {
        c.addPath(wander > 0 ? Rough.loosen(p, wander: wander * 0.5, seed: nextSeed()) : p)
        c.setFillColor(color.cg)
        c.fillPath()
    }

    /// A crescent of shadow inside the shape, away from the light. It multiplies, so a pattern gets darker together with its cloth.
    public func shadow(_ p: CGPath, _ color: Tone, _ amount: CGFloat = 0.16) {
        let b = p.boundingBoxOfPath
        let d = min(b.width, b.height) * amount
        c.saveGState()
        c.addPath(p)
        c.clip()
        var t = CGAffineTransform(translationX: -d, y: -d * 1.15)
        c.addRect(b.insetBy(dx: -20, dy: -20))
        if let moved = Rough.loosen(p, wander: wander, seed: nextSeed()).copy(using: &t) { c.addPath(moved) }
        c.setBlendMode(.multiply)
        c.setFillColor(Tone(0xEBE2E4, color.a).cg)
        c.fillPath(using: .evenOdd)
        c.restoreGState()
    }

    public func outline(_ p: CGPath, _ scale: CGFloat = 1, _ color: Tone? = nil) {
        c.setFillColor((color ?? ink).cg)
        for line in Rough.flatten(p, step: max(1.2, weight * 0.9)) {
            guard let ribbon = Rough.ribbon(line, width: weight * scale, wander: wander, seed: nextSeed()) else { continue }
            c.addPath(ribbon)
            c.fillPath()
        }
    }

    /// An open inked line through the points, smoothed if there are more than two.
    public func line(_ pts: [(CGFloat, CGFloat)], _ scale: CGFloat = 1, _ color: Tone? = nil, smooth: Bool = true) {
        outline(smooth && pts.count > 2 ? blob(pts, closed: false) : poly(pts, closed: false), scale, color)
    }

    /// A thick painted line with an ink edge: handles, tails, arms, cables.
    public func tube(_ pts: [(CGFloat, CGFloat)], _ width: CGFloat, _ color: Tone, line: CGFloat = 1) {
        let spine = pts.count > 2 ? blob(pts, closed: false) : poly(pts, closed: false)
        shape(spine.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2), color, shade: 0, line: 0)
        let edge = spine.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2).normalized(using: .winding)
        shadow(edge, color, 0.3)
        if line > 0 { outline(edge, line) }
    }

    public func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Tone? = nil) { paint(oval(x, y, r, r), color ?? ink) }

    public func glow(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Tone, _ alpha: CGFloat) {
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color.alpha(alpha).cg, color.alpha(alpha * 0.4).cg, color.alpha(0).cg] as CFArray, locations: [0, 0.45, 1])!
        c.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: [])
    }

    /// A vertical wash of colour, for skies and walls.
    public func wash(_ p: CGPath, _ top: Tone, _ bottom: Tone) {
        let b = p.boundingBoxOfPath
        clipped(p) {
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [top.cg, bottom.cg] as CFArray, locations: [0, 1])!
            c.drawLinearGradient(g, start: CGPoint(x: b.midX, y: b.minY), end: CGPoint(x: b.midX, y: b.maxY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
    }

    // MARK: Transforms

    public func clipped(_ p: CGPath, _ draw: () -> Void) {
        c.saveGState()
        c.addPath(p)
        c.clip()
        draw()
        c.restoreGState()
    }

    public func rotated(_ degrees: CGFloat, _ x: CGFloat, _ y: CGFloat, _ draw: () -> Void) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.rotate(by: degrees * .pi / 180)
        c.translateBy(x: -x, y: -y)
        draw()
        c.restoreGState()
    }

    public func moved(_ x: CGFloat, _ y: CGFloat, scale: CGFloat = 1, flip: Bool = false, _ draw: () -> Void) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.scaleBy(x: flip ? -scale : scale, y: scale)
        let keep = weight
        weight = keep / scale
        draw()
        weight = keep
        c.restoreGState()
    }
}
