import CoreGraphics
import HearthInk

extension Furnishing {
    /// How many shapes each piece comes in. Pieces that aren't listed have one.
    static let drawingsThree: [String: Int] = ["mobile": 3, "nightlight": 4, "changing": 3, "toyshelf": 3, "playmat": 3, "cot": 3, "rocker": 3, "horse": 3]
}

extension Fabric {
    /// The same cloth with its colours swapped, for a lining or a second cushion.
    var insideOut: Fabric { Fabric(name: name, base: accent, accent: base, pattern: pattern, size: size) }
}

extension Pen {
    /// The furniture of the nursery. Every piece is drawn into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furnitureThree(_ id: String, _ f: Furnishing, _ finish: Finish, _ d: Finish.Dress, frame: Int, bare: Int) {
        let w = f.size.width, h = f.size.height, wd = d.wood, fab = d.fabric, look = finish.shape
        func legs(_ xs: [CGFloat], _ top: CGFloat, _ width: CGFloat = 7) { for x in xs { wood(box(x, top, width, h - top - 1, 1), wd.shade, grain: 0) } }
        func prop(_ i: Int, _ draw: () -> Void) { if bare & (1 << i) == 0 { draw() } }
        /// The first chest keeps its bear a little too high, as it always had.
        func onTheChest(bear: CGFloat = -4) {
            prop(0) { moved(8, bear, scale: 0.28) { toyItem(5) } }; prop(2) { shape(box(w - 34, 8, 18, 18, 3), Hue.sky); shape(blob([(w - 32, 9), (w - 25, 1), (w - 18, 9)]), Hue.white, shade: 0, line: 0.7) }
        }
        func toys(_ xs: [CGFloat]) {
            for (i, (toy, y)) in [(5, 41), (6, 41), (3, 42)].enumerated() { prop(i + 2) { moved(xs[i], CGFloat(y), scale: 0.28) { toyItem(toy) } } }
            prop(0) { moved(23, -9.5, scale: 0.234) { toyItem(8) } }; prop(1) { moved(74.5, -9.5, scale: 0.245) { toyItem(4) } }
        }
        let sway = [-2, 0, 2][frame % 3] as CGFloat
        switch (id, look) {
        case ("wallpaper", _):
            let wall = CGRect(x: 0, y: 0, width: w, height: h)
            self.wall(Wall(finish), wall, boards: h * 0.2)

        case ("mobile", 1): // felt birds flying round a hoop
            line([(52, 0), (52, 16)], 0.9); for x in [13, 39, 65, 91] as [CGFloat] { line([(52, 15), (x, x > 30 && x < 70 ? 50 : 42)], 0.6) }
            hoop(52, 43, 42, 8, 5, wd); wood(oval(52, 15, 5, 4.5), wd, grain: 0)
            line([(36, 51), (27 - sway, 119)], 0.6); feltBird(27 - sway, 129, 1, fab.insideOut, fab.base)
            line([(52, 51), (52 - sway, 66)], 0.6); moonShape(52 - sway, 77, 11); line([(52 - sway, 88), (52 + sway, 100)], 0.6); cloudlet(52 + sway, 108, 15)
            line([(15, 47), (17 + sway, 72)], 0.6); feltBird(17 + sway, 82, 1, fab, d.trim)
            line([(88, 47), (86 + sway, 86)], 0.6); feltBird(86 + sway, 96, -1, fab.insideOut, fab.base)
        case ("mobile", 2): // a bear in a balloon
            line([(52, 0), (52, 20)], 0.9); tube([(8, 42), (30, 26), (52, 20), (74, 26), (96, 42)], 4.5, wd)
            for (x, y) in [(11, 74), (93, 66)] as [(CGFloat, CGFloat)] { let dx = x + sway + (x < 50 ? 2 : -2); line([(x, 40), (dx, y - 13)], 0.6); airBalloon(dx, y, 0.46, fab.insideOut, wd) }
            line([(11, 108 - sway), (12, 92)], 0.6); cloudlet(13 - sway, 116, 12); line([(91, 82), (90 - sway, 98)], 0.6); moonShape(90 - sway, 109, 10)
            line([(52, 22), (52, 36)], 0.9); moved(44, 100, scale: 0.17) { toyItem(5) }; airBalloon(52, 68, 1.15, fab, wd)
        case ("mobile", _):
            line([(w / 2, 0), (w / 2, 44)], 0.9); wood(box(12, 42, w - 24, 6, 3), wd, grain: 0); wood(oval(w / 2, 45, 8, 6), wd, grain: 0)
            for (i, x) in ([18, 40, 64, 86] as [CGFloat]).enumerated() { let y = 84 + CGFloat(i % 2) * 22, dx = x + sway * (i.isMultiple(of: 2) ? 1 : -1); line([(x, 48), (dx, y - 10)], 0.6); switch i { case 0: star(dx, y, 11, Hue.sunshine); case 1: shape(blob([(dx - 17, y + 6), (dx - 16, y - 2), (dx - 8, y - 5), (dx - 2, y - 11), (dx + 7, y - 7), (dx + 15, y - 2), (dx + 17, y + 6), (dx, y + 8)], tension: 0.95), Hue.white, shade: 0.1); case 2: moonShape(dx, y, 12); default: shape(oval(dx, y, 10, 9), fab.base); outline(oval(dx, y, 16, 4), 0.8) } }

        case ("nightlight", 1): // a full moon, half behind its cloud
            glow(37, 36, 54, Hue.sunshine, 0.75); line([(37, -4), (37, 10)], 0.8)
            for (x, y) in [(18, 88), (38, 98), (57, 86)] as [(CGFloat, CGFloat)] { line([(x, 62), (x, y - 6)], 0.6); cloth(starPath(x, y, 7), fab, scale: 0.5, line: 0.8) }
            shape(oval(37, 35, 27, 26), Hue.sunshine, shade: 0.1) { craters(37, 35) }; sleepyFace(37, 33)
            cloudlet(39, 60, 31)
        case ("nightlight", 2): // in its nightcap
            glow(36, 48, 54, Hue.sunshine, 0.75); line([(44, -8), (44, 6)], 0.8)
            shape(oval(35, 53, 28, 27), Hue.sunshine, shade: 0.1) { craters(35, 53) }; sleepyFace(35, 56)
            cloth(blob([(8, 42), (13, 24), (27, 9), (44, 4), (59, 9), (70, 23), (76, 43), (70, 46), (64, 38), (34, 36)], tension: 0.5), fab, scale: 0.9)
            tube([(8, 44), (20, 37), (40, 34), (62, 41)], 9, d.trim); star(74, 52, 8, Hue.white)
        case ("nightlight", 3): // the moon as a cradle, with a teddy in it
            glow(w / 2, 44, 50, Hue.sunshine, 0.75); line([(37, 0), (6, 36)], 0.6); line([(37, 0), (68, 36)], 0.6); dot(37, 1, 2.4, Hue.brass)
            for (x, y) in [(13, 86), (37, 96), (61, 84)] as [(CGFloat, CGFloat)] { line([(x, 58), (x, y - 5)], 0.6); star(x, y, 6, Hue.sunshine) }
            cloudlet(37, 44, 25); rotated(-74, 40, 46) { moved(23, 14, scale: 0.36) { toyItem(5) } }
            cloth(blob([(32, 40), (46, 34), (62, 40), (66, 52), (48, 62), (30, 58)], tension: 0.6), fab, scale: 0.7)
            shape(blob([(3, 30), (2, 50), (14, 68), (37, 76), (60, 68), (72, 50), (71, 30), (62, 46), (50, 54), (37, 56), (24, 54), (12, 46)], tension: 0.75), Hue.sunshine, shade: 0.1)
            sleepyFace(37, 63, 0.75)
        case ("nightlight", _): glow(w / 2, 44, 46, Hue.sunshine, 0.75); line([(w / 2, 0), (w / 2, 14)], 0.8); moonShape(w / 2, 44, 29)

        case ("changing", 1): // a trolley with baskets
            for x in [14, w - 14] as [CGFloat] { tube([(x, 16), (x, 108)], 6, wd.shade); shape(oval(x, 110, 6.5, 6.5), d.paint); dot(x, 110, 2) }
            for y in [62, 98] as [CGFloat] { wood(box(8, y, w - 16, 6, 2), wd, grain: 1) }
            for (i, t) in [fab.base, Hue.white, d.trim, d.paint.light].enumerated() { shape(box(20 + CGFloat(i % 2), 56 - CGFloat(i) * 5, 28, 6, 2.5), t, shade: 0.1, line: 0.8) }
            basket(54, 44, 34, 18, wd.light, fab); basket(19, 76, 32, 22, d.paint.light, fab); basket(56, 76, 32, 22, d.paint.light, fab)
            cloth(blob([(6, 25), (53, 28), (w - 6, 25), (w - 3, 38), (53, 41), (3, 38)], tension: 0.4), fab, scale: 0.9); for x in [10, w - 10] as [CGFloat] { tube([(x, 34), (x, 12)], 6, wd) }
            onTheChest(bear: -1)
        case ("changing", 2): // a round-bellied chest
            mirrored(w) { tube([(17, 98), (8, 106), (9, 114), (4, 115)], 6, wd.shade) }
            shape(blob([(16, 32), (18, 16), (36, 12), (53, 1), (70, 12), (88, 16), (90, 32)], tension: 0.5), d.paint); heartCut(53, 16, 6.5, d.trim)
            wood(blob([(10, 34), (96, 34), (99, 50), (104, 72), (95, 94), (90, 104), (72, 101), (53, 107), (34, 101), (16, 104), (11, 94), (2, 72), (7, 50)], tension: 0.45), wd, grain: 0)
            for (y, a, b) in [(42, 13, 9), (61, 8.5, 9), (80, 10, 16)] as [(CGFloat, CGFloat, CGFloat)] { shape(blob([(a, y), (w - a, y), (w - b, y + 15), (53, y + 17), (b, y + 15)], tension: 0.25), d.paint.light, shade: 0.08, line: 0.8); for x in [31, w - 31] as [CGFloat] { dot(x, y + 6, 1.8, Hue.brass); outline(oval(x, y + 9, 3, 2.6), 0.6, Hue.brass.shade) } }
            cloth(hem(5, w - 5, 26, 34, 9, 3), fab, scale: 0.9)
            onTheChest(bear: 0.5)
        case ("changing", _):
            legs([12, w - 20], h - 14); wood(box(6, 34, w - 12, h - 44, 3), wd, grain: 0); for y in [44, 64, 84] as [CGFloat] { shape(box(13, y, w - 26, 17, 3), d.paint.light, shade: 0.08, line: 0.8); for x in [34, w - 34] as [CGFloat] { dot(x, y + 8.5, 2.4, Hue.brass) } }
            cloth(blob([(12, 24), (w / 2, 28), (w - 12, 24), (w - 8, 36), (8, 36)], tension: 0.4), fab, scale: 0.9); onTheChest()

        case ("toyshelf", 1): // a house. The roof is flat, so there's room on top
            wood(box(6, -5, 12, 26, 2), wd.shade, grain: 0); wood(box(4, -8, 16, 6, 2), wd, grain: 0); wood(box(7, 26, w - 14, h - 28, 3), wd, grain: 0)
            cloth(hem(-4, w + 4, 12, 30, 11, 4, inset: 14), fab, scale: 1); shape(oval(59, 23, 6, 6), Hue.sunshine, shade: 0, line: 0.8); line([(59, 17), (59, 29)], 0.6); line([(53, 23), (65, 23)], 0.6)
            for x in [9.5, 43.5, 77.5] as [CGFloat] { niche(x, 35, 30, 34, wd) }; wood(box(6, 67, w - 12, 6, 2), wd.light, grain: 0)
            for x in [12, 80] as [CGFloat] { paint(box(x, 79, 26, 50, 3), wd.deep.alpha(0.5)); cloth(blob([(x + 1, 98), (x + 25, 98), (x + 24, 129), (x + 2, 129)], tension: 0.1), x < 50 ? fab.insideOut : fab, scale: 0.7); outline(box(x, 79, 26, 50, 3), 0.7); dot(x + 13, 106, 2.2, wd) }
            shape(archway(45, 82, 28, 52), d.trim, shade: 0.1); shape(oval(59, 98, 6, 6), Hue.sunshine, shade: 0, line: 0.7); line([(59, 92), (59, 104)], 0.6); dot(67, 114, 2, Hue.brass.shade)
            toys([10, 44, 78])
        case ("toyshelf", 2): // a castle
            wood(box(8, 20, w - 18, h - 22, 2), wd, grain: 0); shape(hem(8, w - 10, 18, 23, 10, 2.5), wd.light, shade: 0, line: 0.8); wood(box(6, 12, w - 14, 7, 2), wd.light, grain: 0)
            for x in [13, 45.5, 78] as [CGFloat] { niche(x, 35, 23, 34, wd) }; wood(box(6, 67, w - 14, 6, 2), wd.light, grain: 0)
            let gate = archway(38, 80, 38, 54); shape(gate, wd.deep, shade: 0); for x in [40, 57] as [CGFloat] { wood(box(x, 100, 16, 33, 1), wd.light, grain: 2, vertical: true) }; outline(gate); heartCut(57, 91, 5, d.trim)
            for x in [15.5, 80.5] as [CGFloat] { cloth(poly([(x, 80), (x + 18, 80), (x + 18, 121), (x + 9, 113), (x, 121)]), fab, scale: 0.8); wood(box(x - 2, 77, 22, 4, 2), wd.light, grain: 0); star(x + 9, 94, 6, d.trim) }
            for x in [-7, w - 15] as [CGFloat] { wood(box(x, 16, 17, h - 18, 2), wd, grain: 0); for y in [36, 86] as [CGFloat] { shape(archway(x + 5, y, 7, 13), Hue.sunshine, shade: 0, line: 0.7) }; cloth(blob([(x - 2, 18), (x + 4, 5), (x + 8.5, -8), (x + 13, 5), (x + 19, 18), (x + 8.5, 21)], tension: 0.25), fab, scale: 0.8) }
            toys([10.5, 43.5, 76])
        case ("toyshelf", _):
            wood(box(3, 10, w - 6, h - 12, 3), wd, grain: 0)
            for r in 0..<2 { for c in 0..<3 { let x = 9 + CGFloat(c) * 34, y = 18 + CGFloat(r) * 58; paint(box(x, y, 31, 50, 2), wd.deep.alpha(0.5)); outline(box(x, y, 31, 50, 2), 0.7); if r == 1 { cloth(blob([(x + 2, y + 18), (x + 29, y + 18), (x + 27, y + 49), (x + 4, y + 49)], tension: 0.1), [fab, Fabric.sky, Fabric.rose][c], scale: 0.7); dot(x + 15.5, y + 26, 2.4, Hue.cream) } } }
            prop(2) { moved(10, 28, scale: 0.29) { toyItem(5) } }; prop(3) { moved(44, 28, scale: 0.3) { toyItem(6) } }; prop(4) { moved(78, 28, scale: 0.29) { toyItem(3) } }; prop(0) { moved(20, -18, scale: 0.3) { toyItem(8) } }; prop(1) { moved(74, -15, scale: 0.27) { toyItem(4) } }

        case ("playmat", 1): // a flower to land on
            for k in [8, 7, 9, 6, 0, 5, 1, 4, 2, 3] { cloth(petal(98, 33, CGFloat(k) * 36 - 18, 93, 0.33), k.isMultiple(of: 2) ? fab : fab.insideOut, scale: 1.2, shade: 0.05) }
            shape(oval(98, 33, 36, 12.5), Hue.honey.mixed(Hue.cream, 0.25), shade: 0.06)
            for s in [-1, 1] as [CGFloat] { line([(98 + s * 17, 30), (98 + s * 12, 33), (98 + s * 7, 30)], 0.9); paint(oval(98 + s * 22, 35, 5, 2.4), Hue.rose.alpha(0.7)) }; line([(92, 37), (98, 39.5), (104, 37)], 0.9)
            moved(20, 12, scale: 0.36) { toyItem(2) }; moved(146, 6, scale: 0.36) { blocks(51, 82, 1.1) }
        case ("playmat", 2): // a map, with a road for the red car
            let field = blob([(20, 4), (176, 4), (193, 57), (187, 63), (9, 63), (3, 57)], tension: 0.16)
            cloth(field, fab, scale: 1.1, shade: 0.04)
            clipped(field) { for pts in [[(-8, 27), (14, 30), (34, 34)], [(162, 34), (184, 30), (206, 24)]] as [[(CGFloat, CGFloat)]] { tube(pts, 11, d.trim, line: 0.7) } }; hoop(98, 35, 66, 18, 11, d.trim, line: 0.7)
            for (x, y) in [(33, 34), (163, 34)] as [(CGFloat, CGFloat)] { paint(box(x - 3, y - 4, 6, 8, 2), d.trim) }
            for k in 0..<18 { let a = CGFloat(k) * .pi / 9; line([(98 + cos(a) * 66, 35 + sin(a) * 18), (98 + cos(a + 0.16) * 66, 35 + sin(a + 0.16) * 18)], 0.9, fab.base.deep) }
            outline(blob([(23, 7), (173, 7), (188, 56), (183, 60), (13, 60), (8, 56)], tension: 0.16), 0.5, d.trim)
            shape(oval(134, 35, 15, 6), Hue.sky, shade: 0.08, line: 0.8); line([(127, 35), (131, 33.5), (135, 35)], 0.5, Hue.white)
            for (x, y, t) in [(20, 50, Hue.honey), (178, 48, Hue.teal), (58, 36, Hue.terracotta)] as [(CGFloat, CGFloat, Tone)] { shape(box(x - 6, y - 9, 12, 11, 1), Hue.cream, shade: 0.12, line: 0.8); shape(poly([(x - 9, y - 8), (x, y - 17), (x + 9, y - 8)]), t, shade: 0.08, line: 0.8); paint(box(x - 1.5, y - 4, 3.5, 6, 1), Hue.walnut) }
            for (x, y) in [(42, 20), (76, 41), (154, 20), (164, 58)] as [(CGFloat, CGFloat)] { line([(x, y), (x, y - 5)], 1.2, Hue.bark); shape(oval(x, y - 10, 6, 6), Hue.leaf, line: 0.8) }
            moved(60, 42, scale: 1) { shape(blob([(-10, 6), (-10, 1), (-5, 0), (-3, -5), (5, -5), (8, 0), (12, 1), (12, 6)], tension: 0.4), Hue.terracotta, line: 0.9); paint(box(-2, -3.5, 6, 3.5, 1), Hue.sky); for x in [-5, 7] as [CGFloat] { dot(x, 6.5, 2.4); dot(x, 6.5, 0.9, Hue.cream) } }
        case ("playmat", _):
            cloth(oval(w / 2, h / 2, w / 2 - 4, h / 2 - 4), fab, scale: 1.5, shade: 0.05); outline(oval(w / 2, h / 2, w / 2 - 14, h / 2 - 9), 0.7, Hue.cream); moved(22, 8, scale: 0.36) { blocks(51, 82, 1.1) }; shape(oval(w - 46, 26, 11, 10.5), Hue.terracotta) { paint(box(w - 60, 23, 30, 5, 0), Hue.cream) }

        case ("cot", 1): // a sleigh that rocks
            tube([(2, 108), (20, 118), (73, 122), (126, 118), (w - 2, 108)], 7, wd.shade)
            wood(blob([(22, 74), (26, 52), (73, 41), (120, 52), (124, 74)], tension: 0.5), wd.light, grain: 0); for x in stride(from: CGFloat(38), to: 114, by: 12) { line([(x, 51), (x, 66)], 0.8, wd.deep) }
            shape(box(14, 63, 110, 40, 4), Hue.cream, shade: 0.08); moved(82, 30, scale: 0.4) { toyItem(5) }
            shape(blob([(26, 64), (42, 56), (57, 62), (59, 79), (42, 85), (26, 81)]), Hue.white, shade: 0.1); cloth(blob([(56, 66), (90, 59), (124, 64), (124, 94), (54, 94)], tension: 0.35), fab, scale: 0.9)
            wood(blob([(16, 84), (73, 91), (130, 84), (126, 108), (73, 116), (20, 108)], tension: 0.4), wd, grain: 0); for (x, y) in [(46, 101), (73, 103.5), (100, 101)] as [(CGFloat, CGFloat)] { heartCut(x, y, 6.5, d.trim) }
            for (s, top) in [(false, 26), (true, 44)] as [(Bool, CGFloat)] { moved(s ? w : 0, 0, flip: s) { tube([(26, 109), (15, 96), (12, 78), (17, 60), (17, top + 8), (12, top)], 13, d.paint); shape(oval(8, top, 10, 10), d.paint); line(spiral(8, top, 7, 1.6), 0.8) } }
        case ("cot", 2): // a nest under a canopy
            tube([(40, 80), (34, 20), (40, 2), (52, -2)], 5, wd.shade)
            for (x, s) in [(30, -1), (w - 30, 1)] as [(CGFloat, CGFloat)] { shape(oval(x + s * 7, 118, 6.5, 6.5), d.paint); dot(x + s * 7, 118, 1.8) }; wood(blob([(22, 106), (124, 106), (122, 117), (98, 121), (73, 122.5), (48, 121), (24, 117)], tension: 0.5), wd, grain: 0)
            shape(blob([(52, -4), (30, 16), (14, 44), (8, 80), (114, 80), (102, 44), (80, 16)], tension: 0.45), d.trim, shade: 0); for x in [34, 50, 66] as [CGFloat] { line([(52, 6), (x + (x - 50) * 0.1, 34), (x + (x - 50) * 0.5, 58)], 0.5, d.trim.deep.alpha(0.5)) }
            shape(blob([(4, 80), (14, 62), (73, 55), (132, 62), (142, 80), (130, 96), (16, 96)]), d.trim, shade: 0.06); shape(oval(73, 82, 60, 14), Hue.cream, shade: 0)
            moved(52, 29, scale: 0.4) { toyItem(5) }; shape(blob([(24, 70), (40, 60), (56, 66), (58, 82), (40, 88), (24, 84)]), Hue.white, shade: 0.1); cloth(blob([(56, 69), (92, 62), (126, 68), (134, 86), (74, 98), (54, 92)], tension: 0.4), fab.insideOut, scale: 0.9)
            cloth(blob([(50, 0), (70, 2), (93, 24), (111, 50), (128, 76), (131, 97), (110, 99), (104, 78), (91, 52), (71, 28), (50, 12)], tension: 0.5), fab)
            cloth(blob([(4, 80), (34, 89), (73, 92), (112, 89), (142, 80), (138, 102), (114, 113), (73, 117), (32, 113), (8, 102)], tension: 0.5), fab)
            frill([(4, 80), (34, 89), (73, 92), (112, 89), (142, 80)], 15, 5, d.trim)
            cloth(blob([(52, -4), (34, 2), (15, 24), (3, 54), (-4, 88), (10, 92), (22, 86), (26, 62), (36, 34), (54, 12)], tension: 0.5), fab)
            for pts in [[(44, 4), (24, 34), (10, 70)], [(47, 10), (31, 40), (19, 74)], [(62, 5), (90, 32), (115, 74)]] as [[(CGFloat, CGFloat)]] { line(pts, 0.5, fab.base.deep) }
            bow(52, -1, 8, d.paint)
        case ("cot", _): // its front is let down, so that whoever sleeps in it can be seen, and can climb in and out
            legs([8, w - 16], 30, 8)
            for x in stride(from: CGFloat(22), to: w - 18, by: 13.5) { wood(box(x, 50, 5, 26, 2), wd.shade, grain: 0) }; wood(box(6, 42, w - 12, 10, 4), wd, grain: 1)
            shape(box(14, 70, w - 28, 34, 3), Hue.cream, shade: 0.08)
            moved(26, 38, scale: 0.4) { toyItem(5) }; cloth(blob([(56, 72), (w - 22, 68), (w - 18, 90), (54, 93)], tension: 0.35), fab, scale: 0.9)
            wood(box(6, h - 33, w - 12, 20, 3), wd, grain: 1); heartCut(w / 2, h - 23, 6, d.trim)
            for x in [12, w - 12] as [CGFloat] { shape(oval(x, 28, 6.5, 6.5), d.paint) }

        case ("rocker", 1): // bent wood and cane
            tube([(2, 110), (24, 121), (74, 121), (w - 2, 110)], 6, wd.shade); hoop(49, 102, 13, 11, 4, wd.shade)
            mirrored(w) { tube([(30, 118), (34, 100), (28, 82)], 5, wd.shade); tube([(24, 120), (7, 106), (4, 90), (14, 78)], 5, wd); tube([(24, 50), (8, 48), (3, 60), (12, 74)], 5, wd) }
            let back = oval(49, 37, 26, 34); paint(back, wd.light)
            clipped(back) { for k in stride(from: CGFloat(-80), to: 120, by: 7) { line([(k, 0), (k + 76, 76)], 0.5, wd.deep.alpha(0.6), smooth: false); line([(k + 76, 0), (k, 76)], 0.5, wd.deep.alpha(0.6), smooth: false) } }
            hoop(49, 37, 27, 35, 6, wd)
            cloth(blob([(14, 70), (49, 65), (w - 14, 70), (w - 10, 84), (10, 84)], tension: 0.5), fab, scale: 1); tube([(12, 86), (49, 89), (w - 12, 86)], 5, wd)
            cloth(blob([(34, 46), (63, 44), (66, 69), (49, 73), (32, 70)], tension: 0.5), fab.insideOut, scale: 0.8)
        case ("rocker", 2): // a bear that rocks you
            tube([(3, 108), (26, 119), (72, 119), (w - 3, 108)], 8, wd); for x in [18, 70] as [CGFloat] { wood(box(x, 98, 10, 18, 2), wd.shade, grain: 0) }
            for x in [18, w - 18] as [CGFloat] { cloth(oval(x, 14, 14, 14), fab); shape(oval(x, 15, 8, 8), d.trim, shade: 0.1, line: 0.7) }
            cloth(blob([(12, 90), (6, 52), (14, 22), (33, 8), (49, 5), (65, 8), (84, 22), (92, 52), (86, 90)], tension: 0.5), fab, scale: 1.2)
            paint(blob([(18, 32), (30, 22), (49, 25), (68, 22), (80, 32), (72, 48), (49, 54), (26, 48)], tension: 0.8), fab.base)
            for s in [-1, 1] as [CGFloat] { line([(49 + s * 23, 31), (49 + s * 18, 35), (49 + s * 13, 31)], 1.2, inkOn(fab.base)); paint(oval(49 + s * 24, 42, 5, 3.4), Hue.rose.alpha(0.7)) }
            shape(oval(49, 43, 13, 9.5), d.trim, shade: 0.06, line: 0.8); shape(oval(49, 38.5, 4.5, 3), Hue.walnut, shade: 0, line: 0.5); line([(43.5, 44.5), (46.5, 47), (49, 44.5), (51.5, 47), (54.5, 44.5)], 0.8, inkOn(d.trim))
            cloth(box(20, 66, 58, 24, 9), fab.insideOut, scale: 1); cloth(box(16, 84, 66, 22, 8), fab, scale: 1.2)
            mirrored(w) { cloth(blob([(1, 60), (12, 51), (23, 58), (26, 80), (23, 103), (4, 103)], tension: 0.5), fab, scale: 1.2); shape(oval(12, 64, 6, 5), d.trim, shade: 0, line: 0.7); for (x, y) in [(5, 57), (12, 55), (19, 57)] as [(CGFloat, CGFloat)] { dot(x, y, 1.7, d.trim) } }
        case ("rocker", _):
            tube([(4, h - 12), (30, h - 3), (66, h - 3), (w - 4, h - 12)], 6, wd.shade); for x in [26, 66] as [CGFloat] { wood(box(x, h - 44, 6, 38, 1), wd.shade, grain: 0) }
            for x in [20, 72] as [CGFloat] { wood(box(x, 10, 6, h - 54, 3), wd, grain: 0) }; for x in [32, 43, 54, 65] as [CGFloat] { wood(box(x, 22, 4, 54, 2), wd, grain: 0) }; wood(box(16, 8, 66, 13, 6), wd, grain: 0)
            cloth(blob([(16, h - 56), (w / 2, h - 60), (w - 16, h - 56), (w - 12, h - 42), (12, h - 42)], tension: 0.5), fab, scale: 1); for x in [8, w - 22] as [CGFloat] { wood(box(x, h - 78, 14, 6, 3), wd, grain: 0); wood(box(x + 4, h - 74, 5, 24, 1), wd.shade, grain: 0) }
            moved(34, 34, scale: 0.4) { woolItem(7) }

        case ("horse", 1): rockingLamb(d)
        case ("horse", 2): rockingSnail(d)
        case ("horse", _): moved(w / 2 + 2, h - 3, scale: 1.02) { paintedHorse(d) }
        default: break
        }
    }

    // MARK: Parts

    /// Draws the left half, then the same again as its mirror image.
    func mirrored(_ w: CGFloat, _ half: () -> Void) { half(); moved(w, 0, flip: true, half) }

    /// A ring of wood, brass or wire.
    func hoop(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ width: CGFloat, _ t: Tone, line: CGFloat = 1) {
        shape(oval(x, y, rx, ry).copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2), t, shade: width * 0.3 / (min(rx, ry) * 2 + width), line: line)
    }

    /// Round puffs that grow together: clouds, wool and treetops.
    func puffs(_ list: [(CGFloat, CGFloat, CGFloat)]) -> CGPath {
        let all = list.map { oval($0.0, $0.1, $0.2, $0.2 * 0.92) }
        return all.dropFirst().reduce(all[0]) { $0.union($1) }
    }

    /// From the rim to the middle: scrolls and snails.
    func spiral(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ turns: CGFloat) -> [(CGFloat, CGFloat)] { (0...24).map { let t = CGFloat($0) / 24, a = t * turns * 2 * .pi + 0.4; return (x + cos(a) * r * (1 - t * 0.94), y + sin(a) * r * (1 - t * 0.94)) } }

    /// A straight top and a scalloped edge: roofs, valances, table linen. `inset` makes the top narrower.
    func hem(_ x0: CGFloat, _ x1: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ n: Int, _ dip: CGFloat, inset: CGFloat = 0) -> CGPath {
        path { p in
            let d = (x1 - x0) / CGFloat(n)
            p.move(to: CGPoint(x: x0 + inset, y: top))
            p.addLine(to: CGPoint(x: x1 - inset, y: top))
            p.addLine(to: CGPoint(x: x1, y: bottom))
            for k in 0..<n { let x = x1 - CGFloat(k) * d; p.addQuadCurve(to: CGPoint(x: x - d, y: bottom), control: CGPoint(x: x - d / 2, y: bottom + dip * 2)) }
            p.closeSubpath()
        }
    }

    /// A doorway: straight sides and a round top.
    func archway(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        path { p in
            let r = min(w / 2, h)
            p.move(to: CGPoint(x: x, y: y + h))
            p.addLine(to: CGPoint(x: x, y: y + r))
            p.addCurve(to: CGPoint(x: x + w, y: y + r), control1: CGPoint(x: x, y: y - r * 0.33), control2: CGPoint(x: x + w, y: y - r * 0.33))
            p.addLine(to: CGPoint(x: x + w, y: y + h))
            p.closeSubpath()
        }
    }

    /// An opening in a piece of furniture, dark inside.
    func niche(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone) { let p = archway(x, y, w, h); paint(p, t.deep.alpha(0.55)); outline(p, 0.7) }

    /// The usual ink, or cream where the colour is nearly as dark as the ink.
    func inkOn(_ t: Tone) -> Tone { t.r + t.g + t.b < 1.4 ? Hue.cream : ink }

    /// A heart sawn out of a board or sewn on. Drawn large and made small, so it stays round.
    func heartCut(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        moved(x, y, scale: r / 20) {
            shape(path { p in
                p.move(to: CGPoint(x: 0, y: 20))
                for (x, y, ax, ay, bx, by) in [(-20, -6, -8, 13, -20, 6), (0, -8, -20, -22, -5, -21), (20, -6, 5, -21, 20, -22), (0, 20, 20, 6, 8, 13)] as [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] { p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: ax, y: ay), control2: CGPoint(x: bx, y: by)) }
                p.closeSubpath()
            }, t, shade: 0, line: 0.6)
        }
    }

    /// A gathered edge hanging from a line.
    func frill(_ pts: [(CGFloat, CGFloat)], _ n: Int, _ deep: CGFloat, _ t: Tone) {
        let flat = Rough.flatten(blob(pts, closed: false), step: 1).first?.points ?? [], p = (0...n).map { flat[$0 * (flat.count - 1) / n] }
        shape(path { q in
            q.addLines(between: p)
            for k in stride(from: n, to: 0, by: -1) { q.addQuadCurve(to: p[k - 1], control: CGPoint(x: (p[k].x + p[k - 1].x) / 2, y: (p[k].y + p[k - 1].y) / 2 + deep * 2)) }
            q.closeSubpath()
        }, t, shade: 0.06, line: 0.8)
    }

    func bow(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ t: Tone) {
        for s in [-1, 1] as [CGFloat] {
            shape(poly([(x, y), (x + s * r * 0.35, y + r * 1.15), (x + s * r * 0.85, y + r)]), t.shade, shade: 0, line: 0.7)
            shape(blob([(x, y), (x + s * r * 0.55, y - r * 0.6), (x + s * r * 1.1, y - r * 0.45), (x + s * r * 1.1, y + r * 0.35), (x + s * r * 0.55, y + r * 0.45)], tension: 0.7), t, shade: 0.1, line: 0.8)
        }
        shape(oval(x, y, r * 0.28, r * 0.32), t, shade: 0, line: 0.8)
    }

    /// Woven, with a cloth lining folded over the rim.
    func basket(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ t: Tone, _ f: Fabric) {
        shape(blob([(x, y + 2), (x + w, y + 2), (x + w - 3, y + h), (x + 3, y + h)], tension: 0.12), t) { for r in 0..<Int(h / 5) { for c in 0..<Int(w / 6 + 1) where (r + c).isMultiple(of: 2) { paint(box(x + CGFloat(c) * 6, y + 6 + CGFloat(r) * 5, 5, 4, 1), t.deep.alpha(0.35)) } } }
        cloth(hem(x - 1, x + w + 1, y, y + 5, max(3, Int(w / 8)), 2), f, scale: 0.6, shade: 0, line: 0.8)
    }

    private func petal(_ x: CGFloat, _ y: CGFloat, _ degrees: CGFloat, _ r: CGFloat, _ squash: CGFloat) -> CGPath {
        blob([(0.2, -14), (0.72, -24), (0.94, -15), (1, 0), (0.94, 15), (0.72, 24), (0.2, 14)].map { k, off in let a = (degrees + off) * .pi / 180; return (x + cos(a) * r * k, y + sin(a) * r * k * squash) }, tension: 0.8)
    }

    private func cloudlet(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        shape(puffs([(x - r * 0.6, y + r * 0.1, r * 0.36), (x - r * 0.08, y - r * 0.18, r * 0.5), (x + r * 0.54, y + r * 0.02, r * 0.42)]).union(box(x - r, y + r * 0.02, r * 2, r * 0.46, r * 0.23)), Hue.white, shade: 0.1)
    }

    /// Closed eyes, pink cheeks and a smile.
    private func sleepyFace(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) {
        for s in [-1, 1] as [CGFloat] { line([(x + s * 15 * k, y), (x + s * 10 * k, y + 3 * k), (x + s * 5 * k, y)], 0.9); paint(oval(x + s * 17 * k, y + 7 * k, 4.4 * k, 2.8 * k), Hue.rose.alpha(0.6)) }
        line([(x - 4 * k, y + 7.5 * k), (x, y + 10 * k), (x + 4 * k, y + 7.5 * k)], 0.9)
    }

    private func craters(_ x: CGFloat, _ y: CGFloat) { for (dx, dy, r) in [(-15, -14, 4), (13, -17, 3), (21, -4, 2.2), (-5, -21, 2)] as [(CGFloat, CGFloat, CGFloat)] { paint(oval(x + dx, y + dy, r, r * 0.85), Hue.honey.alpha(0.7)) } }

    private func starPath(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath { blob((0..<10).map { let a = CGFloat($0) * .pi / 5 - .pi / 2, d = $0.isMultiple(of: 2) ? r : r * 0.5; return (x + cos(a) * d, y + sin(a) * d) }, tension: 0.22) }

    private func feltBird(_ x: CGFloat, _ y: CGFloat, _ dir: CGFloat, _ f: Fabric, _ wing: Tone) {
        moved(x, y, flip: dir < 0) {
            shape(poly([(12, -5), (18, -3), (12, -0.5)]), Hue.honey, shade: 0, line: 0.6)
            cloth(blob([(-18, -6), (-9, -4), (0, -10), (9, -10), (14, -3), (10, 5), (0, 8), (-9, 5), (-18, 4), (-14, -1)], tension: 0.55), f, scale: 0.6)
            shape(blob([(-5, 0), (-12, -15), (-5, -17), (5, -7), (4, 1)], tension: 0.6), wing, shade: 0.1, line: 0.8); dot(9, -5, 1.4)
        }
    }

    private func airBalloon(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ f: Fabric, _ t: Tone) {
        moved(x, y, scale: k) {
            for s in [-1, 1] as [CGFloat] { line([(s * 7, 28), (s * 6, 40)], 0.6) }
            cloth(blob([(0, -28), (18, -21), (25, -4), (18, 14), (8, 29), (-8, 29), (-18, 14), (-25, -4), (-18, -21)], tension: 0.5), f, scale: 0.9); for s in [-1, 0, 1] as [CGFloat] { line([(0, -28), (s * 14, -6), (s * 4, 29)], 0.5, f.base.deep) }
            wood(box(-8, 39, 16, 11, 3), t, grain: 0)
        }
    }

    /// The toy from the board, grown up. This one takes her colours.
    private func paintedHorse(_ d: Finish.Dress) {
        tube([(-42, -14), (-24, -3), (0, 0), (24, -3), (42, -14)], 6, d.paint)
        for (a, b) in [(-20, -26), (-10, -8), (14, 12), (22, 28)] as [(CGFloat, CGFloat)] { tube([(a, -36), (b, -5)], 7, Hue.cream) }
        tube([(28, -50), (40, -46), (44, -28)], 7, d.wood)
        shape(blob([(-30, -46), (-10, -54), (20, -56), (32, -44), (24, -30), (-20, -30)]), Hue.cream)
        shape(blob([(-6, -44), (-26, -38), (-31, -56), (-40, -56), (-50, -54), (-54, -62), (-48, -72), (-36, -82), (-22, -80), (-10, -66)], tension: 0.55), Hue.cream, shade: 0.1)
        shape(blob([(-28, -80), (-30, -92), (-22, -84)], tension: 0.4), Hue.cream, shade: 0, line: 0.9)
        shape(blob([(-34, -86), (-22, -88), (-10, -74), (-2, -52), (-12, -54), (-18, -66), (-26, -76)], tension: 0.7), d.wood, shade: 0.1)
        dot(-38, -70, 2.4, Hue.ink.deep); paint(oval(-34, -62, 4, 2.6), Hue.rose.alpha(0.8)); dot(-51, -62, 1)
        line([(-50, -56), (-46, -54.5), (-42, -56)], 0.7)
        cloth(blob([(-8, -58), (12, -59), (14, -42), (-6, -41)], tension: 0.35), d.fabric, scale: 0.6); line([(-43, -74), (-42, -58)], 1.1, d.paint); line([(-42, -62), (-24, -56), (-6, -56)], 1, d.paint)
    }

    /// An open eye, with a pale ring where the dot alone would get lost.
    private func eye(_ x: CGFloat, _ y: CGFloat, on t: Tone) { if inkOn(t) != ink { paint(oval(x, y, 3.4, 3.6), Hue.cream) }; dot(x, y, 2.4, Hue.ink.deep) }

    private func rockingLamb(_ d: Finish.Dress) {
        tube([(8, 85), (28, 94), (54, 97), (80, 94), (98, 85)], 6, d.paint)
        for (a, b) in [(42, 38), (51, 50), (72, 74), (82, 87)] as [(CGFloat, CGFloat)] { tube([(a, 62), (b, 91)], 7, d.wood) }
        fleece(95, 46, 8, 7, 6, d.trim); fleece(62, 52, 32, 20, 12, d.trim)
        cloth(blob([(47, 33), (69, 32), (73, 57), (44, 58)], tension: 0.3), d.fabric, scale: 0.7); line([(58, 58), (59, 72)], 1.4, d.paint)
        for (x, s) in [(35, 1), (13, -1)] as [(CGFloat, CGFloat)] { shape(blob([(x, 30), (x + s * 9, 28), (x + s * 14, 35), (x + s * 6, 38)], tension: 0.8), d.wood.shade, shade: 0.1) }
        shape(blob([(24, 22), (36, 29), (38, 44), (30, 56), (18, 57), (9, 49), (10, 33)]), d.wood, shade: 0.1); fleece(24, 22, 13, 8, 7, d.trim)
        for x in [15.5, 30.5] as [CGFloat] { eye(x, 39.5, on: d.wood) }; for x in [12, 34] as [CGFloat] { paint(oval(x, 46, 3.6, 2.5), Hue.rose.alpha(0.8)) }
        paint(oval(23, 48.5, 8, 6.4), d.wood.light); paint(oval(23, 45.6, 3, 2.1), Hue.ink.deep); line([(18.5, 49), (20.8, 50.8), (23, 48.6), (25.2, 50.8), (27.5, 49)], 0.8)
        tube([(27, 60), (37, 58), (43, 51)], 4, d.paint, line: 0.7); shape(oval(32, 65, 4.5, 4.5), Hue.brass, line: 0.8)
    }

    /// Wool: round bumps all the way along the edge.
    private func fleece(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ n: Int, _ t: Tone) {
        let bumps = puffs((0..<n).map { let a = (CGFloat($0) + 0.5) * 2 * .pi / CGFloat(n); return (x + cos(a) * rx * 0.8, y + sin(a) * ry * 0.74, (rx + ry) / CGFloat(n) * 2) })
        shape(bumps.union(oval(x, y, rx * 0.85, ry * 0.85)), t, shade: 0.12) {
            guard rx > 20 else { return }
            for i in 0..<12 { let a = CGFloat(i) * 2.4, r = CGFloat(i % 5) * 6.5; line([(x + cos(a) * r - 4, y + sin(a) * r * 0.7), (x + cos(a) * r, y + sin(a) * r * 0.7 + 3), (x + cos(a) * r + 4, y + sin(a) * r * 0.7)], 0.5, t.deep.alpha(0.6)) }
        }
    }

    private func rockingSnail(_ d: Finish.Dress) {
        tube([(8, 85), (28, 94), (54, 97), (80, 94), (98, 85)], 6, d.paint); for x in [36, 76] as [CGFloat] { tube([(x, 80), (x, 93)], 7, d.wood.shade) }
        for pts in [[(13, 37), (10, 25), (5, 17)], [(22, 35), (25, 23), (31, 16)]] as [[(CGFloat, CGFloat)]] { tube(pts, 3.6, d.wood, line: 0.8); shape(oval(pts[2].0, pts[2].1, 4.4, 4.4), d.paint, line: 0.8) }
        shape(blob([(103, 81), (86, 74), (60, 71), (40, 68), (32, 54), (30, 39), (20, 31), (8, 35), (4, 46), (7, 60), (14, 74), (28, 83), (60, 85), (88, 85)], tension: 0.5), d.wood)
        cloth(oval(64, 57, 28, 25), d.fabric, scale: 0.9)
        line(spiral(65, 57, 22, 2.1), 3.4, d.fabric.base); line(spiral(65, 57, 22, 2.1), 1.1)
        cloth(blob([(45, 41), (52, 33), (64, 30), (77, 33), (84, 41), (80, 48), (64, 42), (49, 48)], tension: 0.5), d.fabric.insideOut, scale: 0.7); for x in [49, 80] as [CGFloat] { shape(oval(x, 50, 2.8, 2.8), Hue.brass, shade: 0, line: 0.6) }
        eye(13, 46.5, on: d.wood); eye(23.5, 46.5, on: d.wood); paint(oval(8.5, 53.5, 3, 2.2), Hue.rose.alpha(0.8)); paint(oval(27.5, 54, 3.4, 2.4), Hue.rose.alpha(0.8)); line([(13, 54), (18, 57), (23, 54)], 0.9, inkOn(d.wood))
    }
}
