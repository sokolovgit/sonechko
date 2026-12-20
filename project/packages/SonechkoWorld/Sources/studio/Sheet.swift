import CoreGraphics
import Foundation
import HearthInk
import ImageIO
import SonechkoArt
import UniformTypeIdentifiers

/// A labelled grid of drawings, for looking over the art.
func writeSheet(_ sprites: [(String, CGSize, (CGContext) -> Void)], cell: CGFloat, columns: Int, background: Tone = 0xF6E8CE, to path: String) {
    let height = sprites.map { $0.1.height / $0.1.width }.max() ?? 1
    let ch = cell * height, rows = (sprites.count + columns - 1) / columns
    let size = CGSize(width: cell * CGFloat(columns), height: ch * CGFloat(rows))
    let image = Raster.image(size, scale: 1) { c in
        c.setFillColor(background.cg)
        c.fill(CGRect(origin: .zero, size: size))
        for (i, s) in sprites.enumerated() {
            c.saveGState()
            c.translateBy(x: CGFloat(i % columns) * cell, y: CGFloat(i / columns) * ch)
            c.scaleBy(x: cell / s.1.width, y: cell / s.1.width)
            s.2(c)
            c.restoreGState()
        }
    }
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(out, image, nil)
    CGImageDestinationFinalize(out)
    print(path)
}

func sheetEntry(_ sprite: Sprite) -> (String, CGSize, (CGContext) -> Void) { ("\(sprite)", sprite.canvas, { sprite.draw(in: $0) }) }
