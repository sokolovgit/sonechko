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

    // Still means still
    for (name, puppet, unit) in [("Cat", CatLife(CatLook()) as Puppet, Scenes.catUnit), ("Adult", PersonLife(studioLook("robin")), Scenes.personUnit), ("Baby", BabyLife(studioLook("baby")), Scenes.personUnit)] {
        let changes = flicker(FigureNode(puppet, unit: unit), seconds: 12)
        row("\(name), still: pixels that change per frame", "at most 3%", String(format: "median %.2f%%, 95%% of frames below %.2f%%", share(changes, 0.5), share(changes, 0.95)), share(changes, 0.5) <= 3)
    }

    // No cuts
    let cats = jumps(CatAct.allCases, names: ["rump", "loin", "back", "chest", "neck", "head", "front left paw", "front right paw", "hind left paw", "hind right paw", "tail", "tail", "tail", "tail tip"], seconds: 4.5) { a in
        let cat = CatLife(CatLook(), seed: 2)
        cat.settle(at: .zero, heading: -40, a)
        return (cat, { b in if b == .walk { cat.go(to: V2(260, 60), then: .sit) } else { cat.begin(b) } }, { cat.slides })
    }
    let people = jumps(PersonAct.allCases, names: ["hips", "chest", "head", "left hand", "right hand", "left foot", "right foot"], seconds: 3) { a in
        let one = PersonLife(studioLook("robin"), seed: 2)
        one.settle(at: .zero, a == .walk ? .idle : a)
        return (one, { b in if b == .walk { one.go(to: V2(200, 60)) } else { one.begin(b) } }, { one.slides })
    }
    let baby = jumps(["idle", "walk", "sleep", "cheer", "wave", "dance"] + BabyLife.Habit.allCases.map(\.rawValue), names: ["rump", "chest", "head", "left hand", "right hand", "left knee", "right knee", "left foot", "right foot"], seconds: 5) { a in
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
    row("Feet on the floor: largest slide in a frame", "less than 1 unit", String(format: "%.3f units", max(cats.slide, people.slide)), max(cats.slide, people.slide) < 1)
    row("Baby's hands and knees: largest slide in a frame", "less than 1 unit", String(format: "%.3f units", baby.slide), baby.slide < 1)

    // The pen: as wide as in today's drawings, at three pixels a point
    for (name, puppet, unit) in [("Cat", CatLife(CatLook()) as Puppet, Scenes.catUnit), ("Adult", PersonLife(studioLook("robin")), Scenes.personUnit), ("Baby", BabyLife(studioLook("baby")), Scenes.personUnit)] {
        let widths = FigureNode(puppet, unit: unit).penWidths().map { Float($0) * 3 }.sorted(), m = widths[widths.count / 2], today = 1.9 * Float(unit) * 3
        row("\(name): ink at zoom 1", String(format: "%.1f px, 15%% more or less", today), String(format: "median %.1f px, middle half %.1f to %.1f", m, widths[widths.count / 4], widths[widths.count * 3 / 4]), abs(m / today - 1) < 0.15)
    }

    six(long ? 43200 : 900)
}

/// From every activity to every other one: how far a joint goes in one frame, as the body sees it, the worst first.
@MainActor private func jumps<Act: Equatable>(_ acts: [Act], names: [String], seconds: Float, _ make: (Act) -> (life: Puppet, change: (Act) -> Void, slides: () -> [Float])) -> (jumps: [(Float, String)], slide: Float) {
    var all: [(Float, String)] = [], slide: Float = 0
    for a in acts {
        for b in acts where a != b {
            let (life, change, slides) = make(a)
            var last: [V3] = [], worst: (Float, String) = (0, "")
            for i in 0..<Int(seconds * 60) {
                if i == 90 { change(b) }
                _ = life.live(1 / 60)
                for (k, (x, y)) in zip(last, life.joints).enumerated() where simd_distance(x, y) > worst.0 { worst = (simd_distance(x, y), "\(a) to \(b), \(names[k]), \(i - 90) frames later") }
                slide = max(slide, slides().max() ?? 0)
                last = life.joints
            }
            all.append(worst)
        }
    }
    return (all.sorted { $0.0 > $1.0 }, slide)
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
        node.position = CGPoint(x: 0, y: CGFloat(node.puppet!.height) * node.unit)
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
        var px = px
        guard let shot = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)?.makeImage() else { return }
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
