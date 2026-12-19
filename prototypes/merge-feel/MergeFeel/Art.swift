import CoreGraphics
import Foundation

/// Placeholder art drawn in code on a 100×100 canvas with a top-left origin.
/// Only CoreGraphics, so it can also be rendered on the Mac for review.

enum Chain: String, Codable, CaseIterable {
    case sewing, candle, book

    var names: [String] {
        switch self {
        case .sewing: ["Button", "Thread spool", "Fabric scrap", "Cushion", "Footstool", "Chair", "Armchair"]
        case .candle: ["Wax drop", "Candle", "Jar light", "Candlestick", "Paper lantern", "Floor lamp"]
        case .book: ["Loose page", "Notebook", "Book", "Book stack", "Book crate", "Bookcase"]
        }
    }

    var producerName: String {
        switch self {
        case .sewing: "Sewing basket"
        case .candle: "Wax pot"
        case .book: "Post bag"
        }
    }

    var top: Int { names.count }
}

enum Person: String, Codable, CaseIterable {
    case robin = "Robin", sam = "Sam", cat = "The cat"
}

enum CatPose: Hashable { case walkA, walkB, sit, curl }

enum Sprite: Hashable {
    case item(Chain, Int, style: Int)
    case producer(Chain)
    case cover(Int)
    case ladybug
    case cat(CatPose)
    case face(Person)
    case window
    case rug
    case spark
    case ring
    case shadow
}

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

struct Fabric {
    let name: String
    let light: UInt32, base: UInt32, dark: UInt32, accent: UInt32
    let pattern: Pattern
    enum Pattern { case plain, stripes, flowers }

    static let all = [
        Fabric(name: "Honey velvet", light: 0xF6C667, base: 0xE9A63A, dark: 0xC27F22, accent: 0xFFE3A3, pattern: .plain),
        Fabric(name: "Sage stripes", light: 0xB9CFAE, base: 0x93B08A, dark: 0x6B8A66, accent: 0xEEF3E2, pattern: .stripes),
        Fabric(name: "Rose garden", light: 0xF5BDB4, base: 0xE8958C, dark: 0xBF655F, accent: 0xFFF1E6, pattern: .flowers),
    ]
}

private let ink: UInt32 = 0x4E3629

struct Pen {
    let c: CGContext

    func path(_ build: (CGMutablePath) -> Void) -> CGPath {
        let p = CGMutablePath()
        build(p)
        return p
    }

    func fill(_ p: CGPath, _ color: UInt32, _ alpha: CGFloat = 1) {
        c.addPath(p)
        c.setFillColor(rgb(color, alpha))
        c.fillPath()
    }

    func fill(_ p: CGPath, from: UInt32, to: UInt32) {
        let b = p.boundingBoxOfPath
        c.saveGState()
        c.addPath(p)
        c.clip()
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [rgb(from), rgb(to)] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: b.minX, y: b.minY), end: CGPoint(x: b.minX + b.width * 0.25, y: b.maxY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }

    func stroke(_ p: CGPath, _ color: UInt32 = ink, _ width: CGFloat = 3, _ alpha: CGFloat = 1) {
        c.addPath(p)
        c.setStrokeColor(rgb(color, alpha))
        c.setLineWidth(width)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.strokePath()
    }

    func solid(_ p: CGPath, _ from: UInt32, _ to: UInt32, line: CGFloat = 3) {
        fill(p, from: from, to: to)
        stroke(p, ink, line)
    }

    func line(_ pts: [(CGFloat, CGFloat)], _ color: UInt32 = ink, _ width: CGFloat = 3, _ alpha: CGFloat = 1) {
        stroke(poly(pts, closed: false), color, width, alpha)
    }

    func poly(_ pts: [(CGFloat, CGFloat)], closed: Bool = true) -> CGPath {
        path { p in
            p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
            if closed { p.closeSubpath() }
        }
    }

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
        let r = min(r, w / 2, h / 2)
        return CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
    }

    func glow(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UInt32, _ alpha: CGFloat) {
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [rgb(color, alpha), rgb(color, 0)] as CFArray, locations: [0, 1])!
        c.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: [])
    }

    func rotated(_ degrees: CGFloat, around x: CGFloat = 50, _ y: CGFloat = 50, _ draw: () -> Void) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.rotate(by: degrees * .pi / 180)
        c.translateBy(x: -x, y: -y)
        draw()
        c.restoreGState()
    }

    func clipped(_ p: CGPath, _ draw: () -> Void) {
        c.saveGState()
        c.addPath(p)
        c.clip()
        draw()
        c.restoreGState()
    }

    /// A soft upholstered shape: gradient, pattern, highlight, outline.
    func upholstery(_ p: CGPath, _ f: Fabric, line: CGFloat = 3) {
        fill(p, from: f.light, to: f.base)
        let b = p.boundingBoxOfPath
        clipped(p) {
            switch f.pattern {
            case .plain:
                break
            case .stripes:
                var x = b.minX + 3
                while x < b.maxX {
                    fill(box(x, b.minY, 3.2, b.height, 0), f.accent, 0.75)
                    x += 9
                }
            case .flowers:
                var row = 0
                var y = b.minY + 5
                while y < b.maxY + 4 {
                    var x = b.minX + (row.isMultiple(of: 2) ? 5 : 11)
                    while x < b.maxX + 4 {
                        for k in 0..<5 {
                            let a = CGFloat(k) * 2 * .pi / 5
                            fill(oval(x + cos(a) * 2, y + sin(a) * 2, 1.5, 1.5), f.accent)
                        }
                        fill(oval(x, y, 1.2, 1.2), 0xE9A63A)
                        x += 12
                    }
                    y += 9
                    row += 1
                }
            }
            fill(box(b.minX, b.maxY - b.height * 0.2, b.width, b.height * 0.2, 0), f.dark, 0.28)
            fill(oval(b.minX + b.width * 0.32, b.minY + b.height * 0.14, b.width * 0.26, b.height * 0.1), 0xFFFFFF, 0.35)
        }
        stroke(p, ink, line)
    }

    func flame(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        glow(x, y, 22 * s, 0xFFD36B, 0.75)
        let p = path { p in
            p.move(to: CGPoint(x: x, y: y - 12 * s))
            p.addCurve(to: CGPoint(x: x, y: y + 7 * s), control1: CGPoint(x: x + 9 * s, y: y - 1 * s), control2: CGPoint(x: x + 7 * s, y: y + 7 * s))
            p.addCurve(to: CGPoint(x: x, y: y - 12 * s), control1: CGPoint(x: x - 7 * s, y: y + 7 * s), control2: CGPoint(x: x - 9 * s, y: y - 1 * s))
        }
        solid(p, 0xFFE27A, 0xF58A3C, line: 2 * s)
        fill(oval(x, y + 2 * s, 2.4 * s, 3.4 * s), 0xFFF8DC)
    }

    func bookSpine(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UInt32, _ dark: UInt32) {
        solid(box(x, y, w, h, 1.5), color, dark, line: 1.8)
        line([(x + 1.8, y + h * 0.22), (x + w - 1.8, y + h * 0.22)], 0xFFF1D6, 1.3)
    }
}

private let bookColors: [(UInt32, UInt32)] = [
    (0xE07A5F, 0xB9573F), (0x81A88D, 0x5E8169), (0xF2C078, 0xD0974A), (0x6D9DC5, 0x4A769B), (0xB98BB4, 0x916490),
]

func draw(_ sprite: Sprite, in context: CGContext) {
    let p = Pen(c: context)
    switch sprite {
    case let .item(chain, tier, style): drawItem(p, chain, tier, Fabric.all[style % Fabric.all.count])
    case let .producer(chain): drawProducer(p, chain)
    case let .cover(variant): drawCover(p, variant)
    case .ladybug: drawLadybug(p)
    case let .cat(pose): drawCat(p, pose)
    case let .face(person): drawFace(p, person)
    case .window: drawWindow(p)
    case .rug:
        p.solid(p.oval(50, 50, 48, 15), 0xE9B7A0, 0xD08A72, line: 1.3)
        p.stroke(p.oval(50, 50, 39, 11), 0xFFF1E0, 1.6)
        p.stroke(p.oval(50, 50, 27, 7), 0xFFF1E0, 1.5)
    case .spark:
        p.glow(50, 50, 50, 0xFFFFFF, 0.55)
        p.fill(p.path { s in
            for k in 0..<8 {
                let a = CGFloat(k) * .pi / 4 - .pi / 2
                let r: CGFloat = k.isMultiple(of: 2) ? 40 : 12
                let pt = CGPoint(x: 50 + cos(a) * r, y: 50 + sin(a) * r)
                if k == 0 { s.move(to: pt) } else { s.addLine(to: pt) }
            }
            s.closeSubpath()
        }, 0xFFFFFF)
    case .ring:
        p.stroke(p.oval(50, 50, 42, 42), 0xFFFFFF, 7)
    case .shadow:
        context.saveGState()
        context.translateBy(x: 50, y: 50)
        context.scaleBy(x: 1, y: 0.34)
        context.translateBy(x: -50, y: -50)
        p.glow(50, 50, 48, 0x4E3629, 0.5)
        context.restoreGState()
    }
}

// MARK: - Items

private func drawItem(_ p: Pen, _ chain: Chain, _ tier: Int, _ f: Fabric) {
    switch (chain, tier) {
    case (.sewing, 1):
        p.solid(p.oval(50, 52, 27, 27), 0xF3A07F, 0xD9744F)
        p.stroke(p.oval(50, 52, 19, 19), 0xB9573F, 2.5)
        for (x, y) in [(43, 45), (57, 45), (43, 59), (57, 59)] as [(CGFloat, CGFloat)] { p.fill(p.oval(x, y, 3.6, 3.6), ink) }
        p.line([(43, 45), (57, 59)], 0xFFF1D6, 2.6)
        p.line([(57, 45), (43, 59)], 0xFFF1D6, 2.6)
        p.line([(33, 40), (38, 34)], 0xFFFFFF, 3.5, 0.7)

    case (.sewing, 2):
        p.solid(p.box(34, 28, 32, 46, 3), 0x8DB8C9, 0x5D8FA5)
        for y in stride(from: 34, through: 68, by: 6) { p.line([(35, CGFloat(y) + 2), (65, CGFloat(y) - 2)], 0x46748A, 2) }
        p.solid(p.box(27, 19, 46, 11, 5), 0xEBC795, 0xC99A62)
        p.solid(p.box(27, 72, 46, 11, 5), 0xEBC795, 0xC99A62)
        p.stroke(p.path { s in
            s.move(to: CGPoint(x: 65, y: 62))
            s.addCurve(to: CGPoint(x: 86, y: 74), control1: CGPoint(x: 82, y: 56), control2: CGPoint(x: 76, y: 78))
        }, 0x5D8FA5, 2.8)

    case (.sewing, 3):
        p.rotated(-8) {
            let n = 8
            let cloth = p.path { s in
                let a: CGFloat = 20, b: CGFloat = 80, step = (b - a) / CGFloat(n)
                s.move(to: CGPoint(x: a, y: a))
                for i in 0..<n { let x = a + CGFloat(i) * step; s.addLine(to: CGPoint(x: x + step / 2, y: a - 4)); s.addLine(to: CGPoint(x: x + step, y: a)) }
                for i in 0..<n { let y = a + CGFloat(i) * step; s.addLine(to: CGPoint(x: b + 4, y: y + step / 2)); s.addLine(to: CGPoint(x: b, y: y + step)) }
                for i in 0..<n { let x = b - CGFloat(i) * step; s.addLine(to: CGPoint(x: x - step / 2, y: b + 4)); s.addLine(to: CGPoint(x: x - step, y: b)) }
                for i in 0..<n { let y = b - CGFloat(i) * step; s.addLine(to: CGPoint(x: a - 4, y: y - step / 2)); s.addLine(to: CGPoint(x: a, y: y - step)) }
            }
            p.upholstery(cloth, f, line: 2.6)
            let fold = p.poly([(80, 56), (80, 80), (56, 80)])
            p.solid(fold, f.dark, f.dark, line: 2.6)
        }

    case (.sewing, 4):
        let pillow = p.path { s in
            s.move(to: CGPoint(x: 15, y: 23))
            s.addQuadCurve(to: CGPoint(x: 85, y: 23), control: CGPoint(x: 50, y: 33))
            s.addQuadCurve(to: CGPoint(x: 85, y: 81), control: CGPoint(x: 77, y: 52))
            s.addQuadCurve(to: CGPoint(x: 15, y: 81), control: CGPoint(x: 50, y: 72))
            s.addQuadCurve(to: CGPoint(x: 15, y: 23), control: CGPoint(x: 23, y: 52))
            s.closeSubpath()
        }
        p.upholstery(pillow, f)
        p.line([(50, 52), (38, 45)], f.dark, 2)
        p.line([(50, 52), (62, 45)], f.dark, 2)
        p.line([(50, 52), (39, 61)], f.dark, 2)
        p.line([(50, 52), (61, 61)], f.dark, 2)
        p.solid(p.oval(50, 52, 5, 5), f.accent, f.light, line: 2.2)

    case (.sewing, 5):
        for x in [24, 69] as [CGFloat] { p.solid(p.poly([(x, 66), (x + 8, 66), (x + 6, 87), (x + 2, 87)]), 0xC99A62, 0x9A6B3C) }
        p.upholstery(p.box(14, 46, 72, 26, 9), f)
        p.upholstery(p.box(11, 31, 78, 23, 12), f)
        for x in [32, 50, 68] as [CGFloat] { p.fill(p.oval(x, 41, 2.4, 2.4), f.dark) }

    case (.sewing, 6):
        p.solid(p.poly([(26, 60), (32, 60), (30, 92), (25, 92)]), 0xC99A62, 0x9A6B3C)
        p.solid(p.poly([(68, 60), (74, 60), (75, 92), (70, 92)]), 0xC99A62, 0x9A6B3C)
        p.solid(p.box(25, 8, 7, 54, 3), 0xD9AE78, 0xA97A48)
        p.solid(p.box(68, 8, 7, 54, 3), 0xD9AE78, 0xA97A48)
        p.upholstery(p.box(28, 13, 44, 30, 10), f)
        p.upholstery(p.box(19, 53, 62, 16, 8), f)
        p.solid(p.box(21, 67, 58, 7, 3), 0xD9AE78, 0xA97A48)

    case (.sewing, _):
        for x in [18, 73] as [CGFloat] { p.solid(p.poly([(x, 80), (x + 9, 80), (x + 7, 94), (x + 2, 94)]), 0xC99A62, 0x9A6B3C) }
        let back = p.path { s in
            s.move(to: CGPoint(x: 18, y: 66))
            s.addCurve(to: CGPoint(x: 27, y: 9), control1: CGPoint(x: 12, y: 34), control2: CGPoint(x: 13, y: 13))
            s.addQuadCurve(to: CGPoint(x: 73, y: 9), control: CGPoint(x: 50, y: 0))
            s.addCurve(to: CGPoint(x: 82, y: 66), control1: CGPoint(x: 87, y: 13), control2: CGPoint(x: 88, y: 34))
            s.closeSubpath()
        }
        p.upholstery(back, f)
        for (x, y) in [(36, 24), (50, 21), (64, 24), (43, 37), (57, 37)] as [(CGFloat, CGFloat)] {
            p.fill(p.oval(x, y, 2.6, 2.6), f.dark)
        }
        p.upholstery(p.box(18, 64, 64, 21, 6), f)
        p.upholstery(p.box(24, 51, 52, 19, 9), f)
        p.upholstery(p.box(5, 43, 22, 41, 10), f)
        p.upholstery(p.box(73, 43, 22, 41, 10), f)

    case (.candle, 1):
        let drop = p.path { s in
            s.move(to: CGPoint(x: 50, y: 18))
            s.addCurve(to: CGPoint(x: 50, y: 84), control1: CGPoint(x: 64, y: 40), control2: CGPoint(x: 92, y: 84))
            s.addCurve(to: CGPoint(x: 50, y: 18), control1: CGPoint(x: 8, y: 84), control2: CGPoint(x: 36, y: 40))
        }
        p.solid(drop, 0xFFE3A3, 0xEDB04E)
        p.fill(p.oval(41, 60, 5, 9), 0xFFFFFF, 0.65)

    case (.candle, 2):
        p.line([(50, 46), (50, 38)], ink, 3)
        p.flame(50, 28, 0.95)
        p.solid(p.box(36, 45, 28, 40, 6), 0xFFF6E3, 0xF0D7AC)
        p.fill(p.box(56, 49, 6, 18, 3), 0xFFFFFF, 0.8)
        p.solid(p.oval(50, 86, 25, 6), 0xEBC795, 0xC99A62)

    case (.candle, 3):
        p.glow(50, 54, 48, 0xFFD36B, 0.55)
        p.fill(p.box(24, 30, 52, 56, 12), 0xEAF6F4, 0.6)
        p.solid(p.box(37, 58, 26, 25, 4), 0xFFF6E3, 0xF0D7AC, line: 2.2)
        p.flame(50, 50, 0.75)
        p.stroke(p.box(24, 30, 52, 56, 12))
        p.line([(31, 42), (31, 70)], 0xFFFFFF, 4, 0.9)
        p.solid(p.box(28, 20, 44, 11, 4), 0xE07A5F, 0xB9573F)
        p.line([(28, 26), (72, 26)], 0xFFF1D6, 2)

    case (.candle, 4):
        p.flame(50, 20, 1)
        p.solid(p.box(43, 33, 14, 34, 3), 0xFFF6E3, 0xF0D7AC)
        p.solid(p.oval(50, 67, 18, 5), 0xF2C667, 0xC9922F)
        p.solid(p.box(45, 69, 10, 13, 3), 0xF2C667, 0xC9922F)
        p.solid(p.oval(50, 85, 29, 8), 0xF2C667, 0xC9922F)
        p.stroke(p.oval(82, 80, 8, 8), ink, 8)
        p.stroke(p.oval(82, 80, 8, 8), 0xE3AC43, 4)

    case (.candle, 5):
        p.glow(50, 50, 50, 0xFFC65A, 0.8)
        p.line([(50, 4), (50, 14)], ink, 3)
        p.solid(p.oval(50, 50, 36, 33), 0xFFEFC2, 0xF6A95B)
        for rx in [12, 25] as [CGFloat] { p.stroke(p.oval(50, 50, rx, 33), 0xD9824A, 1.8, 0.8) }
        p.solid(p.box(35, 12, 30, 8, 3), 0xB9573F, 0x8F3F2C)
        p.solid(p.box(35, 80, 30, 8, 3), 0xB9573F, 0x8F3F2C)
        p.line([(50, 88), (50, 97)], 0xB9573F, 4)

    case (.candle, _):
        p.glow(50, 34, 50, 0xFFD36B, 0.85)
        p.line([(50, 40), (50, 88)], ink, 8)
        p.line([(50, 40), (50, 88)], 0xC99A62, 3.5)
        p.solid(p.oval(50, 91, 22, 5.5), 0xC99A62, 0x9A6B3C)
        p.upholstery(p.poly([(33, 8), (67, 8), (83, 43), (17, 43)]), f)
        p.line([(66, 43), (66, 55)], ink, 2)
        p.fill(p.oval(66, 57, 3, 3), 0xF2C667)

    case (.book, 1):
        p.rotated(-9) {
            p.solid(p.poly([(28, 16), (62, 16), (75, 29), (75, 84), (28, 84)]), 0xFFFDF5, 0xF1E4C8)
            p.solid(p.poly([(62, 16), (62, 29), (75, 29)]), 0xE4CFA4, 0xE4CFA4, line: 2.4)
            for (i, w) in [32, 34, 28, 33, 20].enumerated() {
                let y = 40 + CGFloat(i) * 9
                p.line([(35, y), (35 + CGFloat(w), y)], 0xB79F85, 2.4)
            }
        }

    case (.book, 2):
        p.rotated(6) {
            p.solid(p.box(25, 16, 52, 68, 5), 0x9CC3A6, 0x6E9A7C)
            p.fill(p.box(26.5, 17.5, 10, 65, 3), 0x5E8169)
            p.solid(p.box(43, 30, 27, 18, 3), 0xFFFDF5, 0xF1E4C8, line: 2)
            p.line([(48, 37), (65, 37)], 0xB79F85, 2)
            p.line([(48, 42), (60, 42)], 0xB79F85, 2)
            for y in [24, 37, 50, 63, 76] as [CGFloat] { p.line([(21, y), (30, y)], ink, 3) }
        }

    case (.book, 3):
        p.rotated(8) {
            p.solid(p.box(24, 22, 56, 66, 5), 0xFFFDF5, 0xE4CFA4)
            for y in [82, 85] as [CGFloat] { p.line([(34, y), (76, y)], 0xC7AE88, 1.4) }
            p.solid(p.box(22, 14, 56, 65, 5), 0xEE8E72, 0xC25F45)
            p.fill(p.box(23.5, 15.5, 9, 62, 3), 0x8F3F2C, 0.75)
            p.stroke(p.box(39, 21, 33, 51, 3), 0xFFE3A3, 1.8, 0.9)
            p.fill(p.path { s in
                s.move(to: CGPoint(x: 55.5, y: 57))
                s.addCurve(to: CGPoint(x: 55.5, y: 42), control1: CGPoint(x: 37, y: 46), control2: CGPoint(x: 47, y: 32))
                s.addCurve(to: CGPoint(x: 55.5, y: 57), control1: CGPoint(x: 64, y: 32), control2: CGPoint(x: 74, y: 46))
            }, 0xFFE3A3)
        }

    case (.book, 4):
        let rows: [(CGFloat, CGFloat, CGFloat, Int)] = [(14, 70, 72, 0), (20, 54, 62, 3), (12, 38, 66, 2), (24, 22, 54, 4)]
        for (x, y, w, k) in rows {
            p.solid(p.box(x, y, w, 16, 3), bookColors[k].0, bookColors[k].1)
            p.fill(p.box(x + w - 13, y + 3, 11.5, 10, 1), 0xFFF6E3)
            p.line([(x + 8, y + 2), (x + 8, y + 14)], 0xFFF1D6, 2)
        }

    case (.book, 5):
        for (i, h) in [34, 40, 30, 38, 33].enumerated() {
            p.bookSpine(19 + CGFloat(i) * 12.5, 62 - CGFloat(h), 12, CGFloat(h), bookColors[i].0, bookColors[i].1)
        }
        p.solid(p.box(10, 50, 80, 40, 3), 0xE3B987, 0xB9854F)
        p.line([(12, 63), (88, 63)], 0x8A5D33, 2.4)
        p.line([(12, 77), (88, 77)], 0x8A5D33, 2.4)
        p.solid(p.box(38, 54, 24, 7, 3.5), 0x6B4526, 0x6B4526, line: 1.5)

    case (.book, _):
        p.solid(p.box(13, 5, 74, 90, 4), 0xD9AE78, 0xA97A48)
        for (s, y) in ([12, 39, 66] as [CGFloat]).enumerated() {
            p.fill(p.box(19, y, 62, 23, 1), 0x7A5230)
            var x: CGFloat = 20
            for i in 0..<5 {
                let k = (i + s * 2) % 5
                let h = [19, 21, 16, 20, 17][(i * 2 + s) % 5]
                if s == 1, i == 3 { x += 2; p.upholstery(p.oval(x + 9, y + 14, 8.5, 8.5), f, line: 1.8); break }
                p.bookSpine(x, y + 23 - CGFloat(h), 10, CGFloat(h), bookColors[k].0, bookColors[k].1)
                x += 11.5
            }
            p.line([(17, y + 24), (83, y + 24)], ink, 2.2)
        }
    }
}

// MARK: - Producers and covers

private func drawProducer(_ p: Pen, _ chain: Chain) {
    switch chain {
    case .sewing:
        p.stroke(p.path { s in s.addArc(center: CGPoint(x: 50, y: 48), radius: 33, startAngle: .pi, endAngle: 0, clockwise: false) }, ink, 8)
        p.stroke(p.path { s in s.addArc(center: CGPoint(x: 50, y: 48), radius: 33, startAngle: .pi, endAngle: 0, clockwise: false) }, 0xC99A62, 3.5)
        p.upholstery(p.oval(36, 45, 17, 13), Fabric.all[2], line: 2.6)
        p.upholstery(p.oval(63, 45, 18, 12), Fabric.all[1], line: 2.6)
        p.line([(52, 46), (66, 20)], ink, 5)
        p.line([(52, 46), (66, 20)], 0xEBC795, 2)
        p.fill(p.oval(67, 18, 4.5, 4.5), 0xD9744F)
        let basket = p.poly([(11, 47), (89, 47), (80, 89), (20, 89)])
        p.fill(basket, from: 0xE8BE85, to: 0xB9854F)
        p.clipped(basket) {
            for row in 0..<5 {
                for col in 0..<10 where (row + col).isMultiple(of: 2) {
                    p.fill(p.box(10 + CGFloat(col) * 8.2, 50 + CGFloat(row) * 8.2, 8, 8, 2), 0x9A6B3C, 0.42)
                }
            }
        }
        p.stroke(basket)
        p.solid(p.box(8, 43, 84, 9, 4.5), 0xEBC795, 0xC99A62)

    case .candle:
        p.glow(50, 82, 40, 0xF58A3C, 0.5)
        p.line([(82, 46), (92, 38)], ink, 9)
        p.line([(82, 46), (92, 38)], 0x8F3F2C, 4.5)
        let pot = p.path { s in
            s.move(to: CGPoint(x: 12, y: 40))
            s.addLine(to: CGPoint(x: 88, y: 40))
            s.addCurve(to: CGPoint(x: 66, y: 88), control1: CGPoint(x: 88, y: 70), control2: CGPoint(x: 84, y: 88))
            s.addLine(to: CGPoint(x: 34, y: 88))
            s.addCurve(to: CGPoint(x: 12, y: 40), control1: CGPoint(x: 16, y: 88), control2: CGPoint(x: 12, y: 70))
        }
        p.solid(pot, 0xE58A6C, 0xAE4E37)
        p.solid(p.oval(50, 40, 40, 11), 0xFFE9B5, 0xF2BE5E)
        p.solid(p.path { s in
            s.move(to: CGPoint(x: 24, y: 47))
            s.addCurve(to: CGPoint(x: 33, y: 49), control1: CGPoint(x: 22, y: 70), control2: CGPoint(x: 34, y: 70))
            s.closeSubpath()
        }, 0xFFE3A3, 0xF2BE5E, line: 2.2)
        p.line([(58, 38), (70, 8)], ink, 7)
        p.line([(58, 38), (70, 8)], 0xEBC795, 3.5)
        p.line([(40, 24), (37, 16), (41, 9)], 0xFFFFFF, 3, 0.8)
        p.fill(p.oval(38, 62, 6, 10), 0xFFFFFF, 0.25)

    case .book:
        p.stroke(p.path { s in
            s.move(to: CGPoint(x: 18, y: 44))
            s.addCurve(to: CGPoint(x: 82, y: 44), control1: CGPoint(x: 22, y: -4), control2: CGPoint(x: 78, y: -4))
        }, ink, 8)
        p.stroke(p.path { s in
            s.move(to: CGPoint(x: 18, y: 44))
            s.addCurve(to: CGPoint(x: 82, y: 44), control1: CGPoint(x: 22, y: -4), control2: CGPoint(x: 78, y: -4))
        }, 0x9A6B3C, 3.5)
        p.rotated(-10) { p.solid(p.box(28, 20, 24, 34, 2), 0xFFFDF5, 0xF1E4C8, line: 2.4) }
        p.rotated(9) { p.solid(p.box(50, 20, 25, 34, 2), 0xF7D9C9, 0xE9B7A0, line: 2.4) }
        p.solid(p.box(10, 40, 80, 50, 12), 0x8DB8C9, 0x5D8FA5)
        let flap = p.path { s in
            s.move(to: CGPoint(x: 10, y: 48))
            s.addQuadCurve(to: CGPoint(x: 20, y: 40), control: CGPoint(x: 10, y: 40))
            s.addLine(to: CGPoint(x: 80, y: 40))
            s.addQuadCurve(to: CGPoint(x: 90, y: 48), control: CGPoint(x: 90, y: 40))
            s.addQuadCurve(to: CGPoint(x: 10, y: 48), control: CGPoint(x: 50, y: 92))
        }
        p.solid(flap, 0xA6CBD9, 0x73A3B8)
        p.solid(p.oval(50, 69, 6.5, 6.5), 0xF2C667, 0xC9922F, line: 2.4)
    }
}

private func drawCover(_ p: Pen, _ variant: Int) {
    let tones: [(UInt32, UInt32, UInt32)] = [(0xD8CBB8, 0xB9A78F, 0x8F7C66), (0xCBD2C4, 0xA5B09D, 0x7B8873), (0xDCC5BB, 0xBC9F93, 0x927468)]
    let t = tones[variant % tones.count]
    let lump = p.path { s in
        s.move(to: CGPoint(x: 8, y: 88))
        s.addCurve(to: CGPoint(x: 30, y: 20), control1: CGPoint(x: 8, y: 56), control2: CGPoint(x: 12, y: 24))
        s.addCurve(to: CGPoint(x: 72, y: 18), control1: CGPoint(x: 44, y: 12), control2: CGPoint(x: 58, y: 13))
        s.addCurve(to: CGPoint(x: 92, y: 88), control1: CGPoint(x: 90, y: 24), control2: CGPoint(x: 92, y: 56))
        s.addQuadCurve(to: CGPoint(x: 71, y: 86), control: CGPoint(x: 81, y: 80))
        s.addQuadCurve(to: CGPoint(x: 50, y: 88), control: CGPoint(x: 60, y: 95))
        s.addQuadCurve(to: CGPoint(x: 29, y: 86), control: CGPoint(x: 40, y: 80))
        s.addQuadCurve(to: CGPoint(x: 8, y: 88), control: CGPoint(x: 18, y: 95))
    }
    p.fill(lump, from: t.0, to: t.1)
    p.clipped(lump) {
        for k in -4..<8 {
            let x = CGFloat(k) * 18
            p.line([(x, 0), (x + 60, 100)], t.2, 1.6, 0.5)
            p.line([(x + 60, 0), (x, 100)], t.2, 1.6, 0.5)
        }
        p.fill(p.oval(38, 30, 18, 8), 0xFFFFFF, 0.3)
    }
    p.stroke(lump, t.2, 3)
}

private func drawLadybug(_ p: Pen) {
    for (a, b) in [((24, 46), (12, 38)), ((20, 60), (7, 60)), ((26, 74), (15, 84)), ((76, 46), (88, 38)), ((80, 60), (93, 60)), ((74, 74), (85, 84))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] {
        p.line([a, b], ink, 4)
    }
    p.line([(42, 20), (34, 8)], ink, 3)
    p.line([(58, 20), (66, 8)], ink, 3)
    p.fill(p.oval(34, 8, 3, 3), ink)
    p.fill(p.oval(66, 8, 3, 3), ink)
    p.solid(p.oval(50, 28, 20, 15), 0x6B4A39, 0x3A271D)
    p.fill(p.oval(42, 23, 4.5, 4.5), 0xFFFFFF)
    p.fill(p.oval(58, 23, 4.5, 4.5), 0xFFFFFF)
    p.fill(p.oval(43, 22, 2.2, 2.2), ink)
    p.fill(p.oval(57, 22, 2.2, 2.2), ink)
    p.solid(p.oval(50, 60, 34, 31), 0xF46B4E, 0xC93A2B)
    p.line([(50, 30), (50, 90)], ink, 3)
    for (x, y, r) in [(35, 49, 5.5), (65, 49, 5.5), (30, 66, 5), (70, 66, 5), (41, 77, 4.5), (59, 77, 4.5)] as [(CGFloat, CGFloat, CGFloat)] {
        p.fill(p.oval(x, y, r, r), ink)
    }
    p.fill(p.oval(36, 40, 7, 3.5), 0xFFFFFF, 0.6)
}

// MARK: - Characters and room

private func drawCat(_ p: Pen, _ pose: CatPose) {
    let light: UInt32 = 0xF7B267, dark: UInt32 = 0xE08A3C, stripe: UInt32 = 0xB9652A

    func head(_ x: CGFloat, _ y: CGFloat, asleep: Bool) {
        p.solid(p.poly([(x - 17, y - 4), (x - 15, y - 21), (x - 3, y - 13)]), light, dark)
        p.solid(p.poly([(x + 17, y - 4), (x + 15, y - 21), (x + 3, y - 13)]), light, dark)
        p.solid(p.oval(x, y, 18, 15), light, dark)
        p.fill(p.oval(x, y + 6, 9, 6), 0xFFF1E0)
        for dx in [-4, 0, 4] as [CGFloat] { p.line([(x + dx, y - 13), (x + dx, y - 8)], stripe, 2.2) }
        if asleep {
            for s in [-1, 1] as [CGFloat] {
                p.stroke(p.path { q in
                    q.move(to: CGPoint(x: x + s * 11, y: y - 1))
                    q.addQuadCurve(to: CGPoint(x: x + s * 4, y: y - 1), control: CGPoint(x: x + s * 7.5, y: y + 4))
                }, ink, 2.2)
            }
        } else {
            p.fill(p.oval(x - 7, y - 1, 2.6, 3.4), ink)
            p.fill(p.oval(x + 7, y - 1, 2.6, 3.4), ink)
        }
        p.fill(p.poly([(x - 2.4, y + 3), (x + 2.4, y + 3), (x, y + 6)]), 0xC25F45)
        for s in [-1, 1] as [CGFloat] {
            p.line([(x + s * 11, y + 5), (x + s * 22, y + 3)], ink, 1.2, 0.7)
            p.line([(x + s * 11, y + 8), (x + s * 21, y + 9)], ink, 1.2, 0.7)
        }
    }

    switch pose {
    case .walkA, .walkB:
        let d: CGFloat = pose == .walkA ? 5 : -5
        let tail = p.path { s in
            s.move(to: CGPoint(x: 80, y: 56))
            s.addCurve(to: CGPoint(x: 90, y: 20 + d), control1: CGPoint(x: 98, y: 52), control2: CGPoint(x: 82, y: 32))
        }
        p.stroke(tail, ink, 11)
        p.stroke(tail, dark, 6)
        for (x, k) in [(38, 1), (48, -1), (68, 1), (78, -1)] as [(CGFloat, CGFloat)] {
            p.solid(p.poly([(x - 4, 66), (x + 4, 66), (x + 3.5 + d * k, 90), (x - 3.5 + d * k, 90)]), light, dark, line: 2.6)
        }
        p.solid(p.box(30, 46, 54, 27, 13), light, dark)
        for x in [54, 62, 70] as [CGFloat] { p.line([(x, 48), (x, 58)], stripe, 3) }
        head(26, 45, asleep: false)
    case .sit:
        let tail = p.path { s in
            s.move(to: CGPoint(x: 68, y: 84))
            s.addCurve(to: CGPoint(x: 86, y: 58), control1: CGPoint(x: 92, y: 88), control2: CGPoint(x: 94, y: 70))
        }
        p.stroke(tail, ink, 11)
        p.stroke(tail, dark, 6)
        p.solid(p.path { s in
            s.move(to: CGPoint(x: 27, y: 90))
            s.addCurve(to: CGPoint(x: 50, y: 38), control1: CGPoint(x: 22, y: 64), control2: CGPoint(x: 34, y: 38))
            s.addCurve(to: CGPoint(x: 73, y: 90), control1: CGPoint(x: 66, y: 38), control2: CGPoint(x: 78, y: 64))
            s.closeSubpath()
        }, light, dark)
        p.fill(p.oval(50, 71, 11, 15), 0xFFF1E0)
        head(50, 34, asleep: false)
    case .curl:
        p.solid(p.oval(52, 64, 38, 22), light, dark)
        for x in [58, 67, 76] as [CGFloat] { p.line([(x, 46), (x + 3, 57)], stripe, 3) }
        let tail = p.path { s in
            s.move(to: CGPoint(x: 86, y: 70))
            s.addCurve(to: CGPoint(x: 40, y: 82), control1: CGPoint(x: 82, y: 92), control2: CGPoint(x: 56, y: 90))
        }
        p.stroke(tail, ink, 12)
        p.stroke(tail, dark, 7)
        head(30, 60, asleep: true)
    }
}

private func drawFace(_ p: Pen, _ person: Person) {
    switch person {
    case .cat:
        p.fill(p.oval(50, 50, 48, 48), 0xDCE8D6)
        p.c.saveGState()
        p.c.translateBy(x: -28, y: 4)
        p.c.scaleBy(x: 1.56, y: 1.56)
        p.clipped(p.box(10, 8, 80, 42, 0)) { drawCat(p, .sit) }
        p.c.restoreGState()
    case .robin, .sam:
        let robin = person == .robin
        p.fill(p.oval(50, 50, 48, 48), robin ? 0xFBE0C4 : 0xD5E5EC)
        p.clipped(p.oval(50, 50, 48, 48)) {
            p.solid(p.box(20, 80, 60, 40, 18), robin ? 0x93B08A : 0xE07A5F, robin ? 0x6B8A66 : 0xB9573F)
            if robin { p.solid(p.box(20, 22, 60, 62, 26), 0x8A4B2E, 0x63321D) }
            p.solid(p.oval(50, 52, 24, 26), robin ? 0xFFDDBF : 0xE3B08A, robin ? 0xF6C39C : 0xCF9468)
            let hair = p.path { s in
                s.move(to: CGPoint(x: 24, y: 50))
                s.addCurve(to: CGPoint(x: 76, y: 50), control1: CGPoint(x: 20, y: 8), control2: CGPoint(x: 80, y: 8))
                s.addCurve(to: CGPoint(x: 24, y: 50), control1: CGPoint(x: 66, y: 30), control2: CGPoint(x: 44, y: 44))
            }
            p.solid(hair, robin ? 0x8A4B2E : 0x4A3A33, robin ? 0x63321D : 0x2E231E)
        }
        for x in [41, 59] as [CGFloat] {
            p.fill(p.oval(x, 54, 2.8, 3.6), ink)
            p.fill(p.oval(x + (x < 50 ? -5 : 5), 62, 4, 2.6), 0xE8958C, 0.55)
        }
        p.stroke(p.path { s in
            s.move(to: CGPoint(x: 43, y: 65))
            s.addQuadCurve(to: CGPoint(x: 57, y: 65), control: CGPoint(x: 50, y: 72))
        }, ink, 2.6)
    }
}

private func drawWindow(_ p: Pen) {
    p.solid(p.box(12, 6, 76, 82, 6), 0xFFFDF5, 0xEBDCC0)
    let glass = p.box(19, 13, 62, 68, 3)
    p.fill(glass, from: 0xBFE0EA, to: 0xFCE7C8)
    p.clipped(glass) {
        p.fill(p.oval(62, 32, 9, 9), 0xFFE9A8)
        p.fill(p.oval(30, 84, 34, 20), 0xA9C79A)
        p.fill(p.oval(72, 88, 32, 22), 0x8FB383)
    }
    p.stroke(glass, 0xC7AE88, 2.5)
    p.line([(50, 13), (50, 81)], 0xFFFDF5, 5)
    p.line([(19, 46), (81, 46)], 0xFFFDF5, 5)
    p.solid(p.box(6, 86, 88, 9, 3), 0xFFFDF5, 0xE4CFA4)
}
