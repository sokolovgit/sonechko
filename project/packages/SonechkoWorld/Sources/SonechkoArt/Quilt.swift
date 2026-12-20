import CoreGraphics
import HearthInk

/// Patches from everything she has sewn, on a rod with loops.
public enum Quilt {
    public static let columns = 4
    /// How wide it hangs at home.
    public static let width = 88.0
    static func rows(_ patches: Int) -> Int { max(2, (patches + columns - 1) / columns) }
    public static func size(_ patches: Int) -> CGSize { CGSize(width: width, height: width * canvas(patches).height / 100) }
    static func canvas(_ patches: Int) -> CGSize { CGSize(width: 100, height: 26 + CGFloat(rows(patches)) * 22) }
}

extension Pen {
    func quilt(_ cloths: [Cloth]) {
        let rows = Quilt.rows(cloths.count), side: CGFloat = 21, left: CGFloat = 8, top: CGFloat = 13, height = CGFloat(rows) * side
        for x in stride(from: left + 8, through: 92, by: 19) { line([(x - 3, top + 1), (x - 2.4, 4), (x + 2.4, 4), (x + 3, top + 1)], 1.3, Hue.oat.deep) }
        wood(box(1, 3, 98, 4.6, 2.2), Hue.wood, grain: 1)
        let cover = blob([(left - 3, top - 3), (50, top - 1.6), (103 - left, top - 3), (104 - left, top + height / 2), (103 - left, top + height + 4), (50, top + height + 5.4), (left - 3, top + height + 4), (left - 4, top + height / 2)], tension: 0.2)
        shape(cover, Hue.cream)
        for row in 0..<rows {
            for col in 0..<Quilt.columns {
                let i = row * Quilt.columns + col, x = left + CGFloat(col) * side + 0.6, y = top + CGFloat(row) * side + 0.6, patch = box(x, y, side - 1.2, side - 1.2, 1.6)
                if cloths.indices.contains(i) {
                    cloth(patch, cloths[i].fabric, scale: 0.5, shade: 0.05, line: 0.5)
                    // Stitches that are meant to be seen.
                    for k in 0..<5 { let t = CGFloat(k) * 3.8 + 2.2; line([(x + t, y + 1.7), (x + t + 1.8, y + 1.7)], 0.35, Hue.cream.alpha(0.9)); line([(x + t, y + side - 3), (x + t + 1.8, y + side - 3)], 0.35, Hue.cream.alpha(0.9)) }
                } else {
                    for k in 0..<4 {
                        let t = CGFloat(k) * 5 + 1.6
                        for (a, b) in [((x + t, y + 1), (x + t + 2.4, y + 1)), ((x + t, y + side - 2.2), (x + t + 2.4, y + side - 2.2)), ((x + 1, y + t), (x + 1, y + t + 2.4)), ((x + side - 2.2, y + t), (x + side - 2.2, y + t + 2.4))] { line([a, b], 0.45, Hue.oat.deep.alpha(0.6)) }
                    }
                }
            }
        }
        guard cloths.count >= Quilt.columns * 2 else { return }
        for x in stride(from: left - 2, through: 103 - left, by: 10.9) { line([(x, top + height + 4.4), (x - 1, top + height + 9)], 1.1, Hue.terracotta); line([(x, top + height + 4.4), (x + 1.4, top + height + 9.2)], 0.9, Hue.terracotta) }
    }
}
