import CoreGraphics
import Foundation
import HearthInk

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
    /// Every bit of `bare` leaves out what's usually standing on that perch, because something of hers is there.
    func furniture(_ id: String, _ finish: Finish, frame: Int = 0, bare: Int = 0) {
        guard let f = Furnishing.byProject[id.replacingOccurrences(of: "+", with: "")] else { return }
        let dress = finish.dress
        switch f.room {
        case 0: furnitureOne(id, f, finish, dress, frame: frame, bare: bare)
        case 1: furnitureTwo(id, f, finish, dress, frame: frame, bare: bare)
        case 2: furnitureThree(id, f, finish, dress, frame: frame, bare: bare)
        case 3: furnitureFour(id, f, finish, dress, frame: frame, bare: bare)
        default: furnitureFive(id, f, finish, dress, frame: frame, bare: bare)
        }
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
