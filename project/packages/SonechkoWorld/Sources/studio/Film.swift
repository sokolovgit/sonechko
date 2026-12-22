import AVFoundation
import CoreGraphics
import Foundation
import HearthFigure
import HearthInk
import HearthPuppet
import SonechkoArt
import SpriteKit

/// The finished first room as the app builds it, with living figures in it.
@MainActor final class RoomSet {
    let scene: SKScene, size = Place.roomSize
    private(set) var figures: [(node: FigureNode, depth: () -> CGFloat?)] = []
    private var cues: [(at: Float, act: () -> Void)] = []
    private(set) var time: Float = 0
    var each: (Float) -> Void = { _ in }

    init(room: Int = 0, style: Int = 0) {
        scene = SKScene(size: size)
        scene.anchorPoint = CGPoint(x: 0, y: 1)
        let wall = sprite(.room(room, .first(in: room), .first, .winter, .day))
        wall.position = CGPoint(x: size.width / 2, y: -size.height / 2)
        wall.zPosition = 0
        for f in Furnishing.all where f.room == room && f.project != "wallpaper" {
            let node = piece(f.project, style)
            node.zPosition = switch f.layer { case .wall: 2 + f.y * 0.001; case .floor: 4; case .standing: depth(f.y); case .hanging: 60 }
        }
    }

    func depth(_ y: CGFloat) -> CGFloat { 10 + y * 0.1 }

    private func sprite(_ s: Sprite) -> SKSpriteNode {
        let node = SKSpriteNode(texture: s.image(width: s.canvas.width, scale: 3).map { SKTexture(cgImage: $0) }, size: s.canvas)
        scene.addChild(node)
        return node
    }

    @discardableResult
    func piece(_ id: String, _ style: Int = 0) -> SKSpriteNode {
        let f = Furnishing.byProject[id.replacingOccurrences(of: "+", with: "")]!, node = sprite(.furniture(id, f.offers[style], 0)), edge = f.bleed / f.canvas.height
        node.anchorPoint = CGPoint(x: 0.5, y: f.layer == .hanging ? 1 - edge : edge)
        node.position = CGPoint(x: f.x, y: -(f.layer == .hanging ? f.y - f.size.height : f.y))
        return node
    }

    /// `depth` puts somebody on or in a piece of furniture. Otherwise whoever is further down is in front.
    func add(_ puppet: Puppet, unit: CGFloat, depth: @escaping () -> CGFloat? = { nil }) -> FigureNode {
        let node = FigureNode(puppet, unit: unit)
        scene.addChild(node)
        figures.append((node, depth))
        return node
    }

    func at(_ t: Float, _ act: @escaping () -> Void) { cues.append((t, act)) }

    func step(_ dt: Float) {
        time += dt
        for cue in cues where cue.at <= time { cue.act() }
        cues.removeAll { $0.at <= time }
        for (node, depth) in figures {
            node.live(TimeInterval(dt))
            node.zPosition = depth() ?? self.depth(CGFloat(node.puppet.place.y * Ground.slope) * node.unit)
        }
        each(dt)
    }
}

enum Scenes {
    static let personUnit: CGFloat = 0.76, catUnit: CGFloat = 0.567

    /// The sixteen seconds of the experiment, and a few more, because nobody gets from the armchair to the bed in a blink.
    @MainActor static func first(_ look: PersonLook, _ coat: CatLook) -> (set: RoomSet, length: Float) {
        let set = RoomSet(), cat = CatLife(coat, seed: 3), person = PersonLife(look, seed: 5)
        let bed = Furnishing.byProject["bed"]!, chair = Furnishing.byProject["armchair"]!
        var goal = chair
        let c = set.add(cat, unit: catUnit) { cat.isUp ? set.depth(bed.y) + 0.5 : nil }, p = set.add(person, unit: personUnit) { person.isUp ? set.depth(goal.y) + 0.3 : nil }
        func cf(_ x: CGFloat, _ y: CGFloat) -> V2 { c.floor(CGPoint(x: x, y: -y)) }
        func pf(_ x: CGFloat, _ y: CGFloat) -> V2 { p.floor(CGPoint(x: x, y: -y)) }
        func lift(_ from: CGFloat, _ to: CGFloat, _ unit: CGFloat) -> Float { Float((from - to) / unit) }

        cat.settle(at: cf(126, 398), heading: -76, .sleep)
        // Between the bed and the armchair, so that she can walk behind the armchair without ever crossing its front where it covers her.
        person.settle(at: pf(168, 352), heading: 8)
        set.at(1.1) { cat.begin(.sit) }
        set.at(3.9) { cat.interest = .us; cat.turn(to: -12) }

        // A finger strokes the cat.
        let finger = SKShapeNode(circleOfRadius: 11)
        finger.fillColor = SKColor(white: 1, alpha: 0.4)
        finger.strokeColor = SKColor(red: 0.42, green: 0.27, blue: 0.22, alpha: 0.5)
        finger.zPosition = 200
        finger.alpha = 0
        set.scene.addChild(finger)
        var stroking = false
        set.at(4.9) { stroking = true; finger.run(.fadeIn(withDuration: 0.15)) }
        set.at(7.3) { stroking = false; finger.run(.fadeOut(withDuration: 0.15)); cat.finger = nil }
        set.each = { _ in
            guard stroking else { return }
            let x = Float(sin(Double(set.time - 4.9) * 2.9)) * 15
            cat.finger = V3(x, 90, 16)
            finger.position = CGPoint(x: c.position.x + CGFloat(x) * catUnit, y: c.position.y + 88 * catUnit)
        }

        // Behind the armchair, out past its right side before coming forward, and round to its front.
        set.at(3.3) { person.go(to: pf(252, 366), via: [pf(204, 350), pf(296, 348), pf(344, 351), pf(348, 368)], heading: -60) }
        set.at(9.5) { person.turn(to: 180) }
        set.at(9.85) { person.turn(to: 0) }
        set.at(10.7) { person.sit(at: pf(252, 356), height: lift(356, 336, personUnit), from: pf(252, 366), .tea) }

        set.at(8.4) { cat.interest = .nothing; cat.go(to: cf(232, 403), then: .walk) }
        set.at(10.4) { cat.go(to: cf(174, 361), via: [cf(196, 398)], then: .sit) }
        // To the foot end, where her feet won't be.
        set.at(13.2) { cat.jump(to: cf(166, 340), height: lift(340, 298, catUnit), heading: -80, then: .sleep) }

        // Only once they've left the armchair do they belong to the bed.
        set.at(16.4) { goal = bed }
        set.at(15.2) { person.sit(at: pf(82, 342), height: lift(342, 308, personUnit), via: [pf(196, 380)], from: pf(84, 358), .sleep) }
        let blanket = Blanket(set.piece("bed+")), stroke = set.each
        blanket.sprite.zPosition = set.depth(bed.y) + 0.4
        set.each = { dt in
            stroke(dt)
            blanket.live(dt, covers: person.lying > 0.55, breath: person.breathing)
        }
        return (set, 21.5)
    }

    /// A quiet evening: somebody knits, and the cat wants to be where the wool is.
    @MainActor static func lap(_ look: PersonLook, _ coat: CatLook) -> (set: RoomSet, length: Float) {
        let set = RoomSet(), cat = CatLife(coat, seed: 8), person = PersonLife(look, seed: 11), chair = Furnishing.byProject["armchair"]!
        var onLap = false
        let p = set.add(person, unit: personUnit) { set.depth(chair.y) + 0.3 }, c = set.add(cat, unit: catUnit) { onLap ? set.depth(chair.y) + 0.35 : nil }
        person.settle(at: p.floor(CGPoint(x: 252, y: -356)), height: Float(20 / personUnit), .knit)
        cat.settle(at: c.floor(CGPoint(x: 96, y: -398)), heading: 40)
        set.at(1.2) { cat.go(to: c.floor(CGPoint(x: 236, y: -394)), heading: 150) }
        set.at(1.6) { person.interest = .point(V3(-60, 0, 120)) }
        set.at(4.4) { onLap = true; cat.jump(to: cat.place, height: 10, heading: -30, then: .knead) }
        set.at(5.2) { person.begin(.sit); person.interest = .point(V3(0, 30, 60)) }
        set.at(9.4) { cat.begin(.sleep) }
        set.at(11) { person.interest = .nothing }
        set.each = { _ in if onLap { c.ride(on: p) } }
        return (set, 14)
    }

    /// An afternoon in the nursery: somebody knits, and the baby finds out what else there is, until it climbs into its cot.
    @MainActor static func nursery(_ look: PersonLook) -> (set: RoomSet, length: Float) {
        let set = RoomSet(room: 2), baby = BabyLife(look, seed: 4), person = PersonLife(studioLook("robin"), seed: 6), cot = Furnishing.byProject["cot"]!, chair = Furnishing.byProject["rocker"]!
        let b = set.add(baby, unit: personUnit) { baby.isUp ? set.depth(cot.y) + 0.3 : nil }, p = set.add(person, unit: personUnit) { set.depth(chair.y) + 0.3 }
        func bf(_ x: CGFloat, _ y: CGFloat) -> V2 { b.floor(CGPoint(x: x, y: -y)) }
        person.settle(at: p.floor(CGPoint(x: 336, y: -404)), height: Float(30 / personUnit), .knit)
        baby.settle(at: bf(160, 396), heading: 12)
        set.at(0.8) { baby.play(.hands) }
        set.at(6) { baby.go(to: bf(250, 400), heading: 40) }
        set.at(8) { person.interest = .point(V3(-80, 10, 60)) }
        set.at(10.4) { baby.play(.stand) }
        set.at(17.3) { baby.interest = .us; baby.begin(.wave) }
        set.at(19.8) { baby.begin(.cheer); person.mood = .love }
        set.at(22) { baby.begin(.idle); baby.interest = .nothing; person.interest = .nothing; person.mood = nil }
        set.at(22.8) { baby.sit(at: bf(92, 336), height: Float(36 / b.unit), via: [bf(180, 380)], from: bf(92, 362), .sleep) }
        return (set, 38)
    }

    @MainActor static func named(_ name: String) -> (set: RoomSet, length: Float) {
        switch name {
        case "lap": lap(studioLook("gran"), CatLook(coat: .grey, marks: 3))
        case "nursery": nursery(studioLook("baby"))
        default: first(studioLook("robin"), CatLook())
        }
    }
}

/// Draws a scene at 60 frames a second straight into a film file.
@MainActor func shoot(_ name: String, to path: String) {
    let (set, length) = Scenes.named(name), camera = Camera()!, w = Int(set.size.width) * 3, h = Int(set.size.height) * 3
    let url = URL(fileURLWithPath: path)
    try? FileManager.default.removeItem(at: url)
    guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { return print("can't write \(path)") }
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 14_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
    ])
    let feed = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
    ])
    writer.add(input)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)
    for i in 0..<Int(length * 60) {
        set.step(1 / 60)
        autoreleasepool {
            guard let picture = camera.expose(set.scene, at: TimeInterval(i) / 60, width: w, height: h), let pool = feed.pixelBufferPool else { return }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { return }
            CVPixelBufferLockBaseAddress(buffer, [])
            picture.getBytes(CVPixelBufferGetBaseAddress(buffer)!, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
            CVPixelBufferUnlockBaseAddress(buffer, [])
            while !input.isReadyForMoreMediaData { usleep(1000) }
            feed.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: 60))
        }
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    print("\(path): \(String(format: "%.1f", length)) s")
}

/// Moments of a scene side by side, cut out of the picture: the way to judge a film without watching it.
@MainActor func strip(_ name: String, from: Float, to: Float, count: Int, columns: Int, crop: CGRect, scale: CGFloat, out: String) {
    let (set, _) = Scenes.named(name), camera = Camera()!, k = 3, w = Int(set.size.width) * k, h = Int(set.size.height) * k
    let cw = Int(crop.width * scale), ch = Int(crop.height * scale), rows = (count + columns - 1) / columns
    let c = CGContext(data: nil, width: cw * columns, height: ch * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    for i in 0..<count {
        let t = from + (to - from) * Float(i) / Float(max(1, count - 1))
        while set.time < t - 0.001 { set.step(1 / 60) }
        guard let image = camera.photograph(set.scene, at: TimeInterval(set.time), width: w, height: h) else { continue }
        let part = image.cropping(to: CGRect(x: crop.minX * CGFloat(k), y: crop.minY * CGFloat(k), width: crop.width * CGFloat(k), height: crop.height * CGFloat(k)))!
        c.interpolationQuality = .high
        c.draw(part, in: CGRect(x: i % columns * cw, y: c.height - (i / columns + 1) * ch, width: cw - 2, height: ch - 2))
    }
    writePNG(c.makeImage(), to: out)
}
