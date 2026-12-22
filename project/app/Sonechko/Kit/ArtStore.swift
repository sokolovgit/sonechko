import HearthCore
import HearthInk
import HearthPuppet
import HearthStage
import SonechkoArt
import SpriteKit
import SwiftUI

/// Draws sprites on demand and keeps the ones that are looked at. Drawing one takes about a millisecond, so there are no image files.
final class ArtStore: BoardArt {
    static let shared = ArtStore()

    private struct Key: Hashable { let sprite: Sprite, pixels: Int, boil: Int }
    private struct StillKey: Hashable { let subject: Still.Subject, pixels: Int }
    private var images = Shelf<Key, CGImage>(), textures = Shelf<Key, SKTexture>(), stills = Shelf<StillKey, CGImage>()
    let scale: CGFloat = 3
    /// The family's own cat also walks on the board.
    var cat = CatLook()

    func cgImage(_ sprite: Sprite, _ points: CGFloat, boil: Int = 0, keep: Bool = true) -> CGImage? {
        let key = Key(sprite: sprite, pixels: Int((points * scale).rounded()), boil: boil)
        if let hit = images[key] { return hit }
        let image = sprite.image(width: points, scale: scale, boil: boil)
        if keep, let image { images.put(image, for: key, pixels: image.width * image.height) }
        return image
    }

    func texture(_ sprite: Sprite, _ points: CGFloat, boil: Int = 0) -> SKTexture {
        let key = Key(sprite: sprite, pixels: Int((points * scale).rounded()), boil: boil)
        if let hit = textures[key] { return hit }
        guard let image = cgImage(sprite, points, boil: boil, keep: false) else { return SKTexture() }
        let texture = SKTexture(cgImage: image)
        textures.put(texture, for: key, pixels: image.width * image.height)
        return texture
    }

    /// Frames of an animation, drawn off the main thread.
    func frames(_ sprites: [Sprite], _ points: CGFloat) async -> [SKTexture] {
        let keys = sprites.map { Key(sprite: $0, pixels: Int((points * scale).rounded()), boil: 0) }
        let known = keys.compactMap { textures[$0] }
        if known.count == keys.count { return known }
        return zip(keys, await draw(sprites, points)).compactMap { key, d in
            if let hit = textures[key] { return hit }
            guard let image = d.image else { return nil }
            let texture = SKTexture(cgImage: image)
            textures.put(texture, for: key, pixels: image.width * image.height)
            return texture
        }
    }

    /// Draws whatever isn't there yet off the main thread, so that nobody has to wait for it later.
    func prepare(_ sprites: [Sprite], _ points: CGFloat) {
        let missing = Array(Set(sprites)).filter { textures[Key(sprite: $0, pixels: Int((points * scale).rounded()), boil: 0)] == nil }
        if !missing.isEmpty { Task { _ = await frames(missing, points) } }
    }

    /// Draws off the main thread too, but keeps nothing: for big pictures that change with every colour she tries.
    func fresh(_ sprites: [Sprite], _ points: CGFloat) async -> [SKTexture] { await draw(sprites, points).compactMap { $0.image.map { SKTexture(cgImage: $0) } } }

    /// One big picture, drawn off the main thread and not kept.
    func picture(_ sprite: Sprite, _ points: CGFloat) async -> CGImage? { await draw([sprite], points).first?.image }

    /// CGImage never changes once made, so it's safe to hand between threads.
    private struct Drawn: @unchecked Sendable { let image: CGImage? }

    private func draw(_ sprites: [Sprite], _ points: CGFloat) async -> [Drawn] {
        let density = scale
        return await Task.detached(priority: .userInitiated) { sprites.map { Drawn(image: $0.image(width: points, scale: density)) } }.value
    }

    /// A picture of a living figure, made of the same solids as the figure itself.
    func still(_ subject: Still.Subject, _ points: CGFloat) -> CGImage? {
        let key = StillKey(subject: subject, pixels: Int((points * scale).rounded()))
        if let hit = stills[key] { return hit }
        let image: CGImage?
        switch subject {
        case let .clothes(c):
            let doll = Mannequin([c])
            image = Portrait.image(doll, box: doll.box, width: points, scale: scale)
        case let .somebody(model, mood, heading, crop, act):
            let puppet = model.puppet()
            if let person = puppet as? any Somebody {
                person.mood = mood
                person.interest = .us
                person.settle(at: .zero, heading: Float(heading), act)
            }
            if let cat = puppet as? CatLife {
                cat.interest = .us
                cat.settle(at: .zero, heading: Float(heading) - 25)
            }
            for _ in 0..<36 { _ = puppet.live(1 / 60) }
            image = Portrait.image(puppet, box: crop.box(model), width: points, scale: scale)
        }
        if let image { stills.put(image, for: key, pixels: image.width * image.height) }
        return image
    }

    /// Drops everything nobody is showing right now.
    func forget() {
        stills = Shelf()
        images = Shelf()
        textures = Shelf()
    }

    // MARK: BoardArt

    func texture(_ picture: BoardPicture, _ points: CGFloat) -> SKTexture {
        switch picture {
        case let .item(id, boil): texture(Sprite.item(id.rawValue), points, boil: boil)
        case let .cover(v): texture(Sprite.cover(v), points)
        case .tissue: texture(Sprite.tissue, points)
        case let .mat(id, ready): texture(Sprite.mat(id.rawValue, ready: ready), points)
        case .doily: texture(Sprite.doily, points)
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
        case .lamplight: texture(Sprite.extra(.lamplight), points)
        case let .pieces(bits): texture(Sprite.ornament(.buttons(bits)), points)
        case .boxFront: texture(Sprite.extra(.boxFront), points)
        case let .dig(picture): texture(Sprite(picture), points)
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

    func sparkTones(for item: ItemID) -> [UIColor] { PaintBox.sparks(of: item.rawValue).map { UIColor(cgColor: $0.cg) } }
}

/// Keeps what was used last and lets go of the rest. Whatever is on screen holds on to its own picture, so nothing disappears.
private struct Shelf<Key: Hashable, Value> {
    /// 28 million pixels are about 110 MB.
    private static var most: Int { 28_000_000 }
    private var all: [Key: (value: Value, pixels: Int, used: Int)] = [:]
    private var clock = 0, pixels = 0

    subscript(key: Key) -> Value? {
        mutating get {
            clock += 1
            all[key]?.used = clock
            return all[key]?.value
        }
    }

    mutating func put(_ value: Value, for key: Key, pixels size: Int) {
        clock += 1
        pixels += size - (all[key]?.pixels ?? 0)
        all[key] = (value, size, clock)
        guard pixels > Self.most else { return }
        for (old, entry) in all.sorted(by: { $0.value.used < $1.value.used }) where pixels > Self.most * 3 / 4 {
            pixels -= entry.pixels
            all[old] = nil
        }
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
