import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Party things. A box with streamers flying out of it, and in the end a whole fair

    func partyBox(_ tier: Int, _ rests: Bool) {
        let pink = PaintBox.party, sky = PaintBox.clay, oak = PaintBox.wood, gold: Tone = 0xF6C65B
        func striped(_ p: CGPath, _ step: CGFloat, _ a: Tone = Hue.white, _ b: Tone = PaintBox.party.main) { let r = p.boundingBoxOfPath; shape(p, a) { for x in stride(from: r.minX, to: r.maxX, by: step) { paint(box(x, r.minY, step / 2, r.height, 0), b) } } }
        func streamers(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) {
            guard !rests else { return }
            moved(x, y, scale: k) {
                for (i, t) in [pink.main, Hue.brass, pink.deep, Hue.white].enumerated() { let a = -28 + CGFloat(i) * 19; tube([(a * 0.5, 0), (a - 8, -14), (a + 6, -25), (a - 3, -40)], 3.6, t, line: 0.6) }
                star(-12, -35, 7, Hue.brass); for (a, d, t) in [(14, -42, pink.main), (34, -24, Hue.brass), (-38, -22, pink.deep), (2, -20, sky.main)] as [(CGFloat, CGFloat, Tone)] { shape(oval(a, d, 3, 3), t, shade: 0, line: 0.6) }
            }
        }
        func balloon(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone, to: (CGFloat, CGFloat)) {
            line([(x, y + r * 1.2), ((x + to.0) / 2 + 3, (y + to.1) / 2 + 6), to], 0.9)
            shape(poly([(x - r * 0.18, y + r * 1.3), (x + r * 0.18, y + r * 1.3), (x, y + r)]), t, shade: 0, line: 0.8)
            shape(blob([(x, y - r * 1.08), (x + r * 0.95, y - r * 0.3), (x + r * 0.5, y + r * 0.85), (x, y + r * 1.12), (x - r * 0.5, y + r * 0.85), (x - r * 0.95, y - r * 0.3)], tension: 0.95), t, shade: 0.12)
            paint(oval(x - r * 0.4, y - r * 0.45, r * 0.18, r * 0.26), Hue.white.alpha(0.9))
        }
        func flags(_ pts: [(CGFloat, CGFloat)], _ n: Int, _ k: CGFloat) {
            let along = Rough.flatten(blob(pts, closed: false), step: 1).first?.points ?? []
            line(pts, 0.9)
            for i in 0..<n { let p = along[min(along.count - 1, (2 * i + 1) * along.count / (2 * n))]; shape(poly([(p.x - 5 * k, p.y), (p.x + 5 * k, p.y), (p.x, p.y + 12 * k)]), [Hue.white, Hue.brass, pink.deep][i % 3], shade: 0, line: 0.7) }
        }
        func wheel(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            shape(oval(x, y, r, r), Hue.brass); shape(oval(x, y, r * 0.72, r * 0.72), Hue.cream, shade: 0, line: 0.7)
            for k in 0..<4 { let a = CGFloat(k) * .pi / 4; line([(x - cos(a) * r * 0.7, y - sin(a) * r * 0.7), (x + cos(a) * r * 0.7, y + sin(a) * r * 0.7)], 1, Hue.brass.deep) }
            shape(oval(x, y, r * 0.2, r * 0.2), pink.deep, shade: 0, line: 0.7)
        }
        func bow(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone) { for s in [-1, 1] as [CGFloat] { shape(blob([(x, y), (x + s * 15 * k, y - 9 * k), (x + s * 16 * k, y + 7 * k)], tension: 0.85), t, shade: 0.1, line: 0.9) }; shape(oval(x, y, 4 * k, 4 * k), t, shade: 0, line: 0.9) }
        func hat(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ a: Tone, _ b: Tone) {
            moved(x, y, scale: k) {
                shape(blob([(0, -72), (30, -6), (16, 2), (0, 4), (-16, 2), (-30, -6)], tension: 0.2), a) { for d in [-62, -40, -18] as [CGFloat] { paint(poly([(-40, d + 8), (40, d - 12), (40, d - 2), (-40, d + 18)]), b) } }
                shape(wavy(0, -74, 9, 9, 8, dip: 0.82), Hue.brass, shade: 0.1)
            }
        }
        /// The trunk with its lid up like a little stage, and everything for a party in it.
        func stage() {
            if !rests { for (s, t, u) in [(-1, Hue.brass, sky.main), (1, sky.main, Hue.brass)] as [(CGFloat, Tone, Tone)] { tube([(50 + s * 36, 58), (50 + s * 48, 46), (50 + s * 43, 36), (50 + s * 51, 25)], 4, t, line: 0.7); tube([(50 + s * 34, 60), (50 + s * 51, 58), (50 + s * 50, 49)], 4, u, line: 0.7) } }
            if rests {
                shape(arch(6, 24, 88, 34, rise: 20), pink.main); shape(box(3, 50, 94, 9, 3), pink.deep)
            } else {
                shape(arch(7, 2, 86, 54, rise: 34), pink.deep); shape(arch(14, 10, 72, 46, rise: 27), Hue.cream, shade: 0, line: 0.8)
                present(26, 56, 22, 22, sky.main, Hue.white); hat(50, 56, 0.5, Hue.white, pink.main); hat(71, 57, 0.4, Hue.brass, Hue.white); balloon(66, 22, 9, pink.main, to: (62, 54))
                flags([(14, 18), (50, 12), (86, 18)], 6, 0.8)
            }
            shape(box(5, 54, 90, 39, 4), pink.main)
            for x in [14, 77] as [CGFloat] { shape(box(x, 54, 9, 39, 1), Hue.brass, shade: 0, line: 0.8) }
            flags([(23, 66), (50, 73), (77, 66)], 5, 0.85); star(50, 62, 9, Hue.brass)
        }
        /// A round-roofed wagon with a horn on top.
        func wagon() {
            if !rests { for (i, t) in [Hue.white, pink.deep, sky.main].enumerated() { let d = CGFloat(i) * 9; tube([(80, 6 + d * 0.3), (88, -2 + d), (93, 4 + d), (100, -1 + d)], 3, t, line: 0.6) } }
            rotated(-16, 66, 12) { shape(poly([(48, 9), (48, 17), (78, 27), (78, -1)]), Hue.brass, shade: 0.12); shape(box(43, 8, 7, 10, 3), Hue.brass.light, shade: 0); shape(oval(79, 13, 5.5, 14.5), Hue.sunshine, shade: 0); shape(oval(79.5, 13, 2.8, 8.6), pink.deep, shade: 0, line: 0.8) }
            for x in [26, 72] as [CGFloat] { wheel(x, 82, 12) }
            shape(box(10, 34, 78, 43, 3), pink.main); for x in [10, 84] as [CGFloat] { shape(box(x - 1, 34, 6, 43, 1), Hue.white, shade: 0, line: 0.8) }
            shape(box(6, 73, 86, 7, 2), pink.deep)
            window(arch(46, 43, 30, 24, rise: 10), dark: rests) { hat(61, 67, 0.28, pink.main, Hue.white) }; line([(61, 43), (61, 67)], 0.8)
            shape(arch(20, 42, 19, 32, rise: 9), Hue.cream); shape(heart(29.5, 54, 4.4), pink.deep, shade: 0, line: 0.7); knob(35, 63)
            for (i, y) in ([79, 86] as [CGFloat]).enumerated() { shape(box(17 - CGFloat(i) * 3, y, 25 + CGFloat(i) * 3, 6, 1), oak.pale, shade: 0, line: 0.8) }
            shape(blob([(2, 36), (6, 22), (26, 13), (50, 11), (74, 13), (94, 22), (98, 36), (50, 33)], tension: 0.5), Hue.white) { for i in 0..<5 { let x = 2 + CGFloat(i) * 20; paint(poly([(x + 3, 0), (x + 12, 0), (x + 10, 44), (x, 44)]), pink.main) } }
            lights([(8, 38), (22, 36.5), (36, 36), (50, 36), (64, 36), (78, 36.5), (92, 38)], lit: !rests)
        }
        /// A round tent with its flap open, or tied shut. `fill` is what can be seen inside.
        func tent(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Tone, _ fill: () -> Void = {}) {
            moved(x, y, scale: k) {
                striped(poly([(-35, -46), (35, -46), (38, 0), (-38, 0)]), 15.2, Hue.white, t)
                let way = blob([(0, -44), (9, -26), (17, 0), (-17, 0), (-9, -26)], tension: 0.35)
                shape(way, rests ? t.deep : Hue.walnut.deep, shade: 0) { if !rests { glow(0, -10, 30, Hue.sunshine, 1); fill() } }
                if rests { line([(0, -42), (0, 0)], 1.2); shape(box(-6, -20, 12, 5, 2), Hue.brass, shade: 0, line: 0.8) } else { for s in [-1, 1] as [CGFloat] { shape(blob([(s * 1, -45), (s * 10, -27), (s * 18, 0), (s * 26, 0), (s * 20, -22), (s * 12, -45)], tension: 0.4), t, shade: 0.12); shape(oval(s * 18.5, -20, 3, 3), Hue.brass, shade: 0, line: 0.8) } }
                line([(0, -88), (0, -101)], 1.8); shape(rests ? poly([(0, -101), (6, -89), (0, -87)]) : poly([(0, -101), (19, -95.5), (0, -90)]), t.deep, shade: 0, line: 0.95)
                let top = blob([(0, -90), (14, -68), (44, -45), (44, -40), (29, -35), (15, -41), (0, -35), (-15, -41), (-29, -35), (-44, -40), (-44, -45), (-14, -68)], tension: 0.3)
                shape(top, Hue.white) { for (a, b) in [(-45, -29), (-9, 9), (29, 45)] as [(CGFloat, CGFloat)] { paint(poly([(0, -92), (a, -32), (b, -32)]), t) } }
            }
        }
        /// A drum with its sticks crossed on it.
        func drum(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                shape(box(-13, -17, 26, 17, 3), sky.main); line([(-13, -15), (-6.5, -2), (0, -15), (6.5, -2), (13, -15)], 1.3, Hue.white, smooth: false)
                shape(oval(0, -17, 13, 4), Hue.white, shade: 0); for s in [-1, 1] as [CGFloat] { line([(s * 10, -27), (-s * 6, -18)], 1.8, oak.pale); dot(-s * 6, -18, 2.2, oak.main) }
            }
        }
        /// The big wheel, with a seat at every spoke.
        func ferris(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, seats n: Int = 8) {
            for s in [-1, 1] as [CGFloat] { tube([(x, y), (x + s * r * 0.6, y + r * 1.42)], max(4, r * 0.15), pink.deep, line: 0.9) }
            for i in 0..<n / 2 { let a = CGFloat(i) * 2 * .pi / CGFloat(n); line([(x - cos(a) * r, y - sin(a) * r), (x + cos(a) * r, y + sin(a) * r)], max(1.4, r * 0.06), pink.deep) }
            let rim = oval(x, y, r, r).copy(strokingWithWidth: max(3.4, r * 0.13), lineCap: .round, lineJoin: .round, miterLimit: 2)
            shape(rim, Hue.white, shade: 0, line: 0.8)
            shape(oval(x, y, r * 0.26, r * 0.26), pink.main, shade: 0.1); star(x, y, r * 0.17, Hue.brass, line: 0.7)
            for i in 0..<n {
                let a = CGFloat(i) * 2 * .pi / CGFloat(n), u = x + cos(a) * r, v = y + sin(a) * r, t = [pink.main, Hue.sunshine, sky.main, Hue.sunshine][i % 4], w = r * 2.1 / CGFloat(n)
                shape(blob([(u - w, v), (u + w, v), (u + w * 0.74, v + w * 1.25), (u - w * 0.74, v + w * 1.25)], tension: 0.5), t, shade: 0.12)
                shape(blob([(u - w * 1.14, v + 0.5), (u - w * 0.5, v - w * 0.9), (u + w * 0.5, v - w * 0.9), (u + w * 1.14, v + 0.5)], tension: 0.5), i.isMultiple(of: 2) ? Hue.white : pink.main, shade: 0, line: 0.9)
            }
        }

        switch tier {
        case 1:
            rotated(9, 50, 60) { hat(50, 88, 1, pink.main, Hue.sunshine); line([(22, 82), (34, 94), (50, 97), (66, 94), (78, 82)], 1.1, Hue.straw.deep) }
        case 2:
            rotated(42, 44, 60) {
                for (i, t) in [pink.deep, Hue.brass, sky.main].enumerated() { let a = CGFloat(i - 1); tube([(44 + a * 8, 50), (44 + a * 18 - 5, 36), (44 + a * 22 + 6, 25), (44 + a * 27 - 2, 13)], 4.4, t, line: 0.7) }
                shape(poly([(24, 52), (64, 52), (48, 100), (40, 100)]), pink.main) { for y in [60, 76, 92] as [CGFloat] { paint(box(14, y, 60, 8, 0), Hue.white) } }
                shape(oval(44, 52, 21, 6.5), pink.deep, shade: 0)
            }
            star(86, 50, 8, Hue.brass); star(44, 15, 7, pink.main); for (x, y, t) in [(62, 12, Hue.white), (90, 28, pink.main), (32, 30, sky.main), (78, 70, Hue.white)] as [(CGFloat, CGFloat, Tone)] { shape(oval(x, y, 3.4, 3.4), t, shade: 0, line: 0.7) }
        case 3:
            for (x, y, t, a) in [(30, 38, Hue.brass, -12), (46, 35, pink.main, -3), (62, 36, sky.main, 5), (74, 41, PaintBox.green.main, 14)] as [(CGFloat, CGFloat, Tone, CGFloat)] { rotated(a, x, y) { shape(box(x - 5, y - 22, 10, 44, 2), t, line: 0.8); shape(poly([(x - 5, y - 22), (x + 5, y - 22), (x, y - 32)]), Hue.cream, shade: 0, line: 0.8) } }
            shape(blob([(15, 50), (85, 50), (82, 92), (18, 92)], tension: 0.12), Hue.silver) { paint(box(0, 64, 100, 15, 0), pink.main) }
            shape(box(12, 46, 76, 9, 4), Hue.slate); for x in [28, 50, 72] as [CGFloat] { star(x, 71.5, 5.5, Hue.white) }
        case 4:
            streamers(50, 50); shape(box(14, 52, 72, 41, 3), Hue.straw); shape(box(44, 52, 12, 41, 0), pink.main, shade: 0, line: 0.8)
            shape(box(9, 44, 82, 13, 3), Hue.straw.light); shape(box(44, 44, 12, 13, 0), pink.main, shade: 0, line: 0.8); if rests { bow(50, 40, 1.3, pink.main) }
        case 5:
            balloon(84, 18, 14, pink.deep, to: (80, 50)); streamers(42, 50)
            striped(box(12, 54, 76, 39, 3), 15.2); shape(box(7, 45, 86, 14, 3), pink.deep); star(50, 76, 13, Hue.brass); if rests { bow(44, 41, 1.4, Hue.brass) }
        case 6: stage()
        case 7:
            tube([(86, 62), (98, 50), (99, 40)], 4.6, oak.main)
            moved(5, 0, scale: 0.86) { stage() }
            shape(box(4, 74, 86, 7, 2), oak.main, line: 0.9); for x in [24, 70] as [CGFloat] { wheel(x, 80, 14) }
        case 8: wagon()
        case 9:
            tent(50, 93, 1.01, pink.main) { drum(0, -1, 0.8) }
            lights((0..<7).map { i in let u = (CGFloat(i) - 3) / 3; return (50 + u * 45, 51 + abs(u) * 2 - (i.isMultiple(of: 2) ? 0 : 4)) }, lit: !rests)
            if !rests { note(12, 34, 1.4); note(84, 26, 1.2); note(95, 42) }
        case 10:
            ferris(50, 38, 35)
            shape(box(8, 84, 84, 10, 3), pink.deep, shade: 0.1); lights((0..<8).map { (14 + CGFloat($0) * 10.3, 89) }, lit: !rests)
            tent(50, 86, 0.36, gold)
        default:
            for s in [-1, 1] as [CGFloat] { tent(50 + s * 29.4, 70, 0.52, s < 0 ? gold : sky.main) }
            ferris(50, 31, 27)
            striped(box(6, 62, 88, 31, 3), 17.6)
            shape(box(1, 55, 98, 12, 3), pink.deep); lights((0..<9).map { (7 + CGFloat($0) * 10.8, 61) }, lit: !rests)
            shape(arch(36, 66, 28, 27, rise: 14), Hue.brass); window(arch(40, 71, 20, 22, rise: 10), dark: rests); star(50, 67, 7, Hue.white)
        }
    }
}
