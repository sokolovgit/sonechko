import CoreGraphics
import Foundation
import HearthInk

/// How a find looks on its way from the earth to a shelf.
public enum FindLook: Hashable, Sendable {
    /// Still stuck in the floor of the pit, and then lifted out.
    case buried, dirty
    /// Rubbed clean. A broken one shows its cracks.
    case clean
    /// One of the three pieces of a broken one, on the canvas of the whole.
    case shard(Int)
    /// Held together by a line in one of her paints, or in gold.
    case mended(Int?)
}

/// The things of an old kitchen: how big they are, how they break and how they stand on a shelf.
public struct Relic: Sendable {
    typealias Points = [(CGFloat, CGFloat)]
    /// In cells of 100.
    public let columns: Int, rows: Int
    /// Three lines that meet in the first point of each. The pieces lie between them.
    let cracks: [Points]
    /// Where earth still sticks to the edge.
    let mud: [(CGFloat, CGFloat, CGFloat)]
    /// On a square canvas: how long its longer side is, how far it's turned, and where its feet are.
    let pose: (size: CGFloat, turn: CGFloat, feet: CGFloat)

    init(_ columns: Int, _ rows: Int, cracks: [Points] = [], mud: [(CGFloat, CGFloat, CGFloat)], pose: (CGFloat, CGFloat, CGFloat)) {
        self.columns = columns
        self.rows = rows
        self.cracks = cracks
        self.mud = mud
        self.pose = pose
    }

    public var size: CGSize { CGSize(width: columns * 100, height: rows * 100) }
    public var isBroken: Bool { !cracks.isEmpty }
    /// Where the cracks meet, from 0 to 1 across the canvas.
    public var heart: CGPoint { cracks.first.map { CGPoint(x: $0[0].0 / size.width, y: $0[0].1 / size.height) } ?? CGPoint(x: 0.5, y: 0.5) }

    /// Which way a piece drifts when they come apart, as a direction of length 1.
    public func drift(_ shard: Int) -> CGVector {
        guard isBroken else { return .zero }
        let j = cracks[0][0], a = cracks[shard].last!, b = cracks[(shard + 1) % 3].last!
        var from = atan2(a.1 - j.1, a.0 - j.0), to = atan2(b.1 - j.1, b.0 - j.0)
        if to < from { to += 2 * .pi }
        if to - from > 2 * .pi { from += 2 * .pi }
        return CGVector(dx: cos((from + to) / 2), dy: sin((from + to) / 2))
    }

    /// The part of the canvas that belongs to a piece: along one crack, around the outside and back along the next.
    func region(_ shard: Int) -> Points {
        let a = cracks[shard], b = cracks[(shard + 1) % 3], j = a[0]
        var from = atan2(a.last!.1 - j.1, a.last!.0 - j.0), to = atan2(b.last!.1 - j.1, b.last!.0 - j.0)
        if to < from { to += 2 * .pi }
        if to - from > 2 * .pi { from += 2 * .pi }
        let around = (0...12).map { i -> (CGFloat, CGFloat) in let t = from + (to - from) * CGFloat(i) / 12; return (j.0 + cos(t) * 600, j.1 + sin(t) * 600) }
        return a + around + b.reversed()
    }

    /// Finds 1 to 12.
    public static let all: [Relic] = {
        var list: [Relic] = []
        func add(_ columns: Int, _ rows: Int, _ cracks: [Points] = [], mud: [(CGFloat, CGFloat, CGFloat)], _ size: CGFloat, turn: CGFloat = 0, feet: CGFloat = 93) {
            list.append(Relic(columns, rows, cracks: cracks, mud: mud, pose: (size, turn, feet)))
        }
        add(2, 1, mud: [(58, 84, 10), (140, 78, 12), (172, 34, 9), (34, 60, 8)], 96)
        add(3, 1, mud: [(22, 70, 10), (92, 60, 11), (180, 54, 8), (262, 38, 9)], 88, turn: -82, feet: 90)
        add(2, 2, honeyCracks, mud: [(40, 170, 15), (160, 168, 13), (34, 92, 10), (150, 46, 10)], 80, feet: 94)
        add(2, 1, mud: [(62, 82, 10), (112, 82, 11), (178, 34, 8), (40, 22, 8)], 94)
        add(3, 2, bowlCracks, mud: [(64, 150, 16), (226, 152, 15), (34, 70, 11), (268, 62, 12)], 100)
        add(3, 1, mud: [(40, 78, 11), (116, 88, 10), (262, 74, 12), (200, 36, 8)], 96, feet: 92)
        add(2, 1, mud: [(58, 60, 10), (132, 74, 10), (100, 86, 8)], 92)
        add(2, 2, ringCracks, mud: [(46, 168, 13), (152, 172, 13), (38, 92, 9), (124, 22, 8)], 84, feet: 94)
        add(3, 1, mud: [(38, 60, 11), (150, 62, 10), (246, 32, 8), (104, 92, 8)], 99)
        add(2, 3, jugCracks, mud: [(56, 262, 16), (148, 256, 14), (40, 150, 11), (172, 96, 10), (80, 36, 9)], 93, feet: 95)
        add(2, 2, mud: [(52, 150, 14), (148, 152, 13), (26, 80, 9), (170, 76, 10)], 86, feet: 94)
        add(2, 1, mud: [(40, 80, 10), (158, 82, 11), (100, 62, 8), (84, 18, 7)], 96)
        return list
    }()

    // The cracks of one thing run clockwise, starting at the top.
    private static let honeyCracks: [Points] = [
        [(98, 116), (112, 94), (102, 72), (120, 50), (110, 30), (116, -10)], [(98, 116), (116, 132), (108, 152), (130, 168), (140, 210)], [(98, 116), (74, 122), (58, 108), (36, 118), (-10, 106)],
    ]
    private static let bowlCracks: [Points] = [
        [(160, 108), (148, 88), (164, 70), (150, 48), (160, 28), (152, -10)], [(160, 108), (188, 116), (206, 100), (236, 110), (262, 94), (310, 104)], [(160, 108), (132, 118), (112, 140), (88, 142), (70, 170), (58, 210)],
    ]
    private static let ringCracks: [Points] = [
        [(100, 116), (128, 122), (144, 110), (160, 122), (210, 116)], [(100, 116), (94, 144), (104, 158), (92, 174), (98, 210)], [(100, 116), (76, 94), (66, 80), (50, 74), (20, 40)],
    ]
    private static let jugCracks: [Points] = [
        [(104, 172), (94, 146), (108, 118), (94, 92), (106, 62), (98, -10)], [(104, 172), (124, 194), (118, 222), (140, 244), (138, 310)], [(104, 172), (80, 184), (62, 172), (44, 194), (-10, 186)],
    ]

    /// Tins 1 to 7. They're new and never break.
    public static let tins: [Relic] = ([(2, 1), (2, 2), (3, 1), (2, 1), (2, 2), (3, 1), (2, 1)] as [(Int, Int)]).map { columns, rows in
        let w = CGFloat(columns), h = CGFloat(rows)
        return Relic(columns, rows, mud: [(w * 22, h * 78, 11), (w * 74, h * 74, 12), (w * 86, h * 34, 9)], pose: (90, 0, 93))
    }

    /// By the id of the item, `find.3` or `tin.2`.
    public static subscript(id: String) -> Relic? {
        let parts = id.split(separator: "."), list = parts.first == "find" ? all : parts.first == "tin" ? tins : []
        guard parts.count == 2, let i = Int(parts[1]), list.indices.contains(i - 1) else { return nil }
        return list[i - 1]
    }
}

extension Pen {
    // MARK: From the earth to the shelf

    func find(_ id: String, _ look: FindLook, small: Bool = false) {
        guard let relic = Relic[id] else { return }
        let size = relic.size, thing = { self.relic(id) }
        switch look {
        case .buried:
            // It lies in a hollow of its own shape.
            stencil(Tone(0x7A5A40, 0.55)) { self.moved(-size.width * 0.03, -size.height * 0.015, scale: 1.06) { thing() } }
            caked(relic, thick: 0.45, thing)
        case .dirty: caked(relic, thick: 0.92, thing)
        case .clean:
            layer {
                thing()
                c.setBlendMode(.sourceAtop)
                for crack in relic.cracks { line(crack, 1, Hue.ink.deep, smooth: false) }
            }
        case let .shard(i):
            guard relic.isBroken else { return thing() }
            let region = poly(relic.region(i))
            layer {
                clipped(region, thing)
                c.setBlendMode(.sourceAtop)
                clipped(region) { outline(region, 3.2, Tone(0xF4E3C4)) }
                clipped(region) { outline(region, 1.2) }
            }
        case let .mended(paint):
            layer {
                thing()
                c.setBlendMode(.sourceAtop)
                for crack in relic.cracks { seam(crack, paint.map(Paint.tone) ?? Hue.gold, small ? 11 : 7) }
            }
        }
    }

    /// On a shelf, seen from the front, on a square canvas.
    func keepsake(_ id: String, _ look: FindLook) {
        guard let relic = Relic[id] else { return }
        let (size, turn, feet) = relic.pose, long = max(relic.size.width, relic.size.height), k = size / long
        if id == "find.2" { stand() }
        c.saveGState()
        c.translateBy(x: 50, y: feet - (turn == 0 ? relic.size.height : long) * k / 2)
        c.rotate(by: turn * .pi / 180)
        moved(-relic.size.width * k / 2, -relic.size.height * k / 2, scale: k) { find(id, look, small: true) }
        c.restoreGState()
        if id == "find.2" { stand(front: true) }
    }

    private func layer(_ draw: () -> Void) {
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        draw()
        c.setBlendMode(.normal)
        c.endTransparencyLayer()
    }

    /// The outline of something, filled with one colour.
    private func stencil(_ tone: Tone, _ draw: () -> Void) {
        c.saveGState()
        c.setAlpha(tone.a)
        layer {
            draw()
            c.setBlendMode(.sourceAtop)
            c.setFillColor(tone.alpha(1).cg)
            c.fill(CGRect(x: -100, y: -100, width: 700, height: 700))
        }
        c.restoreGState()
    }

    /// Earth that has had a very long time to settle in. `thick` is how much of the thing it hides.
    private func caked(_ relic: Relic, thick: CGFloat, _ thing: () -> Void) {
        let w = relic.size.width, h = relic.size.height, tones = [Ground.tone(2).mixed(Ground.tone(3), 0.15), Ground.tone(2).mixed(Ground.tone(3), 0.75), Ground.tone(2).mixed(Ground.tone(3), 0.45)]
        func r(_ k: Int, _ low: CGFloat, _ high: CGFloat) -> CGFloat { low + (high - low) * chance(relic.columns * 10 + relic.rows, k) }
        layer {
            thing()
            c.setBlendMode(.sourceAtop)
            paint(box(-20, -20, w + 40, h + 40, 0), Ground.tone(2).alpha(0.3 + Double(thick) * 0.45))
            let columns = relic.columns * 5, rows = relic.rows * 4
            for i in 0..<(columns * rows) where r(i + 500, 0, 1) < thick {
                let x = (CGFloat(i % columns) + r(i, 0.1, 0.9)) * w / CGFloat(columns), y = (CGFloat(i / columns) + r(i + 100, 0.1, 0.9)) * h / CGFloat(rows), k = r(i + 200, 11, 19)
                let edge = (0..<9).map { j -> (CGFloat, CGFloat) in let a = CGFloat(j) / 9 * 2 * .pi, d = k * r(i * 9 + j + 900, 0.72, 1.2); return (x + cos(a) * d * 1.25, y + sin(a) * d * 0.9) }
                paint(blob(edge, tension: 0.8), tones[i % 3])
            }
            for i in 0..<(columns * rows) { dot(r(i + 300, 0, w), r(i + 400, 0, h), r(i + 600, 0.8, 2.2), i.isMultiple(of: 2) ? Ground.tone(4) : Ground.tone(1)) }
            for i in 0..<(columns + rows) where thick > 0.6 { let x = r(i + 700, 0, w), y = r(i + 800, 0, h); line([(x, y), (x + 7, y + 3), (x + 12, y - 2), (x + 20, y + 2)], 0.6, Ground.tone(4).alpha(0.7)) }
            // Its own lines show through, or it would only be a flat brown shape.
            c.setBlendMode(.multiply)
            c.setAlpha(0.42)
            c.beginTransparencyLayer(auxiliaryInfo: nil)
            c.setBlendMode(.normal)
            thing()
            c.endTransparencyLayer()
            c.setAlpha(1)
        }
        for (i, (x, y, d)) in relic.mud.enumerated() {
            shape(blob([(x - d, y + d * 0.2), (x - d * 0.5, y - d * 0.8), (x + d * 0.5, y - d * 0.7), (x + d, y + d * 0.1), (x + d * 0.4, y + d * 0.8), (x - d * 0.6, y + d * 0.8)], tension: 0.7), tones[i % 2], shade: 0.2, line: 0.6)
            dot(x - d * 0.2, y - d * 0.2, 1.4, Ground.tone(1))
        }
    }

    /// A line of lacquer with a darker edge, so that it shows on any pot.
    private func seam(_ crack: Relic.Points, _ tone: Tone, _ width: CGFloat) {
        line(crack, width * 1.6 / weight, tone.mixed(Hue.ink, 0.62), smooth: false)
        line(crack, width / weight, tone, smooth: false)
        for p in [crack[0], crack[2]] { dot(p.0, p.1, width * 0.72, tone) }
        line(Array(crack[0...2]).map { ($0.0 - 1, $0.1 - 1) }, width * 0.3 / weight, tone.mixed(Hue.white, 0.65), smooth: false)
    }

    /// A little block that holds a spoon.
    private func stand(front: Bool = false) {
        if front { wood(box(33, 84, 36, 10, 2.5), Hue.walnut, grain: 1) } else { wood(box(36, 78, 30, 10, 2), Hue.walnut.shade, grain: 0) }
    }

    // MARK: Twelve good things

    private func relic(_ id: String) {
        switch id {
        case "find.1": cupWithTwoEars()
        case "find.2": longSpoon()
        case "find.3": honeyJar()
        case "find.4": whistlingBird()
        case "find.5": poppySeedBowl()
        case "find.6": lidWithoutAPot()
        case "find.7": toyDish()
        case "find.8": ringJug()
        case "find.9": panWithThreeLegs()
        case "find.10": smokeBlackJug()
        case "find.11": colander()
        case "find.12": twinPots()
        default: tin(Int(id.split(separator: ".").last ?? "") ?? 1)
        }
    }

    private func cupWithTwoEars() {
        for s in [-1, 1] as [CGFloat] { tube([(100 + s * 36, 32), (100 + s * 68, 20), (100 + s * 82, 44), (100 + s * 62, 66), (100 + s * 30, 70)], 13, Hue.cream.shade) }
        shape(blob([(52, 20), (148, 20), (144, 56), (126, 84), (114, 93), (86, 93), (74, 84), (56, 56)], tension: 0.35), Hue.cream) {
            paint(box(40, 36, 120, 7, 0), Hue.terracotta); paint(box(40, 66, 120, 5, 0), Hue.terracotta)
            for x in stride(from: CGFloat(64), through: 140, by: 18) { shape(blob([(x - 6, 55), (x, 47), (x + 6, 55), (x, 63)], tension: 0.3), Hue.terracotta, shade: 0, line: 0.4) }
        }
        shape(oval(100, 20, 48, 10.5), Hue.white, shade: 0); paint(oval(100, 22, 39, 7), Hue.sand.shade)
    }

    private func longSpoon() {
        wood(blob([(84, 44), (150, 41), (256, 36), (276, 32), (290, 38), (290, 50), (276, 57), (256, 52), (150, 56), (84, 58)], tension: 0.5), Hue.wood, grain: 0)
        for x in [236, 246, 256] as [CGFloat] { line([(x, 37), (x + 3, 44), (x, 52)], 1.2, Hue.walnut) }
        for x in stride(from: CGFloat(120), to: 226, by: 17) { line([(x, 43), (x + 8, 49), (x, 55)], 0.8, Hue.bark.deep) }
        shape(oval(281, 44.5, 4, 5), Hue.walnut, shade: 0, line: 0.7)
        wood(blob([(8, 50), (20, 26), (50, 16), (82, 26), (100, 50), (82, 74), (50, 84), (20, 74)], tension: 0.85), Hue.wood, grain: 0)
        shape(blob([(18, 50), (28, 33), (51, 26), (76, 34), (88, 50), (76, 66), (51, 74), (28, 67)], tension: 0.85), Hue.bark, shade: 0, line: 0.8) { paint(blob([(20, 56), (48, 66), (84, 54), (78, 72), (50, 80), (24, 72)], tension: 0.8), Hue.wood) }
    }

    private func honeyJar() {
        paint(oval(100, 190, 58, 7), Hue.walnut.alpha(0.12))
        shape(blob([(58, 54), (142, 54), (172, 88), (182, 126), (164, 168), (128, 191), (72, 191), (36, 168), (18, 126), (28, 88)], tension: 0.5), Hue.cream) {
            // The glaze was poured over it and ran down.
            paint(blob([(0, 30), (200, 30), (200, 104), (178, 104), (170, 138), (158, 140), (150, 112), (134, 110), (126, 158), (112, 160), (106, 116), (88, 112), (80, 132), (68, 132), (62, 108), (48, 108), (38, 148), (26, 146), (18, 104), (0, 104)], tension: 0.5), Hue.honey)
            paint(blob([(40, 70), (58, 64), (48, 100), (36, 112)], tension: 0.7), 0xF8DC9C)
        }
        shape(blob([(48, 34), (152, 34), (148, 58), (100, 66), (52, 58)], tension: 0.35), Hue.honey.mixed(Hue.brass, 0.35))
        shape(blob([(46, 33), (70, 23), (104, 20), (136, 25), (155, 32), (143, 41), (126, 42), (100, 46), (64, 43)], tension: 0.6), Hue.honey.light, shade: 0)
        paint(blob([(56, 33), (78, 27), (104, 25), (132, 29), (143, 33), (124, 38), (98, 41), (70, 39)], tension: 0.6), Hue.brass.deep)
    }

    private func whistlingBird() {
        shape(blob([(80, 78), (120, 78), (126, 94), (74, 94)], tension: 0.3), Hue.terracotta)
        shape(poly([(26, 34), (5, 43), (28, 50)]), Hue.honey)
        shape(blob([(24, 42), (34, 18), (58, 12), (78, 26), (112, 38), (146, 36), (178, 10), (194, 18), (188, 40), (164, 64), (128, 82), (84, 86), (50, 74), (32, 58)], tension: 0.62), Hue.cream) {
            paint(blob([(160, 40), (182, 0), (204, 10), (196, 50), (176, 62)], tension: 0.4), Hue.terracotta)
            for x in [150, 140] as [CGFloat] { line([(x, 28), (x + 10, 48), (x + 4, 72)], 2.6, Hue.moss) }
            paint(blob([(30, 58), (56, 70), (92, 72), (130, 66), (130, 96), (40, 96)], tension: 0.6), Hue.terracotta.light)
            for x in [66, 76, 86] as [CGFloat] { line([(x - 2, 24), (x - 6, 40)], 1.8, Hue.terracotta) }
        }
        shape(blob([(78, 52), (100, 42), (130, 46), (144, 58), (120, 68), (92, 67)], tension: 0.7), Hue.teal) { for x in [98, 112, 126] as [CGFloat] { line([(x, 48), (x + 5, 56), (x, 65)], 1, Hue.sea) } }
        for x in [104, 120] as [CGFloat] { shape(oval(x, 57, 3.8, 3.6), Hue.walnut.deep, shade: 0, line: 0.5) }
        dot(44, 36, 4, Hue.ink.deep); dot(45.4, 34.6, 1.3, Hue.white); paint(oval(50, 47, 5.5, 3.4), Hue.rose.alpha(0.8))
        shape(oval(188, 16, 5, 4), Hue.walnut.deep, shade: 0, line: 0.6)
    }

    private func poppySeedBowl() {
        shape(box(102, 176, 98, 16, 4), Hue.brick.shade)
        shape(blob([(12, 52), (288, 52), (272, 96), (232, 146), (206, 182), (96, 182), (70, 146), (30, 96)], tension: 0.35), Hue.brick, shade: 0.12) {
            paint(blob([(0, 72), (150, 104), (300, 72), (300, 94), (150, 126), (0, 94)], tension: 0.6), Hue.cream)
            line((0...17).map { i in let x = 18 + CGFloat(i) * 15.6; return (x, 94 - pow(abs(x - 150) / 150, 2) * 28 + (i.isMultiple(of: 2) ? 7 : -7) + 4) }, 2.4, Hue.brick)
            paint(blob([(40, 148), (150, 170), (260, 148), (260, 154), (150, 177), (40, 154)], tension: 0.6), Hue.cream)
        }
        shape(oval(150, 50, 139, 33), Hue.terracotta.light, shade: 0)
        let inside = oval(150, 53, 121, 25)
        shape(inside, Hue.terracotta.shade, shade: 0, line: 0.9) {
            // Rough inside, so the seeds can't run away.
            for k in 0..<26 { let a = CGFloat(k) / 26 * 2 * .pi; line([(150 + cos(a) * 34, 60 + sin(a) * 7), (150 + cos(a) * 124, 53 + sin(a) * 26)], 0.9, Hue.brick.deep, smooth: false) }
            paint(oval(150, 61, 36, 8), Hue.brick.deep.alpha(0.8))
        }
    }

    private func lidWithoutAPot() {
        shape(oval(150, 80, 138, 15), Hue.sea.deep.mixed(Hue.sea, 0.5), shade: 0)
        shape(blob([(12, 78), (34, 54), (84, 33), (150, 26), (216, 33), (266, 54), (288, 78), (216, 89), (150, 92), (84, 89)], tension: 0.6), Hue.teal, shade: 0.12) {
            paint(blob([(0, 66), (150, 58), (300, 66), (300, 74), (150, 67), (0, 74)], tension: 0.6), Hue.cream)
            for k in 0..<9 { let x = 46 + CGFloat(k) * 26; shape(oval(x, 49 - abs(x - 150) * -0.08, 5.5, 4.4), Hue.cream, shade: 0, line: 0.4) }
            paint(blob([(52, 50), (96, 36), (112, 36), (70, 54)], tension: 0.7), Hue.teal.light)
        }
        shape(box(138, 18, 24, 14, 4), Hue.sea); shape(oval(150, 14, 25, 10), Hue.teal.light, shade: 0.12)
        for x in [144, 156] as [CGFloat] { dot(x, 13, 2.2, Hue.sea.deep) }
    }

    private func toyDish() {
        shape(blob([(80, 72), (120, 72), (126, 88), (74, 88)], tension: 0.25), Hue.moss)
        shape(blob([(32, 36), (168, 36), (150, 62), (124, 78), (76, 78), (50, 62)], tension: 0.45), Hue.sage) { for x in stride(from: CGFloat(46), to: 166, by: 18) { line([(x, 48), (x + 9, 60), (x + 18, 48)], 1.6, Hue.forest) } }
        shape(oval(100, 34, 69, 17), Hue.cream, shade: 0); outline(oval(100, 35, 57, 12.5), 0.8, Hue.forest)
        for k in 0..<6 { let a = CGFloat(k) / 6 * 2 * .pi; shape(oval(100 + cos(a) * 12, 35 + sin(a) * 5, 6.4, 3.6), Hue.terracotta, shade: 0, line: 0.5) }
        shape(oval(100, 35, 5, 2.8), Hue.sunshine, shade: 0, line: 0.5)
    }

    private func ringJug() {
        for x in [66, 134] as [CGFloat] { shape(blob([(x - 12, 172), (x + 12, 172), (x + 14, 194), (x - 14, 194)], tension: 0.3), Hue.forest) }
        tube([(112, 26), (150, 22), (170, 44), (160, 74)], 13, Hue.moss)
        let ring = oval(100, 116, 78, 72).subtracting(oval(100, 116, 33, 30))
        shape(ring, Hue.leaf, shade: 0.06) {
            paint(blob([(30, 96), (44, 62), (80, 48), (70, 60), (46, 84), (38, 112)], tension: 0.7), Hue.leaf.light)
            for k in 0..<8 {
                let a = CGFloat(k) / 8 * 2 * .pi + 0.39, x = 100 + cos(a) * 56, y = 116 + sin(a) * 51
                for p in 0..<5 { let b = CGFloat(p) / 5 * 2 * .pi; dot(x + cos(b) * 6, y + sin(b) * 6, 4, Hue.cream) }
                dot(x, y, 3.2, Hue.terracotta)
            }
        }
        outline(oval(100, 116, 33, 30), 1)
        shape(blob([(82, 50), (87, 32), (78, 14), (122, 14), (113, 32), (118, 50), (100, 54)], tension: 0.4), Hue.leaf) { paint(box(70, 32, 60, 6, 0), Hue.cream) }
        shape(oval(100, 13, 23, 7), Hue.leaf.light, shade: 0); paint(oval(100, 14, 16, 4), Hue.forest.deep)
    }

    private func panWithThreeLegs() {
        let iron: Tone = 0x6F6B78
        tube([(176, 42), (232, 34), (282, 20)], 12, iron)
        outline(oval(287, 18, 7, 7), 2.6, iron.shade); outline(oval(287, 18, 9.5, 9.5), 0.7)
        tube([(104, 60), (104, 94)], 10, iron.shade)
        for (a, b) in [(46, 34), (160, 174)] as [(CGFloat, CGFloat)] { tube([(a, 54), (a + (b - a) * 0.3, 74), (b, 94)], 10, iron) }
        shape(blob([(10, 30), (198, 30), (188, 56), (160, 70), (48, 70), (20, 56)], tension: 0.4), iron) { line([(22, 42), (30, 54), (50, 62)], 2, Hue.slate.light) }
        shape(oval(104, 30, 94, 14), Hue.slate, shade: 0); paint(oval(104, 32, 82, 9), 0x4C4854)
    }

    private func smokeBlackJug() {
        let soot: Tone = 0x55505C, shine: Tone = 0x8C8798
        tube([(128, 52), (176, 52), (190, 104), (156, 160)], 18, soot.mixed(shine, 0.15))
        shape(blob([(62, 44), (138, 44), (130, 92), (156, 136), (170, 192), (154, 250), (126, 288), (74, 288), (46, 250), (30, 192), (44, 136), (70, 92)], tension: 0.5), soot, shade: 0.1) {
            // Polished with a pebble, so the pattern shines.
            for x in [78, 90, 102, 114, 126] as [CGFloat] { line([(x, 56), (x - (100 - x) * 0.1, 92)], 1.6, shine) }
            line([(40, 132), (100, 142), (160, 132)], 2, shine); line([(30, 206), (100, 218), (172, 206)], 2, shine)
            for k in 0..<7 { let x = 34 + CGFloat(k) * 22, y = 172 + (1 - pow((x + 11 - 100) / 70, 2)) * 8; line([(x, y), (x + 11, y - 26), (x + 22, y), (x + 11, y + 26), (x, y)], 1.5, shine, smooth: false) }
            paint(blob([(50, 150), (60, 142), (52, 200), (58, 240), (46, 216)], tension: 0.7), Tone(0xB7B3C0, 0.75))
        }
        shape(blob([(60, 42), (34, 26), (66, 22), (104, 17), (140, 28), (143, 44), (102, 55)], tension: 0.55), soot.mixed(shine, 0.4), shade: 0)
        paint(blob([(64, 38), (50, 29), (74, 27), (104, 23), (132, 31), (132, 40), (100, 47)], tension: 0.55), 0x2F2B35)
    }

    private func colander() {
        for s in [-1, 1] as [CGFloat] { tube([(100 + s * 76, 74), (100 + s * 94, 70), (100 + s * 92, 98), (100 + s * 70, 100)], 11, Hue.apricot.shade) }
        for x in [66, 134] as [CGFloat] { shape(blob([(x - 10, 168), (x + 10, 168), (x + 8, 192), (x - 8, 192)], tension: 0.3), Hue.apricot.shade) }
        shape(blob([(18, 66), (182, 66), (174, 114), (146, 158), (118, 178), (82, 178), (54, 158), (26, 114)], tension: 0.45), Hue.apricot) {
            paint(blob([(10, 78), (100, 102), (190, 78), (190, 86), (100, 111), (10, 86)], tension: 0.6), Hue.cream)
            for row in 0..<4 {
                let n = 9 - row * 2, y = 120 + CGFloat(row) * 15
                for k in 0..<n { let x = 100 + (CGFloat(k) - CGFloat(n - 1) / 2) * 16; shape(oval(x, y - pow(abs(x - 100) / 80, 2) * 14, 4.2, 4.6), Hue.walnut.deep, shade: 0, line: 0.4) }
            }
        }
        shape(oval(100, 64, 83, 21), Hue.apricot.light, shade: 0)
        shape(oval(100, 67, 71, 15), Hue.apricot.shade, shade: 0, line: 0.8) { for (row, n) in [5, 7, 5].enumerated() { for k in 0..<n { shape(oval(100 + (CGFloat(k) - CGFloat(n - 1) / 2) * 18, 58 + CGFloat(row) * 9, 4.4, 2.4), Hue.walnut.deep, shade: 0, line: 0.3) } } }
    }

    private func twinPots() {
        tube([(70, 34), (80, 10), (120, 10), (130, 34)], 12, Hue.brass.shade)
        shape(box(84, 50, 32, 18, 5), Hue.terracotta.shade)
        for (x, t, band) in [(52, Hue.cream, Hue.terracotta), (148, Hue.terracotta, Hue.cream)] as [(CGFloat, Tone, Tone)] {
            shape(blob([(x - 26, 32), (x + 26, 32), (x + 40, 56), (x + 28, 86), (x + 14, 94), (x - 14, 94), (x - 28, 86), (x - 40, 56)], tension: 0.5), t) {
                paint(box(x - 50, 52, 100, 10, 0), band)
                for k in -2...2 { dot(x + CGFloat(k) * 15, 72, 3.2, band) }
            }
            shape(oval(x, 32, 28, 8), t.light, shade: 0); paint(oval(x, 33, 21, 5), Hue.walnut)
        }
    }

    // MARK: Tins that the children have buried

    private func tin(_ i: Int) {
        switch i {
        case 1:
            shape(blob([(14, 44), (186, 44), (182, 76), (150, 90), (100, 94), (50, 90), (18, 76)], tension: 0.5), Hue.sky.shade)
            shape(oval(100, 44, 88, 30), Hue.sky); outline(oval(100, 43, 72, 22), 0.8, Hue.sea)
            star(100, 44, 19, Hue.sunshine, line: 0.9)
        case 2:
            shape(box(22, 58, 156, 130, 8), Hue.rose) { for k in 0..<5 { paint(box(30 + CGFloat(k) * 34, 50, 14, 150, 0), Hue.blush) } }
            shape(box(14, 34, 172, 36, 9), Hue.terracotta); line([(24, 62), (176, 62)], 0.9, Hue.brick)
            shape(oval(100, 126, 40, 36), Hue.cream, shade: 0.06)
            shape(blob([(100, 152), (74, 126), (77, 108), (90, 104), (100, 114), (110, 104), (123, 108), (126, 126)], tension: 0.7), Hue.terracotta, shade: 0.1)
        case 3:
            shape(box(10, 34, 280, 56, 14), Hue.sunshine) { for k in 0..<14 { paint(poly([(CGFloat(k) * 24 - 10, 100), (CGFloat(k) * 24 + 2, 100), (CGFloat(k) * 24 + 26, 20), (CGFloat(k) * 24 + 14, 20)]), Hue.honey) } }
            shape(box(6, 20, 288, 28, 12), Hue.honey.light)
            tube([(88, 34), (204, 34)], 10, Hue.teal, line: 0.8); shape(poly([(204, 28), (222, 34), (204, 40)]), Hue.cream, shade: 0, line: 0.8); dot(217, 34, 2.4); shape(box(78, 28.5, 14, 11, 3), Hue.rose, shade: 0, line: 0.8)
        case 4:
            shape(blob([(40, 18), (160, 18), (160, 88), (40, 88)], tension: 0.14), Hue.moss) { for y in [30, 74] as [CGFloat] { paint(box(30, y, 140, 5, 0), Hue.cream) } }
            shape(oval(160, 53, 15, 35), Hue.sage); shape(oval(40, 53, 15, 35), Hue.leaf)
            outline(oval(40, 53, 9, 26), 0.8, Hue.forest)
            shape(oval(102, 54, 27, 15), Hue.cream, shade: 0, line: 0.9); leafAt(90, 58, -24, 26, Hue.leaf)
        case 5:
            shape(blob([(18, 84), (182, 84), (180, 158), (146, 184), (100, 190), (54, 184), (20, 158)], tension: 0.4), Hue.teal) { for k in 0..<9 { paint(blob([(CGFloat(k) * 22 + 6, 100), (CGFloat(k) * 22 + 17, 120), (CGFloat(k) * 22 + 6, 200), (CGFloat(k) * 22 - 5, 120)], tension: 0.5), Hue.teal.light) } }
            shape(blob([(12, 66), (188, 66), (188, 92), (150, 112), (100, 118), (50, 112), (12, 92)], tension: 0.4), Hue.cream)
            shape(oval(100, 64, 89, 37), Hue.cream, shade: 0.05)
            for k in 0..<3 { let x = 66 + CGFloat(k) * 34; shape(oval(x, 64 + (k == 1 ? 5 : -3), 18, 11), 0xDDA064, line: 0.9); for (dx, dy) in [(-6, -2), (4, 2), (3, -4)] as [(CGFloat, CGFloat)] { dot(x + dx, 64 + (k == 1 ? 5 : -3) + dy, 1.7, Hue.walnut) } }
        case 6:
            shape(box(12, 36, 276, 54, 26), Hue.lilac); shape(box(8, 20, 284, 36, 18), Hue.lilac.light)
            for (k, t) in [Hue.terracotta, Hue.sunshine, Hue.leaf, Hue.sky, Hue.plum].enumerated() { line([(60 + CGFloat(k) * 22, 38 + CGFloat(k % 2) * 4), (80 + CGFloat(k) * 22, 30), (100 + CGFloat(k) * 22, 42), (118 + CGFloat(k) * 22, 34)], 2.6, t) }
            line([(228, 36), (262, 28)], 1.6, Hue.slate); outline(oval(264, 27, 4, 2.6), 0.8, Hue.slate)
        default:
            shape(blob([(26, 40), (174, 40), (170, 78), (136, 92), (100, 95), (64, 92), (30, 78)], tension: 0.45), Hue.apricot)
            shape(oval(100, 40, 78, 27), Hue.cream)
            for (x, t) in [(72, Hue.terracotta), (128, Hue.teal)] as [(CGFloat, Tone)] { for s in [-1, 1] as [CGFloat] { shape(poly([(x + s * 12, 40), (x + s * 23, 31), (x + s * 23, 49)]), t.light, shade: 0, line: 0.8) }; shape(oval(x, 40, 13, 10), t); line([(x - 5, 33), (x + 4, 46)], 1.2, Hue.cream) }
        }
    }
}

extension Hue {
    /// Lacquer with gold dust in it.
    static let gold: Tone = 0xF2BE3E
}
