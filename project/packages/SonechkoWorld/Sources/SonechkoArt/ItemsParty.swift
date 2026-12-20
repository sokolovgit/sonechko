import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Party things: candy pink and pointed

    func partyItem(_ tier: Int) {
        let p = PaintBox.party
        func gift(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone, _ ribbon: Tone, dots: Tone? = nil) {
            let side = box(x - w / 2, y - h, w, h, 2)
            if let dots { cloth(side, Fabric(t, .dots, accent: dots), scale: 0.9) } else { shape(side, t) }
            shape(box(x - w * 0.09, y - h, w * 0.18, h, 0), ribbon, shade: 0, line: 0.6)
            shape(box(x - w / 2 - 2.5, y - h - 2, w + 5, h * 0.25, 2), t.light, shade: 0.08)
            shape(box(x - w * 0.09, y - h - 2, w * 0.18, h * 0.25, 0), ribbon, shade: 0, line: 0.6)
            for s in [-1, 1] as [CGFloat] { shape(poly([(x, y - h - 2), (x + s * w * 0.22, y - h - 15), (x + s * w * 0.42, y - h - 10), (x + s * w * 0.3, y - h - 3)]), ribbon, shade: 0.1, line: 0.9) }
        }
        func pennants(_ rope: [(CGFloat, CGFloat)], _ n: Int, _ size: CGFloat, _ tones: [Tone]) {
            line(rope, 1.2)
            let spots = Rough.flatten(blob(rope, closed: false), step: 1).first?.points ?? []
            for i in 0..<n {
                let a = spots[min(spots.count - 1, (2 * i + 1) * spots.count / (2 * n))], t = tones[i % tones.count]
                shape(poly([(a.x - size * 0.5, a.y), (a.x + size * 0.5, a.y), (a.x, a.y + size * 1.3)]), t, shade: 0.1, line: 0.9)
            }
        }

        switch tier {
        case 1:
            shape(blob([(6, 66), (24, 50), (46, 52), (62, 46), (84, 30), (84, 40), (94, 42), (86, 50), (66, 66), (48, 70), (28, 68), (16, 80), (16, 70)], tension: 0.25), p.main, shade: 0.1) {
                for x in stride(from: CGFloat(20), to: 94, by: 15) { paint(poly([(x, 20), (x + 6.5, 20), (x - 3, 90), (x - 9.5, 90)]), Hue.white) }
            }
            for (x, y, a, t) in [(34, 84, 20, Hue.straw), (58, 82, -30, p.deep), (74, 72, 50, Hue.white)] as [(CGFloat, CGFloat, CGFloat, Tone)] { rotated(a, x, y) { shape(poly([(x - 5, y - 4), (x + 5, y - 3), (x, y + 6)]), t, shade: 0, line: 0.8) } }
        case 2:
            for (x, y, t) in [(17, 40, p.main), (33, 55, Hue.white), (51, 61, p.main), (69, 55, Hue.brass), (84, 40, p.deep)] as [(CGFloat, CGFloat, Tone)] {
                let ring = oval(x, y, 10.5, 12.5).copy(strokingWithWidth: 7, lineCap: .round, lineJoin: .round, miterLimit: 2).normalized(using: .winding)
                shape(ring, t, shade: 0)
                outline(oval(x, y, 14, 16), 0.5)
            }
            for (x, s) in [(11, 1), (90, -1)] as [(CGFloat, CGFloat)] { shape(poly([(x - s * 4, 16), (x + s * 5, 12), (x + s * 7, 24), (x - s, 26)]), Hue.straw, shade: 0, line: 0.8) }
        case 3:
            line([(50, 74), (45, 82), (54, 88), (49, 98)], 1.2)
            shape(blob([(50, 5), (74, 14), (82, 38), (68, 62), (50, 71), (32, 62), (18, 38), (26, 14)]), p.main) {
                for (x, y, r) in [(60, 25, 15), (36, 44, 13), (64, 53, 10)] as [(CGFloat, CGFloat, CGFloat)] { star(x, y, r, Hue.white, line: 0) }
                paint(blob([(28, 34), (32, 20), (40, 13), (38, 24), (33, 36)], tension: 0.8), p.pale)
            }
            shape(poly([(43, 70), (57, 70), (50, 63)]), p.deep, shade: 0)
            for s in [-1, 1] as [CGFloat] { shape(poly([(50, 78), (50 + s * 12, 72), (50 + s * 12, 85)]), Hue.white, shade: 0.08, line: 0.9) }
        case 4:
            pennants([(6, 14), (28, 27), (54, 29), (94, 12)], 5, 18, [p.main, Hue.white, p.deep, Hue.brass, p.main])
            pennants([(6, 53), (30, 65), (60, 67), (94, 51)], 5, 18, [Hue.white, p.main, Hue.brass, p.main, p.deep])
        case 5:
            let cable: [(CGFloat, CGFloat)] = [(6, 14), (30, 30), (62, 14), (92, 28), (76, 52), (40, 46), (12, 60), (30, 79), (62, 75)]
            line(cable, 1)
            let spots = Rough.flatten(blob(cable, closed: false), step: 1).first?.points ?? []
            for i in 0..<9 {
                let a = spots[min(spots.count - 1, (2 * i + 1) * spots.count / 18)], t = [p.main, PaintBox.light.main, p.main, Hue.white, p.deep][i % 5]
                glow(a.x, a.y + 9, 15, t, 0.5)
                shape(blob([(a.x - 4, a.y + 2.5), (a.x + 4, a.y + 2.5), (a.x + 7, a.y + 10), (a.x, a.y + 19.5), (a.x - 7, a.y + 10)], tension: 0.6), t, shade: 0.08, line: 0.85)
                paint(oval(a.x - 2.4, a.y + 8.5, 1.5, 2.8), Hue.white.alpha(0.9))
                shape(box(a.x - 2.8, a.y - 1.5, 5.6, 5, 1), PaintBox.green.deep, shade: 0, line: 0.7)
            }
        case 6:
            gift(48, 93, 45, 32, p.main, Hue.white)
            rotated(-4, 48, 59) { gift(47, 59, 38, 24, PaintBox.clay.main, Hue.white, dots: Hue.white) }
            rotated(6, 52, 33) { gift(51, 33, 25, 17, p.pale, p.deep) }
            rotated(14, 68, 80) { shape(poly([(64, 74), (78, 74), (78, 86), (64, 86), (60, 80)]), Hue.straw, shade: 0, line: 0.8); dot(64.5, 80, 1.2) }
        default:
            line([(50, 14), (50, 2)], 1.2); shape(poly([(50, 2), (66, 6), (50, 11)]), Hue.brass, shade: 0, line: 0.9)
            shape(poly([(14, 92), (86, 92), (95, 82), (5, 82)]), p.deep); shape(oval(50, 81, 45, 6.5), p.pale, shade: 0)
            for x in [20, 50, 80] as [CGFloat] { tube([(x, 40), (x, 82)], 3.6, Hue.brass, line: 0.8) }
            for (x, y) in [(35, 66), (66, 62)] as [(CGFloat, CGFloat)] {
                shape(blob([(x + 11, y - 5), (x + 18, y), (x + 15, y + 7)], tension: 0.8), p.main, shade: 0, line: 0.8)
                for dx in [-8, 8] as [CGFloat] { tube([(x + dx, y + 4), (x + dx - 2, y + 14)], 3.4, Hue.white, line: 0.8) }
                shape(blob([(x - 12, y), (x - 2, y - 7), (x + 11, y - 6), (x + 13, y + 6), (x - 10, y + 8)]), Hue.white)
                shape(blob([(x - 8, y), (x - 17, y - 9), (x - 15, y - 17), (x - 6, y - 17), (x - 2, y - 5)], tension: 0.7), Hue.white, shade: 0)
                shape(blob([(x - 9, y - 19), (x - 3, y - 14), (x - 1, y - 5), (x - 6, y - 9)], tension: 0.7), p.main, shade: 0, line: 0.7); dot(x - 12, y - 12, 1.4)
                shape(box(x - 4, y - 8, 10, 8, 2), p.main, shade: 0, line: 0.7)
            }
            shape(blob([(3, 40), (50, 10), (97, 40), (50, 46)], tension: 0.35), p.main) { for x in stride(from: CGFloat(4), to: 98, by: 23) { paint(poly([(50, 8), (x, 50), (x + 11.5, 50)]), Hue.white) } }
            for i in 0..<7 { let x = 6 + CGFloat(i) * 12.6, y = 39 + sin(CGFloat(i + 0) / 6 * .pi) * 4; shape(poly([(x, y), (x + 12.6, y + (i < 3 ? 1 : i > 3 ? -1 : 0)), (x + 6.3, y + 13)]), i.isMultiple(of: 2) ? p.main : Hue.white, shade: 0, line: 0.8) }
        }
    }
}
