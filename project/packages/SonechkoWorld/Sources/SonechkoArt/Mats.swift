import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    /// The mat under a producer. The rim has the colours of what it makes, and every level has another edge:
    /// plain, stitched, scalloped, leaves, gold thread, flags, daisies, sunrays.
    func mat(_ producer: String, ready: Bool) {
        let tier = producer.split(separator: ".").last.flatMap { Int($0) } ?? 4, step = min(8, max(1, tier - 3))
        func rest(_ t: Tone) -> Tone { ready ? t : t.mixed(Hue.silver, 0.62) }
        let made = PaintBox.made(by: producer), left = made.first ?? .light, right = made.last ?? .light
        func side(_ x: CGFloat) -> PaintBox { x < 50 ? left : right }
        func halves(_ p: CGPath, _ tone: (PaintBox) -> Tone, line: CGFloat) {
            shape(p, rest(tone(left)), shade: 0, line: 0) { paint(box(50, 0, 60, 100, 0), rest(tone(right))) }
            outline(p, line)
        }
        func around(_ n: Int, _ r: CGFloat, from start: CGFloat = 0, _ draw: (Int, CGFloat, CGFloat, CGFloat) -> Void) {
            for i in 0..<n { let a = (CGFloat(i) + start) / CGFloat(n) * 2 * .pi - .pi / 2; draw(i, 50 + cos(a) * r, 50 + sin(a) * r, a * 180 / .pi + 90) }
        }

        switch step {
        case 4: around(16, 39) { i, x, y, a in leafAt(x, y, a - 90 + (i.isMultiple(of: 2) ? 42 : -42), 12.5, rest(i.isMultiple(of: 2) ? PaintBox.green.deep : PaintBox.green.main)) }
        case 6: around(14, 39, from: 0.5) { i, x, y, a in rotated(a, x, y) { shape(poly([(x - 8.5, y + 2), (x + 8.5, y + 2), (x, y - 10)]), rest(i.isMultiple(of: 2) ? Hue.white : side(x).deep), shade: 0, line: 0.8) } }
        case 8: around(16, 37) { i, x, y, a in rotated(a, x, y) { shape(blob([(x - 6, y + 3), (x, y - (i.isMultiple(of: 2) ? 12.5 : 8)), (x + 6, y + 3)], tension: 0.25), rest(i.isMultiple(of: 2) ? Hue.brass : Hue.sunshine), shade: 0, line: 0.8) } }
        default: break
        }

        let outer: CGFloat = [47, 48, 40.5, 41, 48, 40, 42, 39][step - 1], inner: CGFloat = [40, 34, 33, 33, 34, 31, 33, 30][step - 1]
        if step == 3 { shape(wavy(50, 50, 48.5, 48.5, 15, dip: 0.9), rest(Hue.white), shade: 0) }
        halves(step == 5 ? wavy(50, 50, outer, outer, 14, dip: 0.9) : oval(50, 50, outer, outer), \.main, line: 1)
        switch step {
        case 1: around(28, 43.5) { _, x, y, a in rotated(a, x, y) { line([(x, y - 2), (x, y + 2)], 0.9, rest(side(x).deep)) } }
        case 2: around(16, 41) { _, x, y, a in rotated(a, x, y) { line([(x - 5, y), (x + 5, y)], 2.6, rest(Hue.white)) } }
        case 3: around(15, 45) { _, x, y, _ in dot(x, y, 1.5, rest(side(x).deep)) }
        case 5: outline(oval(50, 50, 37, 37), 2.2, rest(Hue.brass)); around(14, 44) { _, x, y, _ in dot(x, y, 2.1, rest(Hue.sunshine)) }
        case 7: around(10, 40.5) { _, x, y, _ in flower(x, y, 8.4, rest(Hue.white), petals: 6, heart: rest(Hue.brass)) }
        default: break
        }

        halves(oval(50, 50, inner, inner), { $0.pale.mixed(Hue.white, 0.55) }, line: 0.8)
        for r in [0.78, 0.54, 0.3] as [CGFloat] { outline(oval(50, 50, inner * r, inner * r), 0.6, Hue.ink.alpha(0.16)) }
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
