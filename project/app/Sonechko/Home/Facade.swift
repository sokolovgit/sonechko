import HearthCore
import HearthPuppet
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// The closed front of the house. It hangs on hinges at its left edge, like the front of a dollhouse.
final class Facade {
    /// Somebody who keeps to a window while the front is shut.
    private final class Guest {
        let who: PersonID, window: Int
        /// Their seat at the window, and how many share it.
        let seat: Int, of: Int
        var act = PersonAct.idle, catAct = CatAct.sit
        /// Behind the glass they have a second body, because they're closer there than in the room.
        var body: SKNode?
        var floor: SKNode? { body?.parent }
        /// Where the floor is when they've ducked.
        var low: CGFloat = 0

        init(_ who: PersonID, window: Int, seat: Int, of: Int) { (self.who, self.window, self.seat, self.of) = (who, window, seat, of) }
    }

    let node = SKNode()
    let plan: FrontPlan
    /// Who says hello at the window when she comes home.
    private(set) var greeter: PersonID?
    private unowned let home: HomeScene
    private let wall = SKSpriteNode(), plate = SKSpriteNode(), door = SKSpriteNode(), spill: SKSpriteNode
    private var pieces: [Front.Part: [SKSpriteNode]] = [:], lights: [SKSpriteNode] = [], edges: [SKSpriteNode] = [], eaves: [SKSpriteNode] = []
    /// What's falling, between her and the house.
    private var weather: SKNode?
    private var guests: [Guest] = []
    /// Windows with nobody in them, and what takes their place when somebody comes. Those two stay behind and in front of whoever it is.
    private var panes: [SKSpriteNode] = [], lookouts: [Int: [SKSpriteNode]] = [:]
    /// Points drawn for each unit. A bit more than the first view needs, because she comes closer with the brush.
    private let density: CGFloat
    private var ticket = 0

    private var store: GameStore { home.store }
    private var front: Front { store.house.front }

    init(home: HomeScene) {
        self.home = home
        plan = FrontPlan(stage: home.builtStage)
        density = min(1, 1.6 / plan.view(on: home.store.screenSize).scale)
        spill = SKSpriteNode(texture: home.store.art.texture(.front(.spill), 100), size: CGSize(width: 420, height: 315))
        node.zPosition = 100
        put(wall, in: plan.frame, z: 0)
        // Nothing falls in front of the name.
        put(plate, in: plan.plate, z: 61)
        wall.texture = draw(wallArt, plan.frame.width)
        write(front.name)
        panes = plan.windows.map { glaze($0, .whole, z: 0.5) }
        for part in [Front.Part.door, .shutters, .boxes, .lamp] { hang(part) }
        spill.anchorPoint = CGPoint(x: 0.5, y: 1)
        spill.position = CGPoint(x: plan.door.x, y: -plan.door.y - 14)
        spill.blendMode = home.light == .day ? .alpha : .add
        spill.alpha = 0
        spill.zPosition = -1
        node.addChild(spill)
        if let roof = home.roof { tuck(under: roof) }
        for e in plan.eaves {
            let edge = SKSpriteNode(), r = CGRect(x: e.maxX, y: e.minY, width: 16, height: e.height)
            edge.texture = draw(.edge(height: Int(r.height)), r.width)
            edge.isHidden = true
            put(edge, in: r, z: -0.5)
            edges.append(edge)
        }
        if home.light != .day { plan.lamps.forEach(light) }
        if let near = home.weather?.copy() as? SKEmitterNode {
            near.zPosition = 60
            near.particleBirthRate *= 0.5
            near.advanceSimulationTime(26)
            node.addChild(near)
            weather = near
        }
        takePlaces()
    }

    // MARK: Putting it together

    private func put(_ sprite: SKSpriteNode, in r: CGRect, z: CGFloat) {
        sprite.size = r.size
        sprite.position = CGPoint(x: r.midX, y: -r.midY)
        sprite.zPosition = z
        node.addChild(sprite)
    }

    private func draw(_ art: FrontArt, _ width: CGFloat) -> SKTexture { store.art.cgImage(.front(art), width * density, keep: false).map { SKTexture(cgImage: $0) } ?? SKTexture() }

    private var wallArt: FrontArt { .wall(front, stage: plan.stage, home.season, home.light) }

    /// The curtains of the first room are the ones she made. Until then everybody can look in.
    private func glaze(_ window: FrontPlan.Window, _ layer: FrontArt.Layer, z: CGFloat) -> SKSpriteNode {
        let inside = Inside(wall: store.wall(window.room).paper.fabric.base, curtains: window.room == 0 ? store.finish(of: "curtains")?.cloth : Cloth(.plain, 0))
        let pane = SKSpriteNode(texture: draw(.pane(width: Int(window.glass.width), height: Int(window.glass.height), inside, home.light, layer), window.pane.width))
        put(pane, in: window.pane, z: z)
        return pane
    }

    private func hang(_ part: Front.Part) {
        pieces[part]?.forEach { $0.removeFromParent() }
        var drawn: [FrontArt: SKTexture] = [:]
        pieces[part] = plan.pieces(front, home.season, home.light).filter { $0.part == part }.map { piece in
            let sprite = part == .door ? door : SKSpriteNode(), texture = drawn[piece.art] ?? draw(piece.art, piece.frame.width)
            drawn[piece.art] = texture
            sprite.texture = texture
            put(sprite, in: piece.frame, z: part == .door ? 1 : part == .shutters ? 2 : part == .boxes ? 3 : 5)
            return sprite
        }
    }

    /// The rooms stand in front of the lower edge of the roof. While they're hidden, that edge is in front of them.
    func tuck(under roof: SKTexture) {
        let f = Place.houseFrame, shown = eaves.first?.alpha ?? 1
        eaves.forEach { $0.removeFromParent() }
        eaves = plan.eaves.map { e in
            let r = CGRect(x: e.minX, y: e.minY - 17, width: e.width, height: 21)
            let part = CGRect(x: (r.minX - f.minX) / f.width, y: (f.maxY - r.maxY) / f.height, width: r.width / f.width, height: r.height / f.height)
            let strip = SKSpriteNode(texture: SKTexture(rect: part, in: roof))
            strip.alpha = shown
            put(strip, in: r, z: -2)
            return strip
        }
    }

    func write(_ name: String) { plate.texture = draw(.plate(name, width: Int(plan.plate.width), home.season, home.light), plan.plate.width) }

    private func light(_ at: CGPoint) {
        let glow = home.sprite(.extra(.lamplight), 190, z: 6)
        glow.position = CGPoint(x: at.x, y: -at.y)
        glow.blendMode = .add
        glow.alpha = 0.2
        glow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 1.1).eased(), .fadeAlpha(to: 0.18, duration: 1.4).eased()])))
        node.addChild(glow)
        lights.append(glow)
    }

    /// She has changed something. Small pieces are there at once, the big pictures follow when they're drawn.
    func changed(_ part: Front.Part) {
        if pieces[part] != nil {
            hang(part)
            for sprite in pieces[part]! { sprite.run(.pop(1.06)) }
        }
        // The wall shows the door's frame, the little roof over it and a strip in the colour of the shutters.
        guard part != .boxes, part != .lamp else { return }
        ticket += 1
        let mine = ticket
        Task {
            guard let texture = await store.art.fresh([.front(wallArt)], plan.frame.width * density).first, mine == ticket else { return }
            wall.texture = texture
        }
    }

    // MARK: The family

    private func takePlaces() {
        var random = SystemRandomNumberGenerator()
        let indoors = store.residents.filter { home.light != .day || home.people[$0]?.goal?.room != 4 }
        greeter = indoors.filter { $0 != .cat || home.light != .day }.randomElement() ?? indoors.first
        for (window, seats) in store.family.windows(plan, indoors, using: &random).enumerated() {
            for (i, who) in seats.enumerated() {
                let guest = Guest(who, window: window, seat: i, of: seats.count)
                choose(for: guest)
                if home.light == .day, who == greeter { guest.act = who == .b ? .cheer : .wave }
                guests.append(guest)
            }
        }
    }

    /// Once the front is shut, they come to the glass. One after another, because dressing all of them takes longer than one picture may.
    func gather() {
        let come = guests.filter { $0.body == nil }.flatMap { guest in [SKAction.wait(forDuration: 0.05), .run { [weak self] in self?.come(guest) }] }
        node.run(.sequence(come + [.repeatForever(.sequence([.wait(forDuration: 6, withRange: 4), .run { [weak self] in self?.somebodyMoves() }]))]), withKey: "life")
    }

    private func come(_ guest: Guest) {
        let window = plan.windows[guest.window], g = window.glass, (x, unit) = FrontPlan.stand(guest.seat, of: guest.of, in: g), isSmall = guest.who == .cat || isBaby(guest.who)
        let floor = SKNode(), body = body(of: guest, unit), y = -g.maxY - (isSmall ? 2 : FrontPlan.sill * unit)
        if lookouts[guest.window] == nil {
            lookouts[guest.window] = [glaze(window, .room, z: -0.9), glaze(window, .curtains, z: 0.5)]
            panes[guest.window].isHidden = true
        }
        guest.body = body
        guest.low = y - 90 * unit
        floor.addChild(body)
        floor.zPosition = -0.8 + CGFloat(isSmall ? 3 : guest.seat) * 0.1
        floor.position = CGPoint(x: g.minX + x, y: guest.low)
        floor.yScale = Self.crouched
        // Up from below the sill. The wall hides the rest of them.
        floor.run(.group([.scaleY(to: 1, duration: 0.24), .sequence([.moveTo(y: y + 4, duration: 0.24).eased(.easeOut), .moveTo(y: y, duration: 0.12).eased()])]))
        node.addChild(floor)
        perform(guest)
        // When the front opens, they're in the room behind their window. Until then one body is enough: SpriteKit drops what's on top when there are too many figures.
        home.people[guest.who]?.settle(in: window.room, stays: true)
        home.people[guest.who]?.isAway = true
    }

    /// Babies are painted frame by frame. Everybody else is alive, like in the rooms.
    private func body(of guest: Guest, _ unit: CGFloat) -> SKNode {
        let shader = home.light == .day ? nil : Self.shadows[guest.seat % 3]
        guard !isBaby(guest.who) else {
            let sprite = SKSpriteNode(color: .clear, size: CGSize(width: 150 * unit, height: 190 * unit))
            sprite.anchorPoint = CGPoint(x: 0.5, y: 10 / 190)
            sprite.shader = shader
            return sprite
        }
        let figure = FigureNode(store.family.model(guest.who).puppet(seed: guest.window * 5 + guest.seat + 2), unit: guest.who == .cat ? unit * FrontPlan.cat : unit)
        (figure.puppet as? PersonLife)?.settle(at: .zero, heading: .random(in: -16...16), guest.act)
        (figure.puppet as? CatLife)?.settle(at: .zero, heading: -25, guest.catAct)
        figure.sprite.shader = shader
        figure.live(0)
        figure.wakeUp()
        return figure
    }

    /// Standing straight they're taller than the wall below a window, and their shoes would come out under it.
    private static let crouched: CGFloat = 0.82

    /// Silhouettes in one colour.
    private static let shadows = (0..<3).map { i in
        let t = FrontPlan.shadow(i)
        return SKShader(source: "void main() { gl_FragColor = vec4(\(t.r), \(t.g), \(t.b), 1.0) * texture2D(u_texture, v_tex_coord).a; }")
    }

    private func isBaby(_ who: PersonID) -> Bool { who != .cat && store.family[who].look.build == .baby }

    private func choose(for guest: Guest) {
        let day = home.light == .day
        let acts: [PersonAct] = isBaby(guest.who) ? [.idle, .cheer] : day ? [.tea, .idle, .read, .stir, .dance] : [.tea, .idle, .dance, .read, .knit]
        guest.act = acts.filter { $0 != guest.act }.randomElement()!
        guest.catAct = (day ? [.sit, .wash, .bat] : [.sit, .loaf, .wash]).randomElement()!
    }

    private func somebodyMoves() {
        guard let guest = guests.randomElement() else { return }
        choose(for: guest)
        perform(guest)
    }

    private func perform(_ guest: Guest, isGreeting: Bool = false) {
        let puppet = (guest.body as? FigureNode)?.puppet
        if let person = puppet as? PersonLife {
            person.begin(guest.act)
            person.interest = isGreeting || [.wave, .cheer].contains(guest.act) ? .us : .nothing
        }
        if let cat = puppet as? CatLife {
            cat.begin(guest.catAct)
            cat.interest = isGreeting ? .us : .nothing
            if isGreeting { cat.blinkSlowly() }
        }
        guard let baby = guest.body as? SKSpriteNode else { return }
        let act = guest.act, look = store.family[guest.who].look
        Task {
            let frames = await store.art.frames((0..<act.frames).map { .person(look, act, $0) }, baby.size.width * density)
            if guest.act == act, !frames.isEmpty { baby.run(.repeatForever(.animate(with: frames, timePerFrame: 1 / 9)), withKey: "act") }
        }
    }

    /// A finger on a window: whoever stands there is glad to see her. Answers who that was.
    func greet(at p: CGPoint) -> [PersonID] {
        guard let window = plan.windows.firstIndex(where: { $0.glass.contains(p) }) else { return [] }
        let there = guests.filter { $0.window == window && $0.body != nil }
        for guest in there {
            guest.act = isBaby(guest.who) || guest.act == .wave ? .cheer : .wave
            guest.catAct = guest.catAct == .knead ? .bat : .knead
            perform(guest, isGreeting: true)
        }
        return there.map(\.who)
    }

    /// They duck away before the wall moves, and the windows are empty again.
    private func disperse() {
        for guest in guests {
            guest.floor?.removeAllActions()
            guest.floor?.run(.sequence([.group([.scaleY(to: Self.crouched, duration: 0.26), .moveTo(y: guest.low, duration: 0.26).eased(.easeIn)]), .removeFromParent()]))
        }
        node.run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in
            guard let self else { return }
            lookouts.values.joined().forEach { $0.removeFromParent() }
            lookouts = [:]
            panes.forEach { $0.isHidden = false }
            letGo()
        }]))
    }

    /// Back to their own lives.
    func letGo() {
        for guest in guests { home.people[guest.who]?.isAway = false }
        guests = []
    }

    // MARK: Opening

    private(set) var isOpening = false
    private var angle: CGFloat = 0, ajar: CGFloat = 0
    private var sprites: [SKSpriteNode] { [wall, plate] + panes + pieces.values.joined() }

    static let opening = 1.4, shutting = 0.95

    /// First the door, then the whole wall.
    func open(then done: @escaping () -> Void) {
        isOpening = true
        node.removeAction(forKey: "life")
        for glow in lights {
            glow.removeAllActions()
            glow.run(.fadeOut(withDuration: 0.3))
        }
        for strip in eaves { strip.run(.sequence([.wait(forDuration: 0.36), .fadeOut(withDuration: 0.3)])) }
        weather?.run(.fadeOut(withDuration: 0.6))
        disperse()
        // Snow is bright enough already.
        spill.run(.sequence([.fadeAlpha(to: home.light == .day || home.season == .winter ? 0.5 : 0.8, duration: 0.34).eased(.easeOut), .wait(forDuration: 0.24), .fadeOut(withDuration: 0.4)]))
        // She can turn around while the front is still on its way.
        let start = angle
        node.run(.sequence([
            .customAction(withDuration: Self.opening) { [weak self] _, t in
                guard let self else { return }
                angle = start + Self.smooth((t - 0.34) / (Self.opening - 0.34)) * (1.5 - start)
                // The door falls shut again while the wall moves.
                ajar = Self.pushed(min(1, t / 0.46)) * (1.3 - angle)
                pose()
            },
            .run(done),
        ]), withKey: "hinges")
    }

    func shut(then done: @escaping () -> Void) {
        for late in eaves + [weather].compactMap(\.self) {
            late.alpha = 0
            late.run(.sequence([.wait(forDuration: 0.5), .fadeIn(withDuration: 0.3)]))
        }
        for glow in lights { glow.isHidden = true }
        node.run(.sequence([
            .customAction(withDuration: Self.shutting) { [weak self] _, t in
                guard let self else { return }
                angle = (1 - Self.smooth(t / (Self.shutting - 0.12))) * 1.5
                ajar = (1 - Self.smooth((t - 0.5) / (Self.shutting - 0.5))) * 1.1
                pose()
            },
            .run { [weak self] in
                for glow in self?.lights ?? [] { glow.isHidden = false }
                self?.gather()
                done()
            },
        ]), withKey: "hinges")
    }

    private static func smooth(_ t: CGFloat) -> CGFloat { let x = min(1, max(0, t)); return x * x * (3 - 2 * x) }
    /// Goes a little too far and comes back, like a door that was pushed.
    private static func pushed(_ t: CGFloat) -> CGFloat { let x = t - 1; return 1 + 2.3 * x * x * x + 1.3 * x * x }

    private func pose() {
        let left = door.position.x - door.size.width / 2
        for sprite in sprites where sprite !== door {
            if angle > 0 { bend(sprite) { self.seen($0) } } else { sprite.warpGeometry = nil }
            sprite.color = UIColor(red: 0.24, green: 0.16, blue: 0.24, alpha: 1)
            sprite.colorBlendFactor = sin(angle) * 0.4
        }
        if angle > 0 || ajar > 0 { bend(door) { p in self.seen(CGPoint(x: left + (p.x - left) * cos(self.ajar), y: p.y), behind: (p.x - left) * sin(self.ajar)) } } else { door.warpGeometry = nil }
        for edge in edges {
            edge.isHidden = angle == 0
            let x = edge.position.x - edge.size.width / 2
            if angle > 0 { bend(edge) { p in self.seen(CGPoint(x: x, y: p.y), behind: p.x - x) } }
        }
        door.color = UIColor(red: 0.3, green: 0.18, blue: 0.2, alpha: 1)
        door.colorBlendFactor = min(1, ajar) * 0.35
        // Edge on it's as good as gone.
        node.alpha = min(1, (1.5 - angle) / 0.12)
    }

    /// Where a point of the front is seen once it has turned. `z` is how far behind the wall it is.
    private func seen(_ p: CGPoint, behind z: CGFloat = 0) -> CGPoint {
        let view = plan.view(on: store.screenSize), eye = CGPoint(x: view.centre.x, y: -view.centre.y), far = store.screenSize.width * view.scale * 2.1
        let hinge: CGFloat = -18, r = p.x - hinge, x = hinge + r * cos(angle) + z * sin(angle), near = r * sin(angle) - z * cos(angle), k = far / (far - near)
        return CGPoint(x: eye.x + (x - eye.x) * k, y: eye.y + (p.y - eye.y) * k)
    }

    private func bend(_ sprite: SKSpriteNode, _ seen: (CGPoint) -> CGPoint) {
        let w = sprite.size.width, h = sprite.size.height, x0 = sprite.position.x - w / 2, y0 = sprite.position.y - h / 2
        let columns = w > 300 ? 12 : 3, rows = h > 300 ? 8 : 2
        var flat: [SIMD2<Float>] = [], bent: [SIMD2<Float>] = []
        for row in 0...rows {
            for column in 0...columns {
                let u = CGFloat(column) / CGFloat(columns), v = CGFloat(row) / CGFloat(rows), p = seen(CGPoint(x: x0 + u * w, y: y0 + v * h))
                flat.append([Float(u), Float(v)])
                bent.append([Float((p.x - x0) / w), Float((p.y - y0) / h)])
            }
        }
        sprite.warpGeometry = SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: flat, destinationPositions: bent)
    }
}
