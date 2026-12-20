import SonechkoArt
import Testing

/// She can put any cloth on anything, so every pattern has to cope with every shape.
@Test(arguments: Furnishing.all.filter { $0.materials.contains(.cloth) }.map(\.project))
func everyPatternCoversEveryShape(of project: String) throws {
    let piece = try #require(Furnishing.byProject[project])
    for shape in 0..<piece.shapes {
        for (i, pattern) in Cloth.Pattern.allCases.enumerated() {
            let look = Finish(shape: shape, wood: i % Timber.all.count, paint: i, cloth: Cloth(pattern, i, 31 - i, size: i % 3))
            #expect(Sprite.furniture(project, look, 0).image(width: 60, scale: 1) != nil)
        }
    }
}
