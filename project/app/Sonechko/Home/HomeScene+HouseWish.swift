import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// A small paper bubble over whoever would like something new for the house, and their thank-you once it's there.
extension HomeScene {
    /// Every frame: the bubble keeps over the head of whoever asked, and out of the way of the story, the brush and the front.
    func followHouseWish() {
        // A wish that came true is thanked for as soon as the house is quiet, whatever came in between.
        if thanks == nil, let done = store.progress.houseWish, done.isDone(in: store.house), canPlay { thank(for: done) }
        guard let wish = store.houseWishShown, let who = people[wish.person] else {
            houseBubble?.removeFromParent()
            houseBubble = nil
            return
        }
        let name = "\(wish.id) \(wish.person.rawValue)"
        if houseBubble?.name != name || houseBubble?.parent == nil {
            houseBubble?.removeFromParent()
            houseBubble = paperBubble(wish.kind, named: name)
            world.addChild(houseBubble!)
        }
        guard let bubble = houseBubble else { return }
        bubble.isHidden = who.isAway || facade != nil || store.moment != nil || store.brush != nil || store.isDrawing || store.isShowtime
        // Bigger when the house is seen from further away, and always clear of the head, which is theirs to tap.
        let k = min(1.5, max(1, eye.xScale))
        let above = CGPoint(x: who.box.midX, y: who.box.maxY + 5 + 23 * k), was = bubble.userData?["aside"] as? CGFloat ?? 0
        // It steps aside for the pin of a piece that can be built there, so the two don't sit on each other.
        let pin = markers.values.first { abs($0.position.x - above.x) < 50 && abs($0.position.y + 26 - above.y) < 64 }
        let aside = was + ((pin.map { above.x >= $0.position.x ? 52 : -52 } ?? 0) - was) * 0.15
        bubble.userData = ["aside": aside]
        // Through a door it doesn't fly across the house. It pops up on the other side.
        if hypot(above.x + aside - bubble.position.x, above.y - bubble.position.y) > 120, let paper = bubble.children.first {
            paper.setScale(0.3)
            paper.run(.sequence([.scale(to: 1.12, duration: 0.14).eased(.easeOut), .scale(to: 1, duration: 0.1)]), withKey: "pop")
        }
        bubble.position = CGPoint(x: above.x + aside, y: above.y)
        bubble.setScale(k)
    }

    private func paperBubble(_ kind: HouseWishes.Kind, named name: String) -> SKNode {
        let node = SKNode(), paper = SKNode()
        node.name = name
        node.zPosition = 118
        node.position = CGPoint(x: -9999, y: 0)
        paper.addChild(SKSpriteNode(texture: Self.roundPaper, size: CGSize(width: 46, height: 46)))
        paper.addChild(sprite(kind.picture, 30, z: 1))
        paper.run(.repeatForever(.sequence([.moveBy(x: 0, y: 5, duration: 1.2).eased(), .moveBy(x: 0, y: -5, duration: 1.2).eased()])))
        node.addChild(paper)
        return node
    }

    /// A tap on the bubble goes straight to what they'd like, and they say so. From another room they come along, so she sees them say it.
    func tapHouseBubble(at p: CGPoint) -> Bool {
        guard let bubble = houseBubble, !bubble.isHidden, let wish = store.houseWishShown else { return false }
        let paper = bubble.calculateAccumulatedFrame()
        guard paper.insetBy(dx: -10, dy: -10).contains(p) else { return false }
        // Words somebody is saying lie over it, and the edge around it belongs to whoever stands there.
        if world.childNode(withName: "speech")?.calculateAccumulatedFrame().contains(p) == true { return false }
        if !paper.contains(p), people.values.contains(where: { $0.box.contains(p) }) { return false }
        bubble.children.first?.run(.squash)
        store.fire(.open)
        if let who = people[wish.person] {
            let line = store.family.fill(wish.ask.text)
            who.greet()
            if who.room == wish.room {
                say(line, who)
            } else {
                who.hurry(to: spot(wish.room, Place.size(wish.room).width * 0.3, 392, .idle, 30, "asks"))
                who.relax(after: .random(in: 10...16))
                store.after(0.45) { [weak self, weak who] in if let self, let who { say(line, who) } }
            }
        }
        store.startHouseWish()
        return true
    }

    /// The wish came true. As soon as she can see it, whoever asked comes over, glad: hearts, a thank-you, and coins from their own hands.
    func thank(for wish: HouseRequest) {
        let round = UUID()
        thanks = round
        play?.cancel()
        play = Task {
            defer { if thanks == round { thanks = nil } }
            var waited = 0
            while !canPlay, !Task.isCancelled, waited < 2400 {
                try? await Task.sleep(for: .seconds(0.25))
                waited += 1
            }
            try? await Task.sleep(for: .seconds(0.35))
            guard canPlay, store.progress.houseWish?.id == wish.id else { return }
            lastPlay = Date()
            guard let who = people[wish.person] as? FigureResident else { return store.fulfil(wish, from: nil) }
            defer { if !Task.isCancelled || who.goal?.key.hasPrefix("play.") == true { who.relax(after: .random(in: 3...6)) } }
            let room = focus, wide = Place.size(room).width
            if who.room != room {
                let door = Resident.doors(to: room).entry
                who.hurry(to: spot(room, door.x, door.y, .idle, door.x < wide / 2 ? 70 : -70, "door"))
                try? await Task.sleep(for: .seconds(0.4))
            }
            let x = who.room == room ? min(wide - 110, max(110, who.ground.x)) : wide / 2
            // The cat says it with its whole length.
            await who.come(to: spot(room, x, room == 4 ? 330 : 394, .idle, cat: .loaf, 0, "thanks"))
            guard canPlay, store.progress.houseWish?.id == wish.id else { return }
            who.cheer()
            who.lookAtUs(4)
            if who.isCat { store.fire(.purr) }
            let at = onScreen(who.head)
            store.fx.hearts(store.art.texture(.icon(.heart), 22), at: at, count: 5)
            say(store.family.fill(wish.thanks.text), who)
            store.fulfil(wish, from: at)
            try? await Task.sleep(for: .seconds(3))
        }
    }
}

extension HouseWishes.Kind {
    /// A pot of paint for a wall or a floor, and a frame with something in it for a drawing.
    var picture: Sprite { self == .drawing ? .drawing(Self.sketch, framed: true) : .icon(.paintPot) }

    /// The sun over a hill, the way anybody would draw it.
    private static let sketch: Drawing = {
        let sun = (0...16).flatMap { i -> [Int] in
            let a = Double(i) / 16 * 2 * .pi
            return [Int(680 + 150 * cos(a)), Int(330 + 150 * sin(a))]
        }
        return Drawing(strokes: [.init(sun, colour: 18, width: 2), .init([40, 800, 260, 620, 480, 700, 700, 590, 960, 720], colour: 23, width: 2)], paper: 0, frame: 2)
    }()

    /// What it is, in a sentence.
    var wish: String {
        switch self {
        case .wall: "a new wall"
        case .floor: "a new floor"
        case .drawing: "one of your drawings"
        }
    }
}
