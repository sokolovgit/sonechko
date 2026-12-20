import CoreGraphics
import Foundation
import HearthInk

/// Three matching looks shared by every piece, so a room can be a set or a happy mix.
public struct Kit: Sendable {
    public let name: String
    public let fabric: Fabric
    public let wood: Tone, paint: Tone, trim: Tone

    public static let all = [
        Kit(name: "Honey oak", fabric: .honey, wood: 0xD0A273, paint: 0x7DB0AB, trim: 0xFAF0DC),
        Kit(name: "Painted sage", fabric: .sage, wood: 0xEADFC6, paint: 0xB0C397, trim: 0xFFFBF1),
        Kit(name: "Rose walnut", fabric: .rose, wood: 0x9C6F55, paint: 0xE0A199, trim: 0xF5CBBD),
    ]
}

/// Where a finished project stands. Rooms are 400 × 420 with the origin at the top left; the garden is 800 × 420.
public struct Furnishing: Sendable {
    /// Somewhere a family member can be when this piece exists.
    public struct Seat: Sendable {
        public let x: CGFloat, y: CGFloat
        /// Nil when only the cat fits.
        public let act: PersonAct?
        public let catAct: CatAct?
        /// Drawn in front of the piece instead of behind it.
        public let inFront: Bool
        public init(_ x: CGFloat, _ y: CGFloat, _ act: PersonAct?, cat: CatAct? = nil, front: Bool = true) {
            self.x = x
            self.y = y
            self.act = act
            catAct = cat
            inFront = front
        }
    }
    public enum Layer: Int, Sendable { case wall, floor, standing, hanging }

    public let project: String
    public let room: Int
    /// Bottom centre.
    public let x: CGFloat, y: CGFloat
    public let size: CGSize
    public let layer: Layer
    public let seats: [Seat]

    init(_ project: String, _ room: Int, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ layer: Layer = .standing, _ seats: [Seat] = []) {
        self.project = project
        self.room = room
        self.x = x
        self.y = y
        size = CGSize(width: w, height: h)
        self.layer = layer
        self.seats = seats
    }

    public static let all: [Furnishing] = [
        // The one room
        .init("rug", 0, 214, 412, 230, 74, .floor),
        .init("curtains", 0, 205, 178, 176, 150, .wall),
        .init("shelf", 0, 64, 160, 112, 86, .wall),
        .init("pictures", 0, 336, 172, 84, 96, .wall),
        .init("stove", 0, 352, 322, 92, 176, .standing, [.init(290, 338, .stir), .init(330, 356, nil, cat: .sleep)]),
        .init("jar", 0, 203, 316, 66, 84, .standing),
        .init("bed", 0, 92, 342, 186, 140, .standing, [.init(80, 291, .sleep), .init(134, 296, nil, cat: .sleep)]),
        .init("armchair", 0, 252, 356, 116, 124, .standing, [.init(252, 336, .read, cat: .sleep)]),
        .init("table", 0, 330, 408, 138, 96, .standing, [.init(262, 404, .tea, cat: .sit)]),
        // The kitchen
        .init("herbs", 1, 92, 176, 120, 62, .wall),
        .init("pendant", 1, 214, 126, 92, 130, .hanging),
        .init("sink", 1, 88, 316, 136, 122, .standing, [.init(88, 352, .stir)]),
        .init("cooker", 1, 206, 316, 100, 206, .standing, [.init(200, 352, .stir)]),
        .init("dresser", 1, 296, 316, 84, 176, .standing),
        .init("larder", 1, 366, 318, 62, 206, .standing),
        .init("catbed", 1, 46, 408, 78, 46, .standing, [.init(46, 396, nil, cat: .sleep)]),
        .init("teacorner", 1, 352, 408, 88, 96, .standing),
        .init("ktable", 1, 206, 406, 206, 104, .standing, [.init(120, 398, .tea, cat: .sit), .init(292, 398, .tea)]),
        // The nursery
        .init("wallpaper", 2, 200, 300, 400, 300, .wall),
        .init("mobile", 2, 92, 150, 104, 150, .hanging),
        .init("nightlight", 2, 196, 140, 74, 92, .wall),
        .init("changing", 2, 206, 316, 106, 118, .standing, [.init(220, 346, .wave)]),
        .init("toyshelf", 2, 334, 316, 118, 136, .standing),
        .init("playmat", 2, 206, 412, 196, 66, .floor, [.init(206, 396, .sit, cat: .bat)]),
        .init("cot", 2, 88, 336, 146, 126, .standing, [.init(148, 350, .wave), .init(92, 300, .sleep)]),
        .init("rocker", 2, 338, 404, 98, 126, .standing, [.init(336, 374, .knit, cat: .sleep)]),
        .init("horse", 2, 58, 412, 104, 100, .standing, [.init(64, 378, .cheer)]),
        // The attic
        .init("clock", 3, 160, 314, 50, 122, .standing),
        .init("windowseat", 3, 226, 318, 112, 92, .standing, [.init(226, 298, .read, cat: .loaf)]),
        .init("hearth", 3, 306, 319, 84, 236, .standing, [.init(292, 350, nil, cat: .sleep)]),
        .init("bookcase", 3, 366, 321, 70, 136, .standing, [.init(352, 350, .read)]),
        .init("attbed", 3, 74, 342, 146, 124, .standing, [.init(70, 293, .sleep), .init(112, 288, nil, cat: .sleep)]),
        .init("desk", 3, 66, 410, 124, 98, .standing, [.init(70, 408, .read)]),
        .init("gramophone", 3, 156, 402, 70, 108, .standing, [.init(202, 408, .dance)]),
        .init("wingchair", 3, 238, 404, 104, 128, .standing, [.init(238, 382, .read, cat: .sleep)]),
        .init("telescope", 3, 348, 410, 92, 112, .standing, [.init(306, 404, .wave)]),
        // The garden
        .init("lanterns", 4, 400, 96, 800, 120, .hanging),
        .init("beds", 4, 214, 104, 330, 74, .standing, [.init(300, 122, .water)]),
        .init("veg", 4, 150, 236, 220, 96, .standing, [.init(252, 238, .water)]),
        .init("gate", 4, 92, 388, 184, 130, .standing),
        .init("birdbath", 4, 318, 214, 78, 94, .standing, [.init(352, 222, .wave, cat: .bat)]),
        .init("swing", 4, 676, 292, 230, 280, .standing, [.init(638, 254, .cheer)]),
        .init("gbench", 4, 478, 176, 136, 92, .standing, [.init(452, 152, .tea, cat: .loaf), .init(504, 152, .read)]),
        .init("longtable", 4, 426, 384, 300, 124, .standing, [.init(300, 386, .cheer), .init(556, 386, .tea)]),
        .init("feast", 4, 426, 388, 320, 256, .standing, [.init(612, 398, .dance, cat: .sit)]),
    ]

    /// Extra canvas around the piece, so soft hems and lamplight aren't cut off.
    public var bleed: CGFloat { ["jar", "nightlight", "desk", "pendant", "lanterns"].contains(project) ? 40 : 10 }
    /// Size of the sprite, with the bleed.
    public var canvas: CGSize { CGSize(width: size.width + bleed * 2, height: size.height + bleed * 2) }

    /// These have a second sprite, `id+`, drawn over whoever is in them.
    public static let covers: Set<String> = ["bed", "attbed"]

    public static let byProject = Dictionary(uniqueKeysWithValues: all.map { ($0.project, $0) })
}

extension Pen {
    /// Draws a piece into its own canvas: (0, 0) top left, (w, h) bottom right.
    func furniture(_ id: String, _ style: Int, frame: Int = 0) {
        guard let f = Furnishing.byProject[id.replacingOccurrences(of: "+", with: "")] else { return }
        let w = f.size.width, h = f.size.height, kit = Kit.all[style % Kit.all.count]
        let wd = kit.wood, fab = kit.fabric
        func legs(_ xs: [CGFloat], _ top: CGFloat, _ width: CGFloat = 7) { for x in xs { wood(box(x, top, width, h - top - 1, 1), wd.shade, grain: 0) } }

        switch id {
        // MARK: One
        case "rug":
            let a: Tone = [Hue.terracotta, Hue.moss, Hue.plum][style % 3]
            for k in 0..<40 { let t = CGFloat(k) / 40 * 2 * .pi; line([(w / 2 + cos(t) * w * 0.46, h / 2 + sin(t) * h * 0.42), (w / 2 + cos(t) * w * 0.495, h / 2 + sin(t) * h * 0.48)], 0.8, a.deep) }
            shape(oval(w / 2, h / 2, w * 0.46, h * 0.43), a, shade: 0.05)
            for (r, t) in [(0.37, Hue.cream), (0.29, fab.base), (0.2, Hue.cream), (0.12, a)] as [(CGFloat, Tone)] { shape(oval(w / 2, h / 2, w * r, h * r * 0.95), t, shade: 0, line: 0.5) }
        case "curtains":
            line([(4, 14), (w - 4, 14)], 2.2, Hue.bark); dot(4, 14, 5, Hue.brass); dot(w - 4, 14, 5, Hue.brass)
            for s in [0, 1] as [CGFloat] {
                let m: (CGFloat) -> CGFloat = { s == 0 ? $0 : w - $0 }
                let c = blob([(m(12), 12), (m(60), 12), (m(52), 54), (m(32), 92), (m(44), 144), (m(10), 146)], tension: 0.45)
                cloth(c, fab, scale: 1.2); for x in [22, 34, 46] as [CGFloat] { line([(m(x), 18), (m(x * 0.8 + 4), 60), (m(22), 90)], 0.5, fab.base.deep) }
                tube([(m(14), 92), (m(26), 97), (m(40), 91)], 7, kit.paint, line: 0.8)
            }
            cloth(blob([(10, 8)] + stride(from: CGFloat(10), through: w - 10, by: (w - 20) / 6).map { ($0, 8) } + stride(from: w - 10, through: 10, by: -(w - 20) / 12).enumerated().map { i, x in (x, i.isMultiple(of: 2) ? 26 : 36) }, tension: 0.5), fab, scale: 1.1, shade: 0.06)
        case "shelf":
            for x in [18, 98] as [CGFloat] { tube([(x, h - 16), (x, h - 3)], 5, wd.shade, line: 0.7) }
            wood(box(4, h - 22, w - 8, 10, 2), wd, grain: 1)
            moved(4, h - 64, scale: 0.46) { teapot(50, 90, 1) }
            cup(72, h - 22, 0.42, Hue.cream, kit.paint); shape(box(86, h - 46, 19, 24, 3), kit.paint); shape(box(84, h - 51, 23, 7, 2), Hue.cream, shade: 0)
        case "pictures":
            moved(0, 0, scale: 0.75) {
                func pic(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ inside: () -> Void) { wood(box(x, y, a, b, 2), wd, grain: 0); shape(box(x + 5, y + 5, a - 10, b - 10, 1), Hue.cream, shade: 0, line: 0.6); clipped(box(x + 5, y + 5, a - 10, b - 10, 1), inside) }
                pic(6, 10, 50, 60) { wash(box(6, 10, 50, 60, 0), 0xBFDDE2, 0xF4DDB4); paint(blob([(0, 60), (24, 42), (40, 52), (60, 44), (60, 80), (0, 80)]), Hue.leaf); dot(42, 28, 5, Hue.sunshine) }
                pic(62, 4, 42, 42) { moved(64, 8, scale: 0.36) { flower(50, 50, 34, kit.paint) } }
                pic(64, 54, 44, 62) { moved(66, 64, scale: 0.36) { cat(CatLook(coat: .grey, marks: 1), .sit, 0) } }
                pic(14, 78, 42, 38) { shape(blob([(35, 108), (24, 96), (29, 87), (35, 92), (41, 87), (46, 96)], tension: 0.7), Hue.terracotta, shade: 0.1, line: 0.7) }
            }
        case "stove":
            moved(0, -114) {
                tube([(74, 180), (74, 144), (90, 132)], 13, Hue.iron); shape(box(66, 160, 17, 6, 2), Hue.slate, shade: 0, line: 0.7); shape(oval(88, 132, 6, 12), Hue.slate, shade: 0.1)
                let body: Tone = [Hue.iron, 0x7D927A, 0xA9645A][style % 3]
                for x in [14, 68] as [CGFloat] { shape(box(x, 270, 9, 19, 2), body.shade) }
                shape(blob([(8, 188), (84, 188), (88, 272), (4, 272)], tension: 0.12), body); shape(box(2, 176, 88, 14, 5), body.light)
                shape(box(19, 206, 54, 46, 8), Hue.walnut.deep, shade: 0); glow(46, 236, 34, Hue.apricot, 0.8)
                let f = CGFloat(frame % 3); flame(36, 240 - f, 0.9); flame(56, 240 - (2 - f), 0.85); flame(46, 234 + f, 1.1)
                for x in [32, 46, 60] as [CGFloat] { line([(x, 208), (x, 250)], 0.9, body) }; outline(box(19, 206, 54, 46, 8), 1)
                shape(oval(80, 230, 3.5, 3.5), Hue.brass, shade: 0); moved(10, 130, scale: 0.46) { teapot(50, 102, 1) }
            }
        case "jar":
            wood(box(6, 40, w - 12, h - 42, 2), wd, grain: 2); moved(10, -2, scale: 0.46) { lightItem(3) }; line([(10, 58), (w - 10, 58)], 0.6); book(14, 32, 22, 8, kit.paint)
        case "bed":
            wood(blob([(4, h - 6), (4, 34), (18, 18), (40, 12), (54, 22), (56, h - 6)], tension: 0.3), wd, grain: 0); for x in [16, 28, 40] as [CGFloat] { line([(x, 32), (x, 66)], 1, wd.deep) }
            wood(box(w - 22, 64, 18, h - 66, 4), wd, grain: 0); wood(box(20, h - 40, w - 30, 22, 2), wd.shade, grain: 1)
            shape(blob([(24, 78), (w - 18, 76), (w - 12, h - 34), (18, h - 34)], tension: 0.25), Hue.cream, shade: 0.08)
            shape(blob([(24, 62), (50, 56), (70, 62), (70, 80), (44, 86), (22, 80)]), Hue.white, shade: 0.1); cloth(blob([(40, 60), (64, 58), (78, 70), (74, 86), (52, 86)]), fab, scale: 0.8)
            furniture("bed+", style)
        case "bed+":
            cloth(blob([(74, 74), (w - 24, 70), (w - 12, 82), (w - 10, h - 22), (w - 40, h - 16), (78, h - 18), (66, h - 34)], tension: 0.4), fab, scale: 1.3)
            shape(blob([(74, 74), (94, 72), (92, h - 18), (72, h - 24), (64, h - 38)], tension: 0.4), kit.trim, shade: 0.06)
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
            cup(48, 33, 0.36, Hue.cream, kit.paint); cup(90, 34, 0.36, Hue.cream, kit.paint); moved(56, 0, scale: 0.28) { bloomItem(3) }

        // MARK: Two
        case "herbs":
            wood(box(2, h - 12, w - 4, 10, 2), wd, grain: 1)
            for (i, t) in [4, 3, 4].enumerated() { moved(4 + CGFloat(i) * 37, h - 54, scale: 0.46) { greenItem(t) } }
        case "pendant":
            line([(w / 2, 0), (w / 2, 74)], 1.2); glow(w / 2, 116, 46, Hue.sunshine, 0.6)
            if style == 1 { for k in 0..<6 { let x = 10 + CGFloat(k) * 14.4; line([(w / 2, 70), (x, 104)], 1, Hue.sand.shade) }; shape(blob([(w / 2 - 12, 72), (w / 2 + 12, 72), (w - 6, 108), (w / 2, 114), (6, 108)], tension: 0.35), Hue.sand) { for y in stride(from: CGFloat(78), to: 114, by: 6) { line([(0, y), (w, y)], 0.5, Hue.bark) } } } else { shape(blob([(w / 2 - 8, 70), (w / 2 + 8, 70), (w / 2 + 22, 86), (w - 6, 108), (w / 2, 114), (6, 108), (w / 2 - 22, 86)], tension: 0.5), style == 0 ? Hue.terracotta : Hue.teal) }
            shape(oval(w / 2, 114, 9, 8), Hue.sunshine, shade: 0, line: 0.7)
        case "sink":
            wood(box(6, 50, w - 12, h - 52, 3), kit.paint, grain: 0); for x in [14, 72] as [CGFloat] { shape(box(x, 66, 50, h - 76, 4), kit.paint.light, shade: 0.08, line: 0.8); dot(x == 14 ? 57 : 79, 92, 2.6, Hue.brass) }
            shape(box(18, 42, 72, 26, 5), Hue.cream, shade: 0.1); wood(box(2, 38, w - 4, 11, 3), Hue.bark, grain: 1); shape(box(26, 37, 56, 9, 3), Hue.slate.light, shade: 0, line: 0.7)
            outline(blob([(54, 38), (54, 14), (64, 8), (74, 16), (74, 22)], closed: false), 2.4, Hue.brass.shade); dot(54, 24, 3, Hue.brass)
            for i in 0..<3 { shape(oval(102 + CGFloat(i) * 3, 33 - CGFloat(i) * 5, 14, 4.4), [Hue.cream, Hue.rose, Hue.sky][i], shade: 0, line: 0.7) }
        case "cooker":
            let c: Tone = [0xF3E4C8, 0x8FA98B, 0xC7756A][style % 3]
            shape(blob([(18, 4), (w - 18, 4), (w - 24, 46), (w - 4, 74), (4, 74), (24, 46)], tension: 0.12), c.light, shade: 0.1); line([(8, 68), (w - 8, 68)], 0.7)
            shape(box(4, 120, w - 8, h - 124, 5), c); shape(box(0, 112, w, 11, 3), Hue.iron)
            shape(box(16, 142, w - 32, 42, 5), Hue.walnut.deep, shade: 0); glow(w / 2, 170, 26, Hue.apricot, 0.75); moved(w / 2 - 18, 148, scale: 0.36) { bakeItem(4) }; outline(box(16, 142, w - 32, 42, 5)); line([(22, 137), (w - 22, 137)], 1.7, Hue.brass.shade)
            for x in [20, 35, 65, 80] as [CGFloat] { dot(x, 130, 3.2, Hue.brass) }
            shape(box(14, 88, 36, 25, 5), Hue.teal); shape(box(11, 84, 42, 6, 3), Hue.teal.light, shade: 0); dot(32, 81, 3, Hue.terracotta)
            shape(blob([(58, 98), (88, 98), (84, 112), (62, 112)], tension: 0.3), Hue.iron); let f = CGFloat(frame % 3) * 2; line([(28, 74 - f), (33, 64 - f), (28, 54 - f)], 0.9, Hue.white); line([(40, 76 - f), (44, 68 - f), (40, 60 - f)], 0.9, Hue.white)
        case "dresser":
            wood(box(5, 6, w - 10, 94, 3), kit.paint, grain: 0); for y in [14, 44, 72] as [CGFloat] { paint(box(11, y, w - 22, y == 72 ? 22 : 25, 1), Hue.cream); wood(box(8, y + (y == 72 ? 21 : 24), w - 16, 4, 1), kit.paint.light, grain: 0) }
            for (i, t) in [Hue.rose, Hue.sky, Hue.honey].enumerated() { shape(oval(22 + CGFloat(i) * 20, 28, 9, 9.5), t, shade: 0, line: 0.7); outline(oval(22 + CGFloat(i) * 20, 28, 5, 5.5), 0.4); cup(22 + CGFloat(i) * 20, 68, 0.3, Hue.cream, t) }
            moved(12, 70, scale: 0.24) { clayItem(6) }; moved(44, 69, scale: 0.24) { clayItem(5) }
            wood(box(1, 98, w - 2, h - 100, 3), kit.paint, grain: 0); wood(box(0, 95, w, 8, 2), wd, grain: 0); for x in [8, 44] as [CGFloat] { shape(box(x, 110, 32, h - 118, 3), kit.paint.light, shade: 0.08, line: 0.8); dot(x == 8 ? 34 : 50, 140, 2.2, Hue.brass) }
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
            moved(10, -14, scale: 0.64) { clayItem(7) }; moved(52, 14, scale: 0.28) { bakeItem(7) }
        case "ktable":
            for (x, f) in [(30, false), (66, false), (w - 66, true), (w - 30, true)] as [(CGFloat, Bool)] { moved(x, h - 34, scale: 1, flip: f) { wood(box(-12, -46, 5, 44, 2), wd.shade, grain: 0); wood(box(6, -46, 5, 44, 2), wd.shade, grain: 0); for y in [-42, -32] as [CGFloat] { wood(box(-9, y, 17, 5, 2), wd, grain: 0) } } }
            legs([24, w - 32], 54, 8)
            wood(box(8, 42, w - 16, 13, 4), wd, grain: 2); cloth(blob([(50, 40), (w - 50, 40), (w - 52, 60), (w / 2 + 24, 66), (w / 2, 60), (w / 2 - 24, 66), (52, 60)], tension: 0.3), fab, scale: 1)
            moved(w / 2 - 24, 4, scale: 0.46) { bakeItem(6) }; cup(44, 42, 0.36, Hue.cream, kit.paint); cup(w - 46, 42, 0.36, Hue.cream, kit.paint); moved(w / 2 + 22, 8, scale: 0.34) { bloomItem(3) }
            for x in [40, w - 58] as [CGFloat] { wood(box(x, h - 26, 22, 6, 2), wd, grain: 0); for d in [2, 15] as [CGFloat] { wood(box(x + d, h - 20, 4, 18, 1), wd.shade, grain: 0) } }

        // MARK: Three
        case "wallpaper":
            nurseryWall(style, CGRect(x: 0, y: 0, width: w, height: h))
        case "mobile":
            line([(w / 2, 0), (w / 2, 44)], 0.9); wood(box(12, 42, w - 24, 6, 3), wd, grain: 0); wood(oval(w / 2, 45, 8, 6), wd, grain: 0)
            let sway = [-2, 0, 2][frame % 3] as CGFloat
            for (i, x) in ([18, 40, 64, 86] as [CGFloat]).enumerated() { let y = 84 + CGFloat(i % 2) * 22, dx = x + sway * (i.isMultiple(of: 2) ? 1 : -1); line([(x, 48), (dx, y - 10)], 0.6); switch i { case 0: star(dx, y, 11, Hue.sunshine); case 1: shape(blob([(dx - 17, y + 6), (dx - 16, y - 2), (dx - 8, y - 5), (dx - 2, y - 11), (dx + 7, y - 7), (dx + 15, y - 2), (dx + 17, y + 6), (dx, y + 8)], tension: 0.95), Hue.white, shade: 0.1); case 2: moonShape(dx, y, 12); default: shape(oval(dx, y, 10, 9), fab.base); outline(oval(dx, y, 16, 4), 0.8) } }
        case "nightlight":
            glow(w / 2, 44, 46, Hue.sunshine, 0.75); line([(w / 2, 0), (w / 2, 14)], 0.8); moonShape(w / 2, 44, 29); if style == 2 { star(w / 2 + 16, 24, 7, Hue.white) }; if style == 1 { for (x, y) in [(60, 60), (14, 20)] as [(CGFloat, CGFloat)] { star(x, y, 5, Hue.sunshine) } }
        case "changing":
            legs([12, w - 20], h - 14); wood(box(6, 34, w - 12, h - 44, 3), wd, grain: 0); for y in [44, 64, 84] as [CGFloat] { shape(box(13, y, w - 26, 17, 3), kit.paint.light, shade: 0.08, line: 0.8); for x in [34, w - 34] as [CGFloat] { dot(x, y + 8.5, 2.4, Hue.brass) } }
            cloth(blob([(12, 24), (w / 2, 28), (w - 12, 24), (w - 8, 36), (8, 36)], tension: 0.4), fab, scale: 0.9); moved(8, -4, scale: 0.28) { toyItem(5) }; shape(box(w - 34, 8, 18, 18, 3), Hue.sky); shape(blob([(w - 32, 9), (w - 25, 1), (w - 18, 9)]), Hue.white, shade: 0, line: 0.7)
        case "toyshelf":
            wood(box(3, 10, w - 6, h - 12, 3), wd, grain: 0)
            for r in 0..<2 { for c in 0..<3 { let x = 9 + CGFloat(c) * 34, y = 18 + CGFloat(r) * 58; paint(box(x, y, 31, 50, 2), wd.deep.alpha(0.5)); outline(box(x, y, 31, 50, 2), 0.7); if r == 1 { cloth(blob([(x + 2, y + 18), (x + 29, y + 18), (x + 27, y + 49), (x + 4, y + 49)], tension: 0.1), [fab, Fabric.sky, Fabric.rose][c], scale: 0.7); dot(x + 15.5, y + 26, 2.4, Hue.cream) } } }
            moved(10, 28, scale: 0.29) { toyItem(5) }; moved(44, 28, scale: 0.3) { toyItem(6) }; moved(78, 28, scale: 0.29) { toyItem(3) }; moved(20, -18, scale: 0.3) { toyItem(8) }; moved(74, -15, scale: 0.27) { toyItem(4) }
        case "playmat":
            cloth(oval(w / 2, h / 2, w / 2 - 4, h / 2 - 4), fab, scale: 1.5, shade: 0.05); outline(oval(w / 2, h / 2, w / 2 - 14, h / 2 - 9), 0.7, Hue.cream); moved(22, 8, scale: 0.36) { blocks(51, 82, 1.1) }; shape(oval(w - 46, 26, 11, 10.5), Hue.terracotta) { paint(box(w - 60, 23, 30, 5, 0), Hue.cream) }
        case "cot":
            legs([8, w - 16], 30, 8); shape(box(14, 62, w - 28, 46, 3), Hue.cream, shade: 0.08)
            moved(26, 36, scale: 0.4) { toyItem(5) }; cloth(blob([(56, 64), (w - 22, 60), (w - 18, 84), (54, 88)], tension: 0.35), fab, scale: 0.9)
            for x in stride(from: CGFloat(22), to: w - 18, by: 13.5) { wood(box(x, 50, 5, h - 68, 2), wd, grain: 0) }; wood(box(6, 42, w - 12, 10, 4), wd, grain: 1); wood(box(6, h - 22, w - 12, 9, 2), wd, grain: 0)
            for x in [12, w - 12] as [CGFloat] { shape(oval(x, 28, 6.5, 6.5), kit.paint) }
        case "rocker":
            tube([(4, h - 12), (30, h - 3), (66, h - 3), (w - 4, h - 12)], 6, wd.shade); for x in [26, 66] as [CGFloat] { wood(box(x, h - 44, 6, 38, 1), wd.shade, grain: 0) }
            for x in [20, 72] as [CGFloat] { wood(box(x, 10, 6, h - 54, 3), wd, grain: 0) }; for x in [32, 43, 54, 65] as [CGFloat] { wood(box(x, 22, 4, 54, 2), wd, grain: 0) }; wood(box(16, 8, 66, 13, 6), wd, grain: 0)
            cloth(blob([(16, h - 56), (w / 2, h - 60), (w - 16, h - 56), (w - 12, h - 42), (12, h - 42)], tension: 0.5), fab, scale: 1); for x in [8, w - 22] as [CGFloat] { wood(box(x, h - 78, 14, 6, 3), wd, grain: 0); wood(box(x + 4, h - 74, 5, 24, 1), wd.shade, grain: 0) }
            moved(34, 34, scale: 0.4) { woolItem(7) }
        case "horse": rockingHorse(w / 2 + 2, h - 3, 1.02)

        // MARK: Four
        case "clock": tallClock(w / 2, h - 2, 1.2, wd.mixed(Hue.bark, 0.4))
        case "windowseat":
            wood(box(4, 40, w - 8, h - 42, 3), kit.paint, grain: 0); for x in [12, 60] as [CGFloat] { shape(box(x, 52, 40, h - 62, 3), kit.paint.light, shade: 0.08, line: 0.8) }
            cloth(blob([(4, 30), (w / 2, 26), (w - 4, 30), (w - 2, 44), (2, 44)], tension: 0.5), fab, scale: 1); cloth(blob([(6, 10), (30, 6), (34, 30), (8, 32)], tension: 0.6), Fabric.sky, scale: 0.8); cloth(blob([(w - 34, 8), (w - 10, 4), (w - 6, 30), (w - 32, 31)], tension: 0.6), Fabric.rose, scale: 0.8)
        case "hearth":
            shape(box(20, -4, 44, 152, 1), [Hue.terracotta, Hue.cream, Hue.brick][style % 3]) { for r in 0..<16 { let y = CGFloat(r) * 10 - 2; line([(18, y), (66, y + 1)], 0.5, Hue.ink.alpha(0.45)); for c in 0..<4 { let x = 12 + CGFloat(c) * 16 + (r.isMultiple(of: 2) ? 0 : 8); line([(x, y), (x, y + 10)], 0.5, Hue.ink.alpha(0.45)) } } }
            moved(0, 40) {
                shape(box(5, 108, w - 10, 86, 2), [Hue.terracotta, Hue.cream, Hue.brick][style % 3]) { for r in 0..<9 { let y = 112 + CGFloat(r) * 10; line([(4, y), (w - 4, y)], 0.5, Hue.ink.alpha(0.45)); for c in 0..<6 { let x = CGFloat(c) * 16 + (r.isMultiple(of: 2) ? 0 : 8); line([(x, y), (x, y + 10)], 0.5, Hue.ink.alpha(0.45)) } } }
                wood(box(0, 100, w, 11, 2), wd, grain: 1); shape(blob([(20, 193), (20, 142), (42, 128), (64, 142), (64, 193)], tension: 0.4), Hue.walnut.deep, shade: 0); glow(42, 170, 34, Hue.apricot, 0.85)
                let f = CGFloat(frame % 3); flame(33, 174 - f, 0.95); flame(51, 174 - (2 - f), 0.9); flame(42, 168 + f, 1.2); for (x, a) in [(30, 8), (44, -8)] as [(CGFloat, CGFloat)] { rotated(a, x + 8, 188) { wood(box(x - 4, 184, 26, 7, 3), Hue.bark, grain: 0) } }
                moved(4, 72, scale: 0.28) { curioItem(2) }; moved(52, 71, scale: 0.28) { lightItem(4) }; moved(28, 69, scale: 0.3) { curioItem(5) }
            }
        case "bookcase": bookcase(w / 2, h - 2, 0.86, fab, shelves: 4); moved(6, 10, scale: 0.24) { curioItem(6) }; moved(38, 10, scale: 0.24) { greenItem(5) }
        case "attbed":
            outline(blob([(8, h - 4), (8, 26), (26, 8), (46, 22), (48, h - 4)], closed: false), 3, [Hue.iron, Hue.cream.shade, Hue.brass.shade][style % 3]); for x in [18, 28, 38] as [CGFloat] { line([(x, 20), (x, 70)], 1.6, [Hue.iron, Hue.cream.shade, Hue.brass.shade][style % 3]) }; dot(8, 24, 4, Hue.brass); dot(47, 22, 4, Hue.brass)
            shape(box(14, 70, w - 26, h - 86, 4), Hue.cream); shape(blob([(16, 56), (42, 50), (62, 58), (60, 76), (34, 80), (14, 74)]), Hue.white, shade: 0.1)
            furniture("attbed+", style)
            line([(w - 8, 52), (w - 8, h - 3)], 2.6, [Hue.iron, Hue.cream.shade, Hue.brass.shade][style % 3]); dot(w - 8, 50, 4, Hue.brass)
        case "attbed+":
            let q = blob([(58, 66), (w - 18, 62), (w - 8, 76), (w - 8, h - 14), (64, h - 12), (52, 84)], tension: 0.4)
            shape(q, Hue.cream, shade: 0) { let f: [Fabric] = [fab, .sky, .rose, .honey]; for r in 0..<4 { for c in 0..<5 { cloth(box(50 + CGFloat(c) * 20, 60 + CGFloat(r) * 18, 20, 18, 0), f[(r * 3 + c) % 4], scale: 0.7, shade: 0, line: 0.45) } } }
            shadow(q, Hue.cream, 0.1); outline(q)
        case "desk":
            for x in [10, w - 18] as [CGFloat] { wood(box(x, 50, 8, h - 52, 1), wd.shade, grain: 0) }; wood(box(w - 52, 50, 42, 34, 2), wd, grain: 0); for y in [53, 68] as [CGFloat] { shape(box(w - 48, y, 34, 13, 2), wd.light, shade: 0.08, line: 0.7); dot(w - 31, y + 6, 2, Hue.brass) }; wood(box(3, 41, w - 6, 11, 3), wd, grain: 1)
            lamp(26, 42, 0.46, fab); rotated(-6, 64, 38) { shape(box(50, 34, 28, 6, 1), Hue.white, shade: 0, line: 0.7) }; book(84, 33, 26, 8, kit.paint); book(86, 26, 22, 7, Hue.terracotta); shape(box(44, 28, 8, 12, 2), Hue.sea, line: 0.7); line([(48, 28), (53, 10)], 0.9, Hue.white)
        case "gramophone": wood(box(12, 74, w - 24, 8, 2), wd, grain: 0); for x in [16, w - 22] as [CGFloat] { wood(box(x, 82, 6, h - 84, 1), wd.shade, grain: 0) }; gramophone(w / 2 + 3, 75, 0.78, [Hue.honey, Hue.sage, Hue.rose][style % 3])
        case "telescope": telescope(w / 2, h - 3, 1.08, [Hue.brass, Hue.sage, Hue.rose][style % 3])

        // MARK: Five
        case "lanterns":
            for (x0, x1, dip) in [(0, 270, 60), (260, 540, 66), (530, 800, 58)] as [(CGFloat, CGFloat, CGFloat)] {
                line([(x0, 8), ((x0 + x1) / 2, dip), (x1, 8)], 1, Hue.walnut)
                for k in 1..<5 { let t = CGFloat(k) / 5, x = x0 + (x1 - x0) * t, y = 8 + (dip - 8) * 4 * t * (1 - t); let c: Tone = style == 0 ? [0xFBD9A6, Hue.terracotta, Hue.sky, Hue.honey][k % 4] : style == 1 ? [Hue.cream, Hue.sage][k % 2] : [Hue.rose, Hue.lilac, Hue.blush][k % 3]; glow(x, y + 24, 34, Hue.sunshine, 0.5); shape(oval(x, y + 24, 16, 15), c, shade: 0.1); outline(oval(x, y + 24, 7, 15), 0.5, c.deep); shape(box(x - 7, y + 6, 14, 5, 2), Hue.brick, shade: 0, line: 0.7) }
            }
        case "beds":
            wood(box(4, h - 22, w - 8, 20, 2), wd, grain: 2); shape(blob([(8, h - 20), (w / 2, h - 30), (w - 8, h - 20)]), Hue.walnut, shade: 0)
            let mix: [Tone] = [[Hue.rose, Hue.honey, Hue.white], [Hue.white, Hue.lilac, Hue.sky], [Hue.terracotta, Hue.rose, Hue.blush]][style % 3]
            for i in 0..<19 { let x = 16 + CGFloat(i) * 16.5, y = 26 + CGFloat((i * 7) % 5) * 5; line([(x, h - 22), (x, y)], 1.1, Hue.moss); leafAt(x, h - 32, i.isMultiple(of: 2) ? -40 : -140, 14); flower(x, y, 11, mix[i % 3], petals: 6) }
        case "veg":
            for r in 0..<3 { let y = 34 + CGFloat(r) * 24; shape(blob([(8, y + 10), (w / 2, y + 3), (w - 8, y + 10), (w - 14, y + 20), (14, y + 20)]), Hue.walnut, shade: 0.1)
                for c in 0..<6 { let x = 26 + CGFloat(c) * 33; switch r { case 0: shape(oval(x, y + 2, 11, 9.5), Hue.leaf); line([(x - 6, y + 2), (x, y - 4), (x + 6, y + 2)], 0.6, Hue.moss); case 1: for a in [-120, -90, -60] as [CGFloat] { leafAt(x, y + 5, a, 14, Hue.moss) }; shape(oval(x, y + 7, 5.5, 4), Hue.apricot.mixed(Hue.terracotta, 0.4), shade: 0, line: 0.7); default: c.isMultiple(of: 2) ? shape(oval(x, y + 3, 13, 10), Hue.apricot.mixed(Hue.terracotta, 0.3)) : berry(x, y + 5, 6); leafAt(x, y - 4, -60, 11) } } }
        case "gate":
            for x in [10, 30, w - 36, w - 16] as [CGFloat] { wood(blob([(x - 6, h - 3), (x - 6, 42), (x, 32), (x + 6, 42), (x + 6, h - 3)], tension: 0.2), kit.trim, grain: 0) }; for y in [60, 94] as [CGFloat] { wood(box(0, y, 42, 7, 2), kit.trim, grain: 0); wood(box(w - 46, y, 46, 7, 2), kit.trim, grain: 0) }
            for x in [50, w - 58] as [CGFloat] { wood(box(x, 20, 11, h - 23, 2), kit.trim, grain: 0); shape(oval(x + 5.5, 16, 7, 7), kit.paint) }
            for i in 0..<4 { let x = 72 + CGFloat(i) * 14; wood(blob([(x - 5, h - 6), (x - 5, 50 - sin(CGFloat(i) / 3 * .pi) * 10), (x, 40 - sin(CGFloat(i) / 3 * .pi) * 10), (x + 5, 50 - sin(CGFloat(i) / 3 * .pi) * 10), (x + 5, h - 6)], tension: 0.2), kit.paint.light, grain: 0) }; for y in [62, 98] as [CGFloat] { wood(box(64, y, 57, 6, 2), kit.paint, grain: 0) }; dot(114, 82, 3.4, Hue.brass)
            for (x, y) in [(52, 34), (60, 50), (132, 28), (138, 46), (54, 70)] as [(CGFloat, CGFloat)] { leafAt(x, y, 20, 12); rose(x, y, 6, style == 2 ? Hue.rose : Hue.white) }
        case "birdbath":
            shape(blob([(w / 2 - 20, h - 2), (w / 2 - 12, h - 14), (w / 2 + 12, h - 14), (w / 2 + 20, h - 2)], tension: 0.3), Hue.slate.light); shape(blob([(w / 2 - 7, 48), (w / 2 + 7, 48), (w / 2 + 10, h - 12), (w / 2 - 10, h - 12)], tension: 0.4), Hue.slate.light)
            shape(blob([(3, 38), (w - 3, 38), (w - 16, 54), (w / 2, 58), (16, 54)]), [Hue.slate.light, Hue.sage, Hue.blush][style % 3]); shape(oval(w / 2, 38, w / 2 - 3, 8), Hue.sky, shade: 0); bird(24, 28, 1, Hue.terracotta); bird(56, 30, -1, Hue.sea)
        case "swing":
            tube([(118, h - 2), (122, 180), (112, 110), (134, 60)], 30, Hue.bark); tube([(116, 120), (70, 92), (30, 84)], 13, Hue.bark)
            for (x, y, k) in [(60, 60, 1.2), (172, 70, 1.15), (116, 40, 1.35), (112, 84, 0.9)] as [(CGFloat, CGFloat, CGFloat)] { bush(x, y, k, Hue.leaf) {} }; for (x, y) in [(50, 60), (96, 26), (150, 50), (186, 82), (120, 76)] as [(CGFloat, CGFloat)] { if style == 2 { flower(x, y, 9, Hue.blush, petals: 5) } else if style == 0 { berry(x, y, 6) } else { flower(x, y, 8, Hue.white, petals: 5) } }
            let s = [-5, 0, 5][frame % 3] as CGFloat; for x in [42, 72] as [CGFloat] { line([(x, 90), (x + s, h - 46)], 1.1, Hue.sand.deep) }; wood(box(34 + s, h - 48, 46, 8, 2), kit.paint, grain: 0)
        case "gbench":
            for x in [14, w - 22] as [CGFloat] { wood(box(x, 10, 8, h - 12, 2), wd.shade, grain: 0) }; for y in [12, 27, 42] as [CGFloat] { wood(box(8, y, w - 16, 10, 3), kit.paint, grain: 1) }; wood(box(4, 58, w - 8, 11, 3), kit.paint, grain: 1); for x in [2, w - 14] as [CGFloat] { wood(box(x, 42, 12, 6, 2), wd, grain: 0) }; cloth(blob([(18, 36), (44, 33), (48, 58), (20, 60)], tension: 0.6), fab, scale: 0.9)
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
        default: shape(box(4, 4, w - 8, h - 8), Hue.oat)
        }
    }

    func nurseryWall(_ style: Int, _ r: CGRect) {
        let w = r.width, h = r.height
        paint(box(r.minX - 4, r.minY - 4, w + 8, h + 8, 0), [0xF9E4BC, 0xDCE6CE, 0xF8DAD3][style % 3])
        for row in 0..<6 {
            for c in 0..<9 {
                let x = r.minX + CGFloat(c) * 50 + (row.isMultiple(of: 2) ? 18 : 43), y = r.minY + 24 + CGFloat(row) * 40
                switch style % 3 {
                case 0: (row + c).isMultiple(of: 3) ? star(x, y, 7.5, Hue.white, line: 0) : dot(x, y, 2.2, Hue.white)
                case 1:
                    for a in [-50, -130] as [CGFloat] { rotated(a, x, y) { paint(blob([(x, y), (x + 6, y - 4), (x + 13, y), (x + 6, y + 4)], tension: 0.9), Hue.sage) } }
                    dot(x, y - 9, 2, Hue.cream)
                default:
                    if (row + c).isMultiple(of: 2) { for k in 0..<5 { let a = CGFloat(k) * 1.257; dot(x + cos(a) * 5, y + sin(a) * 5, 3.6, Hue.white) }; dot(x, y, 2.6, Hue.honey.light) } else { dot(x, y, 2, Hue.rose.light) }
                }
            }
        }
        let trim: Tone = [0xFDF4DF, 0xFBF6E8, 0xF9E7DD][style % 3]
        for x in stride(from: r.minX, to: r.maxX, by: 25) { wood(box(x, r.maxY - 62, 25, 66, 0), trim, grain: 0, shade: 0) }
        wood(box(r.minX - 4, r.maxY - 68, w + 8, 9, 1), Hue.white, grain: 0)
    }

    func moonShape(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        shape(blob([(x + r * 0.25, y - r), (x - r * 0.6, y - r * 0.8), (x - r, y), (x - r * 0.6, y + r * 0.8), (x + r * 0.25, y + r), (x + r * 0.85, y + r * 0.6), (x + r * 0.1, y + r * 0.45), (x - r * 0.2, y), (x + r * 0.1, y - r * 0.45), (x + r * 0.85, y - r * 0.6)], tension: 0.7), Hue.sunshine, shade: 0.1)
        if r > 20 { line([(x - r * 0.72, y - r * 0.02), (x - r * 0.6, y + r * 0.1), (x - r * 0.46, y)], 0.9); line([(x - r * 0.55, y + r * 0.35), (x - r * 0.38, y + r * 0.42), (x - r * 0.24, y + r * 0.34)], 0.9) }
    }

    func bird(_ x: CGFloat, _ y: CGFloat, _ dir: CGFloat, _ t: Tone) {
        shape(blob([(x - dir * 13, y + 2), (x - dir * 3, y - 7), (x + dir * 6, y - 12), (x + dir * 11, y - 5), (x + dir * 6, y + 5), (x - dir * 3, y + 7)]), t) { paint(oval(x + dir * 4, y + 2, 5, 4), Hue.cream) }
        shape(poly([(x + dir * 10, y - 7), (x + dir * 16, y - 5), (x + dir * 10, y - 3)]), Hue.honey, shade: 0, line: 0.6); dot(x + dir * 6.5, y - 7, 1.3); line([(x - 1, y + 7), (x - 1, y + 11)], 0.6); line([(x + 2, y + 7), (x + 2, y + 11)], 0.6)
    }
}
