import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import SonechkoArt
import SpriteKit

/// Measures the figures against what was asked of them.
@MainActor func checkFigures(loud: Bool = false, long: Bool = false) {
    func row(_ what: String, _ goal: String, _ got: String, _ good: Bool) { print("\(good ? "✔" : "✘") \(what.padding(toLength: 46, withPad: " ", startingAt: 0)) \(got)   (goal: \(goal))") }
    func share(_ a: [Float], _ k: Double) -> Float { a.isEmpty ? 0 : a.sorted()[min(a.count - 1, Int(Double(a.count) * k))] }

    // The same people as today
    for (name, who) in [("Cat", "cat"), ("Adult, bob and dungarees", "robin"), ("Adult, tousled and jumper", "sam"), ("Baby", "baby")] {
        let k = overlap(Actor(who))
        row("\(name): overlap with today", "90%", String(format: "%.1f%%", k * 100), k >= 0.9)
    }

    // The loaf is a pose she knows. Today's is a flat side view with the face turned to us, which no body that turns can match exactly,
    // so it's compared from the side where it matches best.
    let loaf = overlap(Actor(CatLook(), act: .loaf, heading: -55))
    row("Cat loafing: overlap with today", "85%, a bread with no paws", String(format: "%.1f%%", loaf * 100), loaf >= 0.85)

    // The head in front of the body from the front, behind it from behind, and only one change on each side
    for act in [CatAct.sit, .walk] {
        let behind = (0..<24).map { i -> Bool in
            let cat = CatLife(CatLook()), heading = Float(i) * 15
            cat.settle(at: .zero, heading: heading, act)
            if act == .walk { cat.go(to: V2(sin(heading.radians), cos(heading.radians)) * 90000) }
            for _ in 0..<30 { _ = cat.live(1 / 60) }
            return cat.headBehind
        }
        let changes = behind.indices.filter { behind[$0] != behind[($0 + 1) % 24] }.count
        // Sitting, the head is on top of the body and stays in front of it.
        let walks = act == .walk
        row("Cat, \(act): head and body from 24 sides", walks ? "in front at 0°, behind at 180°, two changes" : "in front at 0°, at most two changes", "\(behind.map { $0 ? "b" : "f" }.joined()), \(changes) changes", !behind[0] && (walks ? behind[12] && changes == 2 : changes <= 2))
    }

    // Still means still. A baby that's left alone soon finds something to play with, so this one watches us.
    let watching = BabyLife(studioLook("baby"))
    watching.interest = .us
    for (name, puppet, unit) in [("Cat", CatLife(CatLook()) as Puppet, Scenes.catUnit), ("Adult", PersonLife(studioLook("robin")), Scenes.personUnit), ("Baby", watching, Scenes.personUnit)] {
        let changes = flicker(FigureNode(puppet, unit: unit), seconds: 12)
        let mean = changes.reduce(0, +) / Float(changes.count), over = Float(changes.filter { $0 > 3 }.count) / Float(changes.count) * 100
        row("\(name), still: pixels that change per frame", "at most 3%", String(format: "on average %.2f%%, median %.2f%%. Above 3%% in %.0f%% of frames, most %.1f%%", mean, share(changes, 0.5), over, share(changes, 1)), mean <= 3)
    }

    // No cuts
    let parts = ["rump", "loin", "back", "chest", "neck", "head", "front left paw", "front right paw", "hind left paw", "hind right paw", "tail", "tail", "tail", "tail tip"], limbs = ["hips", "chest", "head", "left hand", "right hand", "left foot", "right foot"]
    let little = ["rump", "chest", "head", "left hand", "right hand", "left knee", "right knee", "left foot", "right foot"]
    let cats = jumps(CatAct.allCases, names: parts, seconds: 4.5) { a in
        let cat = CatLife(CatLook(), seed: 2)
        cat.settle(at: .zero, heading: -40, a)
        return (cat, { b in if b == .walk { cat.go(to: V2(260, 60), then: .sit) } else { cat.begin(b) } }, { cat.slides })
    }
    let people = jumps(PersonAct.allCases, names: limbs, seconds: 3) { a in
        let one = PersonLife(studioLook("robin"), seed: 2)
        one.settle(at: .zero, a == .walk ? .idle : a)
        return (one, { b in if b == .walk { one.go(to: V2(200, 60)) } else { one.begin(b) } }, { one.slides })
    }
    let baby = jumps(["idle", "walk", "sleep", "cheer", "wave", "dance"] + BabyLife.Habit.allCases.map(\.rawValue), names: little, seconds: 5) { a in
        let one = BabyLife(studioLook("baby"), seed: 2)
        func does(_ what: String) { if let act = PersonAct(rawValue: what) { one.begin(act) } else { one.begin(.idle); one.play(BabyLife.Habit(rawValue: what)!) } }
        one.settle(at: .zero)
        does(a)
        return (one, { b in if b == "walk" { one.go(to: V2(120, 60)) } else { does(b) } }, { one.slides })
    }
    for (name, all) in [("Cat", cats), ("Adult", people), ("Baby", baby)] {
        row("\(name): largest joint jump in a frame", "at most 8 units", String(format: "%.1f units, %@", all.jumps[0].0, all.jumps[0].1), all.jumps[0].0 <= 8)
        for (far, what) in all.jumps.dropFirst().prefix(loud ? 14 : 0) { print(String(format: "      %.1f %@", far, what)) }
    }
    var moves: [(Float, String)] = [], slide = cats.slide.0 > people.slide.0 ? cats.slide : people.slide, crawl = baby.slide
    func follow(_ name: String, _ puppets: [Puppet], seconds: Float, _ step: (Float) -> Void) {
        var last: [[V3]] = [], worst: (Float, String) = (0, name)
        for i in 1...Int(seconds * 60) {
            step(Float(i) / 60)
            let now = puppets.map(\.joints)
            let names = puppets.flatMap { $0 is CatLife ? parts : $0 is BabyLife ? little : limbs }
            for (k, (x, y)) in zip(last.joined(), now.joined()).enumerated() where simd_distance(x, y) > worst.0 { worst = (simd_distance(x, y), String(format: "%@, %@ at %.2f s", name, names[k], Float(i) / 60)) }
            last = now
            for one in puppets {
                guard let most = ((one as? CatLife)?.slides ?? (one as? any Somebody)?.slides ?? []).max() else { continue }
                let at = String(format: "%@ at %.2f s", name, Float(i) / 60)
                if one is BabyLife { if most > crawl.0 { crawl = (most, at) } } else if most > slide.0 { slide = (most, at) }
            }
        }
        moves.append(worst)
    }
    for (who, names) in [("cat", Move.cats), ("robin", Move.people), ("baby", Move.babies)] {
        for name in names {
            let actor = Actor(who), puppet = actor.node.puppet, move = actor.move(name)
            var cues = move.cues
            follow("\(who) \(name)", [puppet], seconds: max(5, move.to + 1)) { t in
                while let cue = cues.first, cue.at <= t { cue.act(); cues.removeFirst() }
                _ = puppet.live(1 / 60)
            }
        }
    }
    let films = ["first", "lap", "nursery"]
    for name in films {
        let (set, length) = Scenes.named(name)
        follow("film \(name)", set.figures.map(\.node.puppet), seconds: length) { _ in set.step(1 / 60) }
    }
    // What joints can't show: one part popping in front of another, or behind the furniture
    for name in films {
        let found = spikes(name)
        row("Film \(name): frames where the picture pops", "none", found.isEmpty ? "none" : found.prefix(5).map { String(format: "%.2f s, %d px", $0.0, $0.1) }.joined(separator: "; "), found.isEmpty)
    }
    moves.sort { $0.0 > $1.0 }
    row("Moves and films: largest joint jump in a frame", "at most 8 units", String(format: "%.1f units, %@", moves[0].0, moves[0].1), moves[0].0 <= 8)
    for (far, what) in moves.dropFirst().prefix(loud ? 14 : 0) { print(String(format: "      %.1f %@", far, what)) }
    row("Feet on the floor: largest slide in a frame", "less than 1 unit", String(format: "%.3f units, %@", slide.0, slide.1), slide.0 < 1)
    row("Baby's hands and knees: largest slide in a frame", "less than 1 unit", String(format: "%.3f units, %@", crawl.0, crawl.1), crawl.0 < 1)

    // The pen: as wide as in today's drawings, at three pixels a point
    for (name, puppet, unit) in [("Cat", CatLife(CatLook()) as Puppet, Scenes.catUnit), ("Adult", PersonLife(studioLook("robin")), Scenes.personUnit), ("Baby", BabyLife(studioLook("baby")), Scenes.personUnit)] {
        let widths = FigureNode(puppet, unit: unit).penWidths().map { Float($0) * 3 }.sorted(), m = widths[widths.count / 2], today = 1.9 * Float(unit) * 3
        row("\(name): ink at zoom 1", String(format: "%.1f px, 15%% more or less", today), String(format: "median %.1f px, middle half %.1f to %.1f", m, widths[widths.count / 4], widths[widths.count * 3 / 4]), abs(m / today - 1) < 0.15)
    }

    // From all sides, in all the hair and clothes there are
    var all: [(String, Float, () -> Puppet)] = CatLook.Coat.allCases.enumerated().map { i, coat in
        ("\(coat) cat", Float(Scenes.catUnit), { let cat = CatLife(CatLook(coat: coat, marks: i % 4)); cat.settle(at: .zero, i % 2 == 0 ? .sit : .loaf); return cat })
    }
    func person(_ name: String, _ look: PersonLook, _ wearing: [Garment]? = nil) { all.append((name, Float(Scenes.personUnit), { let one = PersonLife(look, wearing: wearing); one.settle(at: .zero); return one })) }
    // Dark hair can't be told from ink, so they're all fair.
    for i in PersonLook.hairNames.indices { person("\(PersonLook.hairNames[i]), outfit \(i % 6)", PersonLook(skin: i % 3, hair: i, hairColor: 5, outfit: i % 6, color: i % 8, glasses: i % 3 == 0)) }
    for clothes in [[Garment.raincoat], [.blouse, .pleatedSkirt], [.jumper, .scarf, .beanie]] { person(clothes.map(\.name).joined(separator: " and ").lowercased(), studioLook("robin"), [Garment.trousers, .boots] + clothes) }
    var gaps: [(Float, String)] = [], spots: [(Int, String)] = []
    for (name, unit, make) in all {
        let puppet = make(), node = FigureNode(puppet, unit: CGFloat(unit))
        for i in 0..<24 {
            (puppet as? CatLife)?.turn(to: Float(i) * 15)
            (puppet as? PersonLife)?.turn(to: Float(i) * 15)
            for _ in 0..<40 { _ = puppet.live(1 / 60) }
            node.live(1 / 60)
            let found = flaws(node)
            gaps.append((found.gap, "\(name) at \(i * 15)°"))
            spots.append((found.spot, "\(name) at \(i * 15)°"))
        }
    }
    gaps.sort { $0.0 > $1.0 }
    spots.sort { $0.0 > $1.0 }
    row("Longest stretch of outline without ink", "at most 6 px", String(format: "%.1f px, %@, in \(gaps.count) pictures", gaps[0].0, gaps[0].1), gaps[0].0 <= 6)
    for (long, place) in gaps.dropFirst().prefix(loud ? 12 : 0) where long > 2 { print(String(format: "      %.1f %@", long, place)) }
    row("Biggest spot of shade or paint outside", "none", "\(spots[0].0) px\(spots[0].0 > 0 ? ", \(spots[0].1)" : "")", spots[0].0 < 4)

    six(long ? 43200 : 900)
}

/// Mistakes in a picture of one figure, in pixels at zoom 1: the longest stretch of its edge without ink, and the biggest spot of shade or paint that has left it.
@MainActor private func flaws(_ node: FigureNode) -> (gap: Float, spot: Int) {
    // Twice as large as on the phone
    let size = CGSize(width: 150, height: 150), w = 900, scene = SKScene(size: size), stand = SKNode()
    stand.position = CGPoint(x: 75, y: 25)
    node.removeFromParent()
    stand.addChild(node)
    scene.addChild(stand)
    var px = [UInt8](repeating: 0, count: w * w * 4)
    guard let film = lens.expose(scene, at: 0, width: w, height: w) else { return (.infinity, .max) }
    film.getBytes(&px, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, w), mipmapLevel: 0)
    node.removeFromParent()
    let solid: [Bool] = (0..<w * w).map { px[$0 * 4 + 3] > 200 }
    let ink: [Bool] = (0..<w * w).map { i in
        let blue = Int(px[i * 4]), green = Int(px[i * 4 + 1]), red = Int(px[i * 4 + 2])
        return solid[i] && blue + 5 * green + 2 * red < 960
    }
    func around(_ a: [Bool], _ r: Int) -> [Bool] {
        func spread(_ a: [Bool], _ step: Int) -> [Bool] {
            var b = a
            for i in a.indices where a[i] { for d in -r...r where a.indices.contains(i + d * step) { b[i + d * step] = true } }
            return b
        }
        return spread(spread(a, 1), w)
    }
    /// Patches of neighbouring pixels: how long and how many.
    func patches(_ a: [Bool]) -> [(long: Int, count: Int)] {
        var left = a, out: [(Int, Int)] = []
        for start in a.indices where left[start] {
            var stack = [start], x = (w, 0), y = (w, 0), count = 0
            left[start] = false
            while let i = stack.popLast() {
                count += 1
                x = (min(x.0, i % w), max(x.1, i % w)); y = (min(y.0, i / w), max(y.1, i / w))
                for d in [-w - 1, -w, -w + 1, -1, 1, w - 1, w, w + 1] where a.indices.contains(i + d) && left[i + d] { left[i + d] = false; stack.append(i + d) }
            }
            out.append((max(x.1 - x.0, y.1 - y.0) + 1, count))
        }
        return out
    }
    let inked = around(ink, 5), body = around(solid, 3), inside = w + 1..<w * (w - 1) - 1
    let bare: [Bool] = solid.indices.map { i in
        guard inside.contains(i), solid[i], !inked[i] else { return false }
        return !solid[i - 1] || !solid[i + 1] || !solid[i - w] || !solid[i + w]
    }
    let spot: [Bool] = solid.indices.map { px[$0 * 4 + 3] > 10 && !body[$0] }
    return (Float(patches(bare).map(\.long).max() ?? 0) / 2, (patches(spot).map(\.count).max() ?? 0) / 4)
}
@MainActor private let lens = Camera()!

/// From every activity to every other one: how far a joint goes in one frame, as the body sees it, the worst first.
@MainActor private func jumps<Act: Equatable>(_ acts: [Act], names: [String], seconds: Float, _ make: (Act) -> (life: Puppet, change: (Act) -> Void, slides: () -> [Float])) -> (jumps: [(Float, String)], slide: (Float, String)) {
    var all: [(Float, String)] = [], slide: (Float, String) = (0, "")
    for a in acts {
        for b in acts where a != b {
            let (life, change, slides) = make(a)
            var last: [V3] = [], worst: (Float, String) = (0, "")
            for i in 0..<Int(seconds * 60) {
                if i == 90 { change(b) }
                _ = life.live(1 / 60)
                for (k, (x, y)) in zip(last, life.joints).enumerated() where simd_distance(x, y) > worst.0 { worst = (simd_distance(x, y), "\(a) to \(b), \(names[k]), \(i - 90) frames later") }
                if let most = slides().max(), most > slide.0 { slide = (most, "\(a) to \(b), \(i - 90) frames later") }
                last = life.joints
            }
            all.append(worst)
        }
    }
    return (all.sorted { $0.0 > $1.0 }, slide)
}

/// Frames where far more of a film changes than just before and just after: something that jumped in front of something else.
/// Pixels are counted at twice the size of the phone, where a channel changes by more than 24.
@MainActor private func spikes(_ name: String) -> [(Float, Int)] {
    let (set, length) = Scenes.named(name), w = Int(set.size.width) * 2, h = Int(set.size.height) * 2
    var last = [UInt8](), px = [UInt8](repeating: 0, count: w * h * 4), changed: [Int] = []
    for i in 0..<Int(length * 60) {
        set.step(1 / 60)
        guard let film = lens.expose(set.scene, at: TimeInterval(i) / 60, width: w, height: h) else { break }
        film.getBytes(&px, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
        if !last.isEmpty {
            var n = 0
            for k in stride(from: 0, to: px.count, by: 4) where max(abs(Int(px[k]) - Int(last[k])), abs(Int(px[k + 1]) - Int(last[k + 1])), abs(Int(px[k + 2]) - Int(last[k + 2]))) > 24 { n += 1 }
            changed.append(n)
        }
        swap(&last, &px)
        if px.isEmpty { px = [UInt8](repeating: 0, count: w * h * 4) }
    }
    return changed.indices.dropFirst().dropLast().filter { k in changed[k] > 300 && Double(changed[k]) > 2.2 * Double(max(changed[k - 1], changed[k + 1])) }
        .map { (Float($0 + 2) / 60, changed[$0]) }
}

/// What somebody looks like on every frame, on the spot and at three pixels a point.
@MainActor private func film(_ node: FigureNode, seconds: Int, _ move: (Float) -> Void = { _ in }, _ show: ([UInt8]) -> Void) {
    let scene = SKScene(size: CGSize(width: 130, height: 130)), camera = Camera()!, w = 390, h = 390
    let stand = SKNode()
    stand.position = CGPoint(x: 65, y: 20)
    stand.addChild(node)
    scene.addChild(stand)
    for i in 0..<(seconds * 60) {
        move(Float(i) / 60)
        node.live(1 / 60)
        node.position = CGPoint(x: 0, y: CGFloat(node.puppet.height) * node.unit)
        guard let film = camera.expose(scene, at: Double(i) / 60, width: w, height: h) else { return }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        film.getBytes(&px, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
        show(px)
    }
}

private func light(_ px: [UInt8], _ k: Int) -> Int { (Int(px[k]) + 2 * Int(px[k + 1]) + Int(px[k + 2])) / 4 }

/// Share of the figure's pixels that change visibly from one frame to the next, in percent.
@MainActor func flicker(_ node: FigureNode, seconds: Int) -> [Float] {
    var last: [UInt8] = [], out: [Float] = []
    film(node, seconds: seconds) { px in
        defer { last = px }
        guard !last.isEmpty else { return }
        var body = 0, moved = 0
        for k in stride(from: 0, to: px.count, by: 4) where px[k + 3] > 8 || last[k + 3] > 8 {
            body += 1
            if abs(light(px, k) - light(last, k)) > 10 { moved += 1 }
        }
        out.append(Float(moved) / Float(max(1, body)) * 100)
    }
    return out
}

/// Share of the pixels that are different for a single frame and then as before. Whatever moves doesn't do that, so it finds what flickers in any activity.
@MainActor func blinks(_ node: FigureNode, seconds: Int, _ move: (Float) -> Void) -> [Float] {
    var before: [UInt8] = [], last: [UInt8] = [], out: [Float] = []
    film(node, seconds: seconds, move) { px in
        defer { (before, last) = (last, px) }
        guard !before.isEmpty else { return out.append(0) }
        var body = 0, gone = 0
        for k in stride(from: 0, to: px.count, by: 4) where px[k + 3] > 8 || last[k + 3] > 8 {
            body += 1
            let a = light(before, k), b = light(last, k), c = light(px, k)
            if abs(a - c) < 12, min(abs(b - a), abs(b - c)) > 40 { gone += 1 }
        }
        out.append(Float(gone) / Float(max(1, body)) * 100)
    }
    return out
}

/// A frame and the two before it, side by side, to see what it is that flickers.
@MainActor func blinking(_ node: FigureNode, seconds: Int, at frame: Int, _ move: (Float) -> Void) -> CGImage? {
    let w = 390, h = 390, space = CGColorSpace(name: CGColorSpace.sRGB)!, info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
    guard let c = CGContext(data: nil, width: w * 3, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: info) else { return nil }
    c.setFillColor((0xF6E8CE as Tone).cg)
    c.fill(CGRect(x: 0, y: 0, width: w * 3, height: h))
    var i = 0
    film(node, seconds: seconds, move) { px in
        defer { i += 1 }
        let k = i - frame + 2
        guard (0...2).contains(k) else { return }
        // The picture keeps its own copy of the pixels.
        guard let paper = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info), let pixels = paper.data else { return }
        pixels.copyMemory(from: px, byteCount: min(px.count, w * h * 4))
        guard let shot = paper.makeImage() else { return }
        c.draw(shot, in: CGRect(x: k * w, y: 0, width: w, height: h))
    }
    return c.makeImage()
}

/// Six figures at work on a phone-sized picture.
@MainActor private func six(_ frames: Int) {
    func memory() -> Double {
        var info = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        _ = withUnsafeMutablePointer(to: &info) { p in p.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
        return Double(info.phys_footprint) / 1_048_576
    }
    let scene = SKScene(size: CGSize(width: 402, height: 874)), camera = Camera()!, w = 1206, h = 2622
    _ = camera.expose(scene, at: 0, width: w, height: h)
    let before = memory(), cat = CatLife(CatLook())
    var nodes = [FigureNode(cat, unit: Scenes.catUnit)]
    cat.go(to: V2(100_000, 0))
    for (look, act) in [("robin", PersonAct.walk), ("sam", .dance), ("gran", .knit), ("kim", .sweep), ("robin", .tea)] {
        let one = PersonLife(studioLook(look))
        one.settle(at: .zero, act == .walk ? .idle : act)
        if act == .walk { one.go(to: V2(100_000, 0)) }
        nodes.append(FigureNode(one, unit: Scenes.personUnit))
    }
    for n in nodes { scene.addChild(n) }
    var move: [Float] = [], cpu: [Float] = [], gpu: [Float] = [], quads = 0, early = 0.0
    for i in 0..<frames {
        autoreleasepool {
            // As `wakeUp` does it: 120 frames a second, and half of them move in each.
            let start = Camera.worked
            for (k, n) in nodes.enumerated() where (k + i) % 2 == 0 { n.live(1 / 60) }
            let moved = Float(Camera.worked - start)
            for (k, n) in nodes.enumerated() { n.position = CGPoint(x: 70 + k % 3 * 130, y: 500 - k / 3 * 200) }
            _ = camera.expose(scene, at: Double(i) / 120, width: w, height: h)
            if i > 60 { move.append(moved); cpu.append(Float(camera.cost.cpu)); gpu.append(Float(camera.cost.gpu)) }
        }
        // The first seconds fill caches.
        if i == frames / 4 { early = memory() }
        quads = max(quads, nodes.reduce(0) { $0 + $1.quads })
    }
    let total = zip(move, cpu).map { $0 + $1 }.sorted()
    func mid(_ a: [Float]) -> Float { a.sorted()[a.count / 2] }
    let texture = nodes.reduce(0.0) { $0 + $1.sheetBytes } / 1_048_576
    print(String(format: "  six figures on this Mac, 120 frames a second, each moving in every other one: moving and cutting %.2f ms, SpriteKit %.2f ms, graphics %.2f ms, %d quads", mid(move), mid(cpu), mid(gpu), quads))
    let slow = total[Int(Double(total.count) * 0.95)]
    print("\(slow <= 1.5 ? "✔" : "✘") Time per frame for six, main thread               median \(String(format: "%.2f", mid(total))) ms, 95% of frames below \(String(format: "%.2f", slow)) ms   (goal: at most 1.5 ms)")
    let used = memory() - before, grown = memory() - early
    print("\(texture <= 40 ? "✔" : "✘") Memory of six                                     drawings \(String(format: "%.1f", texture)) MB, process grew by \(String(format: "%.0f", used)) MB, \(String(format: "%.1f", grown)) of them in the last \(frames / 160) s   (goal: at most 40 MB, and flat)")
}
