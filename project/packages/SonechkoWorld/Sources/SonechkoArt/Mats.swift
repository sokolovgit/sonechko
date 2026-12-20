import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    /// The rug a producer stands on. It lies on the floor of the cell, in the colours of what comes out, and every level has another edge:
    /// plain, stitched, scalloped, leaves, gold thread, flags, daisies, sunrays.
    func mat(_ producer: String, ready: Bool) {
        let tier = producer.split(separator: ".").last.flatMap { Int($0) } ?? 4, step = min(8, max(1, tier - 3))
        func rest(_ t: Tone) -> Tone { ready ? t : t.mixed(Hue.silver, 0.62) }
        let made = PaintBox.made(by: producer), left = made.first ?? .light, right = made.last ?? .light
        func side(_ x: CGFloat) -> PaintBox { x < 50 ? left : right }
        /// Drawn round, the way it looks from above, then laid down. The ink stays as thick as everywhere.
        func lay(_ p: CGPath) -> CGPath { var t = CGAffineTransform(a: 1, b: 0, c: 0, d: 0.37, tx: 0, ty: 0.8); return p.copy(using: &t) ?? p }
        func piece(_ p: CGPath, _ t: Tone, line: CGFloat = 0.8) { shape(lay(p), rest(t), shade: 0, line: line) }
        func halves(_ p: CGPath, _ tone: (PaintBox) -> Tone, line: CGFloat) {
            let flat = lay(p)
            shape(flat, rest(tone(left)), shade: 0, line: 0) { paint(box(50, -5, 60, 60, 0), rest(tone(right))) }
            outline(flat, line)
        }
        func around(_ n: Int, _ r: CGFloat, from start: CGFloat = 0, _ draw: (Int, CGFloat, CGFloat, CGFloat) -> Void) {
            for i in 0..<n { let a = (CGFloat(i) + start) / CGFloat(n) * 2 * .pi - .pi / 2; draw(i, 50 + cos(a) * r, 50 + sin(a) * r, a) }
        }
        /// A shape given as if the middle of the rug were straight below it.
        func outward(_ p: CGPath, _ x: CGFloat, _ y: CGFloat, _ a: CGFloat) -> CGPath {
            var t = CGAffineTransform(translationX: x, y: y).rotated(by: a + .pi / 2)
            return p.copy(using: &t) ?? p
        }

        paint(lay(oval(50, 53, 47, 49)), Hue.walnut.alpha(0.18))
        switch step {
        case 4: around(16, 35) { i, x, y, a in piece(outward(blob([(0, 4), (-7, -4), (0, -14), (7, -4)], tension: 0.8), x, y, a + (i.isMultiple(of: 2) ? 0.4 : -0.4)), i.isMultiple(of: 2) ? PaintBox.green.deep : PaintBox.green.main, line: 0.55) }
        case 6: around(14, 36, from: 0.5) { i, x, y, a in piece(outward(poly([(-8.6, 0), (8.6, 0), (0, -13)]), x, y, a), i.isMultiple(of: 2) ? Hue.white : side(x).deep, line: 0.55) }
        case 8: around(14, 36) { i, x, y, a in piece(outward(blob([(-7.6, 2), (0, i.isMultiple(of: 2) ? -13.5 : -9), (7.6, 2)], tension: 0.25), x, y, a), i.isMultiple(of: 2) ? Hue.brass : Hue.sunshine, line: 0.55) }
        default: break
        }

        let outer: CGFloat = [47, 48, 42, 41, 48, 39, 45, 39][step - 1], inner: CGFloat = [27, 26, 25, 26, 25, 25, 25, 25][step - 1]
        if step == 3 { piece(wavy(50, 50, 48.5, 48.5, 13, dip: 0.88), Hue.white) }
        halves(oval(50, 50, outer, outer), \.main, line: 1)
        switch step {
        case 1: around(30, 41) { _, x, y, a in outline(lay(outward(poly([(0, -3), (0, 3)], closed: false), x, y, a)), 0.9, rest(side(x).deep)) }
        case 2: around(16, 37) { _, x, y, a in outline(lay(outward(poly([(-5.5, 0), (5.5, 0)], closed: false), x, y, a)), 2.2, rest(Hue.white)) }
        case 5: for r in [43, 32] as [CGFloat] { outline(lay(oval(50, 50, r, r)), 1.7, rest(Hue.brass)) }
        case 7:
            around(10, 37.5) { _, x, y, _ in
                for k in 0..<6 { let b = CGFloat(k) * .pi / 3; piece(oval(x + cos(b) * 4.4, y + sin(b) * 8.6, 3.2, 6.2), Hue.white, line: 0.55) }
                piece(oval(x, y, 2.8, 6), Hue.brass, line: 0.5)
            }
        default: break
        }
        halves(oval(50, 50, inner, inner), { $0.pale.mixed(Hue.white, 0.55) }, line: 0.7)
    }

    /// A lace doily under coins, sunshine, dewdrops, stars and parcels.
    func doily() {
        let lace = wavy(50, 50, 44, 44, 16, dip: 0.93)
        paint(lace, Hue.white.alpha(0.6))
        outline(lace, 0.7, Hue.white)
        for i in 0..<16 { let a = CGFloat(i) / 16 * 2 * .pi; dot(50 + cos(a) * 37.5, 50 + sin(a) * 37.5, 2, Hue.sageDark.alpha(0.9)) }
        outline(oval(50, 50, 32, 32), 0.6, Hue.white)
    }
}
