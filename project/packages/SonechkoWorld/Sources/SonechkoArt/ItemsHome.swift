import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Light

    func flame(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1, halo: CGFloat = 22) {
        glow(x, y, halo * k, Hue.sunshine, 0.65)
        shape(blob([(x, y - 13 * k), (x + 6.5 * k, y), (x, y + 7 * k), (x - 6.5 * k, y)], tension: 0.75), Hue.sunshine, shade: 0, line: 0.75)
        paint(oval(x, y + 2 * k, 2.6 * k, 3.6 * k), Hue.white)
    }

    /// Table lamp standing at (x, y).
    func lamp(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ f: Fabric) {
        glow(x, y - 58 * k, 46 * k, Hue.sunshine, 0.55)
        shape(blob([(x - 9 * k, y - 38 * k), (x + 9 * k, y - 38 * k), (x + 17 * k, y - 18 * k), (x + 9 * k, y - 3 * k), (x - 9 * k, y - 3 * k), (x - 17 * k, y - 18 * k)]), Hue.teal)
        shape(box(x - 14 * k, y - 5 * k, 28 * k, 6 * k, 3), Hue.bark)
        line([(x, y - 38 * k), (x, y - 46 * k)], 1.4, Hue.brass)
        cloth(blob([(x - 18 * k, y - 80 * k), (x + 18 * k, y - 80 * k), (x + 34 * k, y - 46 * k), (x, y - 42 * k), (x - 34 * k, y - 46 * k)], tension: 0.25), f, scale: 0.8 * k)
    }

    // MARK: Green things

    func leafAt(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat, _ size: CGFloat, _ t: Tone = Hue.leaf) {
        rotated(angle, x, y) {
            shape(blob([(x, y), (x + size * 0.45, y - size * 0.32), (x + size, y), (x + size * 0.45, y + size * 0.32)], tension: 0.9), t, shade: 0.16, line: 0.8)
            line([(x + size * 0.12, y), (x + size * 0.78, y)], 0.45, t.deep)
        }
    }

    func pot(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone = Hue.terracotta) {
        shape(blob([(x - w * 0.42, y - h * 0.8), (x + w * 0.42, y - h * 0.8), (x + w * 0.32, y), (x - w * 0.32, y)], tension: 0.2), t)
        shape(box(x - w * 0.5, y - h, w, h * 0.3, 3), t.light, shade: 0.12)
    }

    func bush(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone = Hue.leaf, _ inside: () -> Void) {
        let pts = (0..<11).map { i -> (CGFloat, CGFloat) in let a = CGFloat(i) / 11 * 2 * .pi, r: CGFloat = i.isMultiple(of: 2) ? 36 : 31; return (x + cos(a) * r * 1.12 * k, y + sin(a) * r * 0.92 * k) }
        shape(blob(pts, tension: 1), t, shade: 0.15) {
            for i in 0..<14 { let a = CGFloat(i) * 2.4, r = CGFloat(i % 5) * 7 * k; line([(x + cos(a) * r - 4, y + sin(a) * r), (x + cos(a) * r, y + sin(a) * r - 3), (x + cos(a) * r + 4, y + sin(a) * r)], 0.55, t.deep) }
        }
        inside()
    }

    // MARK: Crockery

    func cup(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, _ band: Tone) {
        shape(oval(x, y, 33 * k, 6.5 * k), t.shade.light, shade: 0)
        outline(oval(x + 24 * k, y - 23 * k, 9 * k, 9 * k), 2.1, t.shade); outline(oval(x + 24 * k, y - 23 * k, 11 * k, 11 * k), 0.8)
        shape(blob([(x - 23 * k, y - 40 * k), (x + 23 * k, y - 40 * k), (x + 18 * k, y - 12 * k), (x + 9 * k, y - 2 * k), (x - 9 * k, y - 2 * k), (x - 18 * k, y - 12 * k)], tension: 0.4), t) { paint(box(x - 30 * k, y - 28 * k, 60 * k, 6 * k, 0), band) }
        shape(oval(x, y - 40 * k, 23 * k, 5.5 * k), t, shade: 0); paint(oval(x, y - 39 * k, 18 * k, 3.4 * k), Hue.bark)
    }

    func teapot(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        outline(oval(x + 34 * k, y - 28 * k, 12 * k, 14 * k), 2.6, Hue.teal.shade); outline(oval(x + 34 * k, y - 28 * k, 14.5 * k, 16.5 * k), 0.8)
        tube([(x - 26 * k, y - 18 * k), (x - 40 * k, y - 30 * k), (x - 44 * k, y - 44 * k)], 9 * k, Hue.teal)
        shape(blob([(x, y - 52 * k), (x + 26 * k, y - 44 * k), (x + 33 * k, y - 22 * k), (x + 18 * k, y - 2 * k), (x - 18 * k, y - 2 * k), (x - 33 * k, y - 22 * k), (x - 26 * k, y - 44 * k)]), Hue.teal) { for (dx, dy) in [(-14, -30), (6, -20), (18, -36), (-4, -42)] as [(CGFloat, CGFloat)] { dot(x + dx * k, y + dy * k, 2.6 * k, Hue.cream) } }
        shape(oval(x, y - 50 * k, 17 * k, 5 * k), Hue.teal.light, shade: 0); shape(oval(x, y - 57 * k, 5 * k, 4.5 * k), Hue.terracotta)
    }
}
