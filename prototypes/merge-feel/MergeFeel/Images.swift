import SpriteKit
import SwiftUI

enum Images {
    private static var cache: [Key: UIImage] = [:]
    private static var textures: [Key: SKTexture] = [:]
    private struct Key: Hashable { let sprite: Sprite, points: Int }

    static func ui(_ sprite: Sprite, _ points: CGFloat) -> UIImage {
        let key = Key(sprite: sprite, points: Int(points.rounded(.up)))
        if let hit = cache[key] { return hit }
        let size = CGSize(width: key.points, height: key.points)
        let image = UIGraphicsImageRenderer(size: size).image { r in
            r.cgContext.scaleBy(x: size.width / 100, y: size.height / 100)
            draw(sprite, in: r.cgContext)
        }
        cache[key] = image
        return image
    }

    static func texture(_ sprite: Sprite, _ points: CGFloat) -> SKTexture {
        let key = Key(sprite: sprite, points: Int(points.rounded(.up)))
        if let hit = textures[key] { return hit }
        let texture = SKTexture(image: ui(sprite, points))
        textures[key] = texture
        return texture
    }
}

struct Art: View {
    let sprite: Sprite
    let size: CGFloat
    init(_ sprite: Sprite, _ size: CGFloat) { self.sprite = sprite; self.size = size }
    var body: some View { Image(uiImage: Images.ui(sprite, size)).frame(width: size, height: size) }
}

extension Color {
    init(hex: UInt32) { self.init(cgColor: rgb(hex)) }
    static let ink = Color(hex: 0x4E3629)
    static let paper = Color(hex: 0xFFF9EC)
    static let sand = Color(hex: 0xF3E6CE)
    static let clay = Color(hex: 0xD9744F)
    static let sage = Color(hex: 0x7FA178)
    static let honey = Color(hex: 0xE9A63A)
}
