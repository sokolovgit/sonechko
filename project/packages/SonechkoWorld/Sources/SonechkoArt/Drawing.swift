import CoreGraphics
import Foundation
import HearthInk

/// A small picture she drew with a finger. It's kept as strokes, so our own pen can draw it again at any size.
public struct Drawing: Codable, Hashable, Sendable {
    public struct Stroke: Codable, Hashable, Sendable {
        /// x, y, x, y … on a sheet of 1000 by 1000.
        public var points: [Int]
        /// An index into `Paint.all`, or nil for the ink everything else is drawn with.
        public var colour: Int?
        /// 0 for a pen, 1 for a felt tip, 2 for a wide brush.
        public var width: Int
        public init(_ points: [Int], colour: Int? = nil, width: Int = 0) {
            self.points = points
            self.colour = colour
            self.width = width
        }
    }

    public var strokes: [Stroke] = []
    /// The colour of the sheet, from `Paint.all`.
    public var paper = 0
    /// The frame, from `Timber`, where paints come after the woods.
    public var frame = 2
    public init(strokes: [Stroke] = [], paper: Int = 0, frame: Int = 2) {
        self.strokes = strokes
        self.paper = paper
        self.frame = frame
    }

    /// Enough for any small picture, and little enough for the save file.
    public static let mostStrokes = 240
    static let side: CGFloat = 1000

    /// Adds a line the finger drew, without the points nobody would miss.
    public mutating func add(_ line: [CGPoint], on size: CGFloat, colour: Int?, width: Int) {
        guard strokes.count < Self.mostStrokes, let first = line.first else { return }
        let k = Self.side / size, sheet = line.map { CGPoint(x: ($0.x * k).rounded(), y: ($0.y * k).rounded()) }
        // A dot is a very short line.
        let kept = line.count < 3 ? [sheet[0], CGPoint(x: first.x * k + 3, y: first.y * k + 2)] : Self.thin(sheet[...], 2.5)
        strokes.append(Stroke(kept.flatMap { [Int(min(max($0.x, -40), 1040)), Int(min(max($0.y, -40), 1040))] }, colour: colour, width: width))
    }

    /// Ramer, Douglas and Peucker: keeps a point only if the line would miss it by more than `gap`.
    static func thin(_ line: ArraySlice<CGPoint>, _ gap: CGFloat) -> [CGPoint] {
        guard line.count > 2, let a = line.first, let b = line.last else { return Array(line) }
        let long = hypot(b.x - a.x, b.y - a.y)
        var worst = (at: line.startIndex, miss: CGFloat(0))
        for i in line.indices.dropFirst().dropLast() {
            let p = line[i], miss = long < 1 ? hypot(p.x - a.x, p.y - a.y) : abs((b.x - a.x) * (a.y - p.y) - (a.x - p.x) * (b.y - a.y)) / long
            if miss > worst.miss { worst = (i, miss) }
        }
        guard worst.miss > gap else { return [a, b] }
        return thin(line[...worst.at], gap).dropLast() + thin(line[worst.at...], gap)
    }
}

extension Pen {
    /// The sheet alone, filling a square of 100.
    func sheet(_ d: Drawing) {
        let usual = weight
        weight = 1.5
        paint(box(0, 0, 100, 100, 0), Paint.tone(d.paper))
        clipped(box(0, 0, 100, 100, 0)) { for stroke in d.strokes { self.stroke(stroke) } }
        weight = usual
    }

    private func stroke(_ s: Drawing.Stroke) {
        let pts = stride(from: 0, to: s.points.count - 1, by: 2).map { (CGFloat(s.points[$0]) / 10, CGFloat(s.points[$0 + 1]) / 10) }
        let tone = s.colour.map(Paint.tone) ?? ink
        switch s.width {
        case 0: line(pts, 1.5, tone, smooth: false)
        case 1: line(pts, 3.4, tone, smooth: false)
        default:
            paint(poly(pts, closed: false).copy(strokingWithWidth: 11, lineCap: .round, lineJoin: .round, miterLimit: 2), tone)
        }
    }

    /// The picture on the wall: frame, mount, glass and a nail.
    func framed(_ d: Drawing) {
        let wood = Timber.tone(d.frame)
        shape(box(8, 10, 84, 84, 3), wood, shade: 0.16, line: 1.1)
        for (a, b) in [((8, 10), (17, 19)), ((92, 10), (83, 19)), ((8, 94), (17, 85)), ((92, 94), (83, 85))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] { line([a, b], 0.6, wood.deep) }
        shape(box(16, 18, 68, 68, 1), Hue.white, shade: 0, line: 0.8)
        moved(22, 24, scale: 0.56) { sheet(d) }
        outline(box(22, 24, 56, 56, 0.5), 0.5, Hue.ink.alpha(0.5))
        line([(50, 10), (50, 5)], 0.8)
        dot(50, 4.5, 1.8, Hue.brass)
    }
}
