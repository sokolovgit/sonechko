import CoreGraphics
import Foundation
import HearthInk

/// How her house looks from the garden path. Every part has a shape and a colour, and over the door there's a plate for its name.
public struct Front: Codable, Hashable, Sendable {
    public enum Part: String, Codable, CodingKeyRepresentable, Sendable, CaseIterable {
        case roof, walls, door, shutters, boxes, lamp

        public var name: String { self == .boxes ? "Flowers" : self == .lamp ? "Lamps" : rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
        /// What it comes in, the free ones first.
        public var shapes: [String] {
            switch self {
            case .roof: ["Tiles", "Shingles", "Thatch", "Slates"]
            case .walls: ["Boards", "Plaster", "Brick", "Painted flowers"]
            case .door: ["Round window", "Panels", "Half door", "Planks and a heart", "Glass panes"]
            case .shutters: ["Slats", "Planks", "Hearts", "Painted"]
            case .boxes: ["Geraniums", "Daisies", "Marigolds", "Lavender", "Strawberries"]
            case .lamp: ["Lantern", "Globe", "Paper star"]
            }
        }
        /// A house can do without these.
        public var isOptional: Bool { self == .shutters || self == .boxes }
    }

    public struct Look: Codable, Hashable, Sendable {
        /// One of the part's shapes, or `none`.
        public var shape: Int
        public var paint: Int
        public static let none = -1

        public init(_ shape: Int, _ paint: Int) {
            self.shape = shape
            self.paint = paint
        }

        init(_ shape: Int, _ paint: String) { self.init(shape, Paint.index(paint)) }
        var tone: Tone { Paint.tone(paint) }
    }

    /// Only what she has changed.
    public var looks: [Part: Look] = [:]
    /// What the plate says: nothing, until she writes on it.
    public private(set) var name = ""

    public init() {}

    private static let first: [Part: Look] = [
        .roof: Look(0, "Terracotta"), .walls: Look(0, "Cream"), .door: Look(0, "Teal"), .shutters: Look(0, "Sage"), .boxes: Look(0, "Caramel"), .lamp: Look(0, "Iron"),
    ]
    public subscript(part: Part) -> Look {
        get { looks[part] ?? Self.first[part]! }
        set { looks[part] = newValue }
    }

    // MARK: The name

    public static let letters = 14
    public mutating func rename(_ text: String) { name = Self.plate(text).trimmingCharacters(in: .whitespaces) }

    /// As much of a text as fits on the plate, in any script. Spaces are free, so "The Lemon House" fits.
    public static func plate(_ text: String) -> String {
        var left = letters, out = ""
        for c in text {
            if c.isWhitespace {
                if !out.isEmpty, out.last != " " { out.append(" ") }
            } else if left > 0 {
                out.append(c)
                left -= 1
            }
        }
        return out
    }
}

// MARK: What can be seen through the windows

/// What can be seen of a room from outside.
public struct Inside: Hashable, Sendable {
    public var wall: Tone
    public var curtains: Cloth?
    public init(wall: Tone = Hue.cream, curtains: Cloth? = Cloth(.plain, 0)) {
        self.wall = wall
        self.curtains = curtains
    }
}

// MARK: Where everything is

/// The layout of the front in home coordinates. The pen draws by it, and a finger finds things by it.
public struct FrontPlan: Sendable {
    public struct Window: Sendable {
        /// The room behind it.
        public let room: Int
        public let glass: CGRect
        /// The canvas of its pane, with space for the lines around the glass.
        public var pane: CGRect { glass.insetBy(dx: -4, dy: -4) }
    }

    public let stage: Int
    public let windows: [Window]
    /// The middle of the doorstep.
    public let door: CGPoint
    /// Half the width of the little roof over the door.
    let porch: CGFloat
    public let lamps: [CGPoint]
    /// One wall, or a tower beside a low one while the second floor isn't finished.
    let walls: [CGRect]

    public static let doorSize = CGSize(width: 108, height: 214)

    public init(stage: Int) {
        func up(_ room: Int, _ x: CGFloat, _ w: CGFloat = 160) -> Window { Window(room: room, glass: CGRect(x: x - w / 2, y: -334, width: w, height: 172)) }
        func down(_ room: Int, _ x: CGFloat) -> Window { Window(room: room, glass: CGRect(x: x - 80, y: 100, width: 160, height: 172)) }
        self.stage = stage
        let wide = stage > 0, x: CGFloat = wide ? 400 : 296
        door = CGPoint(x: x, y: 420)
        porch = wide ? 118 : 100
        lamps = wide ? [CGPoint(x: x - 96, y: 250), CGPoint(x: x + 96, y: 250)] : [CGPoint(x: x + 87, y: 250)]
        let ground = wide ? [down(0, 142), down(1, 658)] : [Window(room: 0, glass: CGRect(x: 38, y: 112, width: 116, height: 156))]
        windows = ground + (stage < 2 ? [] : stage == 2 ? [up(2, 200)] : [up(2, 142), up(3, 400, 100), up(3, 658)])
        let width: CGFloat = wide ? 836 : 436, low = CGRect(x: -18, y: 14, width: width, height: 406)
        walls = stage < 2 ? [low] : stage == 2 ? [CGRect(x: -18, y: -406, width: 436, height: 826), low] : [CGRect(x: -18, y: -406, width: width, height: 826)]
    }

    /// The top of the chimney that smokes.
    public var chimney: CGPoint { CGPoint(x: [313, 723, 323, 723, 723][min(stage, 4)], y: stage < 2 ? -226 : -664) }

    /// The canvas of the wall, with room for the light around it.
    public var frame: CGRect { walls.reduce(CGRect.null) { $0.union($1) }.insetBy(dx: -60, dy: -46) }

    /// The canvas of the yard: the trees and everything on the lawn.
    public var yard: CGRect { stage > 0 ? CGRect(x: -300, y: -320, width: 1400, height: 1640) : CGRect(x: -220, y: -190, width: 860, height: 1510) }

    /// The strips of wall right under a roof, as wide as what they carry.
    public var eaves: [CGRect] { walls.enumerated().map { i, r in i == 0 ? r : CGRect(x: walls[0].maxX, y: r.minY, width: r.maxX - walls[0].maxX, height: r.height) } }
    var outline: CGPath { walls.reduce(CGMutablePath() as CGPath) { $0.union(CGPath(rect: $1, transform: nil)) } }
    private var shutterWidth: CGFloat { stage > 0 ? 40 : 30 }
    public var plate: CGRect { CGRect(x: door.x - porch + 6, y: 150, width: porch * 2 - 12, height: 48) }
    /// The door with its little roof, the lamps and the pots beside it.
    public var entrance: CGRect { CGRect(x: door.x - porch - 10, y: 88, width: porch * 2 + 20, height: 396) }
    public var doorFrame: CGRect { CGRect(x: door.x - Self.doorSize.width / 2, y: door.y - Self.doorSize.height, width: Self.doorSize.width, height: Self.doorSize.height) }

    /// Where somebody stands behind a window that `n` of them share: how far from its left edge, and the size of one unit of their figure.
    /// Alone they stand beside the bar in the middle.
    public static func stand(_ i: Int, of n: Int, in glass: CGRect) -> (x: CGFloat, unit: CGFloat) {
        let isWide = glass.width > 110, places: [CGFloat] = n == 1 ? [isWide ? 0.34 : 0.5] : n == 2 ? [0.27, 0.73] : [0.22, 0.78, 0.5]
        return (glass.width * places[i % places.count], min(glass.height / 134, glass.width / (n == 1 ? 84 : glass.width < 130 ? 152 : 128)))
    }

    /// So much of a grown-up is below the glass, because the floor is. Cats and babies sit on the sill.
    public static let sill: CGFloat = 25
    /// A cat beside a person.
    public static let cat: CGFloat = 0.8
    /// Somebody behind curtains when the lamps are on. No two are the same, so two heads stay two heads.
    public static func shadow(_ i: Int) -> Tone { Tone(0xF9D595).mixed(0x87492B, 0.5 + 0.09 * Double(i % 3)) }

    /// Something that hangs on the wall, with its place.
    public struct Piece: Sendable {
        public let art: FrontArt
        public let part: Front.Part
        public let frame: CGRect
    }

    /// Everything on the wall that she can change by itself.
    public func pieces(_ front: Front, _ season: Season, _ light: Daylight) -> [Piece] {
        var list = [Piece(art: .door(front[.door], light), part: .door, frame: doorFrame.insetBy(dx: -8, dy: -8))]
        for w in windows {
            let g = w.glass, s = shutterWidth
            if front[.shutters].shape != Front.Look.none {
                for left in [true, false] {
                    let frame = CGRect(x: left ? g.minX - 10 - s : g.maxX + 10, y: g.minY - 8, width: s, height: g.height + 16).insetBy(dx: -6, dy: -6)
                    list.append(Piece(art: .shutter(front[.shutters], width: Int(frame.width), height: Int(frame.height), left: left, light), part: .shutters, frame: frame))
                }
            }
            if front[.boxes].shape != Front.Look.none {
                let frame = CGRect(x: g.minX - 18, y: g.maxY - 34, width: g.width + 36, height: 84)
                list.append(Piece(art: .box(front[.boxes], width: Int(frame.width), season, light), part: .boxes, frame: frame))
            }
        }
        for at in lamps { list.append(Piece(art: .lamp(front[.lamp], season, light), part: .lamp, frame: CGRect(x: at.x - 34, y: at.y - 44, width: 68, height: 88))) }
        return list
    }

    /// Where the sun or the moon is, and how big. Always in view, so the hour shows at first sight. In the evening it goes down behind the trees or the roof.
    public func sky(_ light: Daylight) -> (at: CGPoint, scale: CGFloat) {
        let evening = light == .evening
        return switch stage {
        case 0: (evening ? CGPoint(x: 96, y: -158) : CGPoint(x: 8, y: -164), 0.84)
        case 1: (CGPoint(x: 214, y: evening ? -342 : -415), 1.5)
        case 2: (CGPoint(x: 652, y: evening ? -302 : -410), 1.5)
        default: (CGPoint(x: 86, y: evening ? -606 : -630), 1.2)
        }
    }

    /// How the house fills a screen: what's in the middle of it, and how many units one point covers.
    public func view(on screen: CGSize) -> (centre: CGPoint, scale: CGFloat) {
        let wide = stage > 0, top: CGFloat = stage < 2 ? -226 : -664, bottom: CGFloat = stage == 4 ? 880 : 464
        // The game's name goes above the chimney.
        let title: CGFloat = screen.height < 760 ? 96 : 148
        let k = max((wide ? 908 : 508) / screen.width, (bottom - top) / (screen.height * 0.96 - title))
        // Where on the screen the ground ends that has to be seen.
        let low = max([0.8, 0.73, 0.79, 0.79, 0.96][min(stage, 4)] * screen.height, title + (bottom - top) / k)
        return (CGPoint(x: wide ? 400 : 200, y: bottom - (low - screen.height / 2) * k), k)
    }

    /// What's under a finger. Windows belong to their shutters.
    public func part(at p: CGPoint) -> Front.Part? {
        if lamps.contains(where: { CGRect(x: $0.x - 26, y: $0.y - 40, width: 52, height: 84).contains(p) }) { return .lamp }
        if doorFrame.insetBy(dx: -12, dy: -6).contains(p) { return .door }
        for w in windows {
            let g = w.glass
            if CGRect(x: g.minX - 20, y: g.maxY - 12, width: g.width + 40, height: 64).contains(p) { return .boxes }
            if g.insetBy(dx: -12 - shutterWidth, dy: -14).contains(p) { return .shutters }
        }
        if walls.contains(where: { $0.contains(p) }) { return .walls }
        return roofs.contains { $0.contains(p) } ? .roof : nil
    }

    private var roofs: [CGRect] {
        let low = CGRect(x: -48, y: -150, width: stage > 0 ? 896 : 496, height: 168), high = CGRect(x: -48, y: -590, width: stage > 2 ? 896 : 496, height: 190)
        return stage < 2 ? [low] : stage == 2 ? [high, low] : [high]
    }

    /// Where a part is, for the camera.
    public func frame(of part: Front.Part) -> CGRect {
        switch part {
        case .roof, .walls: (roofs + walls).reduce(CGRect.null) { $0.union($1) }
        case .door, .lamp: entrance
        case .shutters, .boxes: windows.prefix(stage > 0 ? 2 : 1).reduce(CGRect.null) { $0.union($1.glass.insetBy(dx: -56, dy: -40)) }
        }
    }
}

// MARK: The pictures

/// What the closed front is put together from. The pieces are separate, so that the door can open and a new colour is there at once.
public enum FrontArt: Hashable, Sendable {
    /// The wall with the porch. Its windows are holes.
    case wall(Front, stage: Int, Season, Daylight)
    case door(Front.Look, Daylight)
    case shutter(Front.Look, width: Int, height: Int, left: Bool, Daylight)
    case box(Front.Look, width: Int, Season, Daylight)
    case lamp(Front.Look, Season, Daylight)
    case plate(String, width: Int, Season, Daylight)
    /// What shows in a window with a glass of this size, or only one side of whoever stands there.
    case pane(width: Int, height: Int, Inside, Daylight, Layer)
    /// Trees behind the house and the path to its door.
    case yard(stage: Int, Season, Daylight)
    /// The sun or the moon.
    case sky(Daylight)
    /// Light that falls out of the open door onto the path.
    case spill
    /// How thick the wall is, seen when it swings open.
    case edge(height: Int)
    /// One part by itself, for choosing.
    case sample(Front.Part, Front.Look)
    case icon(Front)

    public enum Layer: Hashable, Sendable { case whole, room, curtains }

    var canvas: CGSize {
        switch self {
        case let .wall(_, stage, _, _): FrontPlan(stage: stage).frame.size
        case .door: CGSize(width: FrontPlan.doorSize.width + 16, height: FrontPlan.doorSize.height + 16)
        case let .shutter(_, w, h, _, _): CGSize(width: w, height: h)
        case let .box(_, w, _, _): CGSize(width: w, height: 84)
        case .lamp: CGSize(width: 68, height: 88)
        case let .plate(_, w, _, _): CGSize(width: w, height: 48)
        case let .pane(w, h, _, _, _): CGSize(width: w + 8, height: h + 8)
        case let .yard(stage, _, _): FrontPlan(stage: stage).yard.size
        case .sky: CGSize(width: 400, height: 400)
        case .spill: CGSize(width: 200, height: 150)
        case let .edge(h): CGSize(width: 16, height: h)
        case .sample(.door, _): CGSize(width: 70, height: 126)
        case .sample: CGSize(width: 100, height: 126)
        case .icon: CGSize(width: 100, height: 100)
        }
    }

    /// Light has no paper grain.
    var isFlat: Bool { switch self { case .sky, .spill: true; default: false } }
}
