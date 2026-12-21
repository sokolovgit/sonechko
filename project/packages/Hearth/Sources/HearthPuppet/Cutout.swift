import CoreGraphics
import HearthFigure
import HearthInk

/// A drawing our pen makes once, to be wrapped round a solid or pinned on it.
public struct Cutout: Sendable {
    enum Kind: Sendable { case drawing, wrapped, line(Tone), shade }
    let kind: Kind
    /// In figure units.
    let size: CGSize
    /// How much finer than the rest of the figure it's drawn.
    let fine: CGFloat
    var base: Tone?
    let draw: @Sendable (Pen) -> Void

    /// A plain piece of cloth, fur or skin.
    public static func plain(_ tone: Tone) -> Cutout {
        Cutout(kind: .drawing, size: CGSize(width: 22, height: 22), fine: 1) { $0.c.setFillColor(tone.cg); $0.c.fill(CGRect(x: -20, y: -20, width: 40, height: 40)) }
    }
    /// The ink of an outline.
    public static func line(_ tone: Tone) -> Cutout { Cutout(kind: .line(tone), size: .zero, fine: 1) { _ in } }
    /// The soft shadow. Over any colour it gives what the pen gives with `Tone.shade`, so one is enough for everything.
    public static let shade = Cutout(kind: .shade, size: .zero, fine: 1) { _ in }
    /// A small drawing with its origin in the middle.
    public static func drawing(_ width: CGFloat, _ height: CGFloat, fine: CGFloat = 1, _ draw: @escaping @Sendable (Pen) -> Void) -> Cutout {
        Cutout(kind: .drawing, size: CGSize(width: width, height: height), fine: fine, draw: draw)
    }
    /// The surface of a solid, unrolled. x is 0 at the front and runs half way `around` to each side; y is 0 at the top.
    /// What crosses the end on one side comes back in on the other.
    public static func wrapped(around: CGFloat, _ height: CGFloat, on base: Tone? = nil, fine: CGFloat = 1, _ draw: @escaping @Sendable (Pen) -> Void) -> Cutout {
        Cutout(kind: .wrapped, size: CGSize(width: around, height: height), fine: fine, base: base, draw: draw)
    }

    /// Beyond half a turn the drawing goes on, so a strip never has to jump from one end to the other.
    static let spare = 1.0 / 6
    static let thread = 16, gap = 3
}

/// All drawings of one figure on one sheet of paper.
public struct Sheet: @unchecked Sendable {
    public let image: CGImage
    public let tiles: [Tile]

    /// - Parameter density: pixels for one figure unit.
    public init(_ cutouts: [Cutout], density: CGFloat) {
        let gap = Cutout.gap
        let boxes = cutouts.map { c -> (w: Int, h: Int) in
            switch c.kind {
            case .line, .shade: (Cutout.thread, 6)
            case .drawing: (Int((c.size.width * density * c.fine).rounded(.up)), Int((c.size.height * density * c.fine).rounded(.up)))
            case .wrapped: (Int((c.size.width * density * c.fine * (1 + 2 * Cutout.spare)).rounded(.up)), Int((c.size.height * density * c.fine).rounded(.up)))
            }
        }
        let area = boxes.reduce(0) { $0 + ($1.w + gap) * ($1.h + gap) }, widest = (boxes.map(\.w).max() ?? 1) + 2 * gap
        let width = max(widest, Int(Double(area).squareRoot() * 1.1))
        var places = [CGRect](repeating: .zero, count: boxes.count), x = gap, y = gap, shelf = 0
        for i in boxes.indices.sorted(by: { boxes[$0].h > boxes[$1].h }) {
            if x + boxes[i].w + gap > width { (x, y, shelf) = (gap, y + shelf + gap, 0) }
            places[i] = CGRect(x: x, y: y, width: boxes[i].w, height: boxes[i].h)
            x += boxes[i].w + gap
            shelf = max(shelf, boxes[i].h)
        }
        let height = y + shelf + gap
        image = Raster.image(CGSize(width: width, height: height), scale: 1, grainScale: 3) { c in
            for (cutout, box) in zip(cutouts, places) {
                c.saveGState()
                switch cutout.kind {
                case let .line(tone): Self.thread(c, box, tone) { min(1, min($0, 16 - $0) / 3) }
                case .shade: Self.thread(c, box, Tone(0x7A4E5C, 0.26 * 0.62)) { min(1, $0 / 2.2) }
                case .drawing:
                    c.clip(to: box.insetBy(dx: -1, dy: -1))
                    c.translateBy(x: box.midX, y: box.midY)
                    c.scaleBy(x: density * cutout.fine, y: density * cutout.fine)
                    cutout.draw(Pen(c, seed: 2))
                case .wrapped:
                    c.clip(to: box.insetBy(dx: -1, dy: -1))
                    let w = cutout.size.width, scale = density * cutout.fine, beside = [-1.5, 0.5].map { CGRect(x: $0 * w, y: -w, width: w, height: 3 * w) }
                    func paint(_ copies: [CGFloat], moved x: CGFloat, within column: CGRect? = nil) {
                        c.saveGState()
                        if let base = cutout.base {
                            c.setFillColor(base.cg)
                            c.fill(box.insetBy(dx: -1, dy: -1))
                        }
                        c.translateBy(x: box.midX + x, y: box.minY)
                        c.scaleBy(x: scale, y: scale)
                        // Once for the cloth, and once more for what crosses its end, which lies over what's on the other side.
                        for (turn, crosses) in [(-1, false), (1, false), (0, false), (-1, true), (1, true), (0, true)] as [(CGFloat, Bool)] where copies.contains(turn) {
                            // What crosses a copy's ends lies beyond them, so it can't reach a column on the copy's own side of the seam.
                            let at = box.midX + x + turn * w * scale
                            if crosses, let column, !beside.contains(where: { at + $0.minX * scale < column.maxX - 0.01 && at + $0.maxX * scale > column.minX + 0.01 }) { continue }
                            c.saveGState()
                            c.translateBy(x: turn * w, y: 0)
                            if crosses { c.clip(to: beside) }
                            cutout.draw(Pen(c, seed: 2))
                            c.restoreGState()
                        }
                        c.restoreGState()
                    }
                    paint([-1, 0, 1], moved: 0)
                    // At the back seam two copies each cover a part of the same pixel, and two parts don't cover it all: one could see through there.
                    // So the pixels the seam runs through are painted once more, with the cloth moved by less than half a pixel, so that the copies meet beside them.
                    for (seam, side) in [(box.midX - w * scale / 2, CGFloat(-1)), (box.midX + w * scale / 2, 1)] {
                        let column = CGRect(x: seam.rounded(.down), y: box.minY - 1, width: 1, height: box.height + 2)
                        c.saveGState()
                        c.clip(to: column)
                        c.clear(column)
                        paint([side, 0], moved: seam.rounded() - seam, within: column)
                        c.restoreGState()
                    }
                }
                c.restoreGState()
            }
        }!
        let w = Float(width), h = Float(height)
        tiles = zip(cutouts, places).map { c, p in
            let wraps = if case .wrapped = c.kind { true } else { false }
            return Tile(corner: V2(Float(p.minX) / w, 1 - Float(p.minY) / h), size: V2(Float(p.width) / w, -Float(p.height) / h), spare: wraps ? Float(Cutout.spare) : 0)
        }
    }

    /// A strip across the width of a line, one pixel column at a time.
    private static func thread(_ c: CGContext, _ box: CGRect, _ tone: Tone, _ strength: (Double) -> Double) {
        c.setShouldAntialias(false)
        for i in 0..<Cutout.thread {
            c.setFillColor(tone.alpha(tone.a * strength(Double(i) + 0.5)).cg)
            c.fill(CGRect(x: box.minX + CGFloat(i), y: box.minY, width: 1, height: box.height))
        }
    }
}
