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
            let cable: [(CGFloat, CGFloat)] = [(5, 12), (26, 23), (50, 26), (74, 22), (93, 18), (89, 44), (68, 55), (44, 55), (22, 62), (12, 80)]
            tube(cable, 2.6, p.deep, line: 0.8)
            for (x, y, a) in [(22, 21, 8), (50, 25.5, 0), (78, 21.5, -8), (66, 55, -5), (36, 57, 5)] as [(CGFloat, CGFloat, CGFloat)] {
                rotated(a, x, y) {
                    glow(x, y + 20, 15, Hue.sunshine, 0.9)
                    shape(oval(x, y + 19, 6.6, 7), 0xFFE58A, shade: 0.06); paint(oval(x - 2.2, y + 20, 1.7, 2.6), Hue.white)
                    shape(frilled([(x - 4.5, y + 4), (x + 4.5, y + 4), (x + 12.5, y + 17), (x - 12.5, y + 17)], [0, 0, 4, 0], 2.2), y > 40 ? p.pale : p.main, shade: 0.12) { for d in [-3, 3] as [CGFloat] { line([(x + d * 0.8, y + 4), (x + d * 2, y + 20)], 0.7, p.deep) } }
                    shape(box(x - 3.6, y - 2, 7.2, 7, 1.5), Hue.brass, shade: 0.1, line: 0.9)
                }
            }
            rotated(24, 10, 86) { for d in [-2.6, 2.6] as [CGFloat] { line([(10 + d, 91), (10 + d, 97)], 1.6, Hue.slate) }; shape(box(4.5, 80, 11, 12, 3), Hue.white, shade: 0.12) }
        case 6:
            gift(48, 93, 45, 32, p.main, Hue.white)
            rotated(-4, 48, 59) { gift(47, 59, 38, 24, PaintBox.clay.main, Hue.white, dots: Hue.white) }
            rotated(6, 52, 33) { gift(51, 33, 25, 17, p.pale, p.deep) }
            rotated(14, 68, 80) { shape(poly([(64, 74), (78, 74), (78, 86), (64, 86), (60, 80)]), Hue.straw, shade: 0, line: 0.8); dot(64.5, 80, 1.2) }
        case 7:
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
        default: littleStage()
        }
    }

    /// The curtain has stuck halfway, so all we see of the star are the legs.
    private func littleStage() {
        let p = PaintBox.party, gold: Tone = 0xF6C65B
        shape(box(11, 28, 78, 46, 2), PaintBox.clay.main, shade: 0) {
            glow(68, 60, 30, Hue.white, 0.9)
            paint(blob([(0, 80), (10, 66), (40, 68), (62, 62), (84, 66), (100, 62), (100, 80)]), PaintBox.green.main)
        }
        for x in [66, 75] as [CGFloat] { tube([(x, 40), (x, 68)], 5.6, PaintBox.paper.main, line: 0.9); shape(blob([(x - 4, 74), (x - 4, 67), (x + 2, 67), (x + 6, 74)], tension: 0.5), PaintBox.toy.main, shade: 0, line: 0.9) }
        let hem: [(CGFloat, CGFloat)] = [(90, 37), (81, 46), (72, 46), (63, 54), (54, 55), (45, 62), (36, 63), (26, 70), (11, 71)]
        shape(blob([(11, 26), (90, 26)] + hem, tension: 0.35), p.deep, shade: 0.06) {
            for i in 0..<9 { let x = 15 + CGFloat(i) * 9; line([(x, 24), (x - 1, 80)], i.isMultiple(of: 2) ? 2.2 : 1.1, i.isMultiple(of: 2) ? p.deep.deep : p.main) }
        }
        line(hem, 3.4, gold)
        for s in [-1, 1] as [CGFloat] { shape(box(50 + s * 42 - 5, 25, 10, 51, 2), p.main, shade: 0.12); for y in [35, 48, 61] as [CGFloat] { shape(oval(50 + s * 42, y, 2.8, 2.8), Hue.sunshine, shade: 0, line: 0.7) } }
        shape(frilled([(3, 20), (97, 20), (97, 30), (3, 30)], [0, 0, 7, 0], 4), p.main, shade: 0.06)
        shape(blob([(28, 22), (34, 12), (50, 7), (66, 12), (72, 22), (50, 27)], tension: 0.6), Hue.cream, shade: 0.08); star(50, 17, 7.4, gold, line: 0.9)
        wood(box(3, 73, 94, 8, 2), gold, grain: 0)
        shape(box(6, 80, 88, 13, 2), p.deep) { for i in 0..<9 { paint(heart(11 + CGFloat(i) * 9.8, 86.5, 2.8), p.pale) } }
        for x in [17, 36, 55, 86] as [CGFloat] { shape(blob([(x - 5, 75), (x - 4, 69), (x, 67), (x + 4, 69), (x + 5, 75)], tension: 0.6), Hue.cream, shade: 0.1, line: 0.9) }
    }
}
