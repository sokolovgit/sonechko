import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SpriteKit
import SwiftUI

/// Draws sprites on demand and keeps them. Drawing one takes about a millisecond, so there are no image files.
final class ArtStore: BoardArt {
    static let shared = ArtStore()

    private struct Key: Hashable { let sprite: Sprite, pixels: Int, boil: Int }
    private var images: [Key: CGImage] = [:]
    private var textures: [Key: SKTexture] = [:]
    let scale: CGFloat = 3
    /// The family's own cat also walks on the board.
    var cat = CatLook()

    func cgImage(_ sprite: Sprite, _ points: CGFloat, boil: Int = 0, keep: Bool = true) -> CGImage? {
        let key = Key(sprite: sprite, pixels: Int((points * scale).rounded()), boil: boil)
        if let hit = images[key] { return hit }
        let image = sprite.image(width: points, scale: scale, boil: boil)
        if keep { images[key] = image }
        return image
    }

    func texture(_ sprite: Sprite, _ points: CGFloat, boil: Int = 0) -> SKTexture {
        let key = Key(sprite: sprite, pixels: Int((points * scale).rounded()), boil: boil)
        if let hit = textures[key] { return hit }
        let texture = cgImage(sprite, points, boil: boil, keep: false).map { SKTexture(cgImage: $0) } ?? SKTexture()
        textures[key] = texture
        return texture
    }

    /// Frames of an animation, drawn off the main thread.
    func frames(_ sprites: [Sprite], _ points: CGFloat) async -> [SKTexture] {
        let keys = sprites.map { Key(sprite: $0, pixels: Int((points * scale).rounded()), boil: 0) }
        if keys.allSatisfy({ textures[$0] != nil }) { return keys.compactMap { textures[$0] } }
        let density = scale
        let drawn = await Task.detached(priority: .userInitiated) { sprites.map { Drawn(image: $0.image(width: points, scale: density)) } }.value
        for (key, d) in zip(keys, drawn) where textures[key] == nil { textures[key] = d.image.map { SKTexture(cgImage: $0) } }
        return keys.compactMap { textures[$0] }
    }

    /// CGImage never changes once made, so it's safe to hand between threads.
    private struct Drawn: @unchecked Sendable { let image: CGImage? }

    /// Forgets big pictures that can be drawn again.
    func trim(keeping keep: (Sprite) -> Bool) {
        textures = textures.filter { keep($0.key.sprite) }
        images = images.filter { keep($0.key.sprite) }
    }

    // MARK: BoardArt

    func texture(_ picture: BoardPicture, _ points: CGFloat) -> SKTexture {
        switch picture {
        case let .item(id, boil): texture(Sprite.item(id.rawValue), points, boil: boil)
        case let .cover(v): texture(Sprite.cover(v), points)
        case .tissue: texture(Sprite.tissue, points)
        case let .mat(_, ready): texture(Sprite.mat(ready: ready), points)
        case .doily: texture(Sprite.mat(ready: false), points)
        case let .shut(variant, chapter): texture(Sprite.extra(.box(variant, chapter: chapter)), points)
        case .bubble: texture(Sprite.bubble, points)
        case let .ladybug(open, frame): texture(Sprite.ladybug(open: open, frame), points)
        case let .tray(columns, rows): texture(Sprite.ornament(.tray(columns: columns, rows: rows)), points)
        case .shadow: texture(Sprite.ornament(.shadow), points)
        case .spark: texture(Sprite.ornament(.spark), points)
        case .petal: texture(Sprite.ornament(.petal), points)
        case .ring: texture(Sprite.ornament(.ring), points)
        case .selection: texture(Sprite.ornament(.selection), points)
        case .tick: texture(Sprite.ornament(.tick), points)
        case .sleep: texture(Sprite.ornament(.sleep), points)
        case .glow: texture(Sprite.ornament(.halo), points)
        case let .dial(step): texture(Sprite.ornament(.dial(step)), points)
        case .sunBadge: texture(Sprite.ornament(.sunBadge), points)
        case .doubleBadge: texture(Sprite.extra(.doubleBadge), points)
        case .freeBadge: texture(Sprite.extra(.freeBadge), points)
        case let .warmth(step): texture(Sprite.extra(.warmth(step)), points)
        case let .sunlight(rows): texture(Sprite.extra(.sunlight(rows: rows)), points)
        case .lamplight: texture(Sprite.extra(.lamplight), points)
        case let .butterfly(frame): texture(Sprite.extra(.butterfly(frame)), points)
        case let .cat(act, frame): texture(Sprite.cat(cat, act == .walk ? .walk : .sleep, frame), points)
        }
    }

    func label(_ text: String, size: CGFloat, tone: BoardTone) -> NSAttributedString {
        let color: Tone = switch tone {
        case .plain: Hue.ink
        case .hot: 0xD0613F
        case .warning: 0xB4543F
        case .good: 0x5E7F48
        }
        return NSAttributedString(string: text, attributes: [
            .font: Lettering.ui(size, 800), .foregroundColor: UIColor(cgColor: color.cg),
            .strokeColor: UIColor(cgColor: Hue.white.cg), .strokeWidth: -14,
        ])
    }

    func sparkTones(for item: ItemID) -> [UIColor] {
        let tones: [Tone] = switch item.rawValue.split(separator: ".").first {
        case "cloth", "sew": [Hue.rose, Hue.cream, Hue.sky]
        case "wood", "bench": [Hue.sand, Hue.honey, Hue.wood]
        case "light", "pot", "sun", "star", "coin": [Hue.sunshine, Hue.white, Hue.apricot]
        case "green", "can": [Hue.leaf, Hue.sage, Hue.sunshine]
        case "clay", "hutch", "gem": [Hue.sky, Hue.white, Hue.teal]
        case "bake", "oven", "berry": [Hue.apricot, Hue.cream, Hue.terracotta]
        case "bloom", "wool": [Hue.rose, Hue.white, Hue.lilac]
        case "curio", "trunk": [Hue.brass, Hue.cream, Hue.teal]
        default: [Hue.terracotta, Hue.teal, Hue.sunshine]
        }
        return tones.map { UIColor(cgColor: $0.cg) }
    }
}

/// The two typefaces: Shantell Sans for everything, Caveat for handwritten notes. Both cover Cyrillic.
enum Lettering {
    private static var cache: [String: UIFont] = [:]

    static func ui(_ size: CGFloat, _ weight: CGFloat = 600) -> UIFont { font("ShantellSans", size, weight) }
    static func note(_ size: CGFloat) -> UIFont { font("Caveat", size, 600) }

    private static func font(_ family: String, _ size: CGFloat, _ weight: CGFloat) -> UIFont {
        let key = "\(family)-\(size)-\(weight)"
        if let hit = cache[key] { return hit }
        let axis = 2_003_265_652 // 'wght'
        let name = family == "Caveat" ? "Caveat-Regular" : "ShantellSans-Light"
        let base = UIFont(name: name, size: size) ?? UIFont(name: family, size: size) ?? .systemFont(ofSize: size, weight: .semibold)
        let descriptor = base.fontDescriptor.addingAttributes([UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [axis: weight]])
        let made = UIFont(descriptor: descriptor, size: size)
        cache[key] = made
        return made
    }
}

extension Booster {
    var picture: Sprite {
        switch self {
        case .joker: .item("joker.1")
        case .scissors: .item("scissors.1")
        case .paws: .extra(.paws)
        case .jar: .item("ladybug.1")
        }
    }
    var name: String {
        switch self {
        case .joker: "Rainbow thread"
        case .scissors: "Scissors"
        case .paws: "Helping paws"
        case .jar: "Ladybug jar"
        }
    }
    var note: String {
        switch self {
        case .joker: "Raises any one thing by a level."
        case .scissors: "Cut a thing into two of the level below."
        case .paws: "The cat walks over the board and merges up to 40 pairs."
        case .jar: "40 taps that cost nothing and give one level more."
        }
    }
}

extension Font {
    static func ui(_ size: CGFloat, _ weight: CGFloat = 600) -> Font { Font(Lettering.ui(size, weight)) }
    static func note(_ size: CGFloat) -> Font { Font(Lettering.note(size)) }
}

extension Color {
    init(_ tone: Tone) { self.init(cgColor: tone.cg) }
    static let ink = Color(Hue.ink)
    static let soft = Color(Hue.ink.mixed(Hue.cream, 0.35))
    static let paper = Color(0xFFF8E8 as Tone)
    static let linen = Color(0xF4E5C8 as Tone)
}

/// A sprite as a SwiftUI view, `width` points wide.
struct Art: View {
    let sprite: Sprite
    let width: CGFloat
    var boil = 0
    init(_ sprite: Sprite, _ width: CGFloat, boil: Int = 0) {
        self.sprite = sprite
        self.width = width
        self.boil = boil
    }
    init(_ icon: Icon, _ width: CGFloat) { self.init(.icon(icon), width) }
    init(_ item: ItemID, _ width: CGFloat) { self.init(.item(item.rawValue), width) }

    var body: some View {
        let height = width * sprite.canvas.height / sprite.canvas.width
        Group {
            if let image = ArtStore.shared.cgImage(sprite, width, boil: boil) { Image(decorative: image, scale: ArtStore.shared.scale).resizable() } else { Color.clear }
        }
        .frame(width: width, height: height)
    }
}
