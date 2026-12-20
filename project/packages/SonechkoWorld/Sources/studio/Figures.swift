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

/// A row of moments from a scene that plays by itself.
@MainActor func moments(_ life: Puppet, cell: CGSize, feet: CGPoint, scale: CGFloat, columns: Int, at times: [Float], follow: Bool = true, to path: String, _ cue: (Float) -> Void = { _ in }) {
    let sheet = Sheet(life.cutouts, density: 4), node = FigureNode(sheet)
    var now: Float = 0, solids = life.live(0)
    writeGrid(times.count, columns: columns, cell: cell, scale: scale, to: path) { k in
        while now < times[k] - 0.001 {
            now += 1 / 60
            cue(now)
            solids = life.live(1 / 60)
        }
        node.removeFromParent()
        let off = follow ? V2.zero : life.place
        node.position = CGPoint(x: feet.x + CGFloat(off.x), y: feet.y - CGFloat(off.y * Floor.slope) + CGFloat(life.height))
        node.show(solids)
        return node
    }
}

func studioLook(_ name: String) -> PersonLook {
    switch name {
    case "sam": PersonLook(skin: 3, hair: 0, hairColor: 0, outfit: 0, color: 2)
    case "gran": PersonLook(build: .elder, skin: 1, hair: 1, hairColor: 5, outfit: 0, color: 4, glasses: true)
    case "kim": PersonLook(skin: 4, hair: 0, hairColor: 1, outfit: 1, color: 3, glasses: true)
    default: PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1)
    }
}

@MainActor func figure(_ words: [String]) {
    let cell = CGSize(width: 150, height: 130), feet = CGPoint(x: 75, y: 22)
    switch words.first {
    case "turn":
        // studio figure turn OUT.png cat [ACT] [ANGLE...]   24 angles, or only the given ones but bigger
        let rest = words.dropFirst(3), act = rest.first.flatMap { CatAct(rawValue: $0) } ?? .sit
        let few = rest.compactMap { Float($0) }, angles = few.isEmpty ? (0..<24).map { Float($0) * 15 } : few
        let cat = CatLife(CatLook()), sheet = Sheet(cat.cutouts, density: 4)
        writeGrid(angles.count, columns: few.isEmpty ? 8 : min(4, few.count), cell: cell, scale: few.isEmpty ? 2 : 4, to: words[1]) { k in
            let node = FigureNode(sheet), one = CatLife(CatLook())
            one.settle(at: .zero, heading: angles[k], act)
            for _ in 0..<40 { _ = one.live(1 / 60) }
            node.position = feet
            node.show(one.live(1 / 60))
            if k % 6 == 0 { print("\(angles[k]) degrees: \(node.quads) quads") }
            return node
        }
    case "sheet":
        // studio figure sheet OUT.png cat ACT [HEADING] [FROM] [TO]   12 moments
        let cat = CatLife(CatLook()), act = CatAct(rawValue: words[3]) ?? .sit, n = words.dropFirst(4).compactMap { Float($0) }
        let from = n.count > 1 ? n[1] : 0, to = n.count > 2 ? n[2] : from + 3
        cat.settle(at: .zero, heading: n.first ?? 0, act == .walk ? .sit : act)
        if act == .walk { cat.go(to: V2(sin((n.first ?? 90).radians), cos((n.first ?? 90).radians)) * 3000) }
        moments(cat, cell: cell, feet: feet, scale: 3, columns: 4, at: (0..<12).map { from + (to - from) * Float($0) / 11 }, to: words[1])
    case "moves":
        // studio figure moves OUT.png NAME   a cat that gets from one thing to another, frame by frame
        let cat = CatLife(CatLook()), wide = CGSize(width: 190, height: 170)
        var cues: [(Float, () -> Void)] = [], from: Float = 0, to: Float = 2
        switch words[2] {
        case "run": cat.settle(at: V2(-220, 0), heading: 90); cues = [(0.1, { cat.go(to: V2(600, 0), run: true) })]; (from, to) = (0.9, 1.35)
        case "jump": cat.settle(at: V2(-50, 0), heading: 80); cues = [(0.1, { cat.jump(to: V2(50, 0), height: 55) })]; (from, to) = (0.1, 1.6)
        case "down": cat.settle(at: V2(-50, 0), height: 55, heading: 80); cues = [(0.1, { cat.jump(to: V2(50, 20), height: 0) })]; (from, to) = (0.1, 1.6)
        case "sleep": cat.settle(at: .zero, heading: -60); cues = [(0.1, { cat.begin(.sleep) })]; (from, to) = (0.1, 1.9)
        case "wake": cat.settle(at: .zero, heading: -80, .sleep); cues = [(0.1, { cat.begin(.sit) })]; (from, to) = (0.1, 3.6)
        case "uturn": cat.settle(at: V2(-20, 0), heading: 90, .walk); cues = [(0.05, { cat.go(to: V2(60, 0), via: [], then: .walk) }), (0.9, { cat.go(to: V2(-300, -60), then: .sit) })]; (from, to) = (0.8, 1.6)
        default: cat.settle(at: .zero, heading: -20); cues = [(0.1, { cat.finger = V3(-12, 92, 14) }), (1.2, { cat.finger = V3(10, 92, 14) }), (2.2, { cat.finger = nil })]; (from, to) = (0.1, 3)
        }
        moments(cat, cell: wide, feet: CGPoint(x: 95, y: 24), scale: 2.4, columns: 6, at: (0..<18).map { from + (to - from) * Float($0) / 17 }, follow: ["run"].contains(words[2]), to: words[1]) { t in
            for (at, act) in cues where abs(at - t) < 1 / 121 { act() }
        }
    case "coats":
        // studio figure coats OUT.png   every coat with every marking, sitting and on its way
        let coats = CatLook.Coat.allCases.flatMap { c in (0..<4).map { CatLook(coat: c, marks: $0) } }
        writeGrid(coats.count * 2, columns: 8, cell: CGSize(width: 150, height: 120), scale: 1.6, to: words[1]) { k in
            let cat = CatLife(coats[k / 2], seed: k)
            if k % 2 == 0 { cat.settle(at: .zero, heading: -20) } else {
                cat.settle(at: .zero, heading: 70, .walk)
                cat.go(to: V2(900, 330))
                for _ in 0..<(40 + k * 3) { _ = cat.live(1 / 60) }
            }
            let node = FigureNode(Sheet(cat.cutouts, density: 4))
            node.position = CGPoint(x: 75, y: 20)
            node.show(cat.live(1 / 60))
            return node
        }
    case "portraits":
        // studio figure portraits OUT.png   stills of everybody in different moods, and of the cat
        var all: [CGImage?] = []
        for name in ["robin", "sam", "gran", "kim"] {
            for (act, mood) in [(PersonAct.idle, Mood.calm), (.wave, .happy), (.read, .thinking), (.idle, .surprised)] {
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
        let c = CGContext(data: nil, width: 330 * 5, height: 330 * 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        c.setFillColor((0xF6E8CE as Tone).cg)
        c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
        for (i, image) in all.enumerated() { if let image { c.draw(image, in: CGRect(x: i / 4 * 330, y: (3 - i % 4) * 330, width: 330, height: 330)) } }
        writePNG(c.makeImage(), to: words[1])
    case "hair":
        // studio figure hair OUT.png   every hairstyle from six sides
        let turns: [Float] = [0, 45, 90, 135, 180, 270]
        writeGrid(PersonLook.hairNames.count * turns.count, columns: turns.count * 2, cell: CGSize(width: 116, height: 150), scale: 1.45, to: words[1]) { k in
            let i = k / turns.count, node = FigureNode(PersonLife(PersonLook(skin: i % 6, hair: i, hairColor: [0, 2, 3, 1, 1, 4, 2, 3, 0, 5][i], outfit: i % 6, color: i % 8)), sharpness: 4)
            (node.puppet as? PersonLife)?.settle(at: .zero, heading: turns[k % turns.count])
            for _ in 0..<30 { node.live(1 / 60) }
            node.position = CGPoint(x: 56, y: 6)
            return node
        }
    case "wardrobe":
        // studio figure wardrobe OUT.png   clothes that no look has yet, from five sides and on the way
        let sets: [[Garment]] = [[.raincoat], [.blouse, .pleatedSkirt], [.jumper, .scarf, .beanie]], looks = ["robin", "kim", "sam"], turns: [Float] = [0, 45, 90, 180, 300]
        writeGrid(sets.count * (turns.count + 3), columns: turns.count + 3, cell: CGSize(width: 130, height: 150), scale: 1.9, to: words[1]) { k in
            let i = k / (turns.count + 3), n = k % (turns.count + 3), life = PersonLife(studioLook(looks[i]), wearing: Garment.basics + sets[i]), node = FigureNode(life, sharpness: 4)
            life.settle(at: .zero, heading: n < turns.count ? turns[n] : 90, n == turns.count ? .sit : .idle)
            if n == turns.count { life.settle(at: .zero, .sit) }
            if n > turns.count { life.go(to: V2(900, 200)) }
            for _ in 0..<(40 + n * 7) { node.live(1 / 60) }
            node.position = CGPoint(x: 65, y: 10)
            return node
        }
    case "check": checkFigures(loud: words.contains("loud"))
    case "six": six(words.dropFirst().first.flatMap { Int($0) } ?? 900)
    case "film": shoot(words.count > 2 ? words[2] : "first", to: words[1])
    case "strip":
        // studio figure strip OUT.png SCENE FROM TO COUNT COLUMNS [X Y W H] [SCALE]   moments of a scene side by side
        let n = words.dropFirst(3).compactMap { Double($0) }, crop = n.count > 7 ? CGRect(x: n[4], y: n[5], width: n[6], height: n[7]) : CGRect(x: 0, y: 160, width: 400, height: 260)
        strip(words[2], from: Float(n[0]), to: Float(n[1]), count: Int(n[2]), columns: Int(n[3]), crop: crop, scale: n.count > 8 ? n[8] : 1, out: words[1])
    case "acts":
        // studio figure acts OUT.png LOOK [FRAMES]   every activity of a person, a row each
        let tall = CGSize(width: 150, height: 175), n = words.dropFirst(3).first.flatMap { Int($0) } ?? 6, only = words.dropFirst(4).compactMap { PersonAct(rawValue: $0) }
        let acts = only.isEmpty ? PersonAct.allCases : only
        var lives: [PersonAct: (PersonLife, FigureNode, Float)] = [:]
        writeGrid(acts.count * n, columns: n * (acts.count > 8 ? 2 : 1), cell: tall, scale: acts.count > 4 ? 1.6 : 2.6, to: words[1]) { k in
            let act = acts[k / n]
            if lives[act] == nil {
                let one = PersonLife(studioLook(words[2]))
                one.settle(at: .zero, act == .walk || act == .carry ? .idle : act)
                if act == .walk || act == .carry { one.go(to: V2(3000, act == .carry ? 3000 : 0), carrying: act == .carry) }
                lives[act] = (one, FigureNode(Sheet(one.cutouts, density: 4)), 0)
            }
            let (one, node, _) = lives[act]!
            let step: Float = act == .read || act == .tea ? 0.5 : act == .walk ? 0.1 : 0.16, skip: Float = k % n == 0 ? 1.1 : step
            var solids: [Solid] = []
            for _ in 0..<Int((skip * 60).rounded()) { solids = one.live(1 / 60) }
            node.show(solids)
            node.removeFromParent()
            node.position = CGPoint(x: 75, y: 18 + CGFloat(one.height))
            return node
        }
    case "person":
        // studio figure person OUT.png LOOK [ANGLE...]   somebody who stands still
        let figure = PersonFigure(studioLook(words[2])), sheet = Sheet(figure.cutouts, density: 4), box = CGSize(width: 130, height: 160)
        let few = words.dropFirst(3).compactMap { Float($0) }, angles = few.isEmpty ? (0..<24).map { Float($0) * 15 } : few
        print("sheet \(sheet.image.width) x \(sheet.image.height)")
        writeGrid(angles.count, columns: few.isEmpty ? 8 : min(4, few.count), cell: box, scale: few.isEmpty ? 2 : 3.4, to: words[1]) { k in
            let node = FigureNode(sheet)
            node.position = CGPoint(x: 65, y: 14)
            node.show(figure.standIn(turn: angles[k]))
            if k % 6 == 0 { print("\(angles[k]) degrees: \(node.quads) quads") }
            return node
        }
        writePNG(sheet.image, to: words[1].replacingOccurrences(of: ".png", with: "-sheet.png"))
    case "match":
        // studio figure match OUT.png LOOK
        let figure = PersonFigure(studioLook(words[2])), node = FigureNode(Sheet(figure.cutouts, density: 4))
        node.show(figure.standIn(turn: 0))
        compare(.person(studioLook(words[2]), .idle, 0), node, feet: CGPoint(x: 75, y: 180), to: words[1])
    case "pens":
        // studio figure pens FOLDER   today's drawings and the new figures at the size of the game, to compare their lines
        let one = studioLook("robin"), folder = words[1]
        for (name, old, puppet, unit) in [("cat", Sprite.cat(CatLook(), .sit, 0), CatLife(CatLook()) as Puppet, Scenes.catUnit), ("person", .person(one, .idle, 0), PersonLife(one), Scenes.personUnit)] {
            // Four times as fine as the phone, to measure parts of a pixel.
            writePNG(old.image(width: old.canvas.width * unit, scale: 12), to: "\(folder)/\(name)-today.png")
            let scene = SKScene(size: CGSize(width: old.canvas.width * unit, height: old.canvas.height * unit)), stand = SKNode()
            stand.position = CGPoint(x: scene.size.width / 2, y: 8)
            stand.addChild(FigureNode(puppet, unit: unit, sharpness: 8))
            scene.addChild(stand)
            writePNG(Camera()!.photograph(scene, at: 0, width: Int(scene.size.width * 12), height: Int(scene.size.height * 12)), to: "\(folder)/\(name)-new.png")
        }
    case "today":
        // studio figure today OUT.png   today's people, big
        let robin = PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1), sam = PersonLook(skin: 3, hair: 0, hairColor: 0, outfit: 0, color: 2)
        writeSheet([.person(robin, .idle, 0), .person(sam, .idle, 0), .person(robin, .sit, 0), .person(robin, .walk, 2)].map(sheetEntry), cell: 480, columns: 4, to: words[1])
    case "overlap":
        // studio figure overlap OUT.png   today's drawing, the new figure, and both on top of each other
        let cat = CatLife(CatLook()), node = FigureNode(Sheet(cat.cutouts, density: 4))
        node.show(cat.live(0))
        compare(.cat(CatLook(), .sit, 0), node, feet: CGPoint(x: 60, y: 100), to: words[1])
    default: print("studio figure turn|sheet|film OUT ...")
    }
}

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
@MainActor func overlap(_ old: Sprite, _ new: FigureNode, feet: CGPoint) -> Double {
    guard let p = pair(old, new, feet: feet) else { return 0 }
    var both = 0, any = 0
    for i in 0..<(p.w * p.h) {
        let x = p.pa[i * 4 + 3] > 127, y = p.pb[i * 4 + 3] > 127
        if x && y { both += 1 }
        if x || y { any += 1 }
    }
    return Double(both) / Double(max(1, any))
}

/// Today's drawing, the new figure, and where they differ: red was there, blue is new.
@MainActor func compare(_ old: Sprite, _ new: FigureNode, feet: CGPoint, to path: String) {
    guard let p = pair(old, new, feet: feet) else { return }
    var map = [UInt8](repeating: 255, count: p.w * p.h * 4)
    for i in 0..<(p.w * p.h) {
        let x = p.pa[i * 4 + 3] > 127, y = p.pb[i * 4 + 3] > 127
        let tone: (UInt8, UInt8, UInt8) = x && y ? (200, 200, 200) : x ? (220, 80, 60) : y ? (60, 120, 220) : (255, 255, 255)
        (map[i * 4], map[i * 4 + 1], map[i * 4 + 2]) = tone
    }
    let space = CGColorSpace(name: CGColorSpace.sRGB)!, info = CGImageAlphaInfo.noneSkipLast.rawValue
    let both = CGContext(data: &map, width: p.w, height: p.h, bitsPerComponent: 8, bytesPerRow: p.w * 4, space: space, bitmapInfo: info)!.makeImage()!
    let c = CGContext(data: nil, width: p.w * 3, height: p.h, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: info)!
    c.setFillColor((0xF6E8CE as Tone).cg)
    c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
    for (i, image) in [p.a, p.b, both].enumerated() { c.draw(image, in: CGRect(x: i * p.w, y: 0, width: p.w, height: p.h)) }
    writePNG(c.makeImage(), to: path)
}
