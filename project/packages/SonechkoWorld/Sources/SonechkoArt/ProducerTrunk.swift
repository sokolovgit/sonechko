import CoreGraphics
import Foundation
import HearthInk

extension Pen {
    // MARK: Trunk: curiosities and paper. A rounded lid with two straps, and in the end a museum with that roof

    func trunk(_ tier: Int, _ rests: Bool) {
        let dusk = PaintBox.curio, ink = PaintBox.paper, oak = PaintBox.wood, hide: Tone = 0x9A5F3C, cedar: Tone = 0xB07A4C
        func lid(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath { blob([(x - w, y), (x - w * 0.97, y - h * 0.62), (x - w * 0.62, y - h * 0.94), (x, y - h), (x + w * 0.62, y - h * 0.94), (x + w * 0.97, y - h * 0.62), (x + w, y)], tension: 0.5) }
        func stickers() {
            shape(oval(33, 78, 9.5, 7.5), PaintBox.toy.main, shade: 0, line: 0.8); line([(28, 78), (38, 78)], 1.1, Hue.white)
            rotated(-12, 66, 78) { shape(box(57, 71, 18, 13, 1), Hue.white, shade: 0, line: 0.8); line([(60, 81), (65, 74), (71, 81)], 1.1, ink.main) }
        }
        /// Shut, or a little open so that something looks out.
        func shut(_ t: Tone, trim: Tone, _ extras: () -> Void = {}) {
            let gap: CGFloat = rests ? 0 : 9
            if !rests { shape(box(9, 38, 82, 18, 2), 0xFFD27A, shade: 0, line: 0); glow(44, 47, 40, Hue.white, 0.9) }
            wood(box(6, 51, 88, 42, 4), t, grain: 2)
            if !rests { rotated(6, 33, 50) { shape(box(30, 42, 10, 21, 1), Hue.white, shade: 0, line: 0.8); for y in [53, 57] as [CGFloat] { line([(32, y), (38, y)], 0.8, ink.main) } } }
            rotated(rests ? 0 : -3, 93, 50) {
                moved(0, -gap) { wood(lid(50, 53, 44, 37), t, grain: 2); for x in [17, 72] as [CGFloat] { shape(box(x, 20, 11, 33, 1), trim, shade: 0, line: 0.8) }; shape(box(5, 46, 90, 7, 2), t.deep, shade: 0, line: 0.9) }
            }
            for x in [17, 72] as [CGFloat] { shape(box(x, 53, 11, 40, 1), trim, shade: 0, line: 0.8); shape(box(x - 1.5, 62, 14, 9, 2), Hue.brass, shade: 0, line: 0.8) }
            shape(box(41, 47, 18, 19, 3), Hue.brass); dot(50, 55, 2.8); line([(50, 55), (50, 60)], 1.6)
            for x in [4, 87] as [CGFloat] { shape(box(x, 85, 9, 9, 2), Hue.brass, shade: 0, line: 0.8) }
            extras()
        }
        /// Lid up, with a light inside.
        func open(_ t: Tone, trim: Tone, lining: Tone? = nil, _ fill: () -> Void) {
            if rests { return shut(t, trim: trim) }
            wood(lid(50, 52, 43, 50), t, grain: 0); shape(lid(50, 54, 35, 43), lining ?? t.deep, shade: 0, line: 0.8); glow(50, 44, 40, Hue.sunshine, lining == nil ? 0.75 : 0.5)
            fill()
            wood(box(6, 51, 88, 42, 4), t, grain: 2)
            for x in [17, 72] as [CGFloat] { shape(box(x, 51, 11, 42, 1), trim, shade: 0, line: 0.8) }
            shape(box(41, 47, 18, 19, 3), Hue.brass); dot(50, 55, 2.8); line([(50, 55), (50, 60)], 1.6)
            for x in [4, 87] as [CGFloat] { shape(box(x, 85, 9, 9, 2), Hue.brass, shade: 0, line: 0.8) }
        }
        func books(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) { for (i, (h, t)) in ([(24, ink.main), (29, Hue.cream), (22, PaintBox.toy.main)] as [(CGFloat, Tone)]).enumerated() { book(x + CGFloat(i) * 9 * k, y - h * k, 9 * k, h * k, t) } }
        func globe(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            line([(x, y), (x, y - r * 0.5)], 2.2, Hue.brass); shape(box(x - r * 0.7, y - 3, r * 1.4, 4, 2), Hue.brass, shade: 0, line: 0.8)
            shape(oval(x, y - r * 1.45, r, r), PaintBox.clay.main) {
                paint(blob([(x - r * 0.8, y - r * 1.9), (x - r * 0.1, y - r * 2.3), (x + r * 0.1, y - r * 1.6), (x - r * 0.5, y - r * 1.2)], tension: 0.8), PaintBox.green.main)
                paint(blob([(x + r * 0.3, y - r * 1.3), (x + r, y - r * 1.6), (x + r * 0.9, y - r * 0.8), (x + r * 0.2, y - r * 0.6)], tension: 0.8), PaintBox.green.main)
            }
            outline(oval(x, y - r * 1.45, r * 1.18, r * 1.18), 1.4, Hue.brass.deep)
        }
        func suitcase(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
            moved(x, y, scale: k) {
                tube([(-13, -56), (-12, -66), (12, -66), (13, -56)], 6, oak.deep)
                shape(box(-43, -58, 86, 58, 9), dusk.pale.light, shade: 0.12)
                for s in [-1, 1] as [CGFloat] { for y in [-58, 0] as [CGFloat] { let cx = s * 43; shape(blob([(cx, y), (cx - s * 17, y), (cx, y + (y == 0 ? -17 : 17))], tension: 0.5), hide, shade: 0, line: 0.9) }; shape(box(s * 24 - 5, -58, 10, 58, 1), hide, shade: 0, line: 0.9); shape(box(s * 24 - 7, -40, 14, 10, 2), Hue.brass, shade: 0, line: 0.9) }
                line([(-43, -29), (43, -29)], 0.9)
            }
        }
        /// A standing trunk: an arched middle and two doors, or the doors shut.
        func cabinet(_ fill: () -> Void) {
            for x in [26, 67] as [CGFloat] { shape(box(x, 88, 7, 6, 1), Hue.brass, shade: 0, line: 0.8) }
            if rests {
                shape(arch(19, 3, 62, 87, rise: 26), ink.main); line([(50, 3), (50, 90)], 1.2)
                for x in [27, 64] as [CGFloat] { shape(box(x, 9, 9, 81, 1), Hue.straw, shade: 0, line: 0.8) }
                shape(box(41, 42, 18, 19, 3), Hue.brass); dot(50, 50, 2.8); line([(50, 50), (50, 55)], 1.6)
                return
            }
            for s in [-1, 1] as [CGFloat] {
                shape(path { p in
                    p.move(to: CGPoint(x: 50 + s * 27, y: 89)); p.addLine(to: CGPoint(x: 50 + s * 27, y: 28))
                    p.addQuadCurve(to: CGPoint(x: 50 + s * 50, y: 4), control: CGPoint(x: 50 + s * 29, y: 6))
                    p.addLine(to: CGPoint(x: 50 + s * 50, y: 87)); p.closeSubpath()
                }, ink.main)
                for y in [33, 62] as [CGFloat] { shape(box(50 + s * 39 - 9, y, 18, 22, 1), Hue.cream, shade: 0, line: 0.8) }
            }
            shape(poly([(4, 54), (8, 42), (12, 49), (15, 45), (18, 54)]), PaintBox.green.main, shade: 0, line: 0.6); line([(83, 51), (87, 43), (91, 48), (95, 39)], 1.1, PaintBox.toy.main)
            shape(heart(11, 73, 5), PaintBox.toy.main, shade: 0, line: 0.6); star(89, 73, 6, Hue.brass, line: 0.6)
            shape(arch(22, 2, 56, 89, rise: 26), ink.main); shape(arch(27, 8, 46, 80, rise: 21), ink.deep, shade: 0, line: 0.8); glow(50, 40, 40, Hue.sunshine, 0.85)
            fill()
        }
        func wonders() {
            cabinet {
                moved(30, 2, scale: 0.4) { curioItem(8) }; shape(box(26, 40, 48, 4, 1), Hue.brass, shade: 0, line: 0.8)
                globe(39, 68, 9); books(51, 68, 0.75); shape(box(26, 68, 48, 4, 1), Hue.brass, shade: 0, line: 0.8)
                shape(box(29, 74, 42, 13, 2), Hue.cream, shade: 0.1, line: 0.8); knob(50, 80.5)
            }
        }
        /// Small drawers with labels.
        func drawers(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ rows: Int, _ columns: Int, _ t: Tone) {
            let h: CGFloat = 13, step = (w - 4) / CGFloat(columns)
            shape(box(x, y, w, h * CGFloat(rows) + 3, 2), t)
            for r in 0..<rows { for c in 0..<columns {
                let a = x + 3 + CGFloat(c) * step, b = y + 2.5 + CGFloat(r) * h
                shape(box(a, b, step - 2, h - 2, 1.5), Hue.cream, shade: 0.06, line: 0.8); dot(a + step / 2 - 1, b + 7.6, 1.6, Hue.brass.deep)
                line([(a + step * 0.22, b + 3), (a + step * 0.62, b + 3)], 0.8, ink.main)
            } }
        }

        switch tier {
        case 1:
            rotated(-16, 50, 54) {
                shape(blob([(30, 28), (50, 14), (70, 28), (70, 92), (30, 92)], tension: 0.2), Hue.cream) { paint(box(20, 78, 60, 6, 0), ink.main) }
                shape(oval(50, 30, 5, 5), dusk.main, shade: 0); for (y, w) in [(50, 24), (60, 24), (69, 14)] as [(CGFloat, CGFloat)] { line([(38, y), (38 + w, y)], 1.1, ink.main) }
                line([(50, 28), (42, 12), (58, 2)], 1.6, PaintBox.toy.main)
            }
        case 2:
            let leather: Tone = 0x7D4C33
            tube([(58, 74), (78, 76), (92, 87)], 12, leather)
            handle(48, 46, 36, 27, 14, leather)
            paint(blob([(20, 34), (34, 23), (50, 19), (64, 22), (52, 24), (36, 28)]), leather.light)
            for x in [72, 82] as [CGFloat] { dot(x, 76 + (x - 72) * 0.35, 2, Hue.straw) }
            shape(box(33, 58, 28, 29, 5), Hue.brass); shape(box(40, 65, 14, 15, 2), leather.shade, shade: 0, line: 0.8); tube([(37, 72), (58, 72)], 3.4, Hue.brass.light, line: 0.7)
        case 3: suitcase(50, 92, 1.02)
        case 4: shut(dusk.main, trim: oak.pale) { if !rests { rotated(16, 80, 74) { shape(poly([(74, 70), (80, 65), (86, 70), (86, 84), (74, 84)]), Hue.cream, shade: 0, line: 0.8); line([(77, 76), (83, 76)], 0.8) } } }
        case 5:
            rotated(-5, 44, 30) { suitcase(44, 29, 0.45) }
            moved(6, 11, scale: 0.88) { shut(ink.main, trim: Hue.straw, stickers) }
        case 6: open(dusk.main, trim: cedar, lining: cedar) { globe(29, 56, 12); moved(37, 14, scale: 0.4) { curioItem(3) }; books(64, 56) }
        case 7:
            moved(11, -2, scale: 0.78) { open(dusk.main, trim: Hue.brass) { globe(29, 56, 12); moved(34, 6, scale: 0.46) { curioItem(6) }; books(67, 56, 0.9) } }
            drawers(5, 67, 90, 2, 5, dusk.main)
        case 8: wonders()
        case 9:
            // The third drawer is never quite shut.
            globe(34, 27, 12.5); books(54, 27, 1.15)
            for x in [17, 73] as [CGFloat] { shape(box(x, 87, 10, 7, 3), Hue.brass, shade: 0) }
            shape(box(15, 31, 70, 59, 3), dusk.main); shape(box(10, 25, 80, 8, 3), dusk.deep, shade: 0.1)
            for r in 0..<3 { for c in 0..<2 {
                let x = 19.5 + CGFloat(c) * 31.5, y = 36 + CGFloat(r) * 17.5, ajar = r == 1 && c == 0 && !rests
                if ajar {
                    shape(box(x, y, 29.5, 15, 2), dusk.deep.deep, shade: 0); glow(x + 14.7, y + 7, 22, Hue.sunshine, 0.9)
                    for d in [-5.4, 5.4] as [CGFloat] { shape(oval(x + 14.7 + d, y + 3.6, 4, 4.4), Hue.white, shade: 0, line: 0.8); dot(x + 15.6 + d, y + 4.2, 1.7) }
                }
                shape(box(x - (ajar ? 2.5 : 0), y + (ajar ? 8.5 : 0), 29.5 + (ajar ? 5 : 0), ajar ? 12 : 15, 2), Hue.cream, shade: 0.1)
                let middle = y + (ajar ? 14.5 : 7.5)
                shape(box(x + 8, middle - 4.6, 13.5, 4.6, 1), [ink.main, PaintBox.toy.main, ink.pale][(r + c) % 3], shade: 0, line: 0.7); knob(x + 14.7, middle + 3.4)
            } }
        case 10:
            for x in [40, 62] as [CGFloat] { line([(x, 20), (x, 6)], 1.4) }
            for x in [66, 73] as [CGFloat] { shape(box(x, 6, 5, 9, 1), Hue.brass, shade: 0) }
            shape(box(34, 2.5, 46, 6, 2.5), Hue.brass, shade: 0.12); handle(28, 5.5, 8, 7.6, 5, Hue.brass)
            shape(box(5, 22, 90, 71, 2), ink.main, shade: 0.08)
            shape(box(11, 39, 53, 41, 2), Hue.brass, shade: 0.06)
            window(box(14, 42, 47, 35, 1), dark: rests) {
                line([(28, 36), (28, 50)], 0.9); shape(oval(28, 54, 5, 5), Hue.brass, shade: 0, line: 0.8); shape(oval(28, 54, 3, 3), Hue.white, shade: 0, line: 0.5)
                globe(50, 62, 6)
                shape(box(16, 71, 43, 8, 3), PaintBox.toy.main, shade: 0.1, line: 0.9)
                moved(13.5, 34.5, scale: 0.4) { cat(CatLook(coat: .grey), .sleep, 0) }
            }
            shape(box(8, 78, 59, 6, 2), dusk.deep, shade: 0.1)
            shape(box(70, 42, 20, 51, 2), dusk.main); window(box(74, 47, 12, 19, 1.5), dark: rests); knob(75, 75)
            if rests { tube([(3, 25), (97, 25)], 12, dusk.main) } else { awning(-1, 17, 102, 7, dusk.main, Hue.cream, high: 22) }
        default:
            line([(50, 12), (50, -5)], 1.8); shape(rests ? poly([(50, -5), (56, 6), (50, 8)]) : poly([(50, -5), (70, 0), (50, 6)]), ink.main, shade: 0, line: 0.9)
            shape(box(2, 88, 96, 6, 1), Hue.cream, shade: 0.06); shape(box(7, 83, 86, 6, 1), Hue.cream, shade: 0.06)
            shape(box(8, 48, 84, 36, 1), dusk.main)
            shape(lid(50, 51, 45, 42), dusk.main) { line([(0, 34), (100, 34)], 0.7, dusk.deep); line([(0, 22), (100, 22)], 0.7, dusk.deep) }
            for x in [14, 74] as [CGFloat] {
                shape(box(x, 13, 12, 37, 1), Hue.straw, shade: 0, line: 0.8)
                shape(box(x, 54, 12, 30, 1), Hue.cream, shade: 0.1); for d in [4, 8] as [CGFloat] { line([(x + d, 57), (x + d, 81)], 0.7, Hue.straw.deep) }
                for y in [50, 80] as [CGFloat] { shape(box(x - 2.5, y, 17, 5, 1.5), Hue.cream, shade: 0, line: 0.9) }
            }
            shape(box(34, 42, 32, 42, 5), Hue.brass); for (x, y) in [(38, 46), (62, 46), (38, 80), (62, 80)] as [(CGFloat, CGFloat)] { dot(x, y, 1.4, Hue.brass.deep) }
            let keyhole = oval(50, 58, 8.5, 8.5).union(poly([(46.5, 60), (53.5, 60), (58, 84), (42, 84)]))
            shape(keyhole, rests ? dusk.deep : Hue.lamplight, shade: 0); if !rests { clipped(keyhole) { glow(50, 66, 22, Hue.sunshine, 0.9) } }
            window(oval(50, 26, 7.5, 7.5), dark: rests); line([(50, 18.5), (50, 33.5)], 0.8); line([(42.5, 26), (57.5, 26)], 0.8)
        }
    }
}
