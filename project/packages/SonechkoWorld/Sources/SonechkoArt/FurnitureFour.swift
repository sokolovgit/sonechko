import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsFour: [String: Int] = [:]
}

extension Pen {
    /// The furniture of the attic. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureFour(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        switch id {
        case "clock": tallClock(w / 2, h - 2, 1.2, wd.mixed(Hue.bark, 0.4))
        case "windowseat":
            wood(box(4, 40, w - 8, h - 42, 3), d.paint, grain: 0); for x in [12, 60] as [CGFloat] { shape(box(x, 52, 40, h - 62, 3), d.paint.light, shade: 0.08, line: 0.8) }
            cloth(blob([(4, 30), (w / 2, 26), (w - 4, 30), (w - 2, 44), (2, 44)], tension: 0.5), fab, scale: 1); cloth(blob([(6, 10), (30, 6), (34, 30), (8, 32)], tension: 0.6), Fabric.sky, scale: 0.8); cloth(blob([(w - 34, 8), (w - 10, 4), (w - 6, 30), (w - 32, 31)], tension: 0.6), Fabric.rose, scale: 0.8)
        case "hearth":
            shape(box(20, -4, 44, 152, 1), d.paint) { for r in 0..<16 { let y = CGFloat(r) * 10 - 2; line([(18, y), (66, y + 1)], 0.5, Hue.ink.alpha(0.45)); for c in 0..<4 { let x = 12 + CGFloat(c) * 16 + (r.isMultiple(of: 2) ? 0 : 8); line([(x, y), (x, y + 10)], 0.5, Hue.ink.alpha(0.45)) } } }
            moved(0, 40) {
                shape(box(5, 108, w - 10, 86, 2), d.paint) { for r in 0..<9 { let y = 112 + CGFloat(r) * 10; line([(4, y), (w - 4, y)], 0.5, Hue.ink.alpha(0.45)); for c in 0..<6 { let x = CGFloat(c) * 16 + (r.isMultiple(of: 2) ? 0 : 8); line([(x, y), (x, y + 10)], 0.5, Hue.ink.alpha(0.45)) } } }
                wood(box(0, 100, w, 11, 2), wd, grain: 1); shape(blob([(20, 193), (20, 142), (42, 128), (64, 142), (64, 193)], tension: 0.4), Hue.walnut.deep, shade: 0); glow(42, 170, 34, Hue.apricot, 0.85)
                let f = CGFloat(frame % 3); flame(33, 174 - f, 0.95); flame(51, 174 - (2 - f), 0.9); flame(42, 168 + f, 1.2); for (x, a) in [(30, 8), (44, -8)] as [(CGFloat, CGFloat)] { rotated(a, x + 8, 188) { wood(box(x - 4, 184, 26, 7, 3), Hue.bark, grain: 0) } }
                prop(0) { moved(4, 72, scale: 0.28) { curioItem(2) } }; prop(2) { moved(52, 71, scale: 0.28) { lightItem(4) } }; prop(1) { moved(28, 69, scale: 0.3) { curioItem(5) } }
            }
        case "bookcase": bookcase(w / 2, h - 2, 0.86, fab, shelves: 4); prop(0) { moved(6, 10, scale: 0.24) { curioItem(6) } }; prop(1) { moved(38, 10, scale: 0.24) { greenItem(5) } }
        case "attbed":
            outline(blob([(8, h - 4), (8, 26), (26, 8), (46, 22), (48, h - 4)], closed: false), 3, d.paint); for x in [18, 28, 38] as [CGFloat] { line([(x, 20), (x, 70)], 1.6, d.paint) }; dot(8, 24, 4, Hue.brass); dot(47, 22, 4, Hue.brass)
            shape(box(14, 70, w - 26, h - 86, 4), Hue.cream); shape(blob([(16, 56), (42, 50), (62, 58), (60, 76), (34, 80), (14, 74)]), Hue.white, shade: 0.1)
            furniture("attbed+", finish)
            line([(w - 8, 52), (w - 8, h - 3)], 2.6, d.paint); dot(w - 8, 50, 4, Hue.brass)
        case "attbed+":
            let q = blob([(58, 66), (w - 18, 62), (w - 8, 76), (w - 8, h - 14), (64, h - 12), (52, 84)], tension: 0.4)
            shape(q, Hue.cream, shade: 0) { let f: [Fabric] = [fab, .sky, .rose, .honey]; for r in 0..<4 { for c in 0..<5 { cloth(box(50 + CGFloat(c) * 20, 60 + CGFloat(r) * 18, 20, 18, 0), f[(r * 3 + c) % 4], scale: 0.7, shade: 0, line: 0.45) } } }
            shadow(q, Hue.cream, 0.1); outline(q)
        case "desk":
            for x in [10, w - 18] as [CGFloat] { wood(box(x, 50, 8, h - 52, 1), wd.shade, grain: 0) }; wood(box(w - 52, 50, 42, 34, 2), wd, grain: 0); for y in [53, 68] as [CGFloat] { shape(box(w - 48, y, 34, 13, 2), wd.light, shade: 0.08, line: 0.7); dot(w - 31, y + 6, 2, Hue.brass) }; wood(box(3, 41, w - 6, 11, 3), wd, grain: 1)
            lamp(26, 42, 0.46, fab); rotated(-6, 64, 38) { shape(box(50, 34, 28, 6, 1), Hue.white, shade: 0, line: 0.7) }; prop(0) { book(84, 33, 26, 8, d.paint); book(86, 26, 22, 7, Hue.terracotta) }; shape(box(44, 28, 8, 12, 2), Hue.sea, line: 0.7); line([(48, 28), (53, 10)], 0.9, Hue.white)
        case "gramophone": wood(box(12, 74, w - 24, 8, 2), wd, grain: 0); for x in [16, w - 22] as [CGFloat] { wood(box(x, 82, 6, h - 84, 1), wd.shade, grain: 0) }; gramophone(w / 2 + 3, 75, 0.78, d.paint)
        case "telescope": telescope(w / 2, h - 3, 1.08, d.paint)
        default: break
        }
    }
}
