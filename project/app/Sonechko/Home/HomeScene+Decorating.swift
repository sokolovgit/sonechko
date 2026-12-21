import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit
import SwiftUI

// MARK: Things that have moved in

extension HomeScene {
    /// Her own drawings on the walls.
    /// Her own drawings, each on its nail.
    func picturesChanged(hung: Bool = false) {
        guard builtStage >= 0 else { return }
        let here = store.house.pictures.filter { $0.room <= builtStage }, w = CGFloat(Picture.width)
        for p in here {
            let node = pictures[p.id] ?? SKSpriteNode(), isNew = pictures[p.id] == nil
            let spot = point(p.room, p.x, p.y)
            if isNew {
                world.addChild(node)
                pictures[p.id] = node
            }
            guard grip?.node !== node else { continue }
            node.texture = store.art.texture(.drawing(p.drawing, framed: true), w)
            node.size = CGSize(width: w, height: w)
            node.position = spot
            node.zPosition = 2.6 + CGFloat(p.id) * 0.001
            // A new one swings on its nail.
            guard isNew, hung else { continue }
            node.run(.sequence([.rotate(toAngle: 0.12, duration: 0), .rotate(toAngle: -0.08, duration: 0.16).eased(), .rotate(toAngle: 0.04, duration: 0.14).eased(), .rotate(toAngle: 0, duration: 0.12).eased()]))
        }
        hangQuilt()
        for (id, node) in pictures where id != Self.quilt && !here.contains(where: { $0.id == id }) {
            node.removeFromParent()
            pictures[id] = nil
        }
    }

    /// The quilt of scraps hangs among the pictures, under a number no picture has.
    static let quilt = 0

    private func hangQuilt() {
        guard let hook = store.house.quilt, hook.room <= builtStage else { return _ = pictures.removeValue(forKey: Self.quilt)?.removeFromParent() }
        let node = pictures[Self.quilt] ?? SKSpriteNode(), patches = Sprite.quilt(store.house.scraps.map(\.cloth)), w = CGFloat(Quilt.width)
        if pictures[Self.quilt] == nil {
            world.addChild(node)
            pictures[Self.quilt] = node
        }
        guard grip?.node !== node else { return }
        node.texture = store.art.texture(patches, w)
        node.size = CGSize(width: w, height: w * patches.canvas.height / patches.canvas.width)
        node.position = point(hook.room, hook.x, hook.y)
        node.zPosition = 2.58
    }

    func thing(at p: CGPoint) -> ItemID? { things.filter { $0.value.frame.insetBy(dx: -4, dy: -4).contains(p) }.max { $0.value.zPosition < $1.value.zPosition }?.key }

    /// The picture under a finger, unless furniture stands before it.
    func picture(at p: CGPoint) -> Int? {
        guard let (id, _) = pictures.filter({ $0.value.frame.contains(p) }).max(by: { $0.value.zPosition < $1.value.zPosition }) else { return nil }
        return piece(at: p).map { $0.layer == .wall } ?? true ? id : nil
    }

    private func depth(of perch: Perch) -> CGFloat {
        if perch.kind == .hang { return 61 }
        guard let f = perch.project.flatMap({ Furnishing.byProject[$0] }) else { return perch.kind == .floor ? depth(perch.room, perch.y) : 3 }
        return f.layer == .wall ? 3 : depth(of: f) + 0.05
    }

    /// Puts everything that has a place where it belongs.
    func refreshThings() {
        var shown: Set<ItemID> = []
        for thing in store.house.things {
            guard let perch = thing.place.flatMap({ Perch.byID[$0] }), perch.room <= builtStage, store.isThere(perch), perch.project != pending || pending == nil, !unseen.contains(thing.item) else { continue }
            shown.insert(thing.item)
            let w = perch.width(of: thing.item), picture = store.house.sprite(thing, store.family, store.residents), node = things[thing.item] ?? sprite(picture, w, z: 0)
            if things[thing.item] == nil {
                node.name = "thing"
                world.addChild(node)
                things[thing.item] = node
            }
            guard grip?.node !== node else { continue }
            let at = store.house.spot(perch)
            node.texture = store.art.texture(picture, w)
            node.size = CGSize(width: w, height: w)
            node.anchorPoint = CGPoint(x: 0.5, y: perch.kind == .hang ? 1 : 0.06)
            node.position = point(perch.room, at.x, at.y)
            node.zPosition = depth(of: perch)
            node.color = light == .night ? UIColor(red: 0.27, green: 0.32, blue: 0.54, alpha: 1) : UIColor(red: 0.9, green: 0.6, blue: 0.42, alpha: 1)
            node.colorBlendFactor = perch.room == 4 && light != .day ? (light == .night ? 0.36 : 0.14) : 0
        }
        for (item, node) in things where !shown.contains(item) {
            node.removeFromParent()
            things[item] = nil
        }
    }

    /// Something moved in, moved, or went back into the basket. Props come and go with it.
    func thingsChanged() {
        guard builtStage >= 0 else { return }
        if store.screen != .home, let new = store.house.things.last, things[new.item] == nil { unseen.insert(new.item) }
        for id in Set(Perch.all.compactMap { $0.prop == nil ? nil : $0.project }) where furniture[id] != nil { addFurniture(Furnishing.byProject[id]!) }
        refreshThings()
    }

    func twinkle(at p: CGPoint, width: CGFloat) {
        for k in 0..<9 {
            let n = sprite(.ornament(.spark), .random(in: 7...14), z: 95), a = CGFloat(k) / 9 * 2 * .pi, d = width * 0.5 + .random(in: 8...20)
            n.position = CGPoint(x: p.x, y: p.y + width * 0.45)
            n.run(.sequence([.group([.moveBy(x: cos(a) * d, y: sin(a) * d, duration: 0.5).eased(.easeOut), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))
            world.addChild(n)
        }
    }
}

// MARK: Picking things up

extension HomeScene {
    /// A piece or a thing that's in her hand.
    struct Grip {
        let node: SKSpriteNode
        let piece: Furnishing?
        let thing: ItemID?
        var picture: Int?
        /// From the finger to the node, so nothing jumps when it's picked up.
        let reach: CGVector
        /// Things that stand on the piece come along.
        let riders: [(SKSpriteNode, CGVector)]
        let depth: CGFloat
    }

    /// These belong to the window, the wall or the trees.
    private static let fixed: Set<String> = ["curtains", "wallpaper", "herbs", "lanterns", "gate"]

    func canSlide(_ f: Furnishing) -> Bool { !Self.fixed.contains(f.project) }

    func lift(at p: CGPoint, only: ProjectID? = nil) {
        guard grip == nil else { return }
        if only == nil, let (item, node) = things.filter({ $0.value.calculateAccumulatedFrame().insetBy(dx: -8, dy: -8).contains(p) }).max(by: { $0.value.zPosition < $1.value.zPosition }) {
            grip = Grip(node: node, piece: nil, thing: item, reach: CGVector(dx: node.position.x - p.x, dy: node.position.y - p.y), riders: [], depth: node.zPosition)
            showHints(for: item)
        } else if only == nil, let id = picture(at: p), let node = pictures[id] {
            grip = Grip(node: node, piece: nil, thing: nil, picture: id, reach: CGVector(dx: node.position.x - p.x, dy: node.position.y - p.y), riders: [], depth: node.zPosition)
        } else if let f = piece(at: p), canSlide(f), only.map({ $0.rawValue == f.project }) ?? true, let node = furniture[f.project] {
            let riders = store.house.things.compactMap { thing -> (SKSpriteNode, CGVector)? in
                guard Perch.byID[thing.place ?? ""]?.project == f.project, let n = things[thing.item] else { return nil }
                return (n, CGVector(dx: n.position.x - node.position.x, dy: n.position.y - node.position.y))
            }
            grip = Grip(node: node, piece: f, thing: nil, reach: CGVector(dx: node.position.x - p.x, dy: node.position.y - p.y), riders: riders, depth: node.zPosition)
            for r in people.values where r.goal?.project == f.project { r.moveOn() }
        }
        guard let grip else { return }
        store.fire(.pickUp)
        grip.node.removeAllActions()
        grip.node.zPosition = 64
        grip.riders.forEach { $0.0.zPosition = 64.5 }
        grip.node.run(.scaleX(to: (grip.node.xScale < 0 ? -1 : 1) * 1.05, y: 1.05, duration: 0.1).eased(.easeOut))
    }

    func carry(to p: CGPoint) {
        guard let grip else { return }
        var q = CGPoint(x: p.x + grip.reach.dx, y: p.y + grip.reach.dy)
        if let f = grip.piece {
            let here = keepInside(f, local(q, f.room))
            q = point(f.room, here.x, here.y - (f.layer == .hanging ? f.size.height : 0))
        }
        // A picture can go to any wall of the house.
        if grip.picture != nil, let room = room(at: q) ?? room(at: p), room < 4 {
            let here = local(q, room), half = grip.node.size.width / 2, tall = grip.node.size.height / 2
            q = point(room, min(400 - half - 6, max(half + 6, here.x)), min(298 - tall, max(tall + 8, here.y)))
        }
        grip.node.position = q
        for (n, d) in grip.riders { n.position = CGPoint(x: q.x + d.dx, y: q.y + d.dy) }
        guard grip.thing != nil else { return }
        let best = nearestHint(to: q)
        for h in hints { h.setScale(h === best ? 1.35 : 1) }
    }

    func release() {
        guard let held = grip else { return }
        grip = nil
        if let f = held.piece {
            let id = ProjectID(f.project), here = keepInside(f, local(held.node.position, f.room), hanging: f.layer == .hanging)
            var shift = Shift(x: here.x - f.x, y: f.layer == .hanging ? 0 : here.y - f.y, flipped: store.house.shifts[id]?.flipped ?? false)
            // The first place pulls a little.
            if hypot(shift.x, shift.y) < 11 { (shift.x, shift.y) = (0, 0) }
            store.slide(id, shift)
            if furniture[f.project] === held.node { addFurniture(f); refreshThings() }
            store.fire(.drop)
            furniture[f.project]?.run(.sequence([.scaleY(to: 0.93, duration: 0.05), .scaleY(to: 1.03, duration: 0.08).eased(), .scaleY(to: 1, duration: 0.08)]))
        } else if let item = held.thing {
            let target = nearestHint(to: held.node.position)?.name.flatMap { Perch.byID[$0] }
            hints.forEach { $0.removeFromParent() }
            hints = []
            held.node.removeAllActions()
            held.node.setScale(1)
            if let target { store.place(item, at: target) } else { refreshThings() }
            store.fire(.drop)
        } else if let id = held.picture {
            held.node.setScale(1)
            if let room = room(at: held.node.position), room < 4 {
                let here = local(held.node.position, room)
                if id == Self.quilt { store.moveQuilt(to: Hook(room: room, x: here.x, y: here.y)) } else { store.changePicture(id) { ($0.room, $0.x, $0.y) = (room, here.x, here.y) } }
            }
            picturesChanged()
            store.fire(.hammer)
        }
    }

    private func showHints(for item: ItemID) {
        hints = store.freePerches(for: item).filter { $0.room <= builtStage }.map { perch in
            let w = max(26, perch.width), node = sprite(.ornament(.ring), w, z: 63), at = store.house.spot(perch)
            node.name = perch.id
            node.position = point(perch.room, at.x, at.y + (perch.kind == .hang ? w * 0.4 : -w * 0.4))
            node.color = UIColor(red: 0.96, green: 0.66, blue: 0.26, alpha: 1)
            node.colorBlendFactor = 1
            node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.45, duration: 0.5).eased(), .fadeAlpha(to: 1, duration: 0.5).eased()])))
            world.addChild(node)
            return node
        }
    }

    private func nearestHint(to p: CGPoint) -> SKNode? {
        let best = hints.min { hypot($0.position.x - p.x, $0.position.y - p.y) < hypot($1.position.x - p.x, $1.position.y - p.y) }
        return best.flatMap { hypot($0.position.x - p.x, $0.position.y - p.y) < 90 ? $0 : nil }
    }

    /// Wall pieces stay on the wall, everything else on the floor or the lawn.
    private func keepInside(_ f: Furnishing, _ p: CGPoint, hanging: Bool = false) -> CGPoint {
        let size = Place.size(f.room), half = min(size.width / 2, f.size.width / 2)
        let x = min(size.width - half + 8, max(half - 8, p.x))
        let y: CGFloat = switch f.layer {
        case .hanging: f.y
        case .wall: min(292, max(f.size.height + 8, p.y))
        case .floor: f.room == 4 ? min(412, max(60, p.y)) : min(416, max(300 + f.size.height, p.y))
        case .standing: f.room == 4 ? min(412, max(96, p.y)) : min(414, max(312, p.y))
        }
        return CGPoint(x: x, y: y)
    }

    @objc func heldDown(_ g: UILongPressGestureRecognizer) {
        guard let view else { return }
        let p = convertPoint(fromView: g.location(in: view))
        switch g.state {
        case .began: if canExplore, wet == nil, facade == nil { lift(at: p) }
        case .changed: carry(to: p)
        default: release()
        }
    }

    /// Dragging means something else while the brush is out: painting, or moving the piece it points at.
    func handles(_ g: UIPanGestureRecognizer, in view: UIView) -> Bool {
        let p = convertPoint(fromView: g.location(in: view))
        if let wet {
            switch g.state {
            case .began: wet.last = nil
            case .changed: stroke(to: p)
            default: wet.last = nil
            }
            return true
        }
        if g.state == .began, grip == nil, case let .piece(id) = store.brush { lift(at: p, only: id) }
        if g.state == .began, grip == nil, case let .picture(id) = store.brush, picture(at: p) == id { lift(at: p) }
        guard grip != nil else { return false }
        if g.state == .changed { carry(to: p) } else if g.state != .began { release() }
        return true
    }
}

// MARK: The brush

/// New paper going up, stroke by stroke.
final class Paintwork {
    let room: Int
    let crop = SKCropNode(), strokes = SKNode()
    var paper: SKSpriteNode?
    var last: CGPoint?
    var covered: Set<Int> = []
    init(room: Int) { self.room = room }
}

extension HomeScene {
    func room(at p: CGPoint) -> Int? { (0...min(4, max(0, builtStage))).first { CGRect(origin: .zero, size: Place.size($0)).contains(local(p, $0)) } }

    /// A tap with the brush: a piece, or the wall or floor behind it.
    func aimBrush(at p: CGPoint) {
        guard wet == nil else { return }
        if let item = thing(at: p) {
            things[item]?.run(.squash)
            store.openBrush(.thing(item))
        } else if let id = picture(at: p) {
            pictures[id]?.run(.squash)
            store.openBrush(.picture(id))
        } else if let f = piece(at: p) {
            furniture[f.project]?.run(.squash)
            store.openBrush(f.project == "wallpaper" ? .wall(2) : .piece(ProjectID(f.project)))
        } else if let target = bareSurface(at: p) {
            store.openBrush(target)
        } else {
            return
        }
        store.fire(.tap)
    }

    /// The wall or the floor of a room that's built, under a finger. Not the garden, and not the nursery wall before its paper is up.
    func bareSurface(at p: CGPoint) -> BrushTarget? {
        guard let room = room(at: p), room != 4 else { return nil }
        guard local(p, room).y < Place.floorLine else { return .floor(room) }
        return room == 2 && isNurseryBare ? nil : .wall(room)
    }

    /// A wall or a floor gives a little under a finger, the way furniture does.
    func dab(at p: CGPoint) {
        let k = eye.xScale, dab = SKSpriteNode(texture: Self.bristles, size: CGSize(width: 30 * k, height: 30 * k))
        dab.position = p
        dab.zPosition = 96
        dab.alpha = 0.6
        dab.run(.sequence([.squash, .fadeOut(withDuration: 0.25), .removeFromParent()]))
        world.addChild(dab)
    }

    /// The panel covers the lower part of the screen, so the camera aims lower than the thing it shows.
    func lookAt(_ target: BrushTarget) {
        let height = store.screenSize.height
        switch target {
        case let .piece(id):
            guard let f = Furnishing.byProject[id.rawValue] else { return }
            let at = store.house.spot(f), k = max(0.85, (f.size.width + 70) / store.screenSize.width)
            moveEye(to: CGPoint(x: point(f.room, at.x, 0).x, y: point(f.room, 0, at.y - f.size.height / 2).y - height * 0.2 * k), scale: k, duration: 0.5)
        case let .wall(room), let .floor(room): look(into: room)
        case let .thing(item): look(into: store.house.things.first { $0.item == item }?.perch?.room ?? focus)
        case let .picture(id): if let room = id == Self.quilt ? store.house.quilt?.room : store.house.pictures.first(where: { $0.id == id })?.room { look(into: room) }
        case .basket: look(into: focus)
        }
    }

    private func look(into room: Int) {
        let o = Place.origin(room), s = Place.size(room), k = room == 4 ? 1.5 : 432 / store.screenSize.width
        focus(on: room)
        moveEye(to: CGPoint(x: o.x + s.width / 2, y: -(o.y + s.height / 2) - store.screenSize.height * 0.19 * k), scale: k, duration: 0.5)
    }

    /// Gets new paper ready, or changes the one that's already on the brush.
    func wetChanged() {
        guard let new = store.wetWall else {
            wet?.crop.removeFromParent()
            wet = nil
            for holder in [world, eye] as [SKNode] { holder.childNode(withName: "paint hand")?.removeFromParent() }
            return
        }
        if wet?.room != new.room {
            wet?.crop.removeFromParent()
            let work = Paintwork(room: new.room)
            work.crop.maskNode = work.strokes
            work.crop.position = point(new.room, 200, 210)
            work.crop.zPosition = 1.4
            world.addChild(work.crop)
            wet = work
            if !store.progress.paintHintShown { showHowToPaint(on: new.room) }
        }
        wet?.paper?.removeFromParent()
        let paper = sprite(.room(new.room, new.wall, store.floor(new.room), season, light), z: 0)
        wet?.crop.addChild(paper)
        wet?.paper = paper
    }

    /// The first new paper on the brush: a hand sweeps once across the wall, the way a finger paints it on. Without motion it waits beside the words for two seconds.
    private func showHowToPaint(on room: Int) {
        store.progress.paintHintShown = true
        let calm = UIAccessibility.isReduceMotionEnabled, hand = sprite(.ornament(.hand), calm ? 58 : 58 * eye.xScale, z: 110)
        hand.name = "paint hand"
        // Held by the fingertip.
        hand.anchorPoint = CGPoint(x: 0.34, y: 0.9)
        hand.alpha = 0
        if calm {
            // On the camera, just above the words, so it stays there whatever the camera does.
            hand.position = CGPoint(x: -96, y: Self.handAboveWords - store.screenSize.height / 2)
            eye.addChild(hand)
            hand.run(.sequence([.fadeIn(withDuration: 0.2), .wait(forDuration: 2), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        } else {
            hand.position = point(room, 64, 214)
            world.addChild(hand)
            hand.run(.sequence([.wait(forDuration: 0.3), .fadeIn(withDuration: 0.15), .move(to: point(room, 336, 164), duration: 1.1).eased(), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        }
    }

    /// How far above the bottom of the screen the fingertip is, when the hand waits beside "Paint it on with your finger".
    private static let handAboveWords: CGFloat = 498

    private static let bristles: SKTexture = {
        let s = CGSize(width: 96, height: 96)
        return SKTexture(image: UIGraphicsImageRenderer(size: s).image { _ in
            UIColor.white.setFill()
            let p = UIBezierPath()
            for k in 0..<40 {
                let a = CGFloat(k) / 40 * 2 * .pi, r = 42 + [0, 4, -3, 2, -5, 3][k % 6] as CGFloat, q = CGPoint(x: 48 + cos(a) * r, y: 48 + sin(a) * r)
                k == 0 ? p.move(to: q) : p.addLine(to: q)
            }
            p.close()
            p.fill()
        })
    }()

    private func stroke(to p: CGPoint) {
        guard let wet else { return }
        let here = local(p, wet.room), from = wet.last ?? here, far = hypot(here.x - from.x, here.y - from.y)
        guard wet.last == nil || far > 9 else { return }
        for k in 0...Int(far / 13) {
            let t = far < 1 ? 0 : min(1, CGFloat(k) * 13 / far), x = from.x + (here.x - from.x) * t, y = from.y + (here.y - from.y) * t
            let dab = SKSpriteNode(texture: Self.bristles, size: CGSize(width: 78, height: 78))
            dab.position = CGPoint(x: x - 200, y: 210 - y)
            dab.zRotation = .random(in: 0...6)
            wet.strokes.addChild(dab)
            for col in 0..<10 { for row in 0..<7 where hypot(CGFloat(col) * 40 + 20 - x, CGFloat(row) * 42 + 21 - y) < 46 { wet.covered.insert(row * 10 + col) } }
        }
        wet.last = here
        store.fire(.brush)
        if wet.covered.count > 46 { finishPainting() }
    }

    /// The rest goes by itself.
    func finishPainting() {
        guard let work = wet, let new = store.wetWall else { return }
        wet = nil
        let all = SKSpriteNode(texture: Self.bristles, size: CGSize(width: 80, height: 80))
        all.run(.sequence([.scale(to: 12, duration: 0.45).eased(), .run { [weak self] in
            self?.store.paint(new.room, new.wall)
            work.crop.run(.sequence([.wait(forDuration: 0.1), .removeFromParent()]))
        }]))
        work.strokes.addChild(all)
        store.fire(.finished)
        for x in [80, 200, 320] as [CGFloat] { twinkle(at: point(new.room, x, 170), width: 60) }
    }

    /// The debug remote paints with an invisible finger.
    func debugStroke(_ part: Double) {
        guard let wet else { return }
        wet.last = nil
        for i in 0...Int(60 * part) { stroke(to: point(wet.room, i.isMultiple(of: 2) ? 30 : 370, 20 + CGFloat(i) * 5)) }
    }
}
