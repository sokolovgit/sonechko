import CoreGraphics
import Foundation
import HearthInk

public enum Season: Int, Sendable, CaseIterable, Codable { case spring, summer, autumn, winter }
public enum Daylight: Int, Sendable, CaseIterable, Codable { case day, evening, night }

/// Places in the home. Rooms are 400 × 420, the garden 800 × 420, all in one coordinate space with y pointing down.
public enum Place {
    public static let roomSize = CGSize(width: 400, height: 420)
    public static let gardenSize = CGSize(width: 800, height: 420)
    /// Where the wall meets the floor.
    public static let floorLine: CGFloat = 300
    public static let names = ["The One Room", "The Kitchen", "The Nursery", "The Attic", "The Garden"]

    public static func origin(_ room: Int) -> CGPoint {
        [CGPoint(x: 0, y: 0), CGPoint(x: 400, y: 0), CGPoint(x: 0, y: -420), CGPoint(x: 400, y: -420), CGPoint(x: 0, y: 452)][room]
    }
    public static func size(_ room: Int) -> CGSize { room == 4 ? gardenSize : roomSize }

    /// The lawn around the house, also used to fill the screen below it.
    public static func lawn(_ season: Season, _ light: Daylight) -> Tone {
        let t: Tone = switch season { case .spring: 0xB9CF91; case .summer: 0xA7C27F; case .autumn: 0xD3A866; case .winter: 0xEEF1EE }
        return light == .night ? t.mixed(0x46528A, 0.5) : light == .evening ? t.mixed(0xE99C70, 0.2) : t
    }

    /// The sky at the very top and at the horizon.
    public static func sky(_ season: Season, _ light: Daylight) -> (top: Tone, horizon: Tone) {
        switch light {
        case .day: season == .winter ? (0xBFD6E0, 0xF3EEE4) : (0xA9D3E0, 0xF7EED0)
        case .evening: (0xD98F90, 0xFCDCA2)
        case .night: (0x39436D, 0x8A8BB0)
        }
    }

    /// The canvas of the house from outside, in home coordinates.
    public static let houseFrame = CGRect(x: -90, y: -690, width: 980, height: 1160)
}

extension Pen {
    // MARK: Walls

    static let plaster: [Tone] = [0xF5DFBB, 0xE6E7CB, 0xF6DACB, 0xDFD6DF]

    private func wallpaper(_ room: Int, _ kind: Int, _ r: CGRect) {
        let base = Pen.plaster[room % 4]
        func grid(_ dx: CGFloat, _ dy: CGFloat, _ draw: (CGFloat, CGFloat, Int, Int) -> Void) {
            var row = 0
            for y in stride(from: r.minY + dy * 0.6, to: r.maxY, by: dy) {
                var col = 0
                for x in stride(from: r.minX + (row.isMultiple(of: 2) ? dx * 0.35 : dx * 0.85), to: r.maxX, by: dx) { draw(x, y, row, col); col += 1 }
                row += 1
            }
        }
        switch kind {
        case 100...: nurseryWall(kind - 100, r)
        case 1: // sprigs
            paint(box(r.minX, r.minY, r.width, r.height, 0), 0xEFE9CF)
            grid(46, 38) { x, y, _, _ in
                line([(x, y + 9), (x + 1, y - 6)], 0.5, Hue.moss)
                for a in [-40, -140] as [CGFloat] { leafAt(x, y + 3, a, 9, Hue.sage) }
                dot(x + 1, y - 8, 2.6, Hue.rose)
            }
        case 2: // stripes
            paint(box(r.minX, r.minY, r.width, r.height, 0), 0xF8E9CC)
            for x in stride(from: r.minX, to: r.maxX, by: 44) { paint(box(x, r.minY - 4, 22, r.height + 8, 0), [0xF0CFA2, 0xC9D6B4, 0xF0C2B4, 0xC9C6DA][room % 4]); line([(x + 27, r.minY), (x + 27, r.maxY)], 0.5, Hue.sand) }
        case 3: // dots
            paint(box(r.minX, r.minY, r.width, r.height, 0), [0xF3C6A5, 0xB9D3CC, 0xF2BDB4, 0xB9B4D0][room % 4])
            grid(34, 29) { x, y, _, _ in dot(x, y, 5, Hue.cream.alpha(0.9)) }
        case 4: // meadow
            wash(box(r.minX, r.minY, r.width, r.height, 0), 0xDCEBE4, 0xF8EBCB)
            for (k, t) in [Hue.sage, Hue.leaf].enumerated() {
                let y = r.maxY - 92 + CGFloat(k) * 40
                paint(blob([(r.minX - 20, r.maxY + 20), (r.minX - 20, y + 14), (r.minX + 90, y - 10), (r.minX + 210, y + 16), (r.minX + 320, y - 8), (r.maxX + 20, y + 10), (r.maxX + 20, r.maxY + 20)]), t.light.mixed(Hue.cream, 0.25))
            }
            grid(37, 24) { x, y, row, col in
                guard y > r.maxY - 92 else { return }
                line([(x, y + 12), (x, y)], 0.6, Hue.moss); flower(x, y, 6, [Hue.rose, Hue.white, Hue.honey, Hue.lilac][(row + col * 3) % 4], petals: 5)
            }
            for (x, y) in [(70, 60), (190, 34), (310, 72)] as [(CGFloat, CGFloat)] { paint(blob([(x - 26, y + 6), (x - 12, y - 8), (x + 6, y - 11), (x + 25, y + 3), (x + 12, y + 9), (x - 14, y + 10)], tension: 0.9), Hue.white.alpha(0.85)) }
        case 5: // night sky
            wash(box(r.minX, r.minY, r.width, r.height, 0), 0x5C6790, 0x8E8DB0)
            grid(41, 33) { x, y, row, col in (row * 5 + col * 3) % 7 == 0 ? star(x, y, 7, Hue.sunshine, line: 0.4) : dot(x, y, 1.5, Hue.cream.alpha(0.85)) }
            moonShape(r.maxX - 62, r.minY + 60, 24)
        case 6: // gingham
            let t: Tone = [0xE8A98D, 0x9DBFB8, 0xE9A9A4, 0xA9A4C6][room % 4]
            paint(box(r.minX, r.minY, r.width, r.height, 0), 0xFCF3E0)
            for x in stride(from: r.minX, to: r.maxX, by: 32) { paint(box(x, r.minY - 4, 16, r.height + 8, 0), t.alpha(0.4)) }
            for y in stride(from: r.minY, to: r.maxY, by: 32) { paint(box(r.minX - 4, y, r.width + 8, 16, 0), t.alpha(0.4)) }
        default:
            paint(box(r.minX, r.minY, r.width, r.height, 0), base)
            for i in 0..<16 {
                let x = r.minX + CGFloat((i * 97 + 31) % 380), y = r.minY + CGFloat((i * 61 + 17) % 270)
                line([(x, y), (x + 9, y - 2), (x + 20, y + 1)], 0.6, base.shade.alpha(0.35))
            }
        }
    }

    // MARK: Floors

    private func floorboards(_ kind: Int, _ r: CGRect) {
        let boards: (Tone) -> Void = { [self] t in
            paint(box(r.minX - 4, r.minY, r.width + 8, r.height + 6, 0), t)
            let rows: [CGFloat] = [0, 13, 29, 48, 71, 98, 126]
            for (i, y) in rows.enumerated() where r.minY + y < r.maxY {
                line([(r.minX - 4, r.minY + y), (r.midX, r.minY + y + 0.7), (r.maxX + 4, r.minY + y)], 0.65, t.deep)
                let next = i + 1 < rows.count ? rows[i + 1] : y + 30
                for k in 0..<4 {
                    let x = r.minX + CGFloat((k * 118 + i * 67) % 400)
                    line([(x, r.minY + y), (x + (x - r.midX) * 0.02, min(r.maxY, r.minY + next))], 0.55, t.deep)
                    line([(x + 18, r.minY + (y + next) / 2), (x + 62, r.minY + (y + next) / 2 + 0.8)], 0.35, t.shade)
                }
            }
        }
        /// A tile from column and row fractions, flattened towards the back.
        func tile(_ u0: CGFloat, _ u1: CGFloat, _ v0: CGFloat, _ v1: CGFloat) -> CGPath {
            func p(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) {
                let w = r.width * (1.05 + v * 0.45)
                return (r.midX + (u - 0.5) * w, r.minY + r.height * (v * 0.62 + v * v * 0.38))
            }
            return poly([p(u0, v0), p(u1, v0), p(u1, v1), p(u0, v1)])
        }
        switch kind {
        case 1: boards(0x9A6E52)
        case 2, 5:
            let (a, b): (Tone, Tone) = kind == 2 ? (0xFBF1DD, 0x9DBDB6) : (0xD98E6C, 0xCF7F60)
            for row in 0..<4 { for col in 0..<10 { let p = tile(CGFloat(col) / 10, CGFloat(col + 1) / 10, CGFloat(row) / 4, CGFloat(row + 1) / 4); shape(p, (row + col).isMultiple(of: 2) ? a : b, shade: 0, line: kind == 2 ? 0.4 : 0) ; if kind == 5 { outline(p, 0.8, 0xF0C9A8) } } }
        case 3:
            paint(box(r.minX - 4, r.minY, r.width + 8, r.height + 6, 0), 0xC9925F)
            for row in 0..<5 { for col in 0..<12 {
                let v0 = CGFloat(row) / 5, v1 = CGFloat(row + 1) / 5, u = CGFloat(col) / 12, s: CGFloat = row.isMultiple(of: 2) ? 0.045 : -0.045
                func p(_ u: CGFloat, _ v: CGFloat) -> (CGFloat, CGFloat) { let w = r.width * (1.15 + v * 0.5); return (r.midX + (u - 0.5) * w, r.minY + r.height * (v * 0.62 + v * v * 0.38)) }
                shape(poly([p(u, v0), p(u + 1 / 12, v0), p(u + 1 / 12 + s, v1), p(u + s, v1)]), (row + col).isMultiple(of: 2) ? 0xD6A26F : 0xC58D5B, shade: 0, line: 0.45)
            } }
        case 4: boards(0xDCE3D4)
        default: boards(0xDDB07F)
        }
        wash(box(r.minX, r.minY, r.width, 16, 0), Hue.walnut.alpha(0.28), Hue.walnut.alpha(0))
    }

    // MARK: Windows

    func view(_ r: CGRect, _ season: Season, _ light: Daylight) {
        let sky: (Tone, Tone) = switch light {
        case .day: season == .winter ? (0xC9DCE4, 0xF1EDE2) : (0xAFD7E2, 0xF3EED2)
        case .evening: (0xE9A48C, 0xFBDDA6)
        case .night: (0x45507C, 0x7F83A8)
        }
        wash(box(r.minX, r.minY, r.width, r.height, 0), sky.0, sky.1)
        switch light {
        case .day: dot(r.minX + r.width * 0.74, r.minY + r.height * 0.24, 8, Hue.sunshine)
        case .evening: dot(r.minX + r.width * 0.68, r.minY + r.height * 0.5, 11, 0xFFC36E)
        case .night: moonShape(r.minX + r.width * 0.74, r.minY + r.height * 0.26, 9); for (a, b) in [(0.2, 0.2), (0.42, 0.12), (0.5, 0.36), (0.14, 0.42), (0.88, 0.44)] as [(CGFloat, CGFloat)] { dot(r.minX + r.width * a, r.minY + r.height * b, 1.3, Hue.cream) }
        }
        let hill: Tone = switch season { case .spring: Hue.leaf; case .summer: Hue.moss; case .autumn: 0xC99A5B; case .winter: 0xF1F3EE }
        let dim: (Tone) -> Tone = { light == .night ? $0.mixed(0x3C456E, 0.55) : light == .evening ? $0.mixed(0xE9A070, 0.22) : $0 }
        paint(blob([(r.minX - 20, r.maxY + 20), (r.minX - 20, r.maxY - r.height * 0.28), (r.minX + r.width * 0.3, r.maxY - r.height * 0.4), (r.minX + r.width * 0.65, r.maxY - r.height * 0.24), (r.maxX + 20, r.maxY - r.height * 0.36), (r.maxX + 20, r.maxY + 20)]), dim(hill.shade.light))
        paint(blob([(r.minX - 20, r.maxY + 20), (r.minX - 20, r.maxY - r.height * 0.12), (r.midX, r.maxY - r.height * 0.22), (r.maxX + 20, r.maxY - r.height * 0.1), (r.maxX + 20, r.maxY + 20)]), dim(hill))
        tree(r.minX + r.width * 0.24, r.maxY - r.height * 0.14, 0.3, season, dim)
        if season == .winter { for i in 0..<9 { dot(r.minX + CGFloat((i * 37 + 11) % 100) / 100 * r.width, r.minY + CGFloat((i * 53 + 7) % 100) / 100 * r.height, 1.7, Hue.white) } }
    }

    func tree(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ season: Season, _ dim: (Tone) -> Tone = { $0 }) {
        tube([(x, y), (x + 2 * k, y - 46 * k), (x - 2 * k, y - 78 * k)], 13 * k, dim(Hue.bark), line: 0.9)
        if season == .winter {
            for (dx, dy) in [(-24, -104), (22, -108), (-34, -80), (30, -82), (2, -122)] as [(CGFloat, CGFloat)] { tube([(x, y - 58 * k), (x + dx * 0.5 * k, y - 78 * k), (x + dx * k, y + dy * k)], 5 * k, dim(Hue.bark), line: 0.7); paint(oval(x + dx * k, y + (dy - 3) * k, 8 * k, 4 * k), dim(Hue.white)) }
            return
        }
        let leaf: Tone = switch season { case .spring: 0xB5CE8C; case .summer: Hue.moss; default: 0xDB9A55 }
        for (dx, dy, s) in [(-24, -84, 0.72), (24, -88, 0.72), (0, -112, 0.9), (0, -80, 0.62)] as [(CGFloat, CGFloat, CGFloat)] { bush(x + dx * k, y + dy * k, s * k, dim(leaf)) {} }
        if season == .spring { for (dx, dy) in [(-30, -92), (-8, -122), (14, -104), (32, -84), (-4, -82)] as [(CGFloat, CGFloat)] { dot(x + dx * k, y + dy * k, 4 * k, dim(Hue.blush)) } }
    }

    private func window(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ season: Season, _ light: Daylight, round: Bool = false) {
        let p = round ? oval(x + w / 2, y + h / 2, w / 2, h / 2) : box(x, y, w, h, 4), frame = Hue.white
        paint(round ? oval(x + w / 2, y + h / 2, w / 2 + 9, h / 2 + 9) : box(x - 8, y - 8, w + 16, h + 16, 5), frame)
        outline(round ? oval(x + w / 2, y + h / 2, w / 2 + 9, h / 2 + 9) : box(x - 8, y - 8, w + 16, h + 16, 5))
        clipped(p) { view(CGRect(x: x, y: y, width: w, height: h), season, light) }
        tube([(x + w / 2, y), (x + w / 2, y + h)], 5, frame, line: 0.6)
        tube([(x, y + h * 0.46), (x + w, y + h * 0.46)], 5, frame, line: 0.6)
        outline(p, 0.9)
        if !round { wood(box(x - 16, y + h + 6, w + 32, 9, 2), frame, grain: 0) }
        if light == .day { paint(poly([(x + w * 0.1, y + h * 0.4), (x + w * 0.26, y + 4), (x + w * 0.34, y + 4), (x + w * 0.18, y + h * 0.4)]), Hue.white.alpha(0.3)) }
    }

    // MARK: Rooms

    /// The empty shell of a room: walls, floor, window, skirting. Walls from 100 are the nursery's own papers.
    func room(_ room: Int, wall: Int, floor: Int, season: Season, light: Daylight) {
        let w = Place.roomSize.width, h = Place.roomSize.height, line0 = Place.floorLine
        clipped(box(0, 0, w, h, 0)) {
            wallpaper(room, wall, CGRect(x: 0, y: 0, width: w, height: line0))
            wash(box(0, 0, w, 46, 0), Hue.walnut.alpha(0.2), Hue.walnut.alpha(0))
            switch room {
            case 0: window(146, 48, 118, 108, season, light)
            case 1: window(34, 44, 116, 108, season, light)
            case 2: window(274, 46, 96, 104, season, light)
            default: window(182, 96, 88, 88, season, light, round: true)
            }
            if room != 3, wall < 100 { // picture rail
                wood(box(-6, 9, w + 12, 6, 2), Pen.plaster[room % 4].light, grain: 0)
            }
            floorboards(floor, CGRect(x: 0, y: line0, width: w, height: h - line0))
            if wall < 100 { wood(box(-6, line0 - 13, w + 12, 14, 1), Hue.white, grain: 0, shade: 0) }
            if room == 3 { // under the roof
                wood(poly([(236, -6), (w + 8, -6), (w + 8, 158)]), Hue.wood, grain: 0)
                for k in 0..<4 { let d = CGFloat(k) * 34; line([(262 + d, -4), (w + 4, 132 - d)], 0.7, Hue.bark) }
                tube([(238, -4), (w + 4, 160)], 12, Hue.bark)
                wood(box(-6, 4, 262, 13, 2), Hue.bark, grain: 2)
                for x in [40, 190] as [CGFloat] { wood(poly([(x, 16), (x + 12, 16), (x + 12, 34), (x, 28)]), Hue.bark, grain: 0) }
            }
        }
    }

    /// What's still wrong with a room, before its projects are done. `stage` 0 is the worst.
    func shabby(_ room: Int, stage: Int) {
        func crack(_ x: CGFloat, _ y: CGFloat) { line([(x, y), (x + 7, y + 13), (x + 1, y + 24), (x + 10, y + 38)], 0.8); line([(x + 1, y + 24), (x - 9, y + 31)], 0.6) }
        func cobweb(_ x: CGFloat, _ d: CGFloat) {
            for a in [0, 28, 58, 88] as [CGFloat] { let r = a * .pi / 180; line([(x, 14), (x + d * cos(r) * 46, 14 + sin(r) * 46)], 0.45, Hue.white) }
            for k in [16, 28, 40] as [CGFloat] { line((0..<4).map { i in let r = CGFloat([0, 28, 58, 88][i]) * .pi / 180; return (x + d * cos(r) * k, 14 + sin(r) * k) }, 0.4, Hue.white) }
        }
        func patch(_ x: CGFloat, _ y: CGFloat) { shape(blob([(x, y), (x + 26, y - 6), (x + 40, y + 10), (x + 30, y + 24), (x + 6, y + 22)], tension: 0.8), Hue.terracotta.light, shade: 0, line: 0.7) { for k in 0..<4 { line([(x - 4, y + CGFloat(k) * 8 - 6), (x + 46, y + CGFloat(k) * 8 - 6)], 0.5, Hue.brick) } } }
        func carton(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, open: Bool = false) {
            if open { shape(poly([(x - w / 2, y - h), (x - w / 2 - 12, y - h - 12), (x - 4, y - h - 10), (x, y - h)]), Hue.sand, line: 0.9); shape(poly([(x + w / 2, y - h), (x + w / 2 + 12, y - h - 12), (x + 4, y - h - 10), (x, y - h)]), Hue.sand.light, line: 0.9) }
            wood(box(x - w / 2, y - h, w, h, 2), Hue.sand, grain: 0); shape(box(x - 5, y - h, 10, h, 0), Hue.oat, shade: 0, line: 0.5)
            line([(x + w * 0.2, y - h * 0.3), (x + w * 0.38, y - h * 0.3)], 0.8)
        }
        if stage < 2 { cobweb(0, 1) }
        if stage < 1 { cobweb(400, -1) }
        if stage < 3 { crack(312, 196) }
        if stage < 2 { patch(40, 214) }
        switch room {
        case 0:
            if stage < 2 { carton(338, 372, 74, 54); carton(330, 320, 54, 42, open: true) }
            if stage < 4 { carton(62, 396, 66, 46, open: stage < 3) }
        case 1:
            if stage < 1 { shape(box(58, 246, 60, 44, 3), Hue.slate.light); tube([(88, 246), (88, 210), (110, 206)], 8, Hue.slate, line: 0.9) }
            if stage < 3 { carton(300, 398, 84, 50); carton(294, 350, 60, 40, open: true) }
            if stage < 5 { carton(184, 400, 60, 42) }
        case 2:
            if stage < 2 { cloth(blob([(40, 366), (52, 296), (92, 276), (140, 296), (152, 366), (96, 374)], tension: 0.4), Fabric(name: "", base: 0xE7DECF, accent: 0xE7DECF, pattern: .plain)) }
            if stage < 4 { carton(320, 390, 78, 52, open: true); tube([(330, 336), (348, 300)], 7, Hue.terracotta) }
        default:
            if stage < 3 { carton(80, 396, 84, 56); carton(76, 342, 62, 44, open: true); carton(160, 402, 54, 38) }
            if stage < 5 { carton(330, 398, 76, 52); book(300, 340, 44, 9, Hue.teal); book(304, 331, 40, 9, Hue.terracotta) }
        }
    }

    // MARK: Garden

    func garden(season: Season, light: Daylight, stage: Int) {
        let w = Place.gardenSize.width, h = Place.gardenSize.height
        let dim: (Tone) -> Tone = { light == .night ? $0.mixed(0x46528A, 0.42) : light == .evening ? $0.mixed(0xE99C70, 0.18) : $0 }
        let grass = Place.lawn(season, light)
        let edge = blob([(-30, 12), (200, 2), (430, 10), (650, 0), (830, 14), (826, h - 30), (600, h + 2), (380, h - 8), (160, h + 4), (-26, h - 24)], tension: 0.5)
        paint(edge, grass)
        if season == .winter { for (x, y, rx, ry) in [(90, 70, 90, 22), (500, 110, 120, 26), (700, 220, 90, 24), (330, 300, 100, 22), (610, 380, 150, 24), (60, 300, 70, 18)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { paint(blob([(x - rx, y), (x - rx * 0.4, y - ry), (x + rx * 0.5, y - ry * 0.8), (x + rx, y + 2), (x + rx * 0.3, y + ry), (x - rx * 0.5, y + ry * 0.7)], tension: 0.8), dim(Hue.white)) } }
        for (x, y, rx, ry) in [(120, 130, 130, 20), (520, 240, 190, 30), (260, 340, 170, 26), (690, 372, 130, 22)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { paint(oval(x, y, rx, ry), grass.shade.alpha(0.16)) }
        // The path from the door to the gate.
        let path: Tone = dim(season == .winter ? 0xDDD9CF : 0xE5CFA8)
        shape(blob([(352, 24), (428, 24), (420, 110), (370, 190), (270, 250), (190, 330), (176, 408), (52, 408), (70, 320), (170, 230), (300, 170), (346, 100)], tension: 0.5), path, shade: 0.04, line: 0.7)
        for (x, y) in [(386, 58), (374, 108), (336, 156), (276, 196), (216, 240), (160, 292), (126, 350), (108, 402)] as [(CGFloat, CGFloat)] { shape(oval(x, y, 21, 9), path.shade.light, shade: 0.1, line: 0.7) }
        for i in 0..<64 {
            let x = CGFloat((i * 137 + 23) % 790), y = 48 + CGFloat((i * 89 + 11) % 360)
            line([(x - 4, y), (x - 5, y - 7)], 0.55, grass.deep.alpha(0.7)); line([(x, y), (x, y - 9)], 0.55, grass.deep.alpha(0.7)); line([(x + 4, y), (x + 6, y - 6)], 0.55, grass.deep.alpha(0.7))
            if season == .spring || season == .summer, i.isMultiple(of: 5) { flower(x + 12, y - 4, 5, [Hue.white, Hue.rose, Hue.honey][i % 3], petals: 5) }
            if season == .autumn, i.isMultiple(of: 4) { leafAt(x + 10, y, CGFloat(i * 40), 10, i.isMultiple(of: 8) ? 0xD98B4E : 0xE3B45C) }
        }
        if stage < 3 { // brambles and a broken fence
            for (x, y, k) in [(60, 130, 0.7), (640, 160, 0.9), (560, 330, 0.75), (250, 120, 0.6)] as [(CGFloat, CGFloat, CGFloat)] where stage < 2 || x > 500 { bush(x, y, k, season == .winter ? 0xC9CFC4 : 0x9DAA78) { for a in stride(from: CGFloat(0), to: 6, by: 1) { line([(x - 30 * k + a * 12 * k, y + 10), (x - 24 * k + a * 12 * k, y - 22 * k), (x - 12 * k + a * 11 * k, y - 34 * k)], 0.7, Hue.bark) } } }
        }
    }

    // MARK: The house from outside

    /// Everything around the rooms. Chapters 0 to 4 each add to it. Draws in `Place.houseFrame`.
    func house(stage: Int, season: Season) {
        moved(-Place.houseFrame.minX, -Place.houseFrame.minY) {
            let upLeft = stage >= 2, upRight = stage >= 3, kitchen = stage >= 1
            func roof(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ rise: CGFloat) {
                let mid = (x0 + x1) / 2, p = poly([(x0 - 44, y + 10), (x0 + 36, y - rise), (x1 - 36, y - rise), (x1 + 44, y + 10)])
                let tile: Tone = 0xD0795E
                shape(p, tile, shade: 0.06) {
                    var row = 0
                    for yy in stride(from: y - rise, to: y + 14, by: 19) {
                        for xx in stride(from: x0 - 60 + (row.isMultiple(of: 2) ? 0 : 15), to: x1 + 60, by: 30) {
                            shape(blob([(xx, yy - 3), (xx + 30, yy - 3), (xx + 29, yy + 14), (xx + 15, yy + 21), (xx + 1, yy + 14)], tension: 0.4), (Int(xx) / 30 + row * 3) % 5 == 0 ? tile.light.mixed(tile, 0.5) : tile, shade: 0, line: 0.5)
                        }
                        row += 1
                    }
                    if season == .winter { paint(blob([(x0 - 50, y - rise - 30), (x1 + 50, y - rise - 30), (x1 + 10, y - rise + 52), (mid + 120, y - rise + 34), (mid + 20, y - rise + 60), (mid - 100, y - rise + 36), (x0 - 10, y - rise + 56)]), Hue.white) }
                }
                wood(box(x0 - 48, y + 2, x1 - x0 + 96, 15, 3), Hue.white, grain: 0)
                tube([(x0 + 30, y - rise), (x1 - 30, y - rise)], 13, season == .winter ? Hue.white : 0xB8654D)
            }
            func chimney(_ x: CGFloat, _ y: CGFloat) { shape(box(x, y - 96, 46, 110, 2), Hue.brick) { for r in 0..<9 { line([(x, y - 96 + CGFloat(r) * 13), (x + 46, y - 96 + CGFloat(r) * 13)], 0.5, Hue.ink.alpha(0.5)) } }; shape(box(x - 6, y - 104, 58, 14, 3), season == .winter ? Hue.white : Hue.brick.light) }
            func walls(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) { wood(box(x - 18, y - 4, w + 36, 446, 3), 0xF3E2C4, grain: 0) }

            if upRight { chimney(700, -560); roof(0, 800, -420, 158) } else if upLeft { chimney(300, -560); roof(0, 400, -420, 158) }
            if kitchen, !upRight { chimney(700, -122); roof(upLeft ? 400 : 0, 800, 0, 138) }
            if !kitchen { chimney(290, -122); roof(0, 400, 0, 138) }
            if upLeft { walls(0, -420, upRight ? 800 : 400) }
            walls(0, 0, kitchen ? 800 : 400)
            if upLeft { shape(oval(upRight ? 400 : 200, -490, 30, 30), Hue.white); shape(oval(upRight ? 400 : 200, -490, 21, 21), 0xFFE6AE, shade: 0, line: 0.8); line([(upRight ? 400 : 200, -511), (upRight ? 400 : 200, -469)], 1); line([(upRight ? 379 : 179, -490), (upRight ? 421 : 221, -490)], 1) }
            // The stone step the house stands on.
            let right: CGFloat = kitchen ? 826 : 426
            shape(box(-26, 420, right + 26, 34, 4), 0xCDBFAE) { for x in stride(from: CGFloat(-20), to: right, by: 46) { line([(x, 420), (x + 3, 436)], 0.6); line([(x + 22, 436), (x + 20, 454)], 0.6) }; line([(-26, 437), (right, 436)], 0.6) }
        }
    }

    /// The inked beams between rooms, drawn over them.
    func beams(stage: Int) {
        moved(-Place.houseFrame.minX, -Place.houseFrame.minY) {
            let t: Tone = 0xB98A62
            func post(_ x: CGFloat, _ y: CGFloat) { wood(box(x - 9, y - 2, 18, 426, 2), t, grain: 2, vertical: true) }
            func beam(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) { wood(box(x - 12, y - 10, w + 24, 20, 3), t, grain: 2) }
            post(0, 0); post(400, 0)
            if stage >= 1 { post(800, 0) }
            if stage >= 2 { post(0, -420); post(400, -420) }
            if stage >= 3 { post(800, -420) }
            beam(0, 0, stage >= 1 ? 800 : 400); beam(0, 420, stage >= 1 ? 800 : 400)
            if stage >= 2 { beam(0, -420, stage >= 3 ? 800 : 400) }
        }
    }

    /// Hills, trees and sky around the house. Canvas 1400 × 1700, horizon at 1180.
    /// `garden` leaves the lawn empty, because the real garden lies on top of it.
    func outdoors(season: Season, light: Daylight, garden: Bool) {
        let sky = Place.sky(season, light)
        wash(box(-5, -5, 1410, 1710, 0), sky.top, sky.horizon)
        let dim: (Tone) -> Tone = { light == .night ? $0.mixed(0x46528A, 0.5) : light == .evening ? $0.mixed(0xE99C70, 0.2) : $0 }
        func cloud(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) { paint(blob([(x - 90 * k, y + 16 * k), (x - 60 * k, y - 18 * k), (x - 20 * k, y - 34 * k), (x + 22 * k, y - 22 * k), (x + 62 * k, y - 12 * k), (x + 92 * k, y + 16 * k), (x, y + 24 * k)], tension: 0.9), (light == .night ? Tone(0x9AA0C6) : Hue.white).alpha(light == .night ? 0.35 : 0.8)) }
        if light == .night { for i in 0..<90 { dot(CGFloat((i * 211 + 37) % 1400), CGFloat((i * 157 + 13) % 1000), i.isMultiple(of: 7) ? 3 : 1.7, Hue.cream.alpha(0.9)) }; moonShape(1120, 260, 62) } else { glow(1120, 270, 260, Hue.sunshine, 0.5); dot(1120, 270, 62, light == .evening ? 0xFFC36E : Hue.sunshine) }
        cloud(300, 240, 1.3); cloud(820, 160, 1); cloud(140, 560, 0.9); cloud(1240, 620, 1.2)
        let hill: Tone = switch season { case .spring: 0xB9CF91; case .summer: 0xA7C27F; case .autumn: 0xD3A866; case .winter: 0xEEF1EE }
        shape(blob([(-40, 1760), (-40, 1070), (180, 990), (430, 1090), (700, 1010), (960, 1080), (1230, 980), (1440, 1060), (1440, 1760)], tension: 0.6), dim(hill.mixed(sky.horizon, 0.45)), shade: 0, line: 0.8)
        for (x, y, k) in [(90, 1120, 1.1), (1290, 1110, 1.2), (240, 1080, 0.8), (1150, 1080, 0.85)] as [(CGFloat, CGFloat, CGFloat)] { tree(x, y, k * 1.7, season, dim) }
        shape(blob([(-40, 1760), (-40, 1180), (240, 1140), (700, 1170), (1160, 1140), (1440, 1180), (1440, 1760)], tension: 0.6), dim(hill), shade: 0, line: 0.8)
        // The lawn in front: a path from the step, tufts, small flowers or leaves.
        let lawn = dim(hill)
        if !garden { shape(blob([(524, 1150), (578, 1150), (588, 1230), (626, 1340), (712, 1470), (760, 1760), (640, 1760), (600, 1500), (538, 1350), (520, 1240)], tension: 0.6), dim(season == .winter ? 0xE2DED5 : 0xE5CFA8), shade: 0, line: 0.4) }
        for (x, y, r) in [(551, 1186, 15), (548, 1222, 16), (562, 1262, 18), (580, 1306, 19), (602, 1352, 20), (628, 1402, 22), (652, 1456, 23), (672, 1516, 25), (686, 1580, 26), (698, 1650, 28)] as [(CGFloat, CGFloat, CGFloat)] where !garden { paint(oval(x, y, r, r * 0.42), dim(season == .winter ? 0xF3F0EA : 0xF1E2C2)) }
        for i in 0..<90 {
            let x = CGFloat((i * 223 + 61) % 1390), y = 1180 + CGFloat((i * 137 + 29) % 500)
            if !garden, abs(x - 548 - (y - 1180) * 0.32) < 84 { continue }
            if garden, x > 400, x < 1000, y < 1500 { continue }
            for d in [-5, 0, 6] as [CGFloat] { line([(x + d, y), (x + d * 1.5, y - 13)], 0.55, lawn.deep.alpha(0.55)) }
            if season == .spring || season == .summer, i.isMultiple(of: 4) { for k in 0..<5 { let a = CGFloat(k) * 1.257; dot(x + 20 + cos(a) * 5, y - 6 + sin(a) * 5, 3.6, dim([Hue.white, Hue.blush, Hue.sunshine][i / 4 % 3])) }; dot(x + 20, y - 6, 2.6, dim(Hue.honey)) }
            if season == .autumn, i.isMultiple(of: 3) { leafAt(x + 16, y, CGFloat(i * 40), 15, dim(i.isMultiple(of: 2) ? 0xC9743F : 0xE3B45C)) }
        }
        for (x, y, k) in [(40, 1330, 1.5), (1370, 1340, 1.5)] as [(CGFloat, CGFloat, CGFloat)] { tree(x, y, k * 1.7, season, dim) }
    }

    /// Stands in front of the house. The flag goes up when something has come. Canvas 100 × 150.
    func postbox(mail: Bool) {
        weight = 2
        paint(oval(50, 142, 30, 6), Hue.walnut.alpha(0.2))
        wood(box(44, 70, 12, 72, 2), Hue.bark, grain: 1, vertical: true)
        for (x, t) in [(30, Hue.leaf), (39, Hue.sage), (62, Hue.leaf), (70, Hue.sage)] as [(CGFloat, Tone)] { leafAt(x, 141, x < 50 ? -112 : -68, 17, t) }
        shape(blob([(12, 76), (12, 42), (30, 22), (70, 22), (88, 42), (88, 76)], tension: 0.34), Hue.terracotta) { paint(box(10, 64, 80, 14, 0), Hue.brick.alpha(0.35)) }
        shape(blob([(20, 73), (20, 45), (35, 31), (50, 45), (50, 73)], tension: 0.4), Hue.terracotta.light, shade: 0.06, line: 1)
        if mail {
            rotated(-9, 35, 50) { shape(box(20, 36, 32, 22, 2), Hue.white, shade: 0.05, line: 1); line([(21, 38), (36, 49), (51, 38)], 0.8, smooth: false); shape(blob([(36, 53), (32, 49), (34, 46), (36, 48), (38, 46), (40, 49)], tension: 0.7), Hue.rose, shade: 0, line: 0.4) }
        } else {
            tube([(28, 53), (42, 53)], 3.4, Hue.walnut, line: 0.4)
        }
        rotated(mail ? 0 : 84, 70, 60) { tube([(70, 60), (70, 33)], 3.6, Hue.cream, line: 0.7); shape(poly([(71, 29), (88, 35), (71, 43)]), Hue.sunshine, shade: 0.06, line: 1) }
        dot(70, 60, 3, Hue.walnut)
    }
}
