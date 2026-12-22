import HearthCore
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit
import SwiftUI

/// The house seen from the front with its walls open. It grows with every chapter and the family lives in it.
final class HomeScene: SKScene, UIGestureRecognizerDelegate {
    unowned let store: GameStore
    let world = SKNode()
    let eye = SKCameraNode()
    var furniture: [String: SKSpriteNode] = [:]
    var things: [ItemID: SKSpriteNode] = [:]
    /// What she's holding right now.
    var grip: Grip?
    var hints: [SKNode] = []
    /// Moved in while she was at the board.
    var unseen: Set<ItemID> = []
    var wet: Paintwork?
    private var ghosts: [String: SKSpriteNode] = [:]
    private(set) var markers: [String: SKNode] = [:]
    var shells: [Int: SKNode] = [:]
    private var veils: [Int: SKSpriteNode] = [:]
    var people: [PersonID: Resident] = [:]
    private var outside: [SKNode] = []
    private var postbox: SKSpriteNode?
    /// Points behind the school, as soon as she knows that there's something there.
    var signpost: SKSpriteNode?
    private(set) var weather: SKNode?
    /// The closed front, while she's outside.
    var facade: Facade?
    private(set) var builtStage = -1
    private(set) var light = Daylight.day
    /// The little scene that's being played, when the last one was, and who's being stroked.
    var play: Task<Void, Never>?
    var lastPlay = Date.distantPast
    /// Scenes, suppers and things being carried in that are still under way.
    var playing = 0
    weak var stroked: FigureResident?
    /// Her drawings, by their number.
    var pictures: [Int: SKSpriteNode] = [:]
    /// The piece being chosen or built right now. It isn't shown as finished yet.
    private(set) var pending: String?
    private var preview: SKSpriteNode?
    var glide = CGVector.zero
    private(set) var focus = 0
    /// The paper bubble over whoever would like something new for the house, and the thank-you that's on its way.
    var houseBubble: SKNode?
    var thanks: UUID?

    init(store: GameStore) {
        self.store = store
        super.init(size: CGSize(width: 402, height: 874))
        scaleMode = .resizeFill
        backgroundColor = UIColor(cgColor: (0xBFDDE2 as UInt32).cg)
        addChild(world)
        addChild(eye)
        camera = eye
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Coordinates

    private var stage: Int { min(4, store.state.chapter) }
    var season: Season { [.spring, .summer, .autumn, .winter, .spring][stage] }

    /// Room coordinates have y down; the scene has y up.
    func point(_ room: Int, _ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let o = Place.origin(room)
        return CGPoint(x: o.x + x, y: -(o.y + y))
    }

    func local(_ p: CGPoint, _ room: Int) -> CGPoint {
        let o = Place.origin(room)
        return CGPoint(x: p.x - o.x, y: -p.y - o.y)
    }

    /// Standing things further down the screen are drawn in front.
    func depth(_ room: Int, _ y: CGFloat) -> CGFloat { 10 + y * 0.1 }

    func depth(of f: Furnishing) -> CGFloat {
        let y = store.house.spot(f).y
        return switch f.layer {
        case .wall: 2 + y * 0.001
        case .floor: 4
        case .standing: depth(f.room, y)
        case .hanging: 60
        }
    }

    // MARK: Building the picture

    override func didMove(to view: SKView) {
        if builtStage < 0 { rebuild() }
        welcome()
        guard view.gestureRecognizers?.contains(where: { $0.name == "home" }) != true else { return }
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(heldDown))
        hold.minimumPressDuration = 0.24
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned)), pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        for g in [pan, pinch, tap, hold] {
            g.name = "home"
            g.delegate = self
            view.addGestureRecognizer(g)
        }
    }

    nonisolated func gestureRecognizer(_ a: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith b: UIGestureRecognizer) -> Bool { true }

    /// The story can ask for its own time of day. Otherwise it follows the clock, except that the very first look is in daylight.
    private var storyLight: Daylight?
    private var rightLight: Daylight { storyLight ?? (store.state.placed.isEmpty && stage == 0 ? .day : Self.currentLight(store.now)) }

    /// Repaints the house if the time of day has changed.
    func relight(_ story: Daylight? = nil) {
        storyLight = story
        guard builtStage >= 0, rightLight != light else { return }
        light = rightLight
        buildOutside()
        for room in 0...min(builtStage, 4) { buildRoom(room) }
        for node in furniture.values { node.removeFromParent() }
        furniture = [:]
        refreshProjects()
        rebuildFront()
    }

    private static func currentLight(_ date: Date) -> Daylight {
        switch Calendar.current.component(.hour, from: date) {
        case 7..<17: .day
        case 17..<20: .evening
        default: .night
        }
    }

    func sprite(_ s: Sprite, _ width: CGFloat? = nil, z: CGFloat) -> SKSpriteNode {
        let w = width ?? s.canvas.width, h = w * s.canvas.height / s.canvas.width
        let node = SKSpriteNode(texture: store.art.texture(s, w), size: CGSize(width: w, height: h))
        node.zPosition = z
        return node
    }

    func rebuild() {
        // A scene that's under way ends with the people it waits for, or it would wait forever and count as playing.
        play?.cancel()
        for r in people.values { r.leave() }
        world.removeAllChildren()
        people = [:]
        furniture = [:]
        things = [:]
        pictures = [:]
        grip = nil
        hints = []
        wet = nil
        ghosts = [:]
        markers = [:]
        shells = [:]
        veils = [:]
        outside = []
        preview = nil
        pending = nil
        facade = nil
        houseBubble = nil
        // The very first look is always in daylight.
        light = rightLight
        builtStage = stage
        buildOutside()
        for room in 0...min(stage, 4) { buildRoom(room) }
        refreshProjects()
        movePeopleIn()
        focus(on: min(stage, store.progress.room ?? 4), animated: false)
        rebuildFront()
    }

    private func buildOutside() {
        outside.forEach { $0.removeFromParent() }
        outside = []
        let back = SKSpriteNode(texture: SKTexture(cgImage: store.art.cgImage(.outdoors(season, light), 600, keep: false)!), size: CGSize(width: 2100, height: 2550))
        back.position = CGPoint(x: 400, y: 60)
        back.zPosition = -100
        let frame = Place.houseFrame
        let house = SKSpriteNode(texture: SKTexture(cgImage: store.art.cgImage(.house(store.house.front, stage: stage, season, light), 980, keep: false)!), size: frame.size)
        house.name = "house"
        house.position = CGPoint(x: frame.midX, y: -frame.midY)
        house.zPosition = -20
        let beams = SKSpriteNode(texture: SKTexture(cgImage: store.art.cgImage(.beams(stage: stage), 980, keep: false)!), size: frame.size)
        beams.position = house.position
        beams.zPosition = 80
        beams.name = "beams"
        let lawn = SKSpriteNode(color: UIColor(cgColor: Place.lawn(season, light).cg), size: CGSize(width: 3000, height: 1600))
        lawn.anchorPoint = CGPoint(x: 0.5, y: 1)
        lawn.position = CGPoint(x: 400, y: -1190)
        lawn.zPosition = -99
        let sky = SKSpriteNode(color: UIColor(cgColor: Place.sky(season, light).top.cg), size: CGSize(width: 3000, height: 1600))
        sky.anchorPoint = CGPoint(x: 0.5, y: 0)
        sky.position = CGPoint(x: 400, y: 1300)
        sky.zPosition = -101
        let post = sprite(.ornament(.postbox(mail: store.hasPost)), 62, z: 0)
        post.anchorPoint = CGPoint(x: 0.5, y: 0.05)
        // On the lawn beside the path to the door. Later it stands by the garden gate.
        post.position = stage == 4 ? point(4, 226, 398) : point(0, FrontPlan(stage: stage).door.x + 90, 548)
        post.zPosition = stage == 4 ? depth(4, 398) : depth(0, 548)
        if light != .day {
            post.color = light == .night ? UIColor(red: 0.27, green: 0.32, blue: 0.54, alpha: 1) : UIColor(red: 0.9, green: 0.6, blue: 0.42, alpha: 1)
            post.colorBlendFactor = light == .night ? 0.36 : 0.14
        }
        postbox = post
        for n in [back, house, beams, lawn, sky, post] + yard() { world.addChild(n); outside.append(n) }
        putUpSignpost()
        fallingThings()
    }

    /// The flag goes up when something has come.
    func postChanged() {
        guard let postbox else { return }
        postbox.texture = store.art.texture(.ornament(.postbox(mail: store.hasPost)), 62)
        postbox.run(.squash)
    }

    private func fallingThings() {
        weather?.removeFromParent()
        let emitter = SKEmitterNode()
        let (name, color, size, speed): (Ornament, UIColor, CGFloat, CGFloat) = switch season {
        case .winter: (.snow, .white, 0.5, 46)
        case .autumn: (.leafFall, UIColor(red: 0.87, green: 0.58, blue: 0.3, alpha: 1), 0.5, 54)
        case .spring: (.leafFall, UIColor(red: 0.98, green: 0.82, blue: 0.79, alpha: 1), 0.45, 40)
        case .summer: (.spark, UIColor(red: 1, green: 0.95, blue: 0.7, alpha: 1), 0.4, 14)
        }
        emitter.particleTexture = store.art.texture(.ornament(name), 16)
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 1
        emitter.particleBirthRate = season == .winter ? 16 : 4
        emitter.particleLifetime = 26
        emitter.particlePositionRange = CGVector(dx: 1900, dy: 0)
        emitter.particleSpeed = speed
        emitter.particleSpeedRange = speed * 0.4
        emitter.emissionAngle = -.pi / 2 - 0.25
        emitter.particleScale = size
        emitter.particleScaleRange = size * 0.5
        emitter.particleRotationRange = .pi
        emitter.particleRotationSpeed = season == .winter ? 0 : 0.8
        emitter.particleAlpha = season == .summer ? 0.5 : light == .night && season != .winter ? 0.6 : 0.9
        emitter.position = CGPoint(x: 400, y: 1000)
        emitter.zPosition = -60
        world.addChild(emitter)
        emitter.advanceSimulationTime(26)
        weather = emitter
    }

    private func doneCount(_ room: Int) -> Int { store.book.chapters[room].projects.filter { store.engine.isPlaced($0.id) && $0.id.rawValue != pending }.count }

    /// The nursery wall stays bare until its paper is up.
    var isNurseryBare: Bool { pending == "wallpaper" || !store.engine.isPlaced("wallpaper") }

    func buildRoom(_ room: Int) {
        shells[room]?.removeFromParent()
        let group = SKNode(), size = Place.size(room), o = Place.origin(room), done = doneCount(room)
        group.position = CGPoint(x: o.x + size.width / 2, y: -(o.y + size.height / 2))
        if room == 4 {
            group.addChild(sprite(.garden(season, light, stage: done), z: -15))
        } else {
            let bare = room == 2 && isNurseryBare
            group.addChild(sprite(.room(room, bare ? .first(in: room) : store.wall(room), store.floor(room), season, light), z: 0))
            if done < 6 { group.addChild(sprite(.shabby(room, stage: done), z: 1)) }
        }
        let veil = SKSpriteNode(color: .clear, size: size)
        veil.alpha = veils[room]?.alpha ?? 0
        veil.zPosition = 70
        group.addChild(veil)
        veils[room] = veil
        world.addChild(group)
        shells[room] = group
        updateVeil(room)
    }

    /// Rooms start dim and dusty and get warmer with everything that's finished.
    private func updateVeil(_ room: Int) {
        guard let veil = veils[room], room != 4 else { return }
        let gloom = 1 - CGFloat(doneCount(room)) / 9
        let (color, alpha): (UIColor, CGFloat) = switch light {
        case .day: (UIColor(red: 0.36, green: 0.30, blue: 0.36, alpha: 1), 0.16 * gloom)
        case .evening: (UIColor(red: 0.62, green: 0.30, blue: 0.16, alpha: 1), 0.08 + 0.08 * gloom)
        case .night: (UIColor(red: 0.10, green: 0.12, blue: 0.32, alpha: 1), 0.1 + 0.14 * gloom)
        }
        veil.color = color
        veil.run(.fadeAlpha(to: alpha, duration: 0.8))
    }

    // MARK: Furniture and markers

    private static let moving: Set<String> = ["stove", "cooker", "hearth", "mobile", "swing"]

    private func texture(_ f: Furnishing, _ finish: Finish? = nil, frame: Int = 0) -> SKTexture {
        store.art.texture(.furniture(f.project, finish ?? store.house.finish(f), frame, bare: finish == nil ? store.house.bare(f) : 0), f.canvas.width)
    }

    func addFurniture(_ f: Furnishing) {
        furniture[f.project]?.removeFromParent()
        guard f.project != "wallpaper" else { return }
        let node = SKSpriteNode(texture: texture(f), size: f.canvas), spot = store.house.spot(f)
        let hangs = f.layer == .hanging, edge = f.bleed / f.canvas.height
        node.anchorPoint = CGPoint(x: 0.5, y: hangs ? 1 - edge : edge)
        node.position = point(f.room, spot.x, hangs ? spot.y - f.size.height : spot.y)
        node.zPosition = depth(of: f)
        node.xScale = store.house.shifts[ProjectID(f.project)]?.flipped == true ? -1 : 1
        node.name = "furniture"
        if f.room == 4, light != .day {
            node.color = light == .night ? UIColor(red: 0.27, green: 0.32, blue: 0.54, alpha: 1) : UIColor(red: 0.9, green: 0.6, blue: 0.42, alpha: 1)
            node.colorBlendFactor = f.project == "lanterns" ? 0 : light == .night ? 0.36 : 0.14
        }
        if Self.moving.contains(f.project) {
            node.run(.repeatForever(.animate(with: (0..<3).map { texture(f, frame: $0) }, timePerFrame: f.project == "swing" || f.project == "mobile" ? 0.6 : 0.16)))
        }
        world.addChild(node)
        furniture[f.project] = node
        addGlow(f, to: node)
    }

    private static let lights: [String: [(CGFloat, CGFloat, CGFloat)]] = [
        "stove": [(0, 0.28, 130)], "jar": [(0, 0.72, 90)], "pendant": [(0, -0.9, 190)], "nightlight": [(0, 0.5, 130)], "hearth": [(0, 0.18, 170)],
        "cooker": [(0, 0.25, 80)], "desk": [(-0.3, 0.75, 90)], "lanterns": [(-0.35, -0.5, 190), (0, -0.5, 190), (0.35, -0.5, 190)],
    ]

    private func addGlow(_ f: Furnishing, to node: SKSpriteNode) {
        guard light != .day, let spots = Self.lights[f.project] else { return }
        for (x, y, r) in spots {
            let glow = SKSpriteNode(texture: Self.glowTexture, size: CGSize(width: r * 2, height: r * 2))
            glow.position = CGPoint(x: x * f.size.width, y: y * f.size.height)
            glow.zPosition = 75 - node.zPosition
            glow.blendMode = .add
            glow.alpha = light == .night ? 0.42 : 0.26
            glow.run(.repeatForever(.sequence([.scale(to: 1.05, duration: 0.9).eased(), .scale(to: 0.97, duration: 1.1).eased()])))
            node.addChild(glow)
        }
    }

    private static let glowTexture: SKTexture = {
        let s = CGSize(width: 128, height: 128)
        return SKTexture(image: UIGraphicsImageRenderer(size: s).image { r in
            let colors = [UIColor(red: 1, green: 0.78, blue: 0.42, alpha: 0.9).cgColor, UIColor(red: 1, green: 0.66, blue: 0.3, alpha: 0.25).cgColor, UIColor.clear.cgColor]
            let g = CGGradient(colorsSpace: nil, colors: colors as CFArray, locations: [0, 0.45, 1])!
            r.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 64, y: 64), startRadius: 0, endCenter: CGPoint(x: 64, y: 64), endRadius: 64, options: [])
        })
    }()

    /// Shows finished pieces, sketches for what can be made next, and a pin on each.
    func refreshProjects() {
        // Pins and sketches of what comes next belong to the open house.
        let open = facade == nil ? Set(store.engine.openProjects.map(\.id.rawValue)) : []
        for f in Furnishing.all where f.room <= builtStage {
            if store.engine.isPlaced(ProjectID(f.project)), f.project != pending, furniture[f.project] == nil { addFurniture(f) }
            if open.contains(f.project), ghosts[f.project] == nil, f.project != "wallpaper" {
                let ghost = SKSpriteNode(texture: texture(f, f.offers[0]), size: f.canvas)
                ghost.anchorPoint = CGPoint(x: 0.5, y: f.bleed / f.canvas.height)
                ghost.position = point(f.room, f.x, f.y)
                ghost.zPosition = depth(of: f) - 0.05
                ghost.color = .white
                ghost.colorBlendFactor = 0.86
                world.addChild(ghost)
                ghosts[f.project] = ghost
            }
            if let ghost = ghosts[f.project], let project = store.book.projects[ProjectID(f.project)] { sketch(ghost, share: share(of: project)) }
            if !open.contains(f.project) { ghosts.removeValue(forKey: f.project)?.removeFromParent() }
        }
        refreshThings()
        picturesChanged()
        refreshMarkers()
    }

    /// How much of a piece has been brought already.
    private func share(of project: Project) -> CGFloat { CGFloat(store.engine.progress(of: project).count { $0 == .given }) / CGFloat(max(1, project.needs.count)) }

    /// The outline of a piece gets clearer and warmer with every part that's brought.
    private func sketch(_ ghost: SKSpriteNode, share: CGFloat) {
        let was = ghost.userData?["share"] as? CGFloat
        guard was != share else { return }
        ghost.userData = ["share": share]
        ghost.removeAllActions()
        ghost.alpha = 0.34 + share * 0.4
        ghost.run(.colorize(withColorBlendFactor: 0.86 - share * 0.8, duration: was == nil ? 0 : 0.8))
        ghost.run(.repeatForever(.sequence([.fadeAlpha(to: 0.2 + share * 0.45, duration: 1.3).eased(), .fadeAlpha(to: 0.38 + share * 0.45, duration: 1.3).eased()])))
    }

    func refreshMarkers() {
        let open = store.progress.opened > store.state.chapter && pending == nil && facade == nil ? store.engine.openProjects : []
        let names = Set(open.map(\.id.rawValue))
        for (id, node) in markers where !names.contains(id) {
            node.removeFromParent()
            markers[id] = nil
        }
        for project in open {
            let id = project.id.rawValue
            guard let f = Furnishing.byProject[id] else { continue }
            let ready = !store.engine.ready(for: project).isEmpty
            let state = "\(ready) \(store.engine.needs(of: project).first?.rawValue ?? "")"
            if markers[id]?.userData?["state"] as? String == state { continue }
            markers[id]?.removeFromParent()
            let pin = sprite(.ornament(.pin(ready: ready)), 52, z: 90)
            pin.anchorPoint = CGPoint(x: 0.5, y: 0)
            let item = sprite(.item((store.engine.needs(of: project).first ?? project.needs[0]).rawValue), 30, z: 1)
            item.position = CGPoint(x: 0, y: 30)
            pin.addChild(item)
            if ready {
                let tick = sprite(.ornament(.tick), 18, z: 2)
                tick.position = CGPoint(x: 19, y: 44)
                pin.addChild(tick)
            }
            pin.userData = ["state": state]
            pin.name = "pin.\(id)"
            let y = f.project == "wallpaper" ? 190 : f.y - f.size.height * (f.layer == .floor ? 0.5 : 0.45)
            pin.position = point(f.room, min(370, max(30, f.x)).clamped(to: f.room == 4 ? 30...770 : 30...370), y)
            if f.room == 4 { pin.position.x = min(770, max(30, f.x)) }
            let hop: CGFloat = ready ? 9 : 4
            pin.run(.repeatForever(.sequence([.moveBy(x: 0, y: hop, duration: ready ? 0.34 : 0.8).eased(), .moveBy(x: 0, y: -hop, duration: ready ? 0.34 : 0.8).eased(), .wait(forDuration: ready ? 0.25 : 0)])))
            world.addChild(pin)
            markers[id] = pin
        }
    }

    // MARK: The family

    private func movePeopleIn() {
        for who in store.residents where people[who] == nil {
            let r = FigureResident(who, home: self)
            people[who] = r
            r.settle(in: Int.random(in: 0...min(stage, 4)))
        }
    }

    func familyChanged() {
        guard builtStage >= 0 else { return }
        let old = Array(people.values)
        movePeopleIn()
        for r in old { r.lookChanged() }
        refreshThings()
    }

    /// Everybody in a room stands on this, measured from the corner of the room.
    func floor(_ room: Int) -> SKNode {
        let name = "floor.\(room)"
        if let known = world.childNode(withName: name) { return known }
        let node = SKNode()
        node.name = name
        node.position = point(room, 0, 0)
        world.addChild(node)
        return node
    }

    /// The blanket of a bed, drawn over whoever is in it.
    func cover(of project: String) -> SKSpriteNode {
        let f = Furnishing.byProject[project]!, spot = store.house.spot(f)
        let b = SKSpriteNode(texture: store.art.texture(.furniture(project + "+", store.house.finish(f), 0), f.canvas.width), size: f.canvas)
        b.xScale = store.house.shifts[ProjectID(project)]?.flipped == true ? -1 : 1
        b.anchorPoint = CGPoint(x: 0.5, y: f.bleed / f.canvas.height)
        b.position = point(f.room, spot.x, spot.y)
        world.addChild(b)
        return b
    }

    /// Small letters that drift up from somebody who's asleep.
    func snooze(on parent: SKNode, at p: CGPoint) -> SKNode {
        let z = SKNode()
        z.position = p
        z.zPosition = 70
        z.run(.repeatForever(.sequence([.run { [weak self, weak z] in
            guard let self, let z else { return }
            let s = SKSpriteNode(texture: store.art.texture(.ornament(.sleep), 18), size: CGSize(width: 18, height: 18))
            s.alpha = 0
            z.addChild(s)
            s.run(.sequence([.group([.moveBy(x: 12, y: 26, duration: 2), .sequence([.fadeAlpha(to: 0.9, duration: 0.5), .wait(forDuration: 0.8), .fadeOut(withDuration: 0.7)])]), .removeFromParent()]))
        }, .wait(forDuration: 2.4)])))
        parent.addChild(z)
        return z
    }

    /// Somewhere free to be: a place by finished furniture, or a spot on the floor. Whoever `stays` finds it in this very room, and not in bed.
    func pickGoal(for who: Resident, near room: Int, stays: Bool = false) -> Resident.Goal {
        let isCat = who.who == .cat, baby = store.family[who.who].look.build == .baby && !isCat
        let taken = Set(people.values.filter { $0 !== who }.compactMap { $0.goal?.key })
        var choices: [(Resident.Goal, Double)] = []
        for f in Furnishing.all where f.room <= builtStage && (f.room == room || !stays) && store.engine.isPlaced(ProjectID(f.project)) && f.project != pending {
            for (i, seat) in f.seats.enumerated() {
                let key = "\(f.project).\(i)"
                guard !taken.contains(key), !taken.contains("\(f.project).\(1 - i)") || i > 1 || f.seats.count < 2 else { continue }
                var g = place(seat, f, key)
                if isCat {
                    guard let act = seat.catAct else { continue }
                    g.catAct = act
                } else {
                    guard let act = seat.act else { continue }
                    if baby { guard ["playmat", "cot"].contains(f.project), act == .sleep || f.project == "playmat" else { continue } }
                    if act == .sleep, stays || light == .day && !baby && Double.random(in: 0...1) < 0.7 { continue }
                    g.act = act
                }
                choices.append((g, f.room == room ? 3 : 1))
            }
        }
        // The floor is always an option, less so in a furnished home.
        for _ in 0..<2 {
            let r = stays || Bool.random() ? room : Int.random(in: 0...min(builtStage, 4))
            let x = CGFloat.random(in: r == 4 ? 60...740 : 50...350), y = CGFloat.random(in: r == 4 ? 120...400 : 352...404)
            let acts: [PersonAct] = baby ? [.idle, .idle, .cheer, .wave, .dance] : doneCount(min(r, 4)) < 9 ? [.idle, .sweep, .carry, .wave, .idle] : [.idle, .wave, .dance, .sweep]
            choices.append((Resident.Goal(room: r, x: x, y: y, act: acts.randomElement()!, catAct: [.sit, .wash, .stretch, .loaf, .knead, .bat].randomElement()!, depth: depth(r, y), key: "floor\(Int(x))"), choices.count > 4 ? 0.8 : 2))
        }
        // Everybody has a habit, and goes back to it whenever there's nothing else to do.
        if let habit = store.family.habit(who.who) {
            for act in habit.acts {
                if let act = PersonAct(rawValue: act), [.dance, .sweep, .wave, .cheer, .hammer, .carry].contains(act), !isCat, !choices.contains(where: { $0.0.act == act && $0.0.project != nil }) {
                    choices.append((Resident.Goal(room: room, x: .random(in: room == 4 ? 60...740 : 60...340), y: .random(in: room == 4 ? 140...400 : 356...404), act: act, catAct: .sit, depth: 0, key: "habit"), 1))
                    choices[choices.count - 1].0.depth = depth(room, choices[choices.count - 1].0.y)
                }
            }
            choices = choices.map { g, w in (g, habit.acts.contains(isCat ? g.catAct.rawValue : g.act.rawValue) ? w * 5 : w) }
        }
        var roll = Double.random(in: 0..<choices.reduce(0) { $0 + $1.1 })
        for (g, w) in choices {
            roll -= w
            if roll < 0 { return g }
        }
        return choices[0].0
    }

    /// A seat as somewhere to go: on the piece, or in front of it.
    func place(_ seat: Furnishing.Seat, _ f: Furnishing, _ key: String) -> Resident.Goal {
        let spot = self.seat(seat, f), ground = store.house.spot(f).y, act = seat.act ?? .idle
        var g = Resident.Goal(room: f.room, x: spot.x, y: spot.y, act: act, catAct: seat.catAct ?? .sit, project: f.project, depth: depth(of: f) + (seat.inFront ? 0.3 : -0.3), key: key)
        if f.layer == .wall || f.layer == .floor || seat.y > f.y { g.depth = depth(f.room, spot.y) } else if spot.y < ground - 2 { g.floor = ground }
        g.isFlipped = store.house.shifts[ProjectID(f.project)]?.flipped == true
        // Whoever works at something stands beside it and turns to it.
        if act == .stir { (g.x, g.heading) = (spot.x - 30, 62) }
        if act == .water || f.project == "telescope" { g.heading = store.house.spot(f).x > spot.x ? 58 : -58 }
        return g
    }

    /// Where a seat is now that its piece may have been moved or turned around.
    func seat(_ seat: Furnishing.Seat, _ f: Furnishing) -> CGPoint {
        let spot = store.house.spot(f), flipped = store.house.shifts[ProjectID(f.project)]?.flipped == true
        return CGPoint(x: spot.x + (flipped ? f.x - seat.x : seat.x - f.x), y: spot.y + seat.y - f.y)
    }

    /// Whether somebody is doing what they always do.
    func isAtIt(_ who: PersonID) -> Bool {
        guard let goal = people[who]?.goal, let habit = store.family.habit(who) else { return false }
        return habit.acts.contains(who == .cat ? goal.catAct.rawValue : goal.act.rawValue)
    }

    private func speak(_ who: Resident) { if let line = store.chat(with: who.who) { say(line, who) } }

    func say(_ line: String, _ who: Resident) {
        world.childNode(withName: "speech")?.removeFromParent()
        let text = NSAttributedString(string: line, attributes: [.font: Lettering.ui(15, 600), .foregroundColor: UIColor(Color.ink)])
        let box = text.boundingRect(with: CGSize(width: 190, height: 200), options: [.usesLineFragmentOrigin], context: nil).size
        let size = CGSize(width: ceil(box.width) + 26, height: ceil(box.height) + 18)
        let image = UIGraphicsImageRenderer(size: size).image { r in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1.5, dy: 1.5)
            UIColor(Color.paper).setFill()
            UIBezierPath(roundedRect: rect, cornerRadius: 13).fill()
            r.cgContext.addPath(InkEdge(radius: 13, weight: 1.6, seed: 3).path(in: rect).cgPath)
            r.cgContext.setFillColor(UIColor(Color.ink).cgColor)
            r.cgContext.fillPath()
            text.draw(with: CGRect(x: 13, y: 9, width: 190, height: 200), options: [.usesLineFragmentOrigin], context: nil)
        }
        let bubble = SKSpriteNode(texture: SKTexture(image: image), size: size)
        bubble.name = "speech"
        bubble.anchorPoint = CGPoint(x: 0.5, y: 0)
        let k = eye.xScale, half = screen.width * k / 2 - size.width * k / 2 - 8 * k
        bubble.position = CGPoint(x: min(max(who.box.midX, eye.position.x - half), eye.position.x + half), y: who.box.maxY + 6)
        bubble.zPosition = 120
        bubble.setScale(0.2 * k)
        bubble.run(.sequence([.scale(to: 1.08 * k, duration: 0.12).eased(.easeOut), .scale(to: k, duration: 0.08), .wait(forDuration: 2.4), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        world.addChild(bubble)
    }

    // MARK: Choosing and building

    /// Moves the camera to the piece and gets ready to try styles.
    func beginPlacing(_ id: ProjectID) {
        pending = id.rawValue
        guard let f = Furnishing.byProject[id.rawValue] else { return }
        furniture.removeValue(forKey: f.project)?.removeFromParent()
        ghosts.removeValue(forKey: f.project)?.removeFromParent()
        refreshProjects()
        look(at: f, zoom: 0.8)
    }

    func look(at f: Furnishing, zoom: CGFloat) {
        let spot = store.house.spot(f), wide = f.size.width > 250, p = f.project == "wallpaper" ? point(2, 200, 190) : point(f.room, spot.x, spot.y - f.size.height / 2)
        let k = wide ? max(zoom, (f.size.width + 60) / screen.width) : zoom
        // The panel covers the lower part of the screen, so aim a little above the middle.
        moveEye(to: CGPoint(x: p.x, y: p.y - screen.height * 0.13 * k), scale: k, duration: 0.7)
    }

    func tryOn(_ id: ProjectID, _ finish: Finish) {
        guard let f = Furnishing.byProject[id.rawValue] else { return }
        preview?.removeFromParent()
        let node: SKSpriteNode
        if f.project == "wallpaper" {
            node = sprite(.room(2, Wall(finish), store.floor(2), season, light), z: 1.5)
            node.position = point(2, 200, 210)
            node.alpha = 0.9
        } else {
            node = SKSpriteNode(texture: texture(f, finish), size: f.canvas)
            node.anchorPoint = CGPoint(x: 0.5, y: f.bleed / f.canvas.height)
            node.position = point(f.room, f.x, f.y)
            node.zPosition = depth(of: f)
            node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.72, duration: 0.6).eased(), .fadeAlpha(to: 1, duration: 0.6).eased()])))
            node.run(.sequence([.scaleX(to: 1.06, y: 0.95, duration: 0.07), .scaleX(to: 0.98, y: 1.03, duration: 0.08), .scale(to: 1, duration: 0.07)]))
        }
        world.addChild(node)
        preview = node
    }

    /// The family builds it: a few knocks, some dust, and there it is.
    func build(_ id: ProjectID, by who: PersonID) async {
        guard let f = Furnishing.byProject[id.rawValue] else { return }
        preview?.removeFromParent()
        preview = nil
        let hands = [people[who], people[.a], people[.b]].compactMap { $0 }.filter { $0.who != .cat && store.family[$0.who].look.build != .baby }
        let floorY = f.room == 4 ? min(404, f.y + 8) : 392
        var crew: [Resident] = []
        for (i, r) in hands.prefix(2).enumerated() where !crew.contains(where: { $0 === r }) {
            let side: CGFloat = i == 0 ? 1 : -1, reach = min(f.size.width / 2 + 14, 110), limit: CGFloat = f.room == 4 ? 770 : 368
            r.hurry(to: .init(room: f.room, x: min(limit, max(32, f.x + side * reach)), y: max(floorY, f.y), act: i == 0 ? .hammer : .carry, depth: 58, key: "work\(i)", heading: side > 0 ? -50 : 50))
            crew.append(r)
        }
        try? await Task.sleep(for: .seconds(0.35))
        for k in 0..<4 {
            store.fire(.hammer)
            puffs(f, count: 4, spread: 0.7)
            shakeEye(2.5)
            try? await Task.sleep(for: .seconds(k == 3 ? 0.34 : 0.26))
        }
        pending = nil
        if f.project == "wallpaper" {
            buildRoom(2)
        } else {
            addFurniture(f)
            refreshThings()
            drop(f)
            try? await Task.sleep(for: .seconds(0.15))
        }
        store.fire(.land)
        shakeEye(6)
        puffs(f, count: 12, spread: 1)
        sparkle(f)
        buildRoomIfTidier(f.room)
        try? await Task.sleep(for: .seconds(0.4))
        store.fire(.finished)
        for r in people.values { if r.goal?.room == f.room || crew.contains(where: { $0 === r }) { r.cheer() } }
        refreshProjects()
        try? await Task.sleep(for: .seconds(1.3))
        // Whoever can, tries it out straight away.
        for r in crew { r.relax() }
        if let seat = f.seats.first(where: { $0.act != nil }), let user = people[who] ?? crew.first, who != .cat, store.family[user.who].look.build != .baby {
            user.relax(after: .random(in: 16...26))
            user.go(to: place(seat, f, "\(f.project).0"))
        }
        if let cat = people[.cat], let seat = f.seats.first(where: { $0.catAct != nil }), who == .cat {
            cat.relax(after: .random(in: 16...26))
            cat.go(to: place(seat, f, "\(f.project).c"))
            store.fire(.purr)
        }
    }

    /// The finished piece lands with a soft thump.
    private func drop(_ f: Furnishing) {
        guard let node = furniture[f.project] else { return }
        let end = node.position
        node.position.y += f.layer == .hanging ? 60 : 46
        node.setScale(1.1)
        node.run(.sequence([
            .group([.move(to: end, duration: 0.15).eased(.easeIn), .scale(to: 1, duration: 0.15)]),
            .scaleX(to: 1.1, y: 0.86, duration: 0.06).eased(.easeOut), .scaleX(to: 0.96, y: 1.07, duration: 0.09).eased(), .scaleX(to: 1.02, y: 0.98, duration: 0.08).eased(), .scale(to: 1, duration: 0.07),
        ]))
    }

    private func buildRoomIfTidier(_ room: Int) {
        buildRoom(room)
    }

    private func puffs(_ f: Furnishing, count: Int, spread: CGFloat) {
        let base = f.project == "wallpaper" ? point(2, 200, 250) : point(f.room, f.x, f.y)
        for _ in 0..<count {
            let s = CGFloat.random(in: 16...34), d = sprite(.ornament(.dust), s, z: 62)
            d.alpha = 0.85
            d.position = CGPoint(x: base.x + .random(in: -0.5...0.5) * f.size.width * spread, y: base.y + .random(in: 0...0.35) * f.size.height)
            d.setScale(0.4)
            d.run(.sequence([.group([.moveBy(x: .random(in: -26...26), y: .random(in: 8...34), duration: 0.6).eased(.easeOut), .scale(to: 1.3, duration: 0.6), .sequence([.wait(forDuration: 0.2), .fadeOut(withDuration: 0.4)])]), .removeFromParent()]))
            world.addChild(d)
        }
    }

    func sparkle(_ f: Furnishing) {
        let c = f.project == "wallpaper" ? point(2, 200, 150) : point(f.room, f.x, f.y - f.size.height / 2)
        let tones: [UIColor] = [UIColor(red: 1, green: 0.86, blue: 0.45, alpha: 1), .white, UIColor(red: 0.95, green: 0.68, blue: 0.6, alpha: 1)]
        for k in 0..<26 {
            let n = sprite(.ornament(k.isMultiple(of: 3) ? .petal : .spark), CGFloat.random(in: 9...20), z: 95)
            n.color = tones[k % 3]
            n.colorBlendFactor = 1
            n.position = c
            let a = CGFloat.random(in: 0...(2 * .pi)), d = max(f.size.width, f.size.height) * .random(in: 0.4...0.85), life = Double.random(in: 0.7...1.2)
            n.run(.sequence([.group([.moveBy(x: cos(a) * d, y: sin(a) * d - 14, duration: life).eased(.easeOut), .rotate(byAngle: 3, duration: life), .sequence([.wait(forDuration: life * 0.5), .fadeOut(withDuration: life * 0.5)])]), .removeFromParent()]))
            world.addChild(n)
        }
    }

    /// Where a project is on screen, for flying things to it.
    func screenPoint(of id: ProjectID) -> CGPoint? {
        guard let f = Furnishing.byProject[id.rawValue], let view else { return nil }
        return view.convert(convertPoint(toView: point(f.room, f.x, f.y - f.size.height / 2)), to: nil)
    }

    // MARK: Chapters

    /// The house gets its next part: dust, then it rises into place.
    func chapterChanged() {
        guard builtStage >= 0, stage > builtStage else { return }
        builtStage = stage
        light = rightLight
        moveEye(to: overviewCentre, scale: overviewScale, duration: 1)
        store.after(0.9) { [self] in
            buildOutside()
            for room in 0...min(stage, 4) { buildRoom(room) }
            for (_, n) in furniture { n.removeFromParent() }
            furniture = [:]
            refreshProjects()
            if let fresh = shells[stage] {
                fresh.setScale(0.2)
                fresh.alpha = 0
                fresh.run(.group([.fadeIn(withDuration: 0.2), .sequence([.scaleX(to: 1.06, y: 1.1, duration: 0.3).eased(.easeOut), .scaleX(to: 0.98, y: 0.96, duration: 0.14).eased(), .scale(to: 1, duration: 0.12)])]))
                for _ in 0..<26 {
                    let d = sprite(.ornament(.dust), .random(in: 40...90), z: 98), o = Place.origin(stage), s = Place.size(stage)
                    d.position = CGPoint(x: o.x + .random(in: 0...s.width), y: -(o.y + .random(in: s.height * 0.4...s.height)))
                    d.run(.sequence([.group([.moveBy(x: .random(in: -70...70), y: .random(in: 20...90), duration: 1.1).eased(.easeOut), .scale(to: 1.5, duration: 1.1), .fadeOut(withDuration: 1.1)]), .removeFromParent()]))
                    world.addChild(d)
                }
            }
            store.fire(.land)
            store.fire(.chapter)
            shakeEye(9)
        }
        store.after(2.6) { [self] in
            focus(on: min(stage, 4))
            gather(in: min(stage, 4), dress: nil)
        }
    }

    /// Everyone comes and stands together in one room, in the best they have.
    func gather(in room: Int, dress: Occasion? = .best) {
        let crowd = store.residents.compactMap { people[$0] }, wide = Place.size(room).width
        for (i, r) in crowd.enumerated() {
            let step: CGFloat = min(82, (wide - 110) / CGFloat(max(1, crowd.count - 1)))
            let x = wide / 2 + (CGFloat(i) - CGFloat(crowd.count - 1) / 2) * step, y: CGFloat = room == 4 ? 402 : i.isMultiple(of: 2) ? 405 : 398
            r.hurry(to: .init(room: room, x: x, y: y, act: i.isMultiple(of: 2) ? .idle : .wave, depth: depth(room, y + 60), key: "crowd\(i)", dress: dress))
            r.relax(after: .random(in: 14...24))
        }
    }

    func roomChanged(_ room: Int) {
        if room <= builtStage { buildRoom(room) }
        // The dolls' house wears the walls.
        refreshThings()
    }

    func restyled(_ id: ProjectID) {
        guard id.rawValue != pending, let f = Furnishing.byProject[id.rawValue] else { return }
        if f.project == "wallpaper" { buildRoom(2) } else { addFurniture(f) }
        if f.project == "cot" { people[.child]?.lookChanged() }
        furniture[f.project]?.run(.sequence([.scaleY(to: 0.94, duration: 0.06).eased(.easeOut), .scaleY(to: 1.04, duration: 0.08).eased(), .scaleY(to: 1, duration: 0.08).eased()]))
        refreshThings()
    }

    /// After an undo: everything may have changed.
    func redecorate() {
        for room in 0...min(builtStage, 4) { buildRoom(room) }
        for node in furniture.values { node.removeFromParent() }
        furniture = [:]
        refreshProjects()
    }

    func play(_ happened: [Happening]) {
        guard builtStage >= 0 else { return }
        var changed = false
        for h in happened {
            switch h {
            case let .projectDone(project, _): pending = project.id.rawValue; changed = true
            case .handedIn: changed = true
            case .merged, .spawned, .sold, .undone, .tookFromDoorstep, .unstowed, .stowed, .wishGranted: changed = true
            default: break
            }
        }
        if changed { refreshMarkers() }
    }

    // MARK: Camera

    /// The scene's own size is zero while it's off screen, so measure the layer that's always there.
    private var screen: CGSize { store.screenSize }

    private var overviewScale: CGFloat { stage == 0 ? 1.5 : stage == 4 ? 2.25 : 2.15 }
    private var overviewCentre: CGPoint {
        switch stage {
        case 0: CGPoint(x: 200, y: -170)
        case 1: CGPoint(x: 400, y: -170)
        case 4: CGPoint(x: 400, y: -160)
        default: CGPoint(x: 400, y: 20)
        }
    }

    /// All rooms at once.
    func overview() {
        store.seesWholeHouse = true
        moveEye(to: overviewCentre, scale: overviewScale, duration: 0.8)
    }

    func focus(on room: Int, animated: Bool = true, over seconds: TimeInterval = 0.7) {
        focus = room
        store.seesWholeHouse = false
        store.progress.room = room
        let o = Place.origin(room), s = Place.size(room), k = room == 4 ? 1.35 : 432 / screen.width
        moveEye(to: CGPoint(x: o.x + s.width / 2, y: -(o.y + s.height / 2) + 6), scale: k, duration: animated ? seconds : 0)
    }

    func moveEye(to p: CGPoint, scale: CGFloat, duration: TimeInterval) {
        glide = .zero
        eye.removeAction(forKey: "move")
        // Without motion, the camera fades from one place to the next.
        if duration > 0, UIAccessibility.isReduceMotionEnabled {
            world.run(.sequence([.fadeAlpha(to: 0.4, duration: 0.12), .run { [weak self] in
                self?.eye.position = p
                self?.eye.setScale(scale)
            }, .fadeAlpha(to: 1, duration: 0.18)]), withKey: "cut")
            return
        }
        guard duration > 0 else {
            eye.position = p
            eye.setScale(scale)
            return
        }
        eye.run(.group([.move(to: p, duration: duration).eased(), .scale(to: scale, duration: duration).eased()]), withKey: "move")
    }

    func shakeEye(_ amount: CGFloat) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let steps = (0..<5).map { i -> SKAction in let k = amount * CGFloat(5 - i) / 5; return .moveBy(x: .random(in: -k...k), y: .random(in: -k...k), duration: 0.03) }
        world.run(.sequence(steps + [.move(to: .zero, duration: 0.03)]), withKey: "shake")
    }

    func clampEye() {
        // In front of the house the panel covers more, so the camera goes lower.
        let wide = stage >= 1 ? 800.0 : 400, top: CGFloat = stage >= 2 ? 640 : 200, bottom: CGFloat = facade != nil ? -900 : stage >= 4 ? -820 : -400
        eye.position.x = min(wide + 40, max(-40, eye.position.x))
        eye.position.y = min(top, max(bottom, eye.position.y))
    }

    var canExplore: Bool { store.moment == nil && store.sheet == nil && !store.isShowtime }

    @objc private func panned(_ g: UIPanGestureRecognizer) {
        guard canExplore, let view else { return }
        guard !handles(g, in: view), !strokes(g, in: view) else { return }
        let move = g.translation(in: view), k = eye.xScale
        g.setTranslation(.zero, in: view)
        eye.removeAction(forKey: "move")
        eye.position.x -= move.x * k
        eye.position.y += move.y * k
        clampEye()
        glide = .zero
        if g.state == .ended {
            let v = g.velocity(in: view)
            glide = CGVector(dx: -v.x * k, dy: v.y * k)
        }
    }

    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
        guard canExplore, grip == nil, let view else { return }
        eye.removeAction(forKey: "move")
        let before = convertPoint(fromView: g.location(in: view))
        eye.setScale(min(2.4, max(0.62, eye.xScale / g.scale)))
        g.scale = 1
        let after = convertPoint(fromView: g.location(in: view))
        eye.position.x += before.x - after.x
        eye.position.y += before.y - after.y
        clampEye()
    }

    @objc private func tapped(_ g: UITapGestureRecognizer) {
        guard let view else { return }
        tap(at: g.location(in: view))
    }

    /// A finger touched the house here, in points of the view. The debug remote taps through this too.
    func tap(at spot: CGPoint) {
        guard canExplore, let view else { return }
        let p = convertPoint(fromView: spot)
        if store.brush != nil { return aimBrush(at: p) }
        if facade != nil, postbox?.frame.contains(p) != true, signpost?.frame.insetBy(dx: -8, dy: -6).contains(p) != true { return tapFront(at: p) }
        if tapHouseBubble(at: p) { return }
        for (id, pin) in markers where pin.calculateAccumulatedFrame().insetBy(dx: -8, dy: -8).contains(p) {
            pin.run(.squash)
            store.fire(.tap)
            store.sheet = .project(ProjectID(id))
            return
        }
        if let postbox, postbox.frame.insetBy(dx: -10, dy: -6).contains(p) {
            postbox.run(.squash)
            // A card that comes out rustles by itself.
            if !store.hasPost { store.fire(.page) }
            return store.openPost()
        }
        if let signpost, signpost.frame.insetBy(dx: -8, dy: -6).contains(p) {
            signpost.run(.squash)
            return store.goToWall()
        }
        if let hearts = world.childNode(withName: "together"), hypot(hearts.position.x - p.x, hearts.position.y - p.y) < 26 * eye.xScale, let who = (hearts.userData?["who"] as? String).flatMap({ people[PersonID($0)] }) {
            popButtons()
            store.fire(.tap)
            return playTogether(who)
        }
        if let hanger = world.childNode(withName: "hanger"), let who = hanger.userData?["who"] as? String, hypot(hanger.position.x - p.x, hanger.position.y - p.y) < 30 {
            hanger.removeFromParent()
            world.childNode(withName: "together")?.removeFromParent()
            store.fire(.open)
            store.sheet = .person(PersonID(who))
            return
        }
        let near = somebody(at: p)
        if let near { return pet(near, at: view.convert(spot, to: nil)) }
        if let item = thing(at: p) {
            things[item]?.run(.squash)
            store.fire(.open)
            return store.openBrush(.thing(item))
        }
        if let id = picture(at: p) {
            pictures[id]?.run(.squash)
            store.fire(.open)
            return store.openBrush(.picture(id))
        }
        // A finished piece: change its look.
        if let f = piece(at: p) {
            furniture[f.project]?.run(.squash)
            store.fire(.open)
            return store.openBrush(f.project == "wallpaper" ? .wall(2) : .piece(ProjectID(f.project)))
        }
        guard isClear(p) else { return }
        // The outline of a piece still to come shows what it needs, like its pin.
        if let (id, ghost) = outline(at: p) {
            ghost.run(.squash)
            store.fire(.tap)
            store.sheet = .project(ProjectID(id))
            return
        }
        // Nothing in front of it: the wall or the floor itself.
        if let target = bareSurface(at: p) {
            dab(at: p)
            store.fire(.open)
            store.openBrush(target)
        }
    }

    /// Whether a tap is clear of everybody: a finger that just missed somebody, what they're saying, or the buttons beside them were meant for them.
    private func isClear(_ p: CGPoint) -> Bool {
        let k = eye.xScale
        if people.values.contains(where: { $0.box.insetBy(dx: -30 * k, dy: -30 * k).contains(p) }) { return false }
        if world.childNode(withName: "speech")?.frame.contains(p) == true { return false }
        for name in ["hanger", "together"] { if let button = world.childNode(withName: name), hypot(button.position.x - p.x, button.position.y - p.y) < 40 * k { return false } }
        return true
    }

    /// The finished piece under a finger, the front one first. Big soft ones like rugs come last.
    func piece(at p: CGPoint) -> Furnishing? {
        Furnishing.all.filter { f in furniture[f.project].map { $0.frame.insetBy(dx: f.bleed, dy: f.bleed).contains(p) } ?? false }.max { depth(of: $0) < depth(of: $1) }
    }

    /// The sketch of a piece that can be made next, under a finger.
    private func outline(at p: CGPoint) -> (String, SKSpriteNode)? {
        ghosts.filter { id, ghost in
            let bleed = Furnishing.byProject[id]?.bleed ?? 0
            return ghost.frame.insetBy(dx: bleed, dy: bleed).contains(p)
        }.max { $0.value.zPosition < $1.value.zPosition }.map { ($0.key, $0.value) }
    }

    private func somebody(at p: CGPoint) -> Resident? { people.values.filter { $0.box.contains(p) }.max { $0.node.zPosition < $1.node.zPosition } }

    func pet(_ who: Resident, at screen: CGPoint) {
        who.greet()
        store.fx.hearts(store.art.texture(.icon(.heart), 22), at: screen)
        if who.who == .cat {
            store.fire(.purr)
            if Bool.random() { store.sound.play("meow") }
        } else {
            store.fire(.heart)
        }
        speak(who)
        offerHanger(who)
    }

    /// The way to the wardrobe, for as long as they're talking. Beside it two hearts, when they could do something with somebody right now.
    /// The hearts stay level with the hanger: above it is where the words are.
    private func offerHanger(_ who: Resident) {
        for name in ["hanger", "together"] { world.childNode(withName: name)?.removeFromParent() }
        let k = eye.xScale, side: CGFloat = who.box.midX > eye.position.x ? -1 : 1
        let at = CGPoint(x: who.box.midX + side * (who.box.width / 2 + 26 * k), y: who.box.midY)
        world.addChild(roundButton("hanger", .hanger, for: who, at: at, after: 0.25))
        if canAsk(who) { world.addChild(roundButton("together", .together, for: who, at: CGPoint(x: at.x + side * 54 * k, y: at.y), after: 0.33)) }
    }

    /// A round paper button beside somebody. It pops up, stays four seconds and goes.
    private func roundButton(_ name: String, _ icon: Icon, for who: Resident, at p: CGPoint, after delay: TimeInterval) -> SKNode {
        let n = SKNode(), k = eye.xScale
        n.name = name
        n.userData = ["who": who.who.rawValue]
        n.addChild(SKSpriteNode(texture: Self.roundPaper, size: CGSize(width: 46, height: 46)))
        n.addChild(sprite(.icon(icon), 30, z: 1))
        n.position = p
        n.zPosition = 121
        n.setScale(0)
        n.run(.sequence([.wait(forDuration: delay), .scale(to: 1.15 * k, duration: 0.12).eased(.easeOut), .scale(to: k, duration: 0.08), .wait(forDuration: 4), .scale(to: 0, duration: 0.15), .removeFromParent()]))
        return n
    }

    /// Both buttons beside somebody pop and go.
    func popButtons() {
        for name in ["together", "hanger"] {
            guard let n = world.childNode(withName: name) else { continue }
            n.name = nil
            n.removeAllActions()
            n.run(.sequence([.scale(to: n.xScale * 1.15, duration: 0.06).eased(.easeOut), .scale(to: 0, duration: 0.12).eased(.easeIn), .removeFromParent()]))
        }
    }

    /// A small round piece of paper with an inked edge, for a picture that floats beside somebody.
    static let roundPaper: SKTexture = {
        let round = CGSize(width: 46, height: 46)
        return SKTexture(image: UIGraphicsImageRenderer(size: round).image { r in
            let rect = CGRect(origin: .zero, size: round).insetBy(dx: 2, dy: 2)
            UIColor(Color.paper).setFill()
            UIBezierPath(ovalIn: rect).fill()
            r.cgContext.addPath(InkEdge(radius: 21, weight: 1.8, seed: 5).path(in: rect).cgPath)
            UIColor(Color.ink).setFill()
            r.cgContext.fillPath()
        })
    }()

    // MARK: Frame

    private var lastFrame: TimeInterval = 0

    override func update(_ now: TimeInterval) {
        let dt = lastFrame == 0 ? 0 : min(now - lastFrame, 1 / 20)
        lastFrame = now
        for r in people.values { r.frame() }
        followHouseWish()
        if abs(glide.dx) + abs(glide.dy) > 8 {
            eye.position.x += glide.dx * dt
            eye.position.y += glide.dy * dt
            let k = exp(-dt * 5)
            glide = CGVector(dx: glide.dx * k, dy: glide.dy * k)
            clampEye()
        }
    }
}

private extension UInt32 {
    var cg: CGColor { CGColor(srgbRed: CGFloat((self >> 16) & 255) / 255, green: CGFloat((self >> 8) & 255) / 255, blue: CGFloat(self & 255) / 255, alpha: 1) }
}

private extension CGFloat {
    func clamped(to r: ClosedRange<CGFloat>) -> CGFloat { Swift.min(r.upperBound, Swift.max(r.lowerBound, self)) }
}
