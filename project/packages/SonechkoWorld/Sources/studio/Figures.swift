import CoreGraphics
import CoreText
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import ImageIO
import SonechkoArt
import SpriteKit
import UniformTypeIdentifiers

private let help = """
studio figure COMMAND OUT ...      WHO is cat, loaf, person, one of robin, sam, gran, kim, child, baby, or SKIN,HAIR,TONE,OUTFIT,COLOUR
  sheet OUT.png WHO ACT [HEADING]  12 moments of an activity. A baby also finds thumb, hands, clap, toes and stand to do
  turn OUT.png WHO [ACT] [ANGLE…]  24 angles, or only the given ones, bigger
  acts OUT.png WHO [ACT…]          all activities, a row each
  moves OUT.png WHO MOVE [FROM TO] getting from one thing to another: run, jump, down, sleep, wake, uturn, pet; sit, up, bed, rise, uturn;
                                   for the baby: go, come, sit, stand, sleep, wake, spin, cot, out
  coats | faces | onesies | portraits OUT.png
  hair OUT.png [NUMBER…]           every hairdo from six sides, or only some. x4 makes it bigger
  clothes OUT.png [GARMENT…]       garments in different cloths, from all sides and on all bodies. GARMENT may be dress=dots,12,0 with a cloth, and x4 makes it bigger
  fit OUT.png [GARMENT…]           the same on a child and an elder, over long hair, lying, dancing, carrying
  outfit OUT.png WHO GARMENT… [WHO GARMENT…]   people dressed from head to toe
  hats OUT.png [GARMENT…]          everything for the head on every hairdo
  rail OUT.png [GARMENT…]          the cards in the wardrobe
  steady ACT [GARMENT…] [OUT.png]  finds what flickers: how much blinks for only one frame. ACT may also be turn. OUT shows the worst frames
  compare OUT.png WHO [ACT]        today's drawing, the new figure, and where they differ. The loaf takes a HEADING instead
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
        let turns: [Float] = [0, 45, 90, 135, 180, 270], n = turns.count, wanted = words.dropFirst(2).compactMap { Int($0) }, all = wanted.isEmpty ? Array(PersonLook.hairNames.indices) : wanted
        grid(all.count * n, columns: wanted.isEmpty ? n * 2 : n, cell: CGSize(width: 116, height: 168), scale: zoom(words) ?? 1.45, to: out) { k in
            let i = all[k / n], actor = Actor(PersonLook(build: i % 7 == 6 ? .child : .adult, skin: i % PersonLook.skins.count, hair: i, hairColor: [0, 2, 3, 1, 1, 4, 2, 3, 0, 5, 9, 1, 10, 0, 3, 0, 2, 11][i], outfit: i % 6, color: i % 8))
            actor.settle("idle", heading: turns[k % n])
            for _ in 0..<30 { actor.node.live(1 / 60) }
            return actor.node
        }
    case "clothes":
        // From five sides, sitting, walking, and on three more bodies
        let all = pieces(words), turns: [Float] = [0, 45, 90, 180, 300], bodies: [PersonLook.Body] = [.slim, .round, .strong], near = zoom(words), n = near == nil ? turns.count + 2 + bodies.count : 4
        grid(all.count * n, columns: near == nil ? n : 8, cell: CGSize(width: 130, height: 160), scale: near ?? (words.count > 2 ? 2 : 1.3), to: out) { k in
            let i = near == nil ? k % n : [0, 1, 2, 3][k % n]
            var look = studioLook(["robin", "sam", "kim", "gran"][k / n % 4])
            if i > turns.count + 1 { look.body = bodies[i - turns.count - 2] }
            return wearing(all[k / n], look, i == turns.count ? "sit" : i == turns.count + 1 ? "walk" : "idle", heading: i < turns.count ? turns[i] : i == turns.count + 1 ? 80 : 0, frames: 40 + i * 7)
        }
    case "fit":
        let all = pieces(words), long = PersonLook(skin: 1, hair: 2, hairColor: 3)
        let moments: [(PersonLook, String, Float, Int)] = [
            (studioLook("child"), "idle", 0, 40), (studioLook("child"), "idle", 160, 50), (studioLook("gran"), "idle", 50, 60), (long, "idle", 0, 70), (long, "idle", 180, 45), (long, "walk", 290, 52),
            (studioLook("sam"), "sleep", 0, 80), (studioLook("sam"), "dance", 0, 72), (studioLook("kim"), "dance", 35, 104), (studioLook("kim"), "carry", 25, 66), (long, "wave", 0, 88), (long, "read", 0, 120),
        ]
        grid(all.count * 12, columns: 12, cell: CGSize(width: 130, height: 160), scale: 1.6, to: out) { k in
            let (look, act, heading, frames) = moments[k % 12]
            return wearing(all[k / 12], look, act, heading: heading, frames: frames)
        }
    case "outfit":
        // A name begins the next person
        let names = ["robin", "sam", "gran", "kim", "child"], all = words.dropFirst(2).filter { zoom([$0]) == nil }.reduce(into: [[String]]()) { if names.contains($1) { $0.append([$1]) } else { $0[$0.count - 1].append($1) } }
        let turns: [Float] = [0, 45, 90, 180, 300, 0, 80, 0], acts = ["idle", "idle", "idle", "idle", "idle", "read", "walk", "sleep"], n = turns.count
        grid(all.count * n, columns: n, cell: CGSize(width: 140, height: 176), scale: zoom(words) ?? 1.7, to: out) { k in
            let one = all[k / n], clothes = pieces(["", ""] + one.dropFirst()).reduce([]) { Clothes.putOn($1, over: $0) }
            let actor = Actor(studioLook(one[0]), wearing: Clothes.outfit(clothes))
            actor.settle(acts[k % n], heading: turns[k % n])
            for _ in 0..<(40 + k % n * 7) { actor.node.live(1 / 60) }
            return actor.node
        }
    case "hats":
        let all = words.count > 2 ? pieces(words) : pieces(["", "", "beanie", "strawhat", "beret", "headscarf", "wreath", "raincoat", "cape"]), n = all.count * 2
        grid(PersonLook.hairNames.count * n, columns: n, cell: CGSize(width: 124, height: 180), scale: 1.1, to: out) { k in
            wearing(all[k % n / 2], PersonLook(skin: 1, hair: k / n, hairColor: k / n % 4), "idle", heading: k % 2 == 0 ? 25 : 140, frames: 40)
        }
    case "rail":
        let all = pieces(words), columns = 10, side = Int(186 * (zoom(words) ?? 1)), c = paper(side * columns, (side + 34) * ((all.count + columns - 1) / columns))
        for (i, one) in all.enumerated() {
            let doll = Mannequin([one]), x = i % columns * side, y = c.height - (i / columns + 1) * (side + 34) + 34
            if let image = Portrait.image(doll, box: doll.box, width: CGFloat(side) / 3) { c.draw(image, in: CGRect(x: x, y: y, width: side, height: side)) }
            let font = CTFontCreateWithName("Helvetica" as CFString, 26, nil), name = CTLineCreateWithAttributedString(NSAttributedString(string: Garment.all[one.garment]!.name, attributes: [.init(kCTFontAttributeName as String): font]))
            c.textPosition = CGPoint(x: CGFloat(x) + (CGFloat(side) - CTLineGetBoundsWithOptions(name, []).width) / 2, y: CGFloat(y - 24))
            CTLineDraw(name, c)
        }
        writePNG(c.makeImage(), to: out)
    case "steady":
        let picture = words.first { $0.hasSuffix(".png") }
        for one in pieces(words.filter { !$0.hasSuffix(".png") }) {
            func film(_ side: Float) -> (FigureNode, (Float) -> Void) {
                let node = wearing(one, studioLook("robin"), out == "turn" ? "idle" : out, heading: side, frames: 30), person = node.puppet as! PersonLife
                return (node, { if out == "turn" { person.turn(to: 30 * $0) } })
            }
            // Once round, or from four sides
            let all = (out == "turn" ? [0] : [20, 75, 160, 290] as [Float]).map { side -> (blink: Float, at: Int, side: Float, quads: Int) in
                let (node, move) = film(side), quads = node.quads
                let pops = blinks(node, seconds: out == "turn" ? 12 : 3, move), worst = pops.indices.max { pops[$0] < pops[$1] }!
                return (pops[worst], worst, side, quads)
            }
            let worst = all.max { $0.blink < $1.blink }!
            print(one.garment.padding(toLength: 15, withPad: " ", startingAt: 0), String(format: "%5d quads   at most %.2f%%, frame %d, heading %.0f", worst.quads, worst.blink, worst.at, worst.side))
            guard let picture else { continue }
            let (node, move) = film(worst.side)
            writePNG(blinking(node, seconds: out == "turn" ? 12 : 3, at: worst.at, move), to: picture.replacingOccurrences(of: ".png", with: "-\(one.garment).png"))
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
        let actor = who == "loaf" ? Actor(CatLook(), act: .loaf, heading: numbers.first.map { Float($0) } ?? -55) : Actor(who, words.count > 3 ? word(3) : nil)
        if who != "loaf", words.count > 3 {
            actor.settle(word(3), heading: 0)
            for _ in 0..<90 { actor.node.live(1 / 60) }
        }
        compare(actor.today, actor.node, feet: actor.feet, to: out)
        print(String(format: "overlap %.1f%%", overlap(actor) * 100))
    case "film": shoot(who, to: out)
    case "strip":
        let crop = numbers.count > 7 ? CGRect(x: numbers[4], y: numbers[5], width: numbers[6], height: numbers[7]) : CGRect(x: 0, y: 160, width: 400, height: 260)
        strip(who, from: Float(numbers[0]), to: Float(numbers[1]), count: Int(numbers[2]), columns: Int(numbers[3]), crop: crop, scale: numbers.count > 8 ? numbers[8] : 1, out: out)
    case "check": checkFigures(loud: out == "loud", long: out == "long")
    default: print(help)
    }
}

/// `x4` among the words shows less, but bigger.
private func zoom(_ words: [String]) -> CGFloat? { words.lazy.compactMap { $0.hasPrefix("x") ? Double($0.dropFirst()) : nil }.first.map { CGFloat($0) } }

/// Garments by name, each in another cloth. `dress=dots,12,0` is one in a cloth of its own.
private func pieces(_ words: [String]) -> [Clothes] {
    let cloths = [Cloth.readyMade[0], Cloth.readyMade[1], Cloth.readyMade[5], Cloth.readyMade[3], Cloth(.herringbone, 21, 0), Cloth(.roses, 1, 19), Cloth.readyMade[8], Cloth(.plain, 22), Cloth(.plain, 12), Cloth(.plain, 25)]
    let all = (Garment.basic + Garment.sewn + Garment.knitted).map(\.id), wanted = words.count > 2 ? words.dropFirst(2).filter { zoom([$0]) == nil } : all
    return wanted.compactMap { word in
        let parts = word.split(separator: "="), id = String(parts[0]), own = parts.count > 1 ? parts[1].split(separator: ",").map(String.init) : []
        guard let i = all.firstIndex(of: id) else { print("no garment called \(id)"); return nil }
        return Clothes(id, own.isEmpty ? cloths[i % cloths.count] : Cloth(.init(rawValue: own[0]) ?? .plain, own.count > 1 ? Int(own[1]) ?? 0 : 0, own.count > 2 ? Int(own[2]) ?? 0 : 0))
    }
}

/// Somebody in it, with something plain around it.
@MainActor private func wearing(_ one: Clothes, _ look: PersonLook, _ act: String, heading: Float, frames: Int) -> FigureNode {
    let usual = [Clothes("trousers", Cloth(.plain, 24)), Clothes("boots", Cloth(.plain, 25)), Clothes("jumper", Cloth(.plain, 1))]
    var all = Clothes.putOn(one, over: usual)
    if one.slot == .dress { all.removeAll { $0.garment == "trousers" } }
    let actor = Actor(look, wearing: Clothes.outfit(all))
    actor.settle(act, heading: heading)
    for _ in 0..<frames { actor.node.live(1 / 60) }
    return actor.node
}

func studioLook(_ name: String) -> PersonLook {
    let n = name.split(separator: ",").compactMap { Int($0) }
    if n.count == 5 { return PersonLook(skin: n[0], hair: n[1], hairColor: n[2], outfit: n[3], color: n[4]) }
    return switch name {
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

    init(_ name: String, _ act: String? = nil) {
        self = name == "cat" ? Actor(CatLook()) : name == "loaf" ? Actor(CatLook(), act: .loaf, heading: -55) : Actor(studioLook(name), act.flatMap(PersonAct.init) ?? .idle)
    }
    init(_ look: CatLook, seed: Int = 1) {
        node = FigureNode(CatLife(look, seed: seed), sharpness: 4)
        today = .cat(look, .sit, 0)
    }
    /// In the middle of an activity, to compare with today's drawing of it.
    init(_ look: CatLook, act: CatAct, heading: Float) {
        let cat = CatLife(look)
        cat.settle(at: .zero, heading: heading, act)
        for _ in 0..<40 { _ = cat.live(1 / 60) }
        node = FigureNode(cat, sharpness: 4)
        today = .cat(look, act, 0)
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
        let scene = SKScene(size: cell), stand = SKNode(), node = draw(k), life = node.puppet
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

/// Something that goes somewhere: the moments worth seeing, and the cues that start it.
struct Move {
    var from: Float, to: Float, roam = true, cues: [(at: Float, act: () -> Void)]
    static let cats = ["run", "jump", "down", "sleep", "wake", "uturn", "pet"], people = ["sit", "up", "bed", "rise", "uturn"]
    static let babies = ["go", "come", "sit", "stand", "sleep", "wake", "spin", "cot", "out"]
}

extension Actor {
    /// Gets them ready for a move. The cues do the rest.
    func move(_ name: String) -> Move {
        if let cat {
            switch name {
            case "run": cat.settle(at: V2(-220, 0), heading: 90); return Move(from: 0.9, to: 1.35, roam: false, cues: [(0.1, { cat.go(to: V2(600, 0), run: true) })])
            case "jump": cat.settle(at: V2(-50, 0), heading: 80); return Move(from: 0.1, to: 1.6, cues: [(0.1, { cat.jump(to: V2(50, 0), height: 55) })])
            case "down": cat.settle(at: V2(-50, 0), height: 55, heading: 80); return Move(from: 0.1, to: 1.6, cues: [(0.1, { cat.jump(to: V2(50, 20), height: 0) })])
            case "sleep": cat.settle(at: .zero, heading: -60); return Move(from: 0.1, to: 1.9, cues: [(0.1, { cat.begin(.sleep) })])
            case "wake": cat.settle(at: .zero, heading: -80, .sleep); return Move(from: 0.1, to: 3.6, cues: [(0.1, { cat.begin(.sit) })])
            case "uturn": cat.settle(at: V2(-20, 0), heading: 90, .walk); return Move(from: 0.8, to: 1.6, cues: [(0.05, { cat.go(to: V2(60, 0), then: .walk) }), (0.9, { cat.go(to: V2(-300, -60)) })])
            default: cat.settle(at: .zero, heading: -20); return Move(from: 0.1, to: 3, cues: [(0.1, { cat.finger = V3(-12, 92, 14) }), (1.2, { cat.finger = V3(10, 92, 14) }), (2.2, { cat.finger = nil })])
            }
        }
        if let baby {
            switch name {
            case "come": baby.settle(at: V2(0, -110)); return Move(from: 0.1, to: 3.5, cues: [(0.1, { baby.go(to: V2(0, 40)) })])
            case "sit": baby.settle(at: .zero, heading: 40, .walk); return Move(from: 0.1, to: 1.2, cues: [(0.1, { baby.begin(.idle) })])
            case "stand": baby.settle(at: .zero, heading: 25); return Move(from: 0.1, to: 7, cues: [(0.1, { baby.play(.stand) })])
            case "sleep": baby.settle(at: .zero, heading: 30); return Move(from: 0.1, to: 3.4, cues: [(0.1, { baby.begin(.sleep) })])
            case "wake": baby.settle(at: .zero, .sleep); return Move(from: 0.1, to: 2.4, cues: [(0.1, { baby.begin(.idle) })])
            case "spin": baby.settle(at: .zero); return Move(from: 0.1, to: 1.4, cues: [(0.1, { baby.turn(to: 170) })])
            case "cot": baby.settle(at: V2(20, 40), heading: -60); return Move(from: 0.1, to: 6.8, cues: [(0.1, { baby.sit(at: V2(0, -90), height: 60, from: V2(0, 20), .sleep) })])
            case "out": baby.settle(at: V2(0, -90), height: 60, .sleep); return Move(from: 0.1, to: 5.2, cues: [(0.1, { baby.go(to: V2(60, 40)) })])
            default: baby.settle(at: V2(-70, 0), heading: 30); return Move(from: 0.1, to: 4.2, cues: [(0.1, { baby.go(to: V2(60, 10), heading: 0) })])
            }
        }
        let person = person!
        switch name {
        case "up": person.settle(at: .zero, height: 26, .read); return Move(from: 0.1, to: 1.6, cues: [(0.1, { person.go(to: V2(60, 40)) })])
        case "bed": person.settle(at: V2(0, 20)); return Move(from: 0.1, to: 2.8, cues: [(0.1, { person.sit(at: V2(0, -14), height: 30, from: V2(0, 20), .sleep) })])
        case "rise": person.settle(at: V2(0, -14), height: 30, .sleep); return Move(from: 0.1, to: 2.4, cues: [(0.1, { person.go(to: V2(60, 40), then: .wave) })])
        case "uturn": person.settle(at: V2(-40, 0), heading: 90); return Move(from: 0.6, to: 1.6, cues: [(0.05, { person.go(to: V2(300, 0)) }), (0.8, { person.go(to: V2(-100, 20)) })])
        default: person.settle(at: V2(-60, 20), heading: 60); return Move(from: 0.1, to: 2.6, cues: [(0.1, { person.sit(at: V2(0, -14), height: 26, from: V2(0, 20)) })])
        }
    }
}

@MainActor private func moves(_ who: String, _ name: String, only part: (Float, Float)? = nil, to path: String) {
    let actor = Actor(who), move = actor.move(name), (from, to) = part ?? (move.from, move.to)
    let cell = actor.baby == nil ? CGSize(width: move.roam ? 290 : 200, height: 180) : CGSize(width: 190, height: ["cot", "out"].contains(name) ? 170 : 118)
    moments(actor, columns: 6, times: (0..<18).map { from + (to - from) * Float($0) / 17 }, cell: cell, scale: 1.8, roam: move.roam, cues: move.cues, to: path)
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
        px.withUnsafeMutableBytes {
            CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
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
    let both = map.withUnsafeMutableBytes {
        CGContext(data: $0.baseAddress, width: p.w, height: p.h, bitsPerComponent: 8, bytesPerRow: p.w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
    }
    let c = paper(p.w * 3, p.h)
    for (i, image) in [p.a, p.b, both].enumerated() { c.draw(image, in: CGRect(x: i * p.w, y: 0, width: p.w, height: p.h)) }
    writePNG(c.makeImage(), to: path)
}
