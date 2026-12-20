import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Toys

    func blocks(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
        for (dx, dy, t, sign) in [(-26, 0, Hue.terracotta, 0), (4, 0, Hue.teal, 1), (-11, -27, Hue.honey, 2)] as [(CGFloat, CGFloat, Tone, Int)] {
            let bx = x + dx * k, by = y + (dy - 26) * k
            shape(box(bx, by, 27 * k, 26 * k, 3), t, shade: 0.12); shape(box(bx + 5 * k, by + 5 * k, 17 * k, 16 * k, 2), Hue.cream, shade: 0, line: 0.5)
            let cx = bx + 13.5 * k, cy = by + 13 * k
            switch sign { case 0: shape(oval(cx, cy, 4.5 * k, 4.5 * k), t, shade: 0, line: 0.6); case 1: shape(poly([(cx, cy - 5.5 * k), (cx + 5.5 * k, cy + 4.5 * k), (cx - 5.5 * k, cy + 4.5 * k)]), t, shade: 0, line: 0.6); default: star(cx, cy, 6.5 * k, t) }
        }
    }

    func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, line: CGFloat = 0.7) {
        shape(blob((0..<10).map { i in let a = CGFloat(i) * .pi / 5 - .pi / 2, d = i.isMultiple(of: 2) ? r : r * 0.5; return (x + cos(a) * d, y + sin(a) * d) }, tension: 0.22), t, shade: 0.1, line: line)
    }

    func rockingHorse(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, coat: Tone = Hue.cream, mane: Tone = Hue.bark, rocker: Tone = Hue.terracotta, cloth blanket: Fabric = .sky) {
        moved(x, y, scale: k) {
            tube([(-42, -14), (-24, -3), (0, 0), (24, -3), (42, -14)], 6, rocker)
            for (a, b) in [(-20, -26), (-10, -8), (14, 12), (22, 28)] as [(CGFloat, CGFloat)] { tube([(a, -36), (b, -5)], 7, coat) }
            tube([(28, -50), (40, -46), (44, -28)], 7, mane)
            shape(blob([(-30, -46), (-10, -54), (20, -56), (32, -44), (24, -30), (-20, -30)]), coat)
            shape(blob([(-6, -44), (-26, -38), (-31, -56), (-40, -56), (-50, -54), (-54, -62), (-48, -72), (-36, -82), (-22, -80), (-10, -66)], tension: 0.55), coat, shade: 0.1)
            shape(blob([(-28, -80), (-30, -92), (-22, -84)], tension: 0.4), coat, shade: 0, line: 0.9)
            shape(blob([(-34, -86), (-22, -88), (-10, -74), (-2, -52), (-12, -54), (-18, -66), (-26, -76)], tension: 0.7), mane, shade: 0.1)
            dot(-38, -70, 2.4, Hue.ink.deep); paint(oval(-34, -62, 4, 2.6), Hue.rose.alpha(0.8)); dot(-51, -62, 1)
            line([(-50, -56), (-46, -54.5), (-42, -56)], 0.7)
            cloth(blob([(-8, -58), (12, -59), (14, -42), (-6, -41)], tension: 0.35), blanket, scale: 0.6); line([(-43, -74), (-42, -58)], 1.1, rocker); line([(-42, -62), (-24, -56), (-6, -56)], 1, rocker)
        }
    }

    // MARK: Paper

    func book(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone) {
        shape(box(x, y, w, h, 2), t, shade: 0.12, line: 0.85)
        if h > w { line([(x + 1.5, y + h * 0.2), (x + w - 1.5, y + h * 0.2)], 0.9, Hue.cream); line([(x + 1.5, y + h * 0.78), (x + w - 1.5, y + h * 0.78)], 0.5, Hue.cream) } else { shape(box(x + w - 10, y + 2, 9, h - 4, 1), Hue.cream, shade: 0, line: 0.4); line([(x + 8, y + 1), (x + 8, y + h - 1)], 0.9, Hue.cream) }
    }

    static let spines: [Tone] = [Hue.terracotta, Hue.teal, Hue.honey, Hue.sea, Hue.plum, Hue.moss, Hue.rose, Hue.brick]

    func bookcase(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ f: Fabric, shelves: Int = 3) {
        moved(x, y, scale: k) {
            let high = CGFloat(shelves) * 28 + 6
            wood(box(-38, -high, 76, high, 3), Hue.bark, grain: 0)
            for s in 0..<shelves {
                let top = -high + 6 + CGFloat(s) * 28
                paint(box(-32, top, 64, 23, 1), Hue.walnut)
                var bx: CGFloat = -31
                for i in 0..<5 {
                    if s == 1, i == 3 { pot(bx + 11, top + 23, 13, 11, f.base); leafAt(bx + 11, top + 12, -60, 10); leafAt(bx + 11, top + 12, -120, 10); break }
                    let h = [19, 21, 16, 20, 17][(i * 2 + s) % 5]
                    if s == 2, i == 4 { rotated(14, bx + 4, top + 23) { book(bx + 2, top + 23 - CGFloat(h), 9, CGFloat(h), Pen.spines[(i + s * 3) % 8]) }; break }
                    book(bx, top + 23 - CGFloat(h), 10.5, CGFloat(h), Pen.spines[(i + s * 3) % 8]); bx += 12
                }
                wood(box(-35, top + 22, 70, 5, 1), Hue.wood, grain: 0)
            }
        }
    }

    // MARK: Curiosities

    func clockFace(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hour: CGFloat) {
        shape(oval(x, y, r, r), Hue.white, shade: 0.06, line: 0.8)
        for k in 0..<12 { let a = CGFloat(k) / 12 * 2 * .pi; line([(x + cos(a) * r * 0.8, y + sin(a) * r * 0.8), (x + cos(a) * r * 0.9, y + sin(a) * r * 0.9)], 0.7) }
        let a = hour / 12 * 2 * .pi - .pi / 2; line([(x, y), (x + cos(a) * r * 0.5, y + sin(a) * r * 0.5)], 1.2); line([(x, y), (x + r * 0.1, y - r * 0.72)], 0.9); dot(x, y, 1.8, Hue.terracotta)
    }

    func gramophone(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            wood(box(-32, -26, 64, 26, 4), Hue.bark, grain: 1); shape(oval(-4, -27, 25, 6), Hue.iron); shape(oval(-4, -27, 8, 2.4), Hue.terracotta, shade: 0, line: 0.5)
            tube([(20, -26), (26, -42), (14, -50)], 5, Hue.brass)
            shape(blob([(12, -46), (2, -58), (-28, -60), (-38, -78), (-22, -92), (4, -90), (18, -74), (20, -52)], tension: 0.7), t) { for a in [(-30, -80), (-20, -88), (-4, -88), (10, -80)] as [(CGFloat, CGFloat)] { line([(12, -50), a], 0.6, t.deep) } }
            shape(blob([(-28, -60), (-38, -78), (-22, -92), (-14, -78)], tension: 0.9), t.shade, shade: 0)
            for (a, b) in [(-38, -50), (-44, -64)] as [(CGFloat, CGFloat)] { dot(a, b, 2, Hue.ink); line([(a + 2, b), (a + 2, b - 9), (a + 6, b - 7)], 0.8) }
        }
    }

    func tallClock(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            wood(box(-20, -10, 40, 10, 2), t, grain: 0); wood(box(-15, -62, 30, 53, 2), t, grain: 0); shape(box(-9, -56, 18, 40, 4), Tone(0xD8E6E2), shade: 0, line: 0.7)
            line([(0, -56), (2, -30)], 0.9, Hue.brass.shade); shape(oval(2, -27, 5.5, 5.5), Hue.brass, shade: 0.15, line: 0.7)
            wood(blob([(-21, -62), (-21, -88), (0, -97), (21, -88), (21, -62)], tension: 0.25), t, grain: 0); clockFace(0, -77, 12.5, 8)
        }
    }

    func telescope(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) {
        moved(x, y, scale: k) {
            for (a, b) in [(-24, 0), (24, 0), (4, 2)] as [(CGFloat, CGFloat)] { tube([(0, -44), (a, b)], 4.5, Hue.wood) }
            rotated(-28, 0, -50) { shape(box(-40, -55, 26, 11, 2), t.shade); shape(box(-18, -58, 34, 17, 2), t); shape(box(12, -62, 26, 25, 3), t.light); shape(box(35, -64, 7, 29, 2), t.shade); line([(-6, -57), (-6, -42)], 0.8) }
            shape(oval(0, -46, 5, 5), Hue.terracotta, shade: 0)
            star(-34, -78, 6, Hue.sunshine); star(-14, -90, 4, Hue.sunshine)
        }
    }

    // MARK: Flowers

    func flower(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, petals: Int = 6, heart: Tone = Hue.honey) {
        for i in 0..<petals { let a = CGFloat(i) / CGFloat(petals) * 2 * .pi + 0.3; shape(oval(x + cos(a) * r * 0.62, y + sin(a) * r * 0.62, r * 0.42, r * 0.42), t, shade: 0.06, line: 0.65) }
        shape(oval(x, y, r * 0.34, r * 0.34), heart, shade: 0.1, line: 0.6)
    }

    func rose(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone = Hue.rose) { shape(oval(x, y, r, r * 0.94), t, shade: 0.15, line: 0.75); line([(x - r * 0.5, y), (x, y - r * 0.55), (x + r * 0.45, y), (x, y + r * 0.35), (x - r * 0.15, y)], 0.6, t.deep) }

    // MARK: Party things

    private func along(_ pts: [(CGFloat, CGFloat)], _ n: Int) -> [CGPoint] {
        let flat = Rough.flatten(blob(pts, closed: false), step: 2).first?.points ?? []
        return (0..<n).map { flat[min(flat.count - 1, (2 * $0 + 1) * flat.count / (2 * n))] }
    }

    func bunting(_ pts: [(CGFloat, CGFloat)], _ n: Int, _ k: CGFloat) {
        let mix: [Tone] = [Hue.terracotta, Hue.honey, Hue.teal, Hue.rose, Hue.sage]
        line(pts, 0.9)
        for (i, p) in along(pts, n).enumerated() { shape(poly([(p.x - 6.5 * k, p.y), (p.x + 6.5 * k, p.y), (p.x, p.y + 15 * k)]), mix[i % 5], shade: 0.1, line: 0.8) }
    }

    /// Small bulbs on a string, to hang on furniture.
    func fairyLights(_ pts: [(CGFloat, CGFloat)], _ k: CGFloat, lit: Int = 0) {
        let mix: [Tone] = [Hue.sunshine, 0xFFB38A, 0xFFE9A8, 0xF7A6A0]
        line(pts, 0.8, Hue.moss.deep)
        for (i, p) in along(pts, 10).enumerated() { glow(p.x, p.y + 5 * k, 11 * k, mix[i % 4], (i + lit).isMultiple(of: 3) ? 0.45 : 0.85); shape(blob([(p.x - 2.6 * k, p.y + 1.5 * k), (p.x + 2.6 * k, p.y + 1.5 * k), (p.x + 3.6 * k, p.y + 7 * k), (p.x, p.y + 10.5 * k), (p.x - 3.6 * k, p.y + 7 * k)]), mix[i % 4], shade: 0, line: 0.65) }
    }

    func present(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone, _ ribbon: Tone) {
        shape(box(x - w / 2, y - h, w, h, 2), t); paint(box(x - 3, y - h, 6, h, 0), ribbon); shape(box(x - w / 2 - 2, y - h - 2, w + 4, h * 0.24, 2), t.light, shade: 0.08); paint(box(x - 3, y - h - 1, 6, h * 0.22, 0), ribbon)
        for s in [-1, 1] as [CGFloat] { shape(blob([(x, y - h - 2), (x + s * 10, y - h - 11), (x + s * 12, y - h - 3)], tension: 0.9), ribbon, shade: 0.1, line: 0.8) }
    }

    // MARK: Berries

    func berry(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { shape(oval(x, y, r, r * 1.04), 0xD0566A, shade: 0.18, line: 0.85); for (dx, dy) in [(-0.35, -0.2), (0.25, -0.3), (0, 0.2), (-0.4, 0.4), (0.45, 0.25)] as [(CGFloat, CGFloat)] { dot(x + dx * r, y + dy * r, r * 0.07 + 0.5, 0xF6C3B8) } }
}
