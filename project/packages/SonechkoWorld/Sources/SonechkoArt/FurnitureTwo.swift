import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsTwo: [String: Int] = ["pendant": 2]
}

extension Pen {
    /// The furniture of the kitchen. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureTwo(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, look = finish.shape
        func legs(_ xs: [CGFloat], _ top: CGFloat, _ width: CGFloat = 7) { for x in xs { wood(box(x, top, width, h - top - 1, 1), wd.shade, grain: 0) } }
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        switch id {
        case "herbs":
            wood(box(2, h - 12, w - 4, 10, 2), wd, grain: 1)
            for (i, t) in [4, 3, 4].enumerated() { moved(4 + CGFloat(i) * 37, h - 54, scale: 0.46) { greenItem(t) } }
        case "pendant":
            line([(w / 2, 0), (w / 2, 74)], 1.2); glow(w / 2, 116, 46, Hue.sunshine, 0.6)
            if look == 1 { for k in 0..<6 { let x = 10 + CGFloat(k) * 14.4; line([(w / 2, 70), (x, 104)], 1, Hue.sand.shade) }; shape(blob([(w / 2 - 12, 72), (w / 2 + 12, 72), (w - 6, 108), (w / 2, 114), (6, 108)], tension: 0.35), Hue.sand) { for y in stride(from: CGFloat(78), to: 114, by: 6) { line([(0, y), (w, y)], 0.5, Hue.bark) } } } else { shape(blob([(w / 2 - 8, 70), (w / 2 + 8, 70), (w / 2 + 22, 86), (w - 6, 108), (w / 2, 114), (6, 108), (w / 2 - 22, 86)], tension: 0.5), d.paint) }
            shape(oval(w / 2, 114, 9, 8), Hue.sunshine, shade: 0, line: 0.7)
        case "sink":
            wood(box(6, 50, w - 12, h - 52, 3), d.paint, grain: 0); for x in [14, 72] as [CGFloat] { shape(box(x, 66, 50, h - 76, 4), d.paint.light, shade: 0.08, line: 0.8); dot(x == 14 ? 57 : 79, 92, 2.6, Hue.brass) }
            shape(box(18, 42, 72, 26, 5), Hue.cream, shade: 0.1); wood(box(2, 38, w - 4, 11, 3), Hue.bark, grain: 1); shape(box(26, 37, 56, 9, 3), Hue.slate.light, shade: 0, line: 0.7)
            outline(blob([(54, 38), (54, 14), (64, 8), (74, 16), (74, 22)], closed: false), 2.4, Hue.brass.shade); dot(54, 24, 3, Hue.brass)
            prop(0) { for i in 0..<3 { shape(oval(102 + CGFloat(i) * 3, 33 - CGFloat(i) * 5, 14, 4.4), [Hue.cream, Hue.rose, Hue.sky][i], shade: 0, line: 0.7) } }
        case "cooker":
            let c = d.paint
            shape(blob([(18, 4), (w - 18, 4), (w - 24, 46), (w - 4, 74), (4, 74), (24, 46)], tension: 0.12), c.light, shade: 0.1); line([(8, 68), (w - 8, 68)], 0.7)
            shape(box(4, 120, w - 8, h - 124, 5), c); shape(box(0, 112, w, 11, 3), Hue.iron)
            shape(box(16, 142, w - 32, 42, 5), Hue.walnut.deep, shade: 0); glow(w / 2, 170, 26, Hue.apricot, 0.75); moved(w / 2 - 18, 148, scale: 0.36) { bakeItem(4) }; outline(box(16, 142, w - 32, 42, 5)); line([(22, 137), (w - 22, 137)], 1.7, Hue.brass.shade)
            for x in [20, 35, 65, 80] as [CGFloat] { dot(x, 130, 3.2, Hue.brass) }
            shape(box(14, 88, 36, 25, 5), Hue.teal); shape(box(11, 84, 42, 6, 3), Hue.teal.light, shade: 0); dot(32, 81, 3, Hue.terracotta)
            prop(0) { shape(blob([(58, 98), (88, 98), (84, 112), (62, 112)], tension: 0.3), Hue.iron) }; let f = CGFloat(frame % 3) * 2; line([(28, 74 - f), (33, 64 - f), (28, 54 - f)], 0.9, Hue.white); line([(40, 76 - f), (44, 68 - f), (40, 60 - f)], 0.9, Hue.white)
        case "dresser":
            wood(box(5, 6, w - 10, 94, 3), d.paint, grain: 0); for y in [14, 44, 72] as [CGFloat] { paint(box(11, y, w - 22, y == 72 ? 22 : 25, 1), Hue.cream); wood(box(8, y + (y == 72 ? 21 : 24), w - 16, 4, 1), d.paint.light, grain: 0) }
            for (i, t) in [Hue.rose, Hue.sky, Hue.honey].enumerated() { shape(oval(22 + CGFloat(i) * 20, 28, 9, 9.5), t, shade: 0, line: 0.7); outline(oval(22 + CGFloat(i) * 20, 28, 5, 5.5), 0.4); cup(22 + CGFloat(i) * 20, 68, 0.3, Hue.cream, t) }
            prop(2) { moved(12, 70, scale: 0.24) { clayItem(6) } }; prop(3) { moved(44, 69, scale: 0.24) { clayItem(5) } }
            wood(box(1, 98, w - 2, h - 100, 3), d.paint, grain: 0); wood(box(0, 95, w, 8, 2), wd, grain: 0); for x in [8, 44] as [CGFloat] { shape(box(x, 110, 32, h - 118, 3), d.paint.light, shade: 0.08, line: 0.8); dot(x == 8 ? 34 : 50, 140, 2.2, Hue.brass) }
        case "larder":
            wood(box(1, 2, w - 2, h - 4, 3), wd, grain: 0)
            for (r, y) in ([8, 48, 88, 128, 168] as [CGFloat]).enumerated() {
                paint(box(6, y, w - 12, 34, 1), wd.deep.alpha(0.6)); wood(box(3, y + 33, w - 6, 5, 1), wd.light, grain: 0)
                let things: [(CGFloat, () -> Void)] = [[(8, { self.berryItem(4) }), (32, { self.berryItem(4) })], [(6, { self.bakeItem(4) }), (33, { self.bakeItem(3) })], [(8, { self.clayItem(4) }), (32, { self.bakeItem(1) })], [(8, { self.berryItem(3) }), (33, { self.lightItem(3) })], [(7, { self.bakeItem(1) }), (32, { self.paperItem(5) })]][r]
                for t in things { moved(t.0, y + 6, scale: 0.275, t.1) }
            }
        case "catbed":
            shape(oval(w / 2, h - 17, w / 2 - 3, 16), Hue.sand) { for k in 0..<12 { line([(CGFloat(k) * 8, h - 4), (CGFloat(k) * 8 + 5, h - 34)], 0.6, Hue.bark) } }
            cloth(oval(w / 2, h - 23, w / 2 - 10, 11), fab, scale: 0.9); cloth(blob([(6, h - 20), (w / 2, h - 10), (w - 6, h - 20), (w - 10, h - 8), (w / 2, h - 2), (10, h - 8)]), fab, scale: 0.9, shade: 0.06)
        case "teacorner":
            wood(box(w / 2 - 4, 54, 8, h - 60, 1), wd.shade, grain: 0); wood(blob([(w / 2 - 22, h - 2), (w / 2, h - 13), (w / 2 + 22, h - 2)]), wd.shade, grain: 0); cloth(blob([(6, 46), (w / 2, 42), (w - 6, 46), (w - 12, 66), (w / 2, 72), (12, 66)]), fab, scale: 0.9); shape(oval(w / 2, 46, w / 2 - 6, 8), Hue.cream, shade: 0.04)
            moved(10, -14, scale: 0.64) { clayItem(7) }; prop(0) { moved(52, 14, scale: 0.28) { bakeItem(7) } }
        case "ktable":
            for (x, f) in [(30, false), (66, false), (w - 66, true), (w - 30, true)] as [(CGFloat, Bool)] { moved(x, h - 34, scale: 1, flip: f) { wood(box(-12, -46, 5, 44, 2), wd.shade, grain: 0); wood(box(6, -46, 5, 44, 2), wd.shade, grain: 0); for y in [-42, -32] as [CGFloat] { wood(box(-9, y, 17, 5, 2), wd, grain: 0) } } }
            legs([24, w - 32], 54, 8)
            wood(box(8, 42, w - 16, 13, 4), wd, grain: 2); cloth(blob([(50, 40), (w - 50, 40), (w - 52, 60), (w / 2 + 24, 66), (w / 2, 60), (w / 2 - 24, 66), (52, 60)], tension: 0.3), fab, scale: 1)
            prop(0) { moved(w / 2 - 24, 4, scale: 0.46) { bakeItem(6) } }; cup(44, 42, 0.36, Hue.cream, d.paint); cup(w - 46, 42, 0.36, Hue.cream, d.paint); prop(1) { moved(w / 2 + 22, 8, scale: 0.34) { bloomItem(3) } }
            for x in [40, w - 58] as [CGFloat] { wood(box(x, h - 26, 22, 6, 2), wd, grain: 0); for d in [2, 15] as [CGFloat] { wood(box(x + d, h - 20, 4, 18, 1), wd.shade, grain: 0) } }
        default: break
        }
    }
}
