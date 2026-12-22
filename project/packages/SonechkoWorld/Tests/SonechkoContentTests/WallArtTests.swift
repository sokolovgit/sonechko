import CoreGraphics
import HearthCore
import HearthInk
import HearthOuting
import SonechkoArt
import SonechkoContent
import Testing

private let book = OldWall.book
private let finds = book.visits.flatMap(\.pits).flatMap(\.finds)
private let good = finds.filter { $0.gift == nil }

/// A small picture as numbers: how covered each pixel is, and how bright, both from 0 to 1.
private func pixels(_ sprite: Sprite, width: CGFloat) -> (alpha: [Double], light: [Double]) {
    let image = sprite.image(width: width, scale: 1)!, w = image.width, h = image.height
    var bytes = [UInt8](repeating: 0, count: w * h * 4)
    CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    let light = stride(from: 0, to: bytes.count, by: 4).map { i in let c = (0..<3).map { Double(bytes[i + $0]) / 255 }; return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2] }
    return (stride(from: 3, to: bytes.count, by: 4).map { Double(bytes[$0]) / 255 }, light)
}

@Suite struct WallArtTests {
    @Test func everyFindIsDrawnAsBigAsItsHole() throws {
        for find in finds {
            let relic = try #require(Relic[find.id.rawValue], "\(find.id)")
            #expect((relic.columns, relic.rows) == (find.columns, find.rows), "\(find.id)")
            #expect(relic.isBroken == find.isBroken, "\(find.id): what's mended needs cracks, and nothing else has any")
        }
    }

    @Test func findsComeHomeToAShelf() {
        for find in good {
            #expect(AtHome.fate(find.id) == .top, "\(find.id)")
            #expect((24...46).contains(AtHome.width(find.id)), "\(find.id)")
        }
    }

    /// On a shelf they're only as big as a fingertip, so the outline has to do the work.
    @Test func noTwoFindsHaveTheSameOutline() {
        let shapes = good.map { ($0.id, pixels(.wall(.keepsake($0.id.rawValue, .clean)), width: 34).alpha.map { $0 > 0.5 }) }
        for (i, a) in shapes.enumerated() {
            #expect(a.1.count { $0 } > 150, "\(a.0) is too small to be seen")
            for b in shapes.dropFirst(i + 1) {
                let both = zip(a.1, b.1).count { $0 && $1 }, either = zip(a.1, b.1).count { $0 || $1 }
                #expect(Double(both) / Double(either) < 0.8, "\(a.0) and \(b.0)")
            }
        }
    }

    @Test func earthHidesAFindAndRubbingChangesIt() {
        for find in finds {
            let dirty = pixels(.wall(.find(find.id.rawValue, .dirty)), width: 100), clean = pixels(.wall(.find(find.id.rawValue, .clean)), width: 100)
            #expect(zip(dirty.alpha, clean.alpha).allSatisfy { $0 > 0.4 || $1 < 0.9 }, "\(find.id): earth covers all of it")
            let change = zip(dirty.light, clean.light).map { abs($0 - $1) }.reduce(0, +) / Double(clean.alpha.count { $0 > 0.5 })
            // Wood, iron and black clay are nearly as dark as earth, so they have less to show than the others.
            #expect(change > 0.05, "\(find.id): \(change)")
        }
    }

    @Test func everyColourOfTheLineCanBeSeen() {
        for find in good where find.isBroken {
            let plain = pixels(.wall(.keepsake(find.id.rawValue, .clean)), width: 34).light
            func changed(_ paint: Int?) -> Int { zip(plain, pixels(.wall(.keepsake(find.id.rawValue, .mended(paint))), width: 34).light).count { abs($0 - $1) > 0.04 } }
            for paint in [nil, 0, 10, 20, 24, 31] as [Int?] { #expect(changed(paint) > 20, "\(find.id) in \(paint.map { Paint.all[$0].name } ?? "Gold")") }
        }
    }

    /// Where a find is has to be clear at a glance, also for somebody who sees no colours. So it's told by brightness, and the earth right above it is the brightest.
    @Test func crumbsStandOutFromEveryEarth() {
        for layers in 1...5 {
            for variant in [0, 7, 13] {
                func bright(_ crumbs: Int) -> Int {
                    let earth = pixels(.wall(.earth(layers, variant: variant, crumbs: 0, hole: false)), width: 62).light, shown = pixels(.wall(.earth(layers, variant: variant, crumbs: crumbs, hole: false)), width: 62).light
                    return zip(earth, shown).count { $1 - $0 > 0.12 }
                }
                #expect(bright(1) > 3, "\(layers) layers, drawing \(variant): \(bright(1))")
                #expect(bright(2) > bright(1) * 4, "the shape of a find shows: \(bright(2)) against \(bright(1))")
            }
        }
    }

    @Test func theDeeperTheDarker() {
        let light = (1...5).map { layers in let p = pixels(.wall(.earth(layers, variant: 11, crumbs: 0, hole: false)), width: 62); return p.light.reduce(0, +) / p.alpha.reduce(0, +) }
        for (upper, lower) in zip(light, light.dropFirst()) { #expect(lower < upper - 0.03) }
    }
}
