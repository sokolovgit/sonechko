import CoreGraphics
import Foundation
import HearthInk

/// The colours of Sonechko: dusty, warm, a little faded.
public enum Hue {
    public static let ink: Tone = 0x6A4638
    public static let white: Tone = 0xFFFBF1
    public static let cream: Tone = 0xFAF0DC
    public static let oat: Tone = 0xEADABD
    public static let sand: Tone = 0xDCC29A
    public static let honey: Tone = 0xEDBE66
    public static let apricot: Tone = 0xF1AE82
    public static let terracotta: Tone = 0xDC8466
    public static let brick: Tone = 0xB96350
    public static let rose: Tone = 0xE8A49C
    public static let blush: Tone = 0xF5CBBD
    public static let plum: Tone = 0x9E7388
    public static let lilac: Tone = 0xC0AACB
    public static let sky: Tone = 0xB4D4DA
    public static let teal: Tone = 0x7DB0AB
    public static let sea: Tone = 0x618E98
    public static let sage: Tone = 0xB0C397
    public static let leaf: Tone = 0x97B873
    public static let moss: Tone = 0x7F9A66
    public static let forest: Tone = 0x5E7F58
    public static let wood: Tone = 0xD0A273
    public static let bark: Tone = 0xA67A55
    public static let walnut: Tone = 0x805A44
    public static let slate: Tone = 0x8E97A0
    public static let iron: Tone = 0x6B6670
    public static let brass: Tone = 0xDDB25E
    public static let sunshine: Tone = 0xFFD66E
}

/// A cloth pattern with its colours. The three styles of soft furniture.
public struct Fabric: Sendable {
    public enum Pattern: Sendable { case plain, stripes, flowers, gingham, dots }
    public let name: String
    public let base: Tone, accent: Tone
    public let pattern: Pattern

    public static let honey = Fabric(name: "Honey", base: 0xEFC272, accent: 0xFFF0CB, pattern: .dots)
    public static let sage = Fabric(name: "Sage", base: 0xB0C397, accent: 0xF4F1DD, pattern: .stripes)
    public static let rose = Fabric(name: "Rose", base: 0xECAFA5, accent: 0xFFF6E8, pattern: .flowers)
    public static let sky = Fabric(name: "Sky", base: 0xA9C9D2, accent: 0xF3F3E6, pattern: .gingham)
    public static let styles = [honey, sage, rose]
}

extension Pen {
    /// Fills a shape with cloth: pattern, shade, outline.
    func cloth(_ p: CGPath, _ f: Fabric, scale: CGFloat = 1, shade: CGFloat = 0.14, line: CGFloat = 1) {
        let b = p.boundingBoxOfPath
        shape(p, f.base, shade: shade, line: line) {
            let wander = self.wander
            self.wander = 0.3
            switch f.pattern {
            case .plain: break
            case .stripes:
                for x in stride(from: b.minX + 3 * scale, to: b.maxX, by: 9 * scale) { paint(box(x, b.minY - 2, 3.4 * scale, b.height + 4, 0), f.accent.alpha(0.75)) }
            case .gingham:
                for x in stride(from: b.minX, to: b.maxX, by: 10 * scale) { paint(box(x, b.minY - 2, 5 * scale, b.height + 4, 0), f.accent.alpha(0.42)) }
                for y in stride(from: b.minY, to: b.maxY, by: 10 * scale) { paint(box(b.minX - 2, y, b.width + 4, 5 * scale, 0), f.accent.alpha(0.42)) }
            case .dots:
                var row = 0
                for y in stride(from: b.minY + 4 * scale, to: b.maxY + 3, by: 8 * scale) {
                    for x in stride(from: b.minX + (row.isMultiple(of: 2) ? 4 : 9) * scale, to: b.maxX + 3, by: 10 * scale) { dot(x, y, 1.5 * scale, f.accent.alpha(0.85)) }
                    row += 1
                }
            case .flowers:
                var row = 0
                for y in stride(from: b.minY + 5 * scale, to: b.maxY + 4, by: 10 * scale) {
                    for x in stride(from: b.minX + (row.isMultiple(of: 2) ? 5 : 12) * scale, to: b.maxX + 4, by: 14 * scale) {
                        for k in 0..<5 {
                            let a = CGFloat(k) * 2 * .pi / 5 - 0.3
                            dot(x + cos(a) * 2.1 * scale, y + sin(a) * 2.1 * scale, 1.55 * scale, f.accent)
                        }
                        dot(x, y, 1.2 * scale, Hue.honey)
                    }
                    row += 1
                }
            }
            self.wander = wander
        }
    }

    func wood(_ p: CGPath, _ color: Tone = Hue.wood, grain: Int = 2, vertical: Bool = false, shade: CGFloat = 0.14) {
        let b = p.boundingBoxOfPath
        shape(p, color, shade: shade) {
            for k in 0..<grain {
                let t = (CGFloat(k) + 0.6) / CGFloat(grain) + 0.05
                if vertical {
                    line([(b.minX + b.width * t, b.minY + b.height * 0.12), (b.minX + b.width * t + 0.8, b.maxY - b.height * 0.18)], 0.45, color.deep.alpha(0.55))
                } else {
                    line([(b.minX + b.width * 0.1, b.minY + b.height * t), (b.maxX - b.width * 0.16, b.minY + b.height * t + 0.6)], 0.45, color.deep.alpha(0.55))
                }
            }
        }
    }
}
