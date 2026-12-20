import Foundation
import SonechkoArt
import Testing

/// A tab of the brush that changes nothing looks broken.
@Test(arguments: Furnishing.all.filter { $0.room > 1 }.map(\.project))
func everyTabOfTheBrushChangesThePiece(_ project: String) throws {
    let piece = try #require(Furnishing.byProject[project])
    func picture(_ look: Finish) -> Data? { Sprite.furniture(project, look, 0).image(width: 80, scale: 1)?.dataProvider?.data as Data? }
    for shape in 0..<piece.shapes {
        let look = Finish(shape: shape, wood: 0, paint: 2, cloth: Cloth(.plain, 4, 0)), before = try #require(picture(look))
        for material in piece.materials(in: shape) {
            var other = look
            switch material {
            case .wood: other.wood = 4
            case .paint: other.paint = 22
            case .cloth: other.cloth = Cloth(.plain, 27, 13)
            }
            #expect(picture(other) != before, "\(material) does nothing to shape \(shape)")
        }
    }
}
