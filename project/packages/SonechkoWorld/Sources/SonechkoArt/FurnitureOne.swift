import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsOne: [String: Int] = [:]
}

extension Pen {
    /// The furniture of the one room. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureOne(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        switch id {
        case "rug":
            let a = d.paint
            for k in 0..<40 { let t = CGFloat(k) / 40 * 2 * .pi; line([(w / 2 + cos(t) * w * 0.46, h / 2 + sin(t) * h * 0.42), (w / 2 + cos(t) * w * 0.495, h / 2 + sin(t) * h * 0.48)], 0.8, a.deep) }
            shape(oval(w / 2, h / 2, w * 0.46, h * 0.43), a, shade: 0.05)
            for (r, t) in [(0.37, Hue.cream), (0.29, fab.base), (0.2, Hue.cream), (0.12, a)] as [(CGFloat, Tone)] { shape(oval(w / 2, h / 2, w * r, h * r * 0.95), t, shade: 0, line: 0.5) }
        case "curtains":
            line([(4, 14), (w - 4, 14)], 2.2, Hue.bark); dot(4, 14, 5, Hue.brass); dot(w - 4, 14, 5, Hue.brass)
            for s in [0, 1] as [CGFloat] {
                let m: (CGFloat) -> CGFloat = { s == 0 ? $0 : w - $0 }
                let c = blob([(m(12), 12), (m(60), 12), (m(52), 54), (m(32), 92), (m(44), 144), (m(10), 146)], tension: 0.45)
                cloth(c, fab, scale: 1.2); for x in [22, 34, 46] as [CGFloat] { line([(m(x), 18), (m(x * 0.8 + 4), 60), (m(22), 90)], 0.5, fab.base.deep) }
                tube([(m(14), 92), (m(26), 97), (m(40), 91)], 7, d.paint, line: 0.8)
            }
            cloth(blob([(10, 8)] + stride(from: CGFloat(10), through: w - 10, by: (w - 20) / 6).map { ($0, 8) } + stride(from: w - 10, through: 10, by: -(w - 20) / 12).enumerated().map { i, x in (x, i.isMultiple(of: 2) ? 26 : 36) }, tension: 0.5), fab, scale: 1.1, shade: 0.06)
        case "shelf":
            for x in [18, 98] as [CGFloat] { tube([(x, h - 16), (x, h - 3)], 5, wd.shade, line: 0.7) }
            wood(box(4, h - 22, w - 8, 10, 2), wd, grain: 1)
            prop(0) { moved(4, h - 64, scale: 0.46) { teapot(50, 90, 1) } }
            prop(1) { cup(72, h - 22, 0.42, Hue.cream, d.paint) }
            prop(2) { shape(box(86, h - 46, 19, 24, 3), d.paint); shape(box(84, h - 51, 23, 7, 2), Hue.cream, shade: 0) }
        case "pictures":
            moved(0, 0, scale: 0.75) {
                func pic(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ inside: () -> Void) { wood(box(x, y, a, b, 2), wd, grain: 0); shape(box(x + 5, y + 5, a - 10, b - 10, 1), Hue.cream, shade: 0, line: 0.6); clipped(box(x + 5, y + 5, a - 10, b - 10, 1), inside) }
                pic(6, 10, 50, 60) { wash(box(6, 10, 50, 60, 0), 0xBFDDE2, 0xF4DDB4); paint(blob([(0, 60), (24, 42), (40, 52), (60, 44), (60, 80), (0, 80)]), Hue.leaf); dot(42, 28, 5, Hue.sunshine) }
                pic(62, 4, 42, 42) { moved(64, 8, scale: 0.36) { flower(50, 50, 34, d.paint) } }
                pic(64, 54, 44, 62) { moved(66, 64, scale: 0.36) { cat(CatLook(coat: .grey, marks: 1), .sit, 0) } }
                pic(14, 78, 42, 38) { shape(blob([(35, 108), (24, 96), (29, 87), (35, 92), (41, 87), (46, 96)], tension: 0.7), Hue.terracotta, shade: 0.1, line: 0.7) }
            }
        case "stove":
            moved(0, -114) {
                tube([(74, 180), (74, 144), (90, 132)], 13, Hue.iron); shape(box(66, 160, 17, 6, 2), Hue.slate, shade: 0, line: 0.7); shape(oval(88, 132, 6, 12), Hue.slate, shade: 0.1)
                let body = d.paint
                for x in [14, 68] as [CGFloat] { shape(box(x, 270, 9, 19, 2), body.shade) }
                shape(blob([(8, 188), (84, 188), (88, 272), (4, 272)], tension: 0.12), body); shape(box(2, 176, 88, 14, 5), body.light)
                shape(box(19, 206, 54, 46, 8), Hue.walnut.deep, shade: 0); glow(46, 236, 34, Hue.apricot, 0.8)
                let f = CGFloat(frame % 3); flame(36, 240 - f, 0.9); flame(56, 240 - (2 - f), 0.85); flame(46, 234 + f, 1.1)
                for x in [32, 46, 60] as [CGFloat] { line([(x, 208), (x, 250)], 0.9, body) }; outline(box(19, 206, 54, 46, 8), 1)
                shape(oval(80, 230, 3.5, 3.5), Hue.brass, shade: 0); prop(0) { moved(10, 130, scale: 0.46) { teapot(50, 102, 1) } }
            }
        case "jar":
            wood(box(6, 40, w - 12, h - 42, 2), wd, grain: 2); moved(10, -2, scale: 0.46) { lightItem(3) }; line([(10, 58), (w - 10, 58)], 0.6); book(14, 32, 22, 8, d.paint)
        case "bed":
            wood(blob([(4, h - 6), (4, 34), (18, 18), (40, 12), (54, 22), (56, h - 6)], tension: 0.3), wd, grain: 0); for x in [16, 28, 40] as [CGFloat] { line([(x, 32), (x, 66)], 1, wd.deep) }
            wood(box(w - 22, 64, 18, h - 66, 4), wd, grain: 0); wood(box(20, h - 40, w - 30, 22, 2), wd.shade, grain: 1)
            shape(blob([(24, 78), (w - 18, 76), (w - 12, h - 34), (18, h - 34)], tension: 0.25), Hue.cream, shade: 0.08)
            shape(blob([(24, 62), (50, 56), (70, 62), (70, 80), (44, 86), (22, 80)]), Hue.white, shade: 0.1); cloth(blob([(40, 60), (64, 58), (78, 70), (74, 86), (52, 86)]), fab, scale: 0.8)
            furniture("bed+", finish)
        case "bed+":
            cloth(blob([(74, 74), (w - 24, 70), (w - 12, 82), (w - 10, h - 22), (w - 40, h - 16), (78, h - 18), (66, h - 34)], tension: 0.4), fab, scale: 1.3)
            shape(blob([(74, 74), (94, 72), (92, h - 18), (72, h - 24), (64, h - 38)], tension: 0.4), d.trim, shade: 0.06)
        case "armchair", "wingchair":
            let wing = id == "wingchair"
            for x in [16, w - 25] as [CGFloat] { wood(box(x, h - 14, 9, 13, 1), Hue.walnut, grain: 0) }
            cloth(blob([(16, h - 40), (wing ? 6 : 14, 40), (24, 10), (w / 2, 3), (w - 24, 10), (w - (wing ? 6 : 14), 40), (w - 16, h - 40)], tension: 0.5), fab, scale: 1.3)
            for (x, y) in [(0.36, 0.2), (0.5, 0.17), (0.64, 0.2), (0.43, 0.32), (0.57, 0.32)] as [(CGFloat, CGFloat)] { dot(w * x, h * y, 2.6, fab.base.deep) }
            cloth(box(16, h - 42, w - 32, 30, 5), fab, scale: 1.3); cloth(box(22, h - 60, w - 44, 23, 9), fab, scale: 1.3)
            for x in [3, w - 29] as [CGFloat] { cloth(blob([(x + 2, h - 72), (x + 13, h - 79), (x + 24, h - 72), (x + 25, h - 14), (x + 1, h - 14)], tension: 0.4), fab, scale: 1.3) }
            if wing { moved(w - 60, 34, scale: 0.42) { woolItem(7) } } else { cloth(blob([(w / 2 - 17, h - 80), (w / 2 + 15, h - 84), (w / 2 + 18, h - 58), (w / 2 - 15, h - 55)], tension: 0.5), Fabric.sky, scale: 0.8) }
        case "table":
            for (x, f) in [(22, false), (w - 22, true)] as [(CGFloat, Bool)] { moved(x, h - 2, scale: 0.95, flip: f) { wood(box(-15, -60, 5, 60, 2), wd.shade, grain: 0); wood(box(-15, -32, 28, 7, 3), wd, grain: 0); wood(box(8, -26, 5, 26, 1), wd.shade, grain: 0) } }
            wood(box(w / 2 - 5, 44, 10, h - 52, 1), wd.shade, grain: 0); wood(blob([(w / 2 - 24, h - 2), (w / 2, h - 14), (w / 2 + 24, h - 2)]), wd.shade, grain: 0)
            cloth(blob([(22, 32), (w / 2, 27), (w - 22, 32), (w - 26, 56), (w - 48, 50), (w / 2, 60), (48, 50), (26, 56)], tension: 0.5), fab, scale: 1); shape(oval(w / 2, 32, w / 2 - 21, 9), Hue.cream, shade: 0.04)
            cup(48, 33, 0.36, Hue.cream, d.paint); cup(90, 34, 0.36, Hue.cream, d.paint); prop(0) { moved(56, 0, scale: 0.28) { bloomItem(3) } }
        default: break
        }
    }
}
