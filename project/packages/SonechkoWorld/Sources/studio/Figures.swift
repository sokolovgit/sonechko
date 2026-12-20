import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import ImageIO
import SonechkoArt
import SpriteKit
import UniformTypeIdentifiers

private let help = """
studio figure COMMAND OUT ...      WHO is cat, person, or one of robin, sam, gran, kim, child, baby
  sheet OUT.png WHO ACT [HEADING]  12 moments of an activity. A baby also finds thumb, hands, clap, toes and stand to do
  turn OUT.png WHO [ACT] [ANGLE…]  24 angles, or only the given ones, bigger
  acts OUT.png WHO [ACT…]          all activities, a row each
  moves OUT.png WHO MOVE [FROM TO] getting from one thing to another: run, jump, down, sleep, wake, uturn, pet; sit, up, bed;
                                   for the baby: go, come, sit, stand, sleep, wake, spin, cot, out
  coats | hair | wardrobe | faces | onesies | portraits OUT.png
  clothes OUT.png [GARMENT…]       garments in different cloths, from all sides and on all bodies
  compare OUT.png WHO [ACT]        today's drawing, the new figure, and where they differ
  film OUT.mp4 SCENE               a scene in a finished room: first, lap, nursery
  strip OUT.png SCENE FROM TO COUNT COLUMNS [X Y W H] [SCALE]   moments of a scene side by side
  check [loud|long]                measures overlap, stillness, jumps, sliding feet, ink, time and memory
"""

@MainActor func figure(_ words: [String]) {
    func word(_ i: Int) -> String { words.count > i ? words[i] : "" }
    let out = word(1), who = word(2), numbers = words.dropFirst(3).compactMap { Double($0) }
    switch word(0) {
    case "sheet":
        let actor = Actor(who), act = word(3)
        actor.settle(act, heading: numbers.first.map { Float($0) } ?? (act == "walk" ? 90 : actor.isCat ? -25 : 0))
        // Long enough to see what a baby finds to do by itself.
        let step: Float = ["read", "tea", "sleep", "loaf", "wash"].contains(act) ? 0.45 : act == "stretch" ? 0.3 : actor.baby == nil ? 0.12 : act == "idle" ? 1.4 : BabyLife.Habit(rawValue: act) != nil ? 0.36 : 0.12
        moments(actor, columns: 4, times: (0..<12).map { 0.8 + Float($0) * step }, to: out)
    case "turn":
        let turns = numbers.isEmpty ? (0..<24).map { Float($0) * 15 } : numbers.map { Float($0) }
        grid(turns.count, columns: numbers.isEmpty ? 8 : min(4, turns.count), cell: Actor(who).cell, scale: numbers.isEmpty ? 1.7 : 3.2, to: out) { k in
            let actor = Actor(who)
            actor.settle(Double(word(3)) == nil && !word(3).isEmpty ? word(3) : actor.isCat ? "sit" : "idle", heading: turns[k])
            for _ in 0..<40 { actor.node.live(1 / 60) }
            return actor.node
        }
    case "acts":
        let acts = words.count > 3 ? Array(words.dropFirst(3)) : Actor(who).acts, n = 8
        var row: Actor!
        grid(acts.count * n, columns: n * (acts.count > 8 ? 2 : 1), cell: Actor(who).cell, scale: acts.count > 8 ? 1.2 : 1.7, to: out) { k in
            if k % n == 0 { row = Actor(who); row.settle(acts[k / n], heading: acts[k / n] == "walk" ? 90 : row.isCat ? -25 : 0) }
            for _ in 0..<(k % n == 0 ? 60 : ["read", "tea", "wash", "stretch"].contains(acts[k / n]) ? 34 : 9) { row.node.live(1 / 60) }
            return row.node
        }
    case "moves": moves(who, word(3), only: numbers.count > 1 ? (Float(numbers[0]), Float(numbers[1])) : nil, to: out)
    case "coats":
        let coats = CatLook.Coat.allCases.flatMap { c in (0..<4).map { CatLook(coat: c, marks: $0) } }
        grid(coats.count * 2, columns: 8, cell: CGSize(width: 150, height: 120), scale: 1.6, to: out) { k in
            let actor = Actor(coats[k / 2], seed: k)
            actor.settle(k % 2 == 0 ? "sit" : "walk", heading: k % 2 == 0 ? -20 : 70)
            for _ in 0..<(40 + k * 3) { actor.node.live(1 / 60) }
            return actor.node
        }
    case "hair":
        let turns: [Float] = [0, 45, 90, 135, 180, 270], n = turns.count
        grid(PersonLook.hairNames.count * n, columns: n * 2, cell: CGSize(width: 116, height: 160), scale: 1.45, to: out) { k in
            let i = k / n, actor = Actor(PersonLook(skin: i % 6, hair: i, hairColor: [0, 2, 3, 1, 1, 4, 2, 3, 0, 5][i], outfit: i % 6, color: i % 8))
            actor.settle("idle", heading: turns[k % n])
            for _ in 0..<30 { actor.node.live(1 / 60) }
            return actor.node
        }
    case "wardrobe":
        // Clothes that no look has yet, from five sides, sitting and on the way
        let sets: [(String, [Garment])] = [("robin", [.raincoat]), ("kim", [.blouse, .pleatedSkirt]), ("sam", [.jumper, .scarf, .beanie])], turns: [Float] = [0, 45, 90, 180, 300], n = turns.count + 3
        grid(sets.count * n, columns: n, cell: CGSize(width: 130, height: 160), scale: 1.9, to: out) { k in
            let (name, clothes) = sets[k / n], i = k % n, actor = Actor(studioLook(name), wearing: Garment.basics + clothes)
            actor.settle(i < turns.count ? "idle" : i == turns.count ? "sit" : "walk", heading: i < turns.count ? turns[i] : i == turns.count ? 0 : 80)
            for _ in 0..<(40 + i * 7) { actor.node.live(1 / 60) }
            return actor.node
        }
    case "clothes":
        // Garments by name, each in another cloth: from five sides, sitting, walking, and on four bodies
        let names = words.count > 2 ? Array(words.dropFirst(2)) : Garment.all.keys.sorted { (Garment.all[$0]!.slot.rawValue, $0) < (Garment.all[$1]!.slot.rawValue, $1) }
        let turns: [Float] = [0, 45, 90, 180, 300], bodies: [PersonLook.Body] = [.slim, .round, .strong], n = turns.count + 2 + bodies.count
        let cloths = [Cloth.readyMade[0], Cloth.readyMade[1], Cloth.readyMade[5], Cloth.readyMade[3], Cloth(.herringbone, 21, 0), Cloth(.roses, 1, 19), Cloth.readyMade[8]]
        grid(names.count * n, columns: n, cell: CGSize(width: 130, height: 160), scale: words.count > 2 ? 2 : 1.3, to: out) { k in
            let g = k / n, i = k % n, slot = Garment.all[names[g]]?.slot ?? .top
            var look = studioLook(["robin", "sam", "kim", "gran"][g % 4])
            if i > turns.count + 1 { look.body = bodies[i - turns.count - 2] }
            let under = ["trousers", "boots", "jumper"].filter { Garment.all[$0]!.slot != slot && !(slot == .dress && $0 == "trousers") }
            let wearing = under.compactMap { Clothes($0, Cloth(.plain, $0 == "trousers" ? 24 : $0 == "boots" ? 25 : 1)).made } + [Clothes(names[g], cloths[g % cloths.count]).made].compactMap { $0 }
            let actor = Actor(look, wearing: wearing)
            actor.settle(i == turns.count ? "sit" : i == turns.count + 1 ? "walk" : "idle", heading: i < turns.count ? turns[i] : i == turns.count + 1 ? 80 : 0)
            for _ in 0..<(40 + i * 7) { actor.node.live(1 / 60) }
            return actor.node
        }
    case "faces":
        // Every little thing that makes a face, then the bodies
        let extras = PersonLook.Extra.allCases, bodies = PersonLook.Body.allCases, people = ["robin", "sam", "gran", "kim", "child"], n = people.count
        grid((extras.count + bodies.count) * n, columns: n * 2, cell: CGSize(width: 116, height: 160), scale: 1.9, to: out) { k in
            var look = studioLook(people[k % n])
            let i = k / n
            if i < extras.count { look.extras = [extras[i]] } else { look.body = bodies[i - extras.count] }
            if look.hair == 1 { look.hair = 8 }
            let actor = Actor(look)
            actor.settle("idle", heading: i < extras.count ? [0, 25, -50, 0, 60][k % n] : 0)
            for _ in 0..<30 { actor.node.live(1 / 60) }
            return actor.node
        }
    case "onesies":
        // In different cloths and skins, some with freckles, lashes or a spot: from three sides, crawling and asleep
        let cloths: [Cloth?] = [nil, Cloth(.stripes, 23, 0), Cloth(.stars, 22, 2), Cloth(.knit, 12, 0), Cloth(.gingham, 14, 0), Cloth(.berries, 1, 20)], turns: [Float] = [0, 45, 180], n = turns.count + 3
        grid(cloths.count * n, columns: n, cell: CGSize(width: 110, height: 100), scale: 2.3, to: out) { k in
            let c = k / n
            var look = PersonLook(build: .baby, skin: c, hairColor: [3, 4, 2, 1, 0, 8][c], color: c)
            look.extras = [[], [.freckles], [.rosy, .lashes], [], [.spot], [.freckles, .lashes]][c]
            let i = k % n, actor = Actor(look, cloth: cloths[c])
            actor.settle(i < turns.count ? "idle" : ["walk", "walk", "sleep"][i - turns.count], heading: i < turns.count ? turns[i] : i == 3 ? 80 : i == 4 ? -50 : 0)
            for _ in 0..<(60 + i * 7) { actor.node.live(1 / 60) }
            return actor.node
        }
    case "portraits": portraits(to: out)
    case "compare":
        let actor = Actor(who, words.count > 3 ? word(3) : nil)
        if words.count > 3 {
            actor.settle(word(3), heading: 0)
            for _ in 0..<90 { actor.node.live(1 / 60) }
        }
        compare(actor.today, actor.node, feet: actor.feet, to: out)
    case "film": shoot(who, to: out)
    case "strip":
        let crop = numbers.count > 7 ? CGRect(x: numbers[4], y: numbers[5], width: numbers[6], height: numbers[7]) : CGRect(x: 0, y: 160, width: 400, height: 260)
        strip(who, from: Float(numbers[0]), to: Float(numbers[1]), count: Int(numbers[2]), columns: Int(numbers[3]), crop: crop, scale: numbers.count > 8 ? numbers[8] : 1, out: out)
    case "check": checkFigures(loud: out == "loud", long: out == "long")
    default: print(help)
    }
}

func studioLook(_ name: String) -> PersonLook {
    switch name {
    case "sam": PersonLook(skin: 3, hair: 0, hairColor: 0, outfit: 0, color: 2)
    case "gran": PersonLook(build: .elder, skin: 1, hair: 1, hairColor: 5, outfit: 0, color: 4, glasses: true)
    case "child": PersonLook(build: .child, skin: 2, hair: 5, hairColor: 3, outfit: 5, color: 4)
    case "kim": PersonLook(skin: 4, hair: 0, hairColor: 1, outfit: 1, color: 3, glasses: true)
    case "baby": PersonLook(build: .baby, skin: 2, hairColor: 2, color: 2)
    default: PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1)
    }
}

/// The cat or somebody else, ready for the camera.
@MainActor struct Actor {
    let node: FigureNode, today: Sprite
    var cat: CatLife? { node.puppet as? CatLife }
    var person: (any Somebody)? { node.puppet as? any Somebody }
    var baby: BabyLife? { node.puppet as? BabyLife }
    var isCat: Bool { cat != nil }
    var acts: [String] { isCat ? CatAct.allCases.map(\.rawValue) : (baby == nil ? PersonAct.allCases : [.idle, .walk, .sleep, .cheer, .wave, .dance]).map(\.rawValue) }
    /// Where today's drawings have their feet.
    var feet: CGPoint { isCat ? CGPoint(x: 60, y: 100) : CGPoint(x: 75, y: 180) }
    var cell: CGSize { isCat ? CGSize(width: 150, height: 130) : baby != nil ? CGSize(width: 120, height: 106) : CGSize(width: 150, height: 175) }

    init(_ name: String, _ act: String? = nil) { self = name == "cat" ? Actor(CatLook()) : Actor(studioLook(name), act.flatMap(PersonAct.init) ?? .idle) }
    init(_ look: CatLook, seed: Int = 1) {
        node = FigureNode(CatLife(look, seed: seed), sharpness: 4)
        today = .cat(look, .sit, 0)
    }
    init(_ look: PersonLook, _ act: PersonAct = .idle, wearing: [Garment]? = nil, cloth: Cloth? = nil) {
        node = FigureNode(look.build == .baby ? BabyLife(look, cloth: cloth) : PersonLife(look, wearing: wearing), sharpness: 4)
        today = .person(look, act, 0)
    }

    /// In the middle of something. Whoever walks goes on and on.
    func settle(_ act: String, heading: Float) {
        let far = V2(sin(heading.radians), cos(heading.radians)) * 90000
        if let cat, let act = CatAct(rawValue: act) {
            cat.settle(at: .zero, heading: heading, act)
            if act == .walk { cat.go(to: far) }
        }
        if let person, let act = PersonAct(rawValue: act) {
            person.settle(at: .zero, heading: heading, act == .walk || act == .carry ? .idle : act)
            if act == .walk || act == .carry { person.go(to: far, carrying: act == .carry) }
        }
        if let baby, let habit = BabyLife.Habit(rawValue: act) {
            baby.settle(at: .zero, heading: heading)
            baby.play(habit)
        }
    }
}

func writePNG(_ image: CGImage?, to path: String) {
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return print("nothing to write to \(path)") }
    CGImageDestinationAddImage(out, image, nil)
    CGImageDestinationFinalize(out)
    print(path)
}

private func paper(_ width: Int, _ height: Int) -> CGContext {
    let c = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor((0xF6E8CE as Tone).cg)
    c.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return c
}

/// Pictures side by side, each taken on its own, because SpriteKit leaves things out when one picture holds more than about 20000 quads.
/// Everybody stands in the middle of their cell, unless they're asked to `roam`.
@MainActor private func grid(_ count: Int, columns: Int, cell: CGSize, scale: CGFloat, roam: Bool = false, to path: String, _ draw: (Int) -> FigureNode) {
    let camera = Camera()!, w = Int(cell.width * scale), h = Int(cell.height * scale), c = paper(w * columns, h * ((count + columns - 1) / columns))
    for k in 0..<count {
        let scene = SKScene(size: cell), stand = SKNode(), node = draw(k), life = node.puppet!
        node.removeFromParent()
        stand.position = CGPoint(x: cell.width / 2, y: 18)
        if !roam { node.position = CGPoint(x: 0, y: CGFloat(life.height) * node.unit) }
        stand.addChild(node)
        scene.addChild(stand)
        if let image = camera.photograph(scene, at: 0, width: w, height: h) { c.draw(image, in: CGRect(x: k % columns * w, y: c.height - (k / columns + 1) * h, width: w, height: h)) }
        node.removeFromParent()
    }
    writePNG(c.makeImage(), to: path)
}

/// One scene at several moments, with cues on the way.
@MainActor private func moments(_ actor: Actor, columns: Int, times: [Float], cell: CGSize? = nil, scale: CGFloat = 2.6, roam: Bool = false, cues: [(at: Float, act: () -> Void)] = [], to path: String) {
    var frame = 0
    grid(times.count, columns: columns, cell: cell ?? actor.cell, scale: scale, roam: roam, to: path) { k in
        while frame < Int((times[k] * 60).rounded()) {
            frame += 1
            for cue in cues where Int((cue.at * 60).rounded()) == frame { cue.act() }
            actor.node.live(1 / 60)
        }
        return actor.node
    }
}

@MainActor private func moves(_ who: String, _ name: String, only part: (Float, Float)? = nil, to path: String) {
    let actor = Actor(who), wide = actor.baby == nil ? CGSize(width: 200, height: 180) : CGSize(width: 190, height: ["cot", "out"].contains(name) ? 170 : 118)
    func show(_ from: Float, _ to: Float, roam: Bool = true, _ cues: [(Float, () -> Void)]) {
        let (from, to) = part ?? (from, to)
        moments(actor, columns: 6, times: (0..<18).map { from + (to - from) * Float($0) / 17 }, cell: wide, scale: 1.8, roam: roam, cues: cues.map { ($0.0, $0.1) }, to: path)
    }
    if let cat = actor.cat {
        switch name {
        case "run": cat.settle(at: V2(-220, 0), heading: 90); show(0.9, 1.35, roam: false, [(0.1, { cat.go(to: V2(600, 0), run: true) })])
        case "jump": cat.settle(at: V2(-50, 0), heading: 80); show(0.1, 1.6, [(0.1, { cat.jump(to: V2(50, 0), height: 55) })])
        case "down": cat.settle(at: V2(-50, 0), height: 55, heading: 80); show(0.1, 1.6, [(0.1, { cat.jump(to: V2(50, 20), height: 0) })])
        case "sleep": cat.settle(at: .zero, heading: -60); show(0.1, 1.9, [(0.1, { cat.begin(.sleep) })])
        case "wake": cat.settle(at: .zero, heading: -80, .sleep); show(0.1, 3.6, [(0.1, { cat.begin(.sit) })])
        case "uturn": cat.settle(at: V2(-20, 0), heading: 90, .walk); show(0.8, 1.6, [(0.05, { cat.go(to: V2(60, 0), then: .walk) }), (0.9, { cat.go(to: V2(-300, -60)) })])
        default: cat.settle(at: .zero, heading: -20); show(0.1, 3, [(0.1, { cat.finger = V3(-12, 92, 14) }), (1.2, { cat.finger = V3(10, 92, 14) }), (2.2, { cat.finger = nil })])
        }
    } else if let baby = actor.baby {
        switch name {
        case "come": baby.settle(at: V2(0, -110)); show(0.1, 3.5, [(0.1, { baby.go(to: V2(0, 40)) })])
        case "sit": baby.settle(at: .zero, heading: 40, .walk); show(0.1, 1.2, [(0.1, { baby.begin(.idle) })])
        case "stand": baby.settle(at: .zero, heading: 25); show(0.1, 7, [(0.1, { baby.play(.stand) })])
        case "sleep": baby.settle(at: .zero, heading: 30); show(0.1, 3.4, [(0.1, { baby.begin(.sleep) })])
        case "wake": baby.settle(at: .zero, .sleep); show(0.1, 2.4, [(0.1, { baby.begin(.idle) })])
        case "spin": baby.settle(at: .zero); show(0.1, 1.4, [(0.1, { baby.turn(to: 170) })])
        case "cot": baby.settle(at: V2(20, 40), heading: -60); show(0.1, 6.8, [(0.1, { baby.sit(at: V2(0, -90), height: 60, from: V2(0, 20), .sleep) })])
        case "out": baby.settle(at: V2(0, -90), height: 60, .sleep); show(0.1, 5.2, [(0.1, { baby.go(to: V2(60, 40)) })])
        default: baby.settle(at: V2(-70, 0), heading: 30); show(0.1, 4.2, [(0.1, { baby.go(to: V2(60, 10), heading: 0) })])
        }
    } else if let person = actor.person {
        switch name {
        case "up": person.settle(at: .zero, height: 26, .read); show(0.1, 1.6, [(0.1, { person.go(to: V2(60, 40)) })])
        case "bed": person.settle(at: V2(0, 20)); show(0.1, 2.8, [(0.1, { person.sit(at: V2(0, -14), height: 30, from: V2(0, 20), .sleep) })])
        default: person.settle(at: V2(-60, 20), heading: 60); show(0.1, 2.6, [(0.1, { person.sit(at: V2(0, -14), height: 26, from: V2(0, 20)) })])
        }
    }
}

/// Stills of everybody in different moods, and of the cat.
@MainActor private func portraits(to path: String) {
    var all: [CGImage?] = []
    for name in ["robin", "sam", "gran", "kim"] {
        for (act, mood) in [(PersonAct.idle, Mood.calm), (.wave, .happy), (.read, .calm), (.idle, .surprised)] {
            let one = PersonLife(studioLook(name))
            one.mood = mood
            one.settle(at: .zero, heading: act == .read ? 0 : 14, act)
            for _ in 0..<40 { _ = one.live(1 / 60) }
            all.append(Portrait.image(one, box: CGRect(x: -48, y: 34, width: 96, height: 96), width: 110))
        }
    }
    for act in [CatAct.sit, .loaf, .wash, .sleep] {
        let cat = CatLife(CatLook(coat: .calico, marks: 2))
        cat.settle(at: .zero, heading: -25, act)
        for _ in 0..<60 { _ = cat.live(1 / 60) }
        all.append(Portrait.image(cat, box: CGRect(x: -55, y: -8, width: 110, height: 110), width: 110))
    }
    for mood in [Mood.calm, .happy, .sleepy, .surprised] {
        let baby = BabyLife(studioLook("baby"))
        baby.mood = mood
        baby.interest = .us
        baby.settle(at: .zero, heading: 10)
        for _ in 0..<40 { _ = baby.live(1 / 60) }
        all.append(Portrait.image(baby, box: BabyLife.bust, width: 110))
    }
    let c = paper(330 * 6, 330 * 4)
    for (i, image) in all.enumerated() { if let image { c.draw(image, in: CGRect(x: i / 4 * 330, y: (3 - i % 4) * 330, width: 330, height: 330)) } }
    writePNG(c.makeImage(), to: path)
}

// MARK: Against today's drawings

/// Two pictures of the same one as plain pixels: today's drawing and the new figure.
@MainActor private func pair(_ old: Sprite, _ new: FigureNode, feet: CGPoint) -> (a: CGImage, b: CGImage, pa: [UInt8], pb: [UInt8], w: Int, h: Int)? {
    let k: CGFloat = 4, size = old.canvas, w = Int(size.width * k), h = Int(size.height * k), scene = SKScene(size: size), stand = SKNode()
    stand.position = CGPoint(x: feet.x, y: size.height - feet.y)
    stand.addChild(new)
    scene.addChild(stand)
    guard let a = old.image(width: size.width, scale: k), let b = Camera()!.photograph(scene, at: 0, width: w, height: h) else { return nil }
    func pixels(_ i: CGImage) -> [UInt8] {
        var px = [UInt8](repeating: 0, count: w * h * 4)
        CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
        return px
    }
    return (a, b, pixels(a), pixels(b), w, h)
}

/// Shared pixels as a part of all.
@MainActor func overlap(_ actor: Actor) -> Double {
    guard let p = pair(actor.today, actor.node, feet: actor.feet) else { return 0 }
    var both = 0, any = 0
    for i in 0..<(p.w * p.h) {
        let x = p.pa[i * 4 + 3] > 127, y = p.pb[i * 4 + 3] > 127
        if x && y { both += 1 }
        if x || y { any += 1 }
    }
    return Double(both) / Double(max(1, any))
}

/// Today's drawing, the new figure, and where they differ: red was there, blue is new.
@MainActor private func compare(_ old: Sprite, _ new: FigureNode, feet: CGPoint, to path: String) {
    guard let p = pair(old, new, feet: feet) else { return }
    var map = [UInt8](repeating: 255, count: p.w * p.h * 4)
    for i in 0..<(p.w * p.h) {
        let x = p.pa[i * 4 + 3] > 127, y = p.pb[i * 4 + 3] > 127
        let tone: (UInt8, UInt8, UInt8) = x && y ? (200, 200, 200) : x ? (220, 80, 60) : y ? (60, 120, 220) : (255, 255, 255)
        (map[i * 4], map[i * 4 + 1], map[i * 4 + 2]) = tone
    }
    let both = CGContext(data: &map, width: p.w, height: p.h, bitsPerComponent: 8, bytesPerRow: p.w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
    let c = paper(p.w * 3, p.h)
    for (i, image) in [p.a, p.b, both].enumerated() { c.draw(image, in: CGRect(x: i * p.w, y: 0, width: p.w, height: p.h)) }
    writePNG(c.makeImage(), to: path)
}
