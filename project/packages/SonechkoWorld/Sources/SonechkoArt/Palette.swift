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
    public static let straw: Tone = 0xE9D3A0
    public static let silver: Tone = 0xD5D5D3
    public static let starlight: Tone = 0x7FAFDB
    /// Behind a window: somebody, or nobody.
    public static let lamplight: Tone = 0xFFE7B0
    public static let unlit: Tone = 0x8B86A0

    /// The board: dark cells, light cells and what shows between them.
    public static let sageDark: Tone = 0xD0DCD0
    public static let sagePale: Tone = 0xD7E1D6
    public static let sageGap: Tone = 0xE1E7DD
}

/// The paints of one family of goods. They cover about half of every thing it makes, so a glance is enough to tell families apart.
/// White, cream, straw, brass and silver belong to nobody and go with all of them.
public struct PaintBox: Hashable, Sendable {
    public let main: Tone, deep: Tone, pale: Tone

    public static let cloth = PaintBox(main: 0xFDC8C1, deep: 0xF2A9A3, pale: 0xFFE3DB)
    public static let wood = PaintBox(main: 0x8C6635, deep: 0x6B4A2A, pale: 0xB08A55)
    public static let light = PaintBox(main: 0xFDE895, deep: 0xF2CC5C, pale: 0xFFF5CC)
    public static let green = PaintBox(main: 0x97C388, deep: 0x6FA365, pale: 0xC0DDB2)
    public static let clay = PaintBox(main: 0x94CFE7, deep: 0x5FA9CC, pale: 0xC9E8F2)
    public static let bake = PaintBox(main: 0xDE9B4C, deep: 0xBC7531, pale: 0xF0C287)
    public static let wool = PaintBox(main: 0x589A90, deep: 0x3B786F, pale: 0x8CC0B5)
    public static let toy = PaintBox(main: 0xCB725E, deep: 0xA6503F, pale: 0xE39C86)
    public static let paper = PaintBox(main: 0x3B68A1, deep: 0x294C7C, pale: 0x7497C6)
    public static let curio = PaintBox(main: 0x63536C, deep: 0x463A4E, pale: 0x8F7E99)
    public static let bloom = PaintBox(main: 0xA892D5, deep: 0x846CB8, pale: 0xCFC0EC)
    public static let party = PaintBox(main: 0xEC7CA5, deep: 0xCF5585, pale: 0xF8B0C8)
    public static let berry = PaintBox(main: 0x972F43, deep: 0x711F32, pale: 0xBE5566)

    /// Coins. Not a family, but as easy to spot.
    public static let copper = PaintBox(main: 0xDB9468, deep: 0xB9683C, pale: 0xF3C6A2)

    /// By the id of the chain they paint.
    public static let chains: [String: PaintBox] = [
        "cloth": cloth, "wood": wood, "light": light, "green": green, "clay": clay, "bake": bake, "wool": wool,
        "toy": toy, "paper": paper, "curio": curio, "bloom": bloom, "party": party, "berry": berry,
    ]

    /// What a producer makes, by its item id. The second family joins at the second working level, which is tier 5.
    public static func made(by producer: String) -> [PaintBox] {
        let parts = producer.split(separator: "."), tier = parts.count > 1 ? Int(parts[1]) ?? 1 : 1
        let boxes: [PaintBox] = switch parts.first {
        case "sew": [cloth, wool]
        case "bench": [wood, toy]
        case "pot": [light]
        case "hutch": [clay]
        case "oven": [bake]
        case "can": [green, bloom]
        case "trunk": [curio, paper]
        case "fun": [party]
        default: []
        }
        return tier > 4 ? boxes : Array(boxes.prefix(1))
    }

    /// The colours of an item's sparks. The first one also tints the ring around a merge.
    public static func sparks(of item: String) -> [Tone] {
        let chain = String(item.prefix { $0 != "." }), boxes = chains[chain].map { [$0] } ?? made(by: item)
        if !boxes.isEmpty { return boxes.map(\.main) + boxes.map(\.pale) + boxes.map(\.deep) + [Hue.white] }
        return switch chain {
        case "coin": [copper.main, copper.pale, copper.deep, Hue.white]
        case "sun": [Hue.sunshine, Hue.white, Hue.honey]
        case "gem": [clay.main, Hue.white, clay.deep]
        case "star": [Hue.starlight, Hue.white, clay.pale]
        case "parcel": [toy.main, Hue.white, paper.main]
        default: [toy.main, Hue.sunshine, green.main, clay.main, bloom.main]
        }
    }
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

extension Fabric {
    init(_ base: Tone, _ pattern: Pattern, accent: Tone = Hue.white) { self.init(name: "", base: base, accent: accent, pattern: pattern) }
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
