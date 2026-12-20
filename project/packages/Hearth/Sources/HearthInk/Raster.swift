import CoreGraphics
import Foundation

public enum Raster {
    /// Draws into a bitmap of `size` points at `scale`, then adds paper grain.
    /// `unit` maps canvas units to points: 1 means the canvas is as big as the image. `grainScale` is for images that aren't made at screen scale.
    public static func image(_ size: CGSize, scale: CGFloat, unit: CGFloat = 1, grain: Double = 1, grainScale: CGFloat? = nil, _ draw: (CGContext) -> Void) -> CGImage? {
        let w = Int((size.width * scale).rounded()), h = Int((size.height * scale).rounded())
        guard w > 0, h > 0, let c = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        c.translateBy(x: 0, y: CGFloat(h))
        c.scaleBy(x: scale * unit, y: -scale * unit)
        c.setShouldAntialias(true)
        draw(c)
        if grain > 0, let data = c.data { speckle(data.assumingMemoryBound(to: UInt8.self), w, h, grainScale ?? scale, grain) }
        return c.makeImage()
    }

    /// Soft blotches and fine grain, like gouache on toothy paper.
    private static func speckle(_ px: UnsafeMutablePointer<UInt8>, _ w: Int, _ h: Int, _ scale: CGFloat, _ amount: Double) {
        let cell = max(6, Int(9 * scale)), gw = w / cell + 2, gh = h / cell + 2
        var rng: UInt32 = 0x2F6E_2B1
        func random() -> UInt32 {
            rng ^= rng << 13
            rng ^= rng >> 17
            rng ^= rng << 5
            return rng
        }
        let grid = (0..<(gw * gh)).map { _ in Int32(random() & 0xFF) - 128 }
        let soft = Int32(9 * amount), fine = Int32(7 * amount) // out of 256
        grid.withUnsafeBufferPointer { grid in
            for y in 0..<h {
                let gy = y / cell, fy = Int32((y % cell) * 256 / cell)
                for x in 0..<w {
                    let i = (y * w + x) * 4
                    let alpha = px[i + 3]
                    if alpha == 0 { continue }
                    let gx = x / cell, fx = Int32((x % cell) * 256 / cell), g = gy * gw + gx
                    let top = grid[g] * (256 - fx) + grid[g + 1] * fx, bottom = grid[g + gw] * (256 - fx) + grid[g + gw + 1] * fx
                    let blotch = (top / 256 * (256 - fy) + bottom / 256 * fy) / 256
                    let k = 256 + (blotch * soft + (Int32(random() & 0xFF) - 128) * fine) / 128
                    for n in 0..<3 { px[i + n] = UInt8(clamping: min(Int32(alpha), Int32(px[i + n]) * k / 256)) }
                }
            }
        }
    }
}
