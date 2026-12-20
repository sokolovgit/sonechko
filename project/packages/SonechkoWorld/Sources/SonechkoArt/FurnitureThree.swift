import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsThree: [String: Int] = ["nightlight": 3]
}

extension Pen {
    /// The furniture of the nursery. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureThree(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, look = finish.shape
        func legs(_ xs: [CGFloat], _ top: CGFloat, _ width: CGFloat = 7) { for x in xs { wood(box(x, top, width, h - top - 1, 1), wd.shade, grain: 0) } }
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        switch id {
        case "wallpaper":
            let wall = CGRect(x: 0, y: 0, width: w, height: h)
            self.wall(Wall(finish), wall, boards: h * 0.2)
        case "mobile":
            line([(w / 2, 0), (w / 2, 44)], 0.9); wood(box(12, 42, w - 24, 6, 3), wd, grain: 0); wood(oval(w / 2, 45, 8, 6), wd, grain: 0)
            let sway = [-2, 0, 2][frame % 3] as CGFloat
            for (i, x) in ([18, 40, 64, 86] as [CGFloat]).enumerated() { let y = 84 + CGFloat(i % 2) * 22, dx = x + sway * (i.isMultiple(of: 2) ? 1 : -1); line([(x, 48), (dx, y - 10)], 0.6); switch i { case 0: star(dx, y, 11, Hue.sunshine); case 1: shape(blob([(dx - 17, y + 6), (dx - 16, y - 2), (dx - 8, y - 5), (dx - 2, y - 11), (dx + 7, y - 7), (dx + 15, y - 2), (dx + 17, y + 6), (dx, y + 8)], tension: 0.95), Hue.white, shade: 0.1); case 2: moonShape(dx, y, 12); default: shape(oval(dx, y, 10, 9), fab.base); outline(oval(dx, y, 16, 4), 0.8) } }
        case "nightlight":
            glow(w / 2, 44, 46, Hue.sunshine, 0.75); line([(w / 2, 0), (w / 2, 14)], 0.8); moonShape(w / 2, 44, 29); if look == 2 { star(w / 2 + 16, 24, 7, Hue.white) }; if look == 1 { for (x, y) in [(60, 60), (14, 20)] as [(CGFloat, CGFloat)] { star(x, y, 5, Hue.sunshine) } }
        case "changing":
            legs([12, w - 20], h - 14); wood(box(6, 34, w - 12, h - 44, 3), wd, grain: 0); for y in [44, 64, 84] as [CGFloat] { shape(box(13, y, w - 26, 17, 3), d.paint.light, shade: 0.08, line: 0.8); for x in [34, w - 34] as [CGFloat] { dot(x, y + 8.5, 2.4, Hue.brass) } }
            cloth(blob([(12, 24), (w / 2, 28), (w - 12, 24), (w - 8, 36), (8, 36)], tension: 0.4), fab, scale: 0.9); prop(0) { moved(8, -4, scale: 0.28) { toyItem(5) } }; prop(2) { shape(box(w - 34, 8, 18, 18, 3), Hue.sky); shape(blob([(w - 32, 9), (w - 25, 1), (w - 18, 9)]), Hue.white, shade: 0, line: 0.7) }
        case "toyshelf":
            wood(box(3, 10, w - 6, h - 12, 3), wd, grain: 0)
            for r in 0..<2 { for c in 0..<3 { let x = 9 + CGFloat(c) * 34, y = 18 + CGFloat(r) * 58; paint(box(x, y, 31, 50, 2), wd.deep.alpha(0.5)); outline(box(x, y, 31, 50, 2), 0.7); if r == 1 { cloth(blob([(x + 2, y + 18), (x + 29, y + 18), (x + 27, y + 49), (x + 4, y + 49)], tension: 0.1), [fab, Fabric.sky, Fabric.rose][c], scale: 0.7); dot(x + 15.5, y + 26, 2.4, Hue.cream) } } }
            prop(2) { moved(10, 28, scale: 0.29) { toyItem(5) } }; prop(3) { moved(44, 28, scale: 0.3) { toyItem(6) } }; prop(4) { moved(78, 28, scale: 0.29) { toyItem(3) } }; prop(0) { moved(20, -18, scale: 0.3) { toyItem(8) } }; prop(1) { moved(74, -15, scale: 0.27) { toyItem(4) } }
        case "playmat":
            cloth(oval(w / 2, h / 2, w / 2 - 4, h / 2 - 4), fab, scale: 1.5, shade: 0.05); outline(oval(w / 2, h / 2, w / 2 - 14, h / 2 - 9), 0.7, Hue.cream); moved(22, 8, scale: 0.36) { blocks(51, 82, 1.1) }; shape(oval(w - 46, 26, 11, 10.5), Hue.terracotta) { paint(box(w - 60, 23, 30, 5, 0), Hue.cream) }
        case "cot":
            legs([8, w - 16], 30, 8); shape(box(14, 62, w - 28, 46, 3), Hue.cream, shade: 0.08)
            moved(26, 36, scale: 0.4) { toyItem(5) }; cloth(blob([(56, 64), (w - 22, 60), (w - 18, 84), (54, 88)], tension: 0.35), fab, scale: 0.9)
            for x in stride(from: CGFloat(22), to: w - 18, by: 13.5) { wood(box(x, 50, 5, h - 68, 2), wd, grain: 0) }; wood(box(6, 42, w - 12, 10, 4), wd, grain: 1); wood(box(6, h - 22, w - 12, 9, 2), wd, grain: 0)
            for x in [12, w - 12] as [CGFloat] { shape(oval(x, 28, 6.5, 6.5), d.paint) }
        case "rocker":
            tube([(4, h - 12), (30, h - 3), (66, h - 3), (w - 4, h - 12)], 6, wd.shade); for x in [26, 66] as [CGFloat] { wood(box(x, h - 44, 6, 38, 1), wd.shade, grain: 0) }
            for x in [20, 72] as [CGFloat] { wood(box(x, 10, 6, h - 54, 3), wd, grain: 0) }; for x in [32, 43, 54, 65] as [CGFloat] { wood(box(x, 22, 4, 54, 2), wd, grain: 0) }; wood(box(16, 8, 66, 13, 6), wd, grain: 0)
            cloth(blob([(16, h - 56), (w / 2, h - 60), (w - 16, h - 56), (w - 12, h - 42), (12, h - 42)], tension: 0.5), fab, scale: 1); for x in [8, w - 22] as [CGFloat] { wood(box(x, h - 78, 14, 6, 3), wd, grain: 0); wood(box(x + 4, h - 74, 5, 24, 1), wd.shade, grain: 0) }
            moved(34, 34, scale: 0.4) { woolItem(7) }
        case "horse": rockingHorse(w / 2 + 2, h - 3, 1.02)
        default: break
        }
    }
}
