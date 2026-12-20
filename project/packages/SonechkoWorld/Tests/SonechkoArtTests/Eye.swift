import CoreGraphics
import Foundation
import HearthInk
import SonechkoArt

/// A colour the way an eye sees it (CIELAB).
struct Lab: Hashable {
    var l, a, b: Double

    init(l: Double, a: Double, b: Double) {
        self.l = l
        self.a = a
        self.b = b
    }

    init(_ t: Tone) { self.init(linear: [t.r, t.g, t.b].map(Lab.linear)) }

    init(linear c: [Double]) {
        func f(_ t: Double) -> Double { t > 216.0 / 24389 ? cbrt(t) : (24389.0 / 27 * t + 16) / 116 }
        let x = f((0.4124564 * c[0] + 0.3575761 * c[1] + 0.1804375 * c[2]) / 0.95047)
        let y = f(0.2126729 * c[0] + 0.7151522 * c[1] + 0.0721750 * c[2])
        let z = f((0.0193339 * c[0] + 0.1191920 * c[1] + 0.9503041 * c[2]) / 1.08883)
        self.init(l: 116 * y - 16, a: 500 * (x - y), b: 200 * (y - z))
    }

    static func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }

    /// The same colour seen without the red or the green receptor. Matrices from Machado, Oliveira and Fernandes, 2009.
    static func blind(_ t: Tone, to red: Bool) -> Lab {
        let m = red
            ? [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998]
            : [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881]
        let c = [t.r, t.g, t.b].map(linear)
        return Lab(linear: (0..<3).map { r in min(1, max(0, (0..<3).reduce(0) { $0 + m[r * 3 + $1] * c[$1] })) })
    }

    /// Mixes paints by how much there is of each.
    static func mix(_ p: Lab, _ m: Double, _ q: Lab, _ n: Double) -> Lab {
        Lab(l: (p.l * m + q.l * n) / (m + n), a: (p.a * m + q.a * n) / (m + n), b: (p.b * m + q.b * n) / (m + n))
    }

    /// ΔE2000. About 2 is just visible, 10 is clear side by side, 20 is clear at a glance.
    func distance(to o: Lab) -> Double {
        let rad = Double.pi / 180, mean = (hypot(a, b) + hypot(o.a, o.b)) / 2, g = 1.5 - 0.5 * sqrt(pow(mean, 7) / (pow(mean, 7) + 6_103_515_625))
        let c1 = hypot(a * g, b), c2 = hypot(o.a * g, o.b), cm = (c1 + c2) / 2, lm = (l + o.l) / 2
        func hue(_ x: Double, _ y: Double) -> Double { let h = atan2(y, x) / rad; return h < 0 ? h + 360 : h }
        let h1 = hue(a * g, b), h2 = hue(o.a * g, o.b), grey = c1 * c2 == 0
        var turn = h2 - h1, hm = (h1 + h2) / 2
        if abs(turn) > 180 {
            turn += turn > 0 ? -360 : 360
            hm += hm < 180 ? 180 : -180
        }
        if grey { (turn, hm) = (0, h1 + h2) }
        let t = 1 - 0.17 * cos((hm - 30) * rad) + 0.24 * cos(2 * hm * rad) + 0.32 * cos((3 * hm + 6) * rad) - 0.2 * cos((4 * hm - 63) * rad)
        let far = (lm - 50) * (lm - 50)
        let dl = (o.l - l) / (1 + 0.015 * far / sqrt(20 + far)), dc = (c2 - c1) / (1 + 0.045 * cm)
        let dh = 2 * sqrt(c1 * c2) * sin(turn / 2 * rad) / (1 + 0.015 * cm * t)
        let twist = -2 * sqrt(pow(cm, 7) / (pow(cm, 7) + 6_103_515_625)) * sin(60 * exp(-pow((hm - 275) / 25, 2)) * rad)
        return sqrt(dl * dl + dc * dc + dh * dh + twist * dc * dh)
    }
}

/// What is left of a drawing at a glance: how much there is of each paint, and the outline.
struct Look {
    struct Paint { var lab: Lab, share: Double }

    /// Every colour of the fill with its share. The ink line is left out, glass and glow count as far as they cover.
    private(set) var fill: [Paint] = []
    /// The six main paints.
    private(set) var paints: [Paint] = []
    /// 32 × 32, holes filled, centred.
    private(set) var outline: [Double] = []
    /// The longer side, as a part of the canvas.
    private(set) var length = 0.0
    /// The part of the canvas under paint.
    private(set) var cover = 0.0

    init(_ id: String) {
        // 160 pixels is 50 points on the phone, a little more than a cell shows.
        let n = 160, sprite = Sprite.item(id)
        let dark = pixels(n, n) { c in c.scaleBy(x: 1.6, y: 1.6); sprite.draw(in: c, ink: 0x000000) }
        let bright = pixels(n, n) { c in c.scaleBy(x: 1.6, y: 1.6); sprite.draw(in: c, ink: 0xFFFFFF) }
        var count: [Tone: Double] = [:], solid = [Bool](repeating: false, count: n * n)
        for i in 0..<n * n {
            let p = (0..<4).map { Double(dark[i * 4 + $0]) / 255 }, ink = Double(bright[i * 4 + 1]) / 255 - p[1]
            solid[i] = p[3] > 0.35
            guard p[3] > 0.6, ink < 0.25 else { continue }
            func step(_ v: Double) -> Double { (min(1, v / (p[3] - ink)) * 63).rounded() / 63 }
            var t = Tone(0)
            (t.r, t.g, t.b) = (step(p[0]), step(p[1]), step(p[2]))
            count[t, default: 0] += 1
        }
        let all = count.values.reduce(0, +)
        fill = count.map { Paint(lab: Lab($0.key), share: $0.value / all) }.sorted { ($0.share, $0.lab.l, $0.lab.a) > ($1.share, $1.lab.l, $1.lab.a) }
        paints = Look.main(fill)
        (outline, length) = Look.silhouette(solid, n)
        cover = Double(solid.count { $0 }) / Double(n * n)
    }

    /// How much of the fill looks like this paint. Lightness counts half, so shadows and highlights of it pass.
    /// What looks more like `own` is left out: by this measure oak is a kind of crust, and toy red a kind of rose.
    func share(of tone: Tone, besides own: Tone? = nil) -> Double {
        func gap(_ p: Lab, _ t: Tone) -> Double {
            let goal = Lab(t)
            return Lab(l: goal.l + (p.l - goal.l) / 2, a: p.a, b: p.b).distance(to: goal)
        }
        return fill.reduce(0) { sum, p in
            let d = gap(p.lab, tone)
            return sum + (d < 14 && own.map { d < gap(p.lab, $0) } ?? true ? p.share : 0)
        }
    }

    /// How far the fill stands off a background, on average.
    func contrast(to background: Tone) -> Double {
        let b = Lab(background)
        return fill.reduce(0) { $0 + $1.share * $1.lab.distance(to: b) }
    }

    /// Colour and outline together. 1 is a typical pair of strangers, under 0.5 is easy to mix up.
    func distance(to o: Look) -> Double {
        let colour = repainting(o) / 19, shape = 1 - overlap(o)
        return sqrt((colour * colour + shape * shape / (0.51 * 0.51)) / 2)
    }

    func overlap(_ o: Look) -> Double {
        let both = zip(outline, o.outline)
        return both.reduce(0) { $0 + min($1.0, $1.1) } / both.reduce(0) { $0 + max($1.0, $1.1) }
    }

    // MARK: Colour

    private static func main(_ fill: [Paint]) -> [Paint] {
        var list: [Paint] = []
        func nearest(_ p: Paint, but skip: Int? = nil) -> (Int, Double)? {
            list.indices.filter { $0 != skip }.map { ($0, list[$0].lab.distance(to: p.lab)) }.min { $0.1 < $1.1 }
        }
        func pour(_ p: Paint, into i: Int) {
            list[i].lab = .mix(list[i].lab, list[i].share, p.lab, p.share)
            list[i].share += p.share
        }
        for p in fill { if let (i, d) = nearest(p), d < 9 { pour(p, into: i) } else { list.append(p) } }
        while list.count > 1 {
            let pairs = list.indices.map { ($0, nearest(list[$0], but: $0)!) }
            guard let close = list.count > 6 ? pairs.min(by: { list[$0.0].share < list[$1.0].share }) : pairs.filter({ $0.1.1 < 9 }).min(by: { $0.1.1 < $1.1.1 }) else { break }
            pour(list[close.0], into: close.1.0)
            list.remove(at: close.0)
        }
        return list
    }

    /// The least paint that has to change to turn one into the other, in ΔE: the earth mover's distance.
    func repainting(_ o: Look) -> Double {
        let n = paints.count, m = o.paints.count, cost = paints.map { p in o.paints.map { p.lab.distance(to: $0.lab) } }
        var give = paints.map(\.share), need = o.paints.map(\.share), moved = [[Double]](repeating: [Double](repeating: 0, count: m), count: n), total = 0.0
        while give.contains(where: { $0 > 1e-6 }), need.contains(where: { $0 > 1e-6 }) {
            // The cheapest way for one more drop, which may push earlier paint elsewhere.
            var near = give.map { $0 > 1e-6 ? 0 : Double.infinity }, far = [Double](repeating: .infinity, count: m), from = [Int](repeating: -1, count: m), back = [Int](repeating: -1, count: n)
            for _ in 0..<n + m {
                for i in 0..<n { for j in 0..<m where near[i] + cost[i][j] < far[j] - 1e-9 { (far[j], from[j]) = (near[i] + cost[i][j], i) } }
                for i in 0..<n { for j in 0..<m where moved[i][j] > 1e-9 && far[j] - cost[i][j] < near[i] - 1e-9 { (near[i], back[i]) = (far[j] - cost[i][j], j) } }
            }
            guard let end = need.indices.filter({ need[$0] > 1e-6 }).min(by: { far[$0] < far[$1] }) else { break }
            var steps: [(Int, Int, Double)] = [], j = end, amount = need[end]
            while true {
                let i = from[j]
                steps.append((i, j, 1))
                guard back[i] >= 0 else { amount = min(amount, give[i]); give[i] -= amount; break }
                j = back[i]
                amount = min(amount, moved[i][j])
                steps.append((i, j, -1))
            }
            for (i, j, sign) in steps { moved[i][j] += sign * amount; total += sign * amount * cost[i][j] }
            need[end] -= amount
        }
        return total
    }

    // MARK: Outline

    private static func silhouette(_ solid: [Bool], _ n: Int) -> ([Double], Double) {
        // Flood from the border; whatever the flood can't reach is inside.
        var outside = [Bool](repeating: false, count: n * n)
        var queue: [Int] = []
        for k in 0..<n { for i in [k, (n - 1) * n + k, k * n, k * n + n - 1] where !solid[i] && !outside[i] { outside[i] = true; queue.append(i) } }
        while let i = queue.popLast() {
            let x = i % n, beside = [x > 0 ? i - 1 : i, x < n - 1 ? i + 1 : i, max(i - n, x), min(i + n, n * n - n + x)]
            for k in beside where !solid[k] && !outside[k] { outside[k] = true; queue.append(k) }
        }
        let inside = outside.indices.filter { !outside[$0] }, xs = inside.map { $0 % n }, ys = inside.map { $0 / n }
        guard let left = xs.min(), let right = xs.max(), let top = ys.min(), let bottom = ys.max() else { return ([Double](repeating: 0, count: 1024), 0) }
        var small = [Double](repeating: 0, count: 1024)
        let dx = (n - left - right) / 2, dy = (n - top - bottom) / 2
        for i in inside { small[(i / n + dy) / 5 * 32 + (i % n + dx) / 5] += 1.0 / 25 }
        return (small, Double(max(right - left, bottom - top) + 1) / Double(n))
    }
}

// MARK: Pictures

/// One cell of the board the way a quick look sees it: 24 pixels wide, mixed as light mixes. Every layer has its width and the height of its middle.
func glance(_ layers: [(Sprite, CGFloat, CGFloat)]) -> [Lab] {
    let n = 24, fine = 4, side = n * fine
    let seen = pixels(side, side) { c in
        c.scaleBy(x: CGFloat(side) / 100, y: CGFloat(side) / 100)
        c.setFillColor(Hue.sagePale.cg)
        c.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        for (sprite, width, y) in layers {
            let k = width / sprite.canvas.width
            c.saveGState()
            c.translateBy(x: 50 - width / 2, y: y - sprite.canvas.height * k / 2)
            c.scaleBy(x: k, y: k)
            sprite.draw(in: c)
            c.restoreGState()
        }
    }
    return (0..<n * n).map { i in
        var light = [0.0, 0.0, 0.0]
        for k in 0..<fine * fine {
            let p = ((i / n * fine + k / fine) * side + i % n * fine + k % fine) * 4
            for c in 0..<3 { light[c] += Lab.linear(Double(seen[p + c]) / 255) / Double(fine * fine) }
        }
        return Lab(linear: light)
    }
}

func producer(_ id: String, rests: Bool = false) -> [(Sprite, CGFloat, CGFloat)] { [mat(id), (rests ? .resting(id) : .item(id), 86, 50)] }
func mat(_ id: String) -> (Sprite, CGFloat, CGFloat) { (.mat(id, ready: true), 100, 79) }
func wrapped(_ id: String) -> [(Sprite, CGFloat, CGFloat)] { [(.item(id), 70, 50), (.tissue, 98, 50)] }

/// How much one look differs from another where there's more than bare board: on average, and the part that has clearly another colour.
func change(_ a: [Lab], _ b: [Lab]) -> (mean: Double, repainted: Double) {
    let board = Lab(Hue.sagePale)
    let gaps = zip(a, b).filter { $0.distance(to: board) > 3 || $1.distance(to: board) > 3 }.map { $0.distance(to: $1) }
    return (gaps.reduce(0, +) / Double(gaps.count), Double(gaps.count { $0 > 10 }) / Double(gaps.count))
}

/// How far paint reaches over the edge of the canvas. Even a faint glow shows where it's cut off.
func spill(_ sprite: Sprite) -> Int {
    let room = 20, w = Int(sprite.canvas.width), h = Int(sprite.canvas.height), wide = w + room * 2
    let seen = pixels(wide, h + room * 2) { c in
        c.translateBy(x: CGFloat(room), y: CGFloat(room))
        sprite.draw(in: c)
    }
    return (0..<seen.count / 4).reduce(0) { most, i in
        let x = i % wide - room, y = i / wide - room
        return seen[i * 4 + 3] > 13 ? max(most, -x, x - w + 1, -y, y - h + 1) : most
    }
}

/// Draws without paper grain and returns red, green, blue and alpha of every pixel.
func pixels(_ width: Int, _ height: Int, _ draw: (CGContext) -> Void) -> [UInt8] {
    let image = Raster.image(CGSize(width: width, height: height), scale: 1, grain: 0, draw)
    return (image?.dataProvider?.data as Data?).map { [UInt8]($0) } ?? []
}
