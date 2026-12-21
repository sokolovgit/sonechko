import CoreGraphics
import Foundation
import HearthInk

/// Every colour she can use, in eight families from pale to deep. All are a little dusty, so any two go together.
public enum Paint {
    public static let columns = 8
    public static let all: [(name: String, tone: Tone)] = [
        ("Milk", 0xFFF8EA), ("Cream", 0xF5DFBB), ("Butter", 0xFBE7B0), ("Peach", 0xF9D9C0), ("Blush", 0xF6D5C8), ("Mist", 0xDFD6DF), ("Morning", 0xCFE3E6), ("Linden", 0xE2E6C6),
        ("Pebble", 0xDCD3C5), ("Sand", 0xDCC29A), ("Honey", 0xEFC272), ("Apricot", 0xF1AE82), ("Rose", 0xECAFA5), ("Lilac", 0xC0AACB), ("Sky", 0xA9C9D2), ("Sage", 0xB0C397),
        ("Stone", 0xA39C96), ("Caramel", 0xB98A5C), ("Mustard", 0xD9A545), ("Terracotta", 0xDC8466), ("Raspberry", 0xC8717A), ("Plum", 0x9E7388), ("Teal", 0x7DB0AB), ("Moss", 0x7F9A66),
        ("Iron", 0x6B6670), ("Cocoa", 0x7B5647), ("Amber", 0xA8762F), ("Brick", 0xA9513F), ("Cherry", 0x93465A), ("Aubergine", 0x6A5070), ("Sea", 0x4F7886), ("Forest", 0x4F6E4C),
    ]
    public static func tone(_ i: Int) -> Tone { i >= arrived ? brought[min(i - arrived, brought.count - 1)] : all[min(max(i, 0), all.count - 1)].tone }
    static func index(_ name: String) -> Int { all.firstIndex { $0.name == name }! }

    /// From here on come the colours people arrive in. They aren't in the box, but nothing may change its colour on the way into the wardrobe.
    static let arrived = 100
    private static let brought = PersonLook.cloths + PersonLook.trousers
    static func top(_ look: PersonLook) -> Int { arrived + look.color % PersonLook.cloths.count }
    static func legs(_ look: PersonLook) -> Int { arrived + PersonLook.cloths.count + look.color % PersonLook.trousers.count }
}

/// Woods match everywhere, because there's only one set of them.
public enum Timber {
    public static let all: [(name: String, tone: Tone)] = [
        ("Birch", 0xEADFC6), ("Pine", 0xE6C594), ("Honey oak", 0xD0A273), ("Cherry", 0xB9795A), ("Walnut", 0x9C6F55), ("Smoked oak", 0x6A4F40),
    ]
    /// After the woods come all the paints, for painted wood.
    public static func tone(_ i: Int) -> Tone { all.indices.contains(i) ? all[i].tone : Paint.tone(i - all.count) }
    public static func painted(_ paint: Int) -> Int { all.count + paint }
}

/// A pattern in two colours. The same cloth can cover a cushion, a wall or a person.
public struct Cloth: Codable, Hashable, Sendable {
    public enum Pattern: String, Codable, Sendable, CaseIterable {
        case plain, stripes, flowers, gingham, dots
        case patchwork, herringbone, stars, scallops, lattice, leaves, knit, blocks, keys, lined, roses, confetti, berries, paws

        public var name: String {
            switch self {
            case .flowers: "Small flowers"
            case .knit: "Knitting"
            case .blocks: "Building blocks"
            case .lined: "Writing paper"
            case .roses: "Big roses"
            case .lattice: "Pie lattice"
            default: rawValue.prefix(1).uppercased() + rawValue.dropFirst()
            }
        }
        /// Hers from the first minute. The others come from the board.
        public static let free: [Pattern] = [.plain, .stripes, .flowers, .gingham, .dots]
    }

    public var pattern: Pattern, base: Int, accent: Int
    /// 0 is small, 1 as usual, 2 large.
    public var size: Int

    public init(_ pattern: Pattern, _ base: Int, _ accent: Int = 0, size: Int = 1) {
        self.pattern = pattern
        self.base = base
        self.accent = accent
        self.size = size
    }

    init(_ pattern: Pattern, _ base: String, _ accent: String = "Milk", size: Int = 1) { self.init(pattern, Paint.index(base), Paint.index(accent), size: size) }

    public var fabric: Fabric { Fabric(name: "", base: Paint.tone(base), accent: Paint.tone(accent), pattern: pattern, size: [0.68, 1, 1.6][min(max(size, 0), 2)]) }

    /// Ready-made ones, for anybody who'd rather choose than mix.
    public static let readyMade: [Cloth] = [
        Cloth(.dots, "Honey"), Cloth(.stripes, "Sage"), Cloth(.flowers, "Rose"), Cloth(.gingham, "Sky"), Cloth(.plain, "Teal"), Cloth(.flowers, "Milk", "Terracotta"),
        Cloth(.stripes, "Milk", "Sky"), Cloth(.gingham, "Terracotta"), Cloth(.dots, "Plum", "Blush"), Cloth(.plain, "Cream"), Cloth(.flowers, "Sea", "Butter"), Cloth(.stripes, "Mustard", "Milk"),
    ]
}

/// How a piece of furniture looks: its shape, and what it's made of.
public struct Finish: Codable, Hashable, Sendable {
    public var shape: Int
    public var wood: Int, paint: Int
    public var cloth: Cloth

    public init(shape: Int = 0, wood: Int, paint: Int, cloth: Cloth) {
        self.shape = shape
        self.wood = wood
        self.paint = paint
        self.cloth = cloth
    }

    /// Three matching sets to start from, so a room can be a set or a happy mix.
    static let sets = [
        Finish(wood: 2, paint: Paint.index("Teal"), cloth: Cloth(.dots, "Honey")),
        Finish(wood: 0, paint: Paint.index("Sage"), cloth: Cloth(.stripes, "Sage")),
        Finish(wood: 4, paint: Paint.index("Rose"), cloth: Cloth(.flowers, "Rose")),
    ]

    /// Wood, paint, cloth and its light side, ready for the pen.
    struct Dress {
        let wood: Tone, paint: Tone, trim: Tone, fabric: Fabric
    }
    var dress: Dress { Dress(wood: Timber.tone(wood), paint: Paint.tone(paint), trim: Paint.tone(cloth.accent), fabric: cloth.fabric) }
}

public enum Material: Sendable, CaseIterable { case wood, paint, cloth }

extension Furnishing {
    /// What can be changed about it. The panel shows only these.
    public var materials: [Material] {
        switch project {
        case "pictures", "jar", "shelf", "gramophone", "dresser", "hearth", "gate": [.wood, .paint]
        case "stove", "sink", "cooker", "pendant", "telescope", "birdbath", "swing": [.paint]
        case "rug", "curtains", "windowseat", "attbed", "lanterns", "gbench", "wallpaper", "feast": [.paint, .cloth]
        case "herbs", "larder": [.wood]
        case "wingchair", "catbed", "playmat", "nightlight": [.cloth]
        case "table", "ktable", "changing", "cot", "desk", "horse", "beds", "veg": [.wood, .paint, .cloth]
        default: [.wood, .cloth]
        }
    }

    /// The same for one of its shapes. Some first shapes keep a few colours of their own.
    public func materials(in shape: Int) -> [Material] {
        switch (project, shape) {
        case ("nightlight", 0), ("pendant", 1): []
        case ("clock", 0): [.wood]
        case ("bookcase", 0), ("armchair", 0): [.cloth]
        case ("gate", 0), ("veg", 0): [.paint]
        default: materials
        }
    }

    /// How many drawings there are to choose from. Each room's file counts its own.
    public var shapes: Int { Self.drawings[project] ?? 1 }
    private static let drawings = [drawingsOne, drawingsTwo, drawingsThree, drawingsFour, drawingsFive].reduce(into: [:]) { $0.merge($1) { a, _ in a } }

    /// The three it's offered in when it's new.
    public var offers: [Finish] {
        let paints: [String]? = switch project {
        case "rug": ["Terracotta", "Moss", "Plum"]
        case "stove": ["Iron", "Moss", "Brick"]
        case "cooker": ["Cream", "Moss", "Terracotta"]
        case "pendant": ["Terracotta", "Sand", "Teal"]
        case "hearth": ["Terracotta", "Cream", "Brick"]
        case "attbed": ["Iron", "Milk", "Mustard"]
        case "gramophone", "telescope": ["Mustard", "Sage", "Rose"]
        case "birdbath": ["Pebble", "Sage", "Blush"]
        case "lanterns": ["Terracotta", "Sage", "Lilac"]
        case "beds": ["Rose", "Lilac", "Terracotta"]
        case "horse": ["Terracotta", "Sage", "Rose"]
        case "veg": ["Apricot", "Terracotta", "Mustard"]
        case "feast": ["Teal", "Apricot", "Sky"]
        case "wallpaper": ["Milk", "Milk", "Milk"]
        default: nil
        }
        let papers = [Cloth(.stars, "Butter"), Cloth(.leaves, "Linden", "Sage"), Cloth(.flowers, "Blush")]
        return Finish.sets.enumerated().map { i, set in
            var f = set
            f.shape = i % shapes
            if let paints { f.paint = Paint.index(paints[i]) }
            if project == "wallpaper" { f.cloth = papers[i] }
            // These two keep the colours they had before they could be painted.
            if project == "horse", i == 0 { (f.wood, f.cloth) = (4, Cloth(.gingham, "Sky")) }
            if project == "feast", i == 0 { f.cloth = Cloth(.dots, "Rose") }
            return f
        }
    }
}

// MARK: Walls and floors

public struct Wall: Codable, Hashable, Sendable {
    /// Two papers that are pictures of their own.
    public enum Mural: String, Codable, Sendable, CaseIterable {
        case meadow, night
        public var name: String { self == .meadow ? "Meadow" : "Night sky" }
    }
    public var paper: Cloth
    public var mural: Mural?
    /// Painted boards along the lower part of the wall.
    public var panel: Int?

    public init(_ paper: Cloth, mural: Mural? = nil, panel: Int? = nil) {
        self.paper = paper
        self.mural = mural
        self.panel = panel
    }

    /// The nursery's wallpaper is chosen like a piece of furniture.
    public init(_ finish: Finish) { self.init(finish.cloth, panel: finish.paint) }

    public static func first(in room: Int) -> Wall { Wall(Cloth(.plain, ["Cream", "Linden", "Blush", "Mist"][room % 4])) }
}

public struct Floor: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case boards, herringbone, tiles, bricks
        public var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
    }
    public var kind: Kind
    /// A wood, or a paint after the woods.
    public var tone: Int
    /// Every other tile, or the joints.
    public var second: Int

    public init(_ kind: Kind, _ tone: Int, _ second: Int = 0) {
        self.kind = kind
        self.tone = tone
        self.second = second
    }

    public static let first = Floor(.boards, 2)
}

// MARK: Patterns

extension Pen {
    /// A pattern over whatever colour is already there.
    func weave(_ b: CGRect, _ f: Fabric, scale: CGFloat) {
        let s = scale * f.size, a = f.accent, was = wander
        wander = 0.3
        defer { wander = was }
        /// Rows of spots, every other one shifted by half a step.
        func spots(_ dx: CGFloat, _ dy: CGFloat, _ draw: (CGFloat, CGFloat, Int) -> Void) {
            var row = 0
            for y in stride(from: b.minY + dy * 0.5 * s, to: b.maxY + dy * 0.5 * s, by: dy * s) {
                var col = row
                for x in stride(from: b.minX + (row.isMultiple(of: 2) ? 0.35 : 0.85) * dx * s, to: b.maxX + dx * 0.5 * s, by: dx * s) {
                    draw(x, y, col)
                    col += 1
                }
                row += 1
            }
        }
        switch f.pattern {
        case .plain: break
        case .stripes:
            for x in stride(from: b.minX + 3 * s, to: b.maxX, by: 9 * s) { paint(box(x, b.minY - 2, 3.4 * s, b.height + 4, 0), a.alpha(0.75)) }
        case .gingham:
            for x in stride(from: b.minX, to: b.maxX, by: 10 * s) { paint(box(x, b.minY - 2, 5 * s, b.height + 4, 0), a.alpha(0.42)) }
            for y in stride(from: b.minY, to: b.maxY, by: 10 * s) { paint(box(b.minX - 2, y, b.width + 4, 5 * s, 0), a.alpha(0.42)) }
        case .dots:
            spots(10, 8) { x, y, _ in dot(x, y, 1.5 * s, a.alpha(0.85)) }
        case .flowers:
            spots(14, 10) { x, y, _ in
                for k in 0..<5 {
                    let t = CGFloat(k) * 2 * .pi / 5 - 0.3
                    dot(x + cos(t) * 2.1 * s, y + sin(t) * 2.1 * s, 1.55 * s, a)
                }
                dot(x, y, 1.2 * s, f.base.deep.mixed(Hue.honey, 0.75))
            }
        case .patchwork:
            let d = 11 * s, mix = [f.base, a, f.base.mixed(a, 0.5), f.base.shade]
            for (r, y) in stride(from: b.minY, to: b.maxY, by: d).enumerated() {
                for (c, x) in stride(from: b.minX, to: b.maxX, by: d).enumerated() {
                    paint(box(x, y, d, d, 0), mix[(r * 3 + c * 5 + (r * c) % 3) % 4])
                    if (r + c).isMultiple(of: 3) { dot(x + d / 2, y + d / 2, 1.5 * s, mix[(r * 3 + c * 5 + (r * c) % 3 + 1) % 4]) }
                    line([(x, y), (x + d, y)], 0.35, f.base.deep.alpha(0.5))
                    line([(x, y), (x, y + d)], 0.35, f.base.deep.alpha(0.5))
                }
            }
        case .herringbone:
            let d = 7 * s
            for (c, x) in stride(from: b.minX, to: b.maxX + d, by: d).enumerated() {
                for y in stride(from: b.minY - d, to: b.maxY + d, by: 4.2 * s) {
                    line([(x, y + (c.isMultiple(of: 2) ? 0 : d * 0.7)), (x + d, y + (c.isMultiple(of: 2) ? d * 0.7 : 0))], 1.1 * s, a.alpha(0.8), smooth: false)
                }
            }
        case .stars:
            spots(15, 11) { x, y, i in
                i.isMultiple(of: 3) ? dot(x, y, 1.1 * s, a.alpha(0.9)) : paint(poly((0..<10).map { k in
                    let t = CGFloat(k) * .pi / 5 - .pi / 2, r = (k.isMultiple(of: 2) ? 3.6 : 1.6) * s
                    return (x + cos(t) * r, y + sin(t) * r)
                }), a)
            }
        case .scallops:
            for (r, y) in stride(from: b.minY, to: b.maxY + 7 * s, by: 5.6 * s).enumerated() {
                for x in stride(from: b.minX - (r.isMultiple(of: 2) ? 0 : 5.5 * s), to: b.maxX + 6 * s, by: 11 * s) {
                    line((0...6).map { k in let t = CGFloat(k) / 6 * .pi; return (x + 5.5 * s - cos(t) * 5.2 * s, y + sin(t) * 5.2 * s) }, 0.9 * s, a.alpha(0.9))
                    line((1...5).map { k in let t = CGFloat(k) / 6 * .pi; return (x + 5.5 * s - cos(t) * 2.4 * s, y + sin(t) * 2.4 * s) }, 0.6 * s, a.alpha(0.55))
                }
            }
        case .lattice:
            let d = 10 * s, run = b.width + b.height
            for k in stride(from: -b.height, to: run, by: d) {
                line([(b.minX + k, b.minY), (b.minX + k + b.height, b.maxY)], 1.5 * s, a.alpha(0.75), smooth: false)
                line([(b.minX + k + b.height, b.minY), (b.minX + k, b.maxY)], 1.5 * s, a.alpha(0.75), smooth: false)
            }
        case .leaves:
            spots(14, 11) { x, y, i in
                rotated(i.isMultiple(of: 2) ? 24 : -24, x, y) {
                    line([(x, y + 5 * s), (x, y - 4 * s)], 0.5 * s, a)
                    for k in [-1, 1] as [CGFloat] { paint(blob([(x, y + 2 * s), (x + k * 2.6 * s, y - 0.6 * s), (x + k * 4.6 * s, y - 1.4 * s), (x + k * 2.4 * s, y + 2.4 * s)], tension: 0.8), a) }
                    paint(oval(x, y - 4.6 * s, 1.2 * s, 2 * s), a)
                }
            }
        case .knit:
            for (c, x) in stride(from: b.minX, to: b.maxX + 5 * s, by: 5.6 * s).enumerated() {
                for (r, y) in stride(from: b.minY - 4 * s, to: b.maxY + 4 * s, by: 4.4 * s).enumerated() {
                    let t = (r % 6 == 2 && c.isMultiple(of: 2)) || (r % 6 == 3 && !c.isMultiple(of: 2)) ? a : f.base.shade.alpha(0.55)
                    for k in [-1, 1] as [CGFloat] { paint(blob([(x, y + 4 * s), (x + k * 0.4 * s, y + 1.6 * s), (x + k * 2.3 * s, y), (x + k * 2.2 * s, y + 2 * s)], tension: 0.7), t) }
                }
            }
        case .blocks:
            spots(15, 12) { x, y, i in
                rotated([-8, 6, 0, 11][i % 4], x, y) {
                    outline(box(x - 3.7 * s, y - 3.7 * s, 7.4 * s, 7.4 * s, 1.2 * s), 0.8 * s, a)
                    switch i % 3 {
                    case 0: dot(x, y, 1.6 * s, a)
                    case 1: paint(poly([(x, y - 2 * s), (x + 2 * s, y + 1.7 * s), (x - 2 * s, y + 1.7 * s)]), a)
                    default: paint(box(x - 1.5 * s, y - 1.5 * s, 3 * s, 3 * s, 0.4), a)
                    }
                }
            }
        case .keys:
            spots(17, 10) { x, y, i in
                rotated(i.isMultiple(of: 2) ? 32 : -32, x, y) {
                    outline(oval(x - 3.6 * s, y, 2.2 * s, 2 * s), 0.9 * s, a)
                    line([(x - 1.4 * s, y), (x + 5 * s, y)], 0.9 * s, a, smooth: false)
                    for k in [2.6, 4.6] as [CGFloat] { line([(x + k * s, y), (x + k * s, y + 2.1 * s)], 0.9 * s, a, smooth: false) }
                }
            }
        case .lined:
            for y in stride(from: b.minY + 4 * s, to: b.maxY, by: 6 * s) { line([(b.minX - 2, y), (b.maxX + 2, y)], 0.6 * s, a.alpha(0.9), smooth: false) }
            for x in stride(from: b.minX + 9 * s, to: b.maxX, by: 52 * s) { line([(x, b.minY - 2), (x, b.maxY + 2)], 0.8 * s, Hue.terracotta.alpha(0.75), smooth: false) }
        case .roses:
            spots(26, 19) { x, y, i in
                for k in [-1, 1] as [CGFloat] { paint(blob([(x + k * 4 * s, y + 3 * s), (x + k * 9 * s, y + 1 * s), (x + k * 10.5 * s, y + 5 * s), (x + k * 6 * s, y + 6 * s)], tension: 0.8), Hue.moss.mixed(f.base, 0.25)) }
                for k in 0..<5 { let t = CGFloat(k) * 2 * .pi / 5 + CGFloat(i); paint(oval(x + cos(t) * 3.2 * s, y + sin(t) * 3 * s, 3.7 * s, 3.5 * s), a) }
                line([(x + 2.4 * s, y - 0.6 * s), (x, y - 2.4 * s), (x - 2.3 * s, y), (x, y + 1.9 * s), (x + 1.2 * s, y + 0.2 * s), (x, y - 0.5 * s)], 0.6 * s, a.shade)
            }
        case .confetti:
            let mix = [a, Hue.sunshine, Hue.teal, Hue.terracotta, a]
            spots(9, 7) { x, y, i in
                let k = abs(i * 7 + Int(y)) % 5
                i.isMultiple(of: 3) ? dot(x, y, 1.2 * s, mix[k]) : rotated(CGFloat(k * 40 + i * 25), x, y) { paint(box(x - 2 * s, y - 0.8 * s, 4 * s, 1.7 * s, 0.4), mix[k]) }
            }
        case .berries:
            spots(16, 12) { x, y, i in
                line([(x - 2.4 * s, y + 1.6 * s), (x, y - 3.6 * s), (x + 2.6 * s, y + 1 * s)], 0.5 * s, Hue.moss)
                paint(blob([(x, y - 3.6 * s), (x + 3 * s, y - 5.6 * s), (x + 5 * s, y - 4 * s), (x + 2.4 * s, y - 2.8 * s)], tension: 0.8), Hue.moss)
                for k in [-1, 1] as [CGFloat] { dot(x + k * 2.6 * s, y + 2.4 * s, 2.2 * s, a); dot(x + k * 2.6 * s - 0.7 * s, y + 1.7 * s, 0.6 * s, Hue.white.alpha(0.8)) }
            }
        case .paws:
            spots(16, 13) { x, y, i in
                rotated(i.isMultiple(of: 2) ? 18 : -18, x, y) {
                    paint(blob([(x, y - 0.6 * s), (x + 2.6 * s, y + 1.4 * s), (x + 2.2 * s, y + 3.4 * s), (x, y + 2.8 * s), (x - 2.2 * s, y + 3.4 * s), (x - 2.6 * s, y + 1.4 * s)], tension: 0.8), a)
                    for (dx, dy) in [(-3.2, -1), (-1.2, -2.9), (1.2, -2.9), (3.2, -1)] as [(CGFloat, CGFloat)] { paint(oval(x + dx * s, y + dy * s, 0.95 * s, 1.3 * s), a) }
                }
            }
        }
    }
}
