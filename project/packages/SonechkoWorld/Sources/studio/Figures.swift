import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import ImageIO
import SonechkoArt
import SpriteKit
import UniformTypeIdentifiers

func writePNG(_ image: CGImage?, to path: String) {
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return print("nothing to write to \(path)") }
    CGImageDestinationAddImage(out, image, nil)
    CGImageDestinationFinalize(out)
    print(path)
}

/// A grid of pictures, each taken on its own. SpriteKit leaves things out when one picture holds more than about 20000 quads.
@MainActor func writeGrid(_ count: Int, columns: Int, cell: CGSize, scale: CGFloat, paper: Tone = 0xF6E8CE, to path: String, under: ((CGContext, Int) -> Void)? = nil, _ draw: (Int) -> SKNode) {
    let camera = Camera()!, rows = (count + columns - 1) / columns
    let w = Int(cell.width * scale), h = Int(cell.height * scale)
    let c = CGContext(data: nil, width: w * columns, height: h * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor(paper.cg)
    c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
    for k in 0..<count {
        let scene = SKScene(size: cell)
        scene.addChild(draw(k))
        let box = CGRect(x: k % columns * w, y: c.height - (k / columns + 1) * h, width: w, height: h)
        if let image = camera.photograph(scene, at: 0, width: w, height: h) { c.draw(image, in: box) }
        c.saveGState()
        c.translateBy(x: box.minX, y: box.minY)
        c.scaleBy(x: scale, y: scale)
        under?(c, k)
        c.restoreGState()
    }
    writePNG(c.makeImage(), to: path)
}

@MainActor func figure(_ words: [String]) {
    switch words.first {
    case "turn":
        // studio figure turn OUT.png cat [ANGLE...]   24 angles, or only the given ones but bigger
        let cat = CatFigure(CatLook()), sheet = Sheet(cat.cutouts, density: 4), cell = CGSize(width: 130, height: 120)
        let few = words.dropFirst(3).compactMap { Float($0) }, angles = few.isEmpty ? (0..<24).map { Float($0) * 15 } : few
        writeGrid(angles.count, columns: few.isEmpty ? 8 : min(4, few.count), cell: cell, scale: few.isEmpty ? 2 : 4, to: words[1]) { k in
            let node = FigureNode(sheet)
            node.position = CGPoint(x: cell.width / 2, y: 14)
            node.show(cat.standIn(turn: angles[k]))
            if k % 6 == 0 { print("\(angles[k]) degrees: \(node.quads) quads") }
            return node
        }
    case "overlap":
        // studio figure overlap OUT.png   today's drawing, the new figure, and both on top of each other
        let cat = CatFigure(CatLook()), sheet = Sheet(cat.cutouts, density: 4), node = FigureNode(sheet)
        node.show(cat.standIn(turn: 0))
        compare(.cat(CatLook(), .sit, 0), node, feet: CGPoint(x: 60, y: 100), to: words[1])
    default: print("studio figure turn|sheet|film OUT ...")
    }
}

/// How much two pictures of the same one cover each other: shared pixels as a part of all.
@MainActor func compare(_ old: Sprite, _ new: FigureNode, feet: CGPoint, to path: String) {
    let k: CGFloat = 4, size = old.canvas, w = Int(size.width * k), h = Int(size.height * k)
    let scene = SKScene(size: size)
    new.position = CGPoint(x: feet.x, y: size.height - feet.y)
    scene.addChild(new)
    guard let a = old.image(width: size.width, scale: k), let b = Camera()!.photograph(scene, at: 0, width: w, height: h) else { return }
    func pixels(_ i: CGImage) -> [UInt8] {
        var px = [UInt8](repeating: 0, count: w * h * 4)
        CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
        return px
    }
    let pa = pixels(a), pb = pixels(b)
    var both = 0, any = 0, map = [UInt8](repeating: 255, count: w * h * 4)
    for i in 0..<(w * h) {
        let x = pa[i * 4 + 3] > 127, y = pb[i * 4 + 3] > 127
        if x && y { both += 1 }
        if x || y { any += 1 }
        let tone: (UInt8, UInt8, UInt8) = x && y ? (200, 200, 200) : x ? (220, 80, 60) : y ? (60, 120, 220) : (255, 255, 255)
        (map[i * 4], map[i * 4 + 1], map[i * 4 + 2]) = tone
    }
    print(String(format: "overlap %.1f%%", Double(both) / Double(any) * 100))
    let c = CGContext(data: nil, width: w * 3, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor((0xF6E8CE as Tone).cg)
    c.fill(CGRect(x: 0, y: 0, width: w * 3, height: h))
    let both3 = CGContext(data: &map, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
    for (i, image) in [a, b, both3].enumerated() { c.draw(image, in: CGRect(x: i * w, y: 0, width: w, height: h)) }
    writePNG(c.makeImage(), to: path)
}
