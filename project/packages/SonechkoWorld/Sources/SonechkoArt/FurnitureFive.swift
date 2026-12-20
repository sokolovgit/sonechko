import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsFive: [String: Int] = ["swing": 3]
}

extension Pen {
    /// The furniture of the garden. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureFive(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, look = finish.shape
        switch id {
        case "lanterns":
            for (x0, x1, dip) in [(0, 270, 60), (260, 540, 66), (530, 800, 58)] as [(CGFloat, CGFloat, CGFloat)] {
                line([(x0, 8), ((x0 + x1) / 2, dip), (x1, 8)], 1, Hue.walnut)
                for k in 1..<5 { let t = CGFloat(k) / 5, x = x0 + (x1 - x0) * t, y = 8 + (dip - 8) * 4 * t * (1 - t); let c = [d.paint, d.trim, d.fabric.base][k % 3]; glow(x, y + 24, 34, Hue.sunshine, 0.5); shape(oval(x, y + 24, 16, 15), c, shade: 0.1); outline(oval(x, y + 24, 7, 15), 0.5, c.deep); shape(box(x - 7, y + 6, 14, 5, 2), Hue.brick, shade: 0, line: 0.7) }
            }
        case "beds":
            wood(box(4, h - 22, w - 8, 20, 2), wd, grain: 2); shape(blob([(8, h - 20), (w / 2, h - 30), (w - 8, h - 20)]), Hue.walnut, shade: 0)
            let mix = [d.paint, d.fabric.base, d.trim]
            for i in 0..<19 { let x = 16 + CGFloat(i) * 16.5, y = 26 + CGFloat((i * 7) % 5) * 5; line([(x, h - 22), (x, y)], 1.1, Hue.moss); leafAt(x, h - 32, i.isMultiple(of: 2) ? -40 : -140, 14); flower(x, y, 11, mix[i % 3], petals: 6) }
        case "veg":
            for r in 0..<3 { let y = 34 + CGFloat(r) * 24; shape(blob([(8, y + 10), (w / 2, y + 3), (w - 8, y + 10), (w - 14, y + 20), (14, y + 20)]), Hue.walnut, shade: 0.1)
                for c in 0..<6 { let x = 26 + CGFloat(c) * 33; switch r { case 0: shape(oval(x, y + 2, 11, 9.5), Hue.leaf); line([(x - 6, y + 2), (x, y - 4), (x + 6, y + 2)], 0.6, Hue.moss); case 1: for a in [-120, -90, -60] as [CGFloat] { leafAt(x, y + 5, a, 14, Hue.moss) }; shape(oval(x, y + 7, 5.5, 4), Hue.apricot.mixed(Hue.terracotta, 0.4), shade: 0, line: 0.7); default: c.isMultiple(of: 2) ? shape(oval(x, y + 3, 13, 10), Hue.apricot.mixed(Hue.terracotta, 0.3)) : berry(x, y + 5, 6); leafAt(x, y - 4, -60, 11) } } }
        case "gate":
            for x in [10, 30, w - 36, w - 16] as [CGFloat] { wood(blob([(x - 6, h - 3), (x - 6, 42), (x, 32), (x + 6, 42), (x + 6, h - 3)], tension: 0.2), d.trim, grain: 0) }; for y in [60, 94] as [CGFloat] { wood(box(0, y, 42, 7, 2), d.trim, grain: 0); wood(box(w - 46, y, 46, 7, 2), d.trim, grain: 0) }
            for x in [50, w - 58] as [CGFloat] { wood(box(x, 20, 11, h - 23, 2), d.trim, grain: 0); shape(oval(x + 5.5, 16, 7, 7), d.paint) }
            for i in 0..<4 { let x = 72 + CGFloat(i) * 14; wood(blob([(x - 5, h - 6), (x - 5, 50 - sin(CGFloat(i) / 3 * .pi) * 10), (x, 40 - sin(CGFloat(i) / 3 * .pi) * 10), (x + 5, 50 - sin(CGFloat(i) / 3 * .pi) * 10), (x + 5, h - 6)], tension: 0.2), d.paint.light, grain: 0) }; for y in [62, 98] as [CGFloat] { wood(box(64, y, 57, 6, 2), d.paint, grain: 0) }; dot(114, 82, 3.4, Hue.brass)
            for (x, y) in [(52, 34), (60, 50), (132, 28), (138, 46), (54, 70)] as [(CGFloat, CGFloat)] { leafAt(x, y, 20, 12); rose(x, y, 6, Hue.white) }
        case "birdbath":
            shape(blob([(w / 2 - 20, h - 2), (w / 2 - 12, h - 14), (w / 2 + 12, h - 14), (w / 2 + 20, h - 2)], tension: 0.3), Hue.slate.light); shape(blob([(w / 2 - 7, 48), (w / 2 + 7, 48), (w / 2 + 10, h - 12), (w / 2 - 10, h - 12)], tension: 0.4), Hue.slate.light)
            shape(blob([(3, 38), (w - 3, 38), (w - 16, 54), (w / 2, 58), (16, 54)]), d.paint); shape(oval(w / 2, 38, w / 2 - 3, 8), Hue.sky, shade: 0); bird(24, 28, 1, Hue.terracotta); bird(56, 30, -1, Hue.sea)
        case "swing":
            tube([(118, h - 2), (122, 180), (112, 110), (134, 60)], 30, Hue.bark); tube([(116, 120), (70, 92), (30, 84)], 13, Hue.bark)
            for (x, y, k) in [(60, 60, 1.2), (172, 70, 1.15), (116, 40, 1.35), (112, 84, 0.9)] as [(CGFloat, CGFloat, CGFloat)] { bush(x, y, k, Hue.leaf) {} }; for (x, y) in [(50, 60), (96, 26), (150, 50), (186, 82), (120, 76)] as [(CGFloat, CGFloat)] { if look == 2 { flower(x, y, 9, Hue.blush, petals: 5) } else if look == 0 { berry(x, y, 6) } else { flower(x, y, 8, Hue.white, petals: 5) } }
            let s = [-5, 0, 5][frame % 3] as CGFloat; for x in [42, 72] as [CGFloat] { line([(x, 90), (x + s, h - 46)], 1.1, Hue.sand.deep) }; wood(box(34 + s, h - 48, 46, 8, 2), d.paint, grain: 0)
        case "gbench":
            for x in [14, w - 22] as [CGFloat] { wood(box(x, 10, 8, h - 12, 2), wd.shade, grain: 0) }; for y in [12, 27, 42] as [CGFloat] { wood(box(8, y, w - 16, 10, 3), d.paint, grain: 1) }; wood(box(4, 58, w - 8, 11, 3), d.paint, grain: 1); for x in [2, w - 14] as [CGFloat] { wood(box(x, 42, 12, 6, 2), wd, grain: 0) }; cloth(blob([(18, 36), (44, 33), (48, 58), (20, 60)], tension: 0.6), fab, scale: 0.9)
        case "longtable":
            for x in stride(from: CGFloat(30), to: w - 20, by: 48) { moved(x, 74, scale: 1) { wood(box(-11, -48, 5, 46, 2), wd.shade, grain: 0); wood(box(7, -48, 5, 46, 2), wd.shade, grain: 0); for y in [-44, -34] as [CGFloat] { wood(box(-8, y, 18, 5, 2), wd, grain: 0) } } }
            for x in [26, w / 2 - 4, w - 34] as [CGFloat] { wood(box(x, 74, 9, h - 76, 1), wd.shade, grain: 0) }
            wood(box(6, 58, w - 12, 14, 4), wd, grain: 2); cloth(blob([(10, 55), (w - 10, 55), (w - 12, 82)] + stride(from: w - 24, to: 12, by: -24).enumerated().map { i, x in (x, i.isMultiple(of: 2) ? 92 : 80) } + [(12, 82)], tension: 0.5), fab, scale: 1.3)
            for x in stride(from: CGFloat(34), to: w - 20, by: 46) { shape(oval(x, 59, 13, 4), Hue.cream, shade: 0, line: 0.7) }
        case "feast":
            bunting([(6, 20), (w / 2, 52), (w - 6, 20)], 12, 1.2); for (x, y, t) in [(20, 44, Hue.terracotta), (38, 30, Hue.teal), (w - 24, 40, Hue.honey), (w - 42, 28, Hue.rose)] as [(CGFloat, CGFloat, Tone)] { line([(x, y + 18), (x + 3, y + 70)], 0.8); shape(blob([(x, y - 20), (x + 15, y - 8), (x + 13, y + 8), (x, y + 18), (x - 13, y + 8), (x - 15, y - 8)]), t) { paint(oval(x - 6, y - 8, 3, 5), t.light) } }
            let top: CGFloat = 193
            func serve(_ x: CGFloat, _ k: CGFloat, _ foot: CGFloat, _ draw: () -> Void) { moved(x, top - foot * k, scale: k, draw) }
            serve(w / 2 - 38, 0.76, 98) { bakeItem(8) }; serve(46, 0.44, 82) { bakeItem(6) }; serve(w - 92, 0.44, 80) { berryItem(5) }; serve(w / 2 + 34, 0.5, 95) { bloomItem(4) }; serve(w / 2 - 84, 0.46, 84) { clayItem(6) }
            present(w - 30, h - 3, 36, 30, Hue.teal, Hue.cream); present(26, h - 3, 32, 36, Hue.rose, Hue.honey)
        default: break
        }
    }
}
