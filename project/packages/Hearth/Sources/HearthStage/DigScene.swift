#if os(iOS)
import HearthCore
import HearthOuting
import SpriteKit

/// Pictures for a board with earth on it.
public enum DigPicture: Hashable, Sendable {
    /// `look` is the season around it.
    case pit(columns: Int, rows: Int, look: Int)
    /// Layers from 1 up. Crumbs: 0 none, 1 beside a find, 2 right over one. Through a hole something can peek out.
    case earth(Int, variant: Int, crumbs: Int, hole: Bool)
    /// A find in the ground, and the moment it's out.
    case buried(ItemID), dirty(ItemID)
    case clod(Int), dust, worm
}

/// How the earth is drawn. Lengths are in cells.
public struct DigShape: Sendable {
    /// How much wider the pit is than its cells, how big one cell of earth is, and how far its middle lies above the middle of the cell.
    let margin: CGFloat, earth: CGSize, rise: CGFloat
    /// How many different drawings there are for a cell, and which of them have somebody living on top.
    let variants: Int, hasWorm: @Sendable (_ layers: Int, _ variant: Int) -> Bool
    /// The colours of its dust, from one layer up.
    let tones: [UIColor]

    public init(margin: CGFloat, earth: CGSize, rise: CGFloat, variants: Int, tones: [UIColor], hasWorm: @escaping @Sendable (_ layers: Int, _ variant: Int) -> Bool) {
        self.margin = margin
        self.earth = earth
        self.rise = rise
        self.variants = variants
        self.tones = tones
        self.hasWorm = hasWorm
    }
}

public enum DigAnchor: Hashable, Sendable { case tray, asker(Request.Asker) }

/// What the pit needs from the game around it.
public protocol DigHost: AnyObject {
    var outing: Outing { get }
    var selected: Spot? { get set }
    /// Performs the action and plays what happened back through `DigScene.play`.
    func send(_ action: Outing.Action)
    func fire(_ cue: Cue)
    /// Something was let go outside the board, in scene points. True if somebody took it.
    func dropped(_ spot: Spot, at point: CGPoint) -> Bool
    /// A touch outside the board, in scene points.
    func touched(_ point: CGPoint)
    /// Where things fly to and from, in scene points.
    func anchor(_ place: DigAnchor) -> CGPoint
}

/// A pit in the lawn. Things merge like on the board at home, and the earth beside them comes loose.
public final class DigScene: SKScene, PieceTable {
    private struct Drag {
        let spot: Spot, node: PieceNode, start: CGPoint
        var finger: CGPoint, moved = false, match: Spot? = nil
    }

    public weak var host: DigHost?
    /// Which of its looks the lawn around it has.
    public var look = 0
    /// For whoever stands around the pit. Its zero is at the left edge of the screen, on the upper edge of the pit.
    public let bank = SKNode()
    /// Called every frame with the seconds since the last one.
    public var onFrame: ((TimeInterval) -> Void)?
    /// Called whenever the pit has found its place on the screen, or a new one has been dug there.
    public var onLayout: (() -> Void)?

    let art: BoardArt, board = SKNode()
    var shown: [Spot: PieceNode] = [:]
    var liveSparks = 0
    private(set) var cell: CGFloat = 50
    private let shape: DigShape, ground = SKNode(), selection = SKSpriteNode()
    private var area = CGRect.zero, origin = CGPoint.zero
    private var earth: [Spot: SKSpriteNode] = [:], faces: [Spot: DigPicture] = [:]
    /// Finds in the ground, and those that are clear and wait to be lifted.
    private var finds: [ItemID: SKSpriteNode] = [:]
    /// Earth that would come loose if she let go now.
    private var trembling: Set<Spot> = []
    private var drag: Drag?
    /// Somebody waits for a find that's on its way.
    private var onArrival: (() -> Void)?
    private var lastFrame: TimeInterval = 0, clock: TimeInterval = 0, idleSince: TimeInterval = 0, nextHop: TimeInterval = 0
    private var hinted = -1

    private var columns: Int { host?.outing.book.rules.columns ?? 7 }
    private var rows: Int { host?.outing.book.rules.rows ?? 6 }
    private var isCalm: Bool { UIAccessibility.isReduceMotionEnabled }

    var held: PieceNode? { drag?.node }
    /// Where the thing is that she's dragging right now.
    public var grasp: CGPoint? { drag?.moved == true ? drag?.node.position : nil }
    func fire(_ cue: Cue) { host?.fire(cue) }

    public init(art: BoardArt, shape: DigShape) {
        self.art = art
        self.shape = shape
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = .clear
        for (node, z) in [(bank, -60), (ground, -20), (board, 0)] as [(SKNode, CGFloat)] {
            node.zPosition = z
            addChild(node)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Layout

    /// `rect` is where the pit goes, in view points with the origin at the top left.
    public func layout(in rect: CGRect) {
        guard rect != area, rect.width > 10 else { return }
        area = rect
        rebuild()
    }

    override public func didChangeSize(_ oldSize: CGSize) { if size != oldSize, area != .zero { rebuild() } }

    /// Width to height of the space it needs.
    public static func ratio(_ rules: OutingRules, _ shape: DigShape) -> CGFloat { (CGFloat(rules.columns) + shape.margin) / (CGFloat(rules.rows) + shape.margin) }

    public func point(_ spot: Spot) -> CGPoint {
        CGPoint(x: origin.x + (CGFloat(spot % columns) + 0.5) * cell, y: origin.y - (CGFloat(spot / columns) + 0.5) * cell)
    }

    private func spot(at p: CGPoint) -> Spot? {
        let c = Int(floor((p.x - origin.x) / cell)), r = Int(floor((origin.y - p.y) / cell))
        return (0..<columns).contains(c) && (0..<rows).contains(r) ? r * columns + c : nil
    }

    private func middle(of cells: [Spot]) -> CGPoint {
        let a = point(cells.first!), b = point(cells.last!)
        return CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    private func sprite(_ picture: DigPicture, _ size: CGSize) -> SKSpriteNode { SKSpriteNode(texture: art.texture(.dig(picture), size.width), size: size) }

    /// Throws everything away and shows the outing as it is.
    public func rebuild() {
        guard let host, area != .zero, size.width > 10 else { return }
        drag = nil
        defer { arrived() }
        for node in [board, ground] { node.removeAllActions(); node.removeAllChildren() }
        board.position = .zero
        (shown, earth, faces, finds, trembling, liveSparks) = ([:], [:], [:], [:], [], 0)

        let width = CGFloat(columns) + shape.margin, height = CGFloat(rows) + shape.margin
        cell = min(area.width / width, area.height / height)
        origin = CGPoint(x: area.midX - cell * CGFloat(columns) / 2, y: size.height - area.midY + cell * CGFloat(rows) / 2)
        let pit = sprite(.pit(columns: columns, rows: rows, look: look), CGSize(width: cell * width, height: cell * height))
        pit.position = CGPoint(x: area.midX, y: size.height - area.midY)
        ground.addChild(pit)
        bank.position = CGPoint(x: 0, y: pit.position.y + pit.size.height / 2)

        selection.texture = art.texture(.selection, cell)
        selection.size = CGSize(width: cell, height: cell)
        selection.zPosition = 4.5
        selection.isHidden = true
        selection.removeAllActions()
        selection.run(.repeatForever(.sequence([.scale(to: 1.04, duration: 0.5).eased(), .scale(to: 0.97, duration: 0.5).eased()])))
        board.addChild(selection)

        for find in host.outing.state.buried { bury(find) }
        for spot in host.outing.state.cells.indices {
            cover(spot)
            if let piece = host.outing.piece(at: spot) { add(piece, at: spot).liven() }
        }
        markWanted()
        onLayout?()
    }

    /// The grass grows back, so to speak.
    public func fillIn() { for node in [board, ground] { node.run(.fadeOut(withDuration: 0.6)) } }

    /// A new pit comes up row by row.
    private func comeUp() {
        guard !isCalm else { return }
        for (spot, node) in earth {
            node.setScale(0.6)
            node.alpha = 0
            node.run(.sequence([.wait(forDuration: 0.15 + Double(spot / columns) * 0.07 + Double(spot % columns) * 0.018), .group([.fadeIn(withDuration: 0.08), .pop(1.07)])]))
        }
        for node in shown.values {
            node.setScale(0)
            node.run(.sequence([.wait(forDuration: 0.5), .pop(1.15)]))
        }
    }

    // MARK: Earth and what lies in it

    private func variant(_ spot: Spot) -> Int { (spot * 13 + (host?.outing.state.pit ?? 0) * 7 + 5) % shape.variants }

    private func layers(_ face: DigPicture?) -> Int { if case let .earth(n, _, _, _) = face { n } else { 0 } }

    /// What this cell shows with so many layers on it.
    private func face(_ spot: Spot, _ layers: Int) -> DigPicture? {
        guard layers > 0, let outing = host?.outing else { return nil }
        let isOver = outing.state.buried.contains { $0.cells.contains(spot) }
        return .earth(layers, variant: variant(spot), crumbs: !outing.hasCrumbs(spot) ? 0 : isOver ? 2 : 1, hole: isOver && layers == 1)
    }

    private var earthSize: CGSize { CGSize(width: cell * shape.earth.width, height: cell * shape.earth.height) }

    /// Every picture this pit can still need, so they can be drawn before anybody waits for them.
    public var faceWidth: CGFloat { earthSize.width }
    public var faceSupply: [DigPicture] {
        guard let cells = host?.outing.state.cells else { return [] }
        return cells.enumerated().flatMap { spot, cell in (0..<cell.earth).compactMap { face(spot, $0) } }
    }

    private func cover(_ spot: Spot) {
        guard let now = host.flatMap({ face(spot, $0.outing.state.cells[spot].earth) }) else { return }
        let node = sprite(now, earthSize), p = point(spot)
        node.position = CGPoint(x: p.x, y: p.y + cell * shape.rise)
        // The front of one row covers the back of the next.
        node.zPosition = 2 + CGFloat(spot / columns) * 0.1 + CGFloat(spot % columns) * 0.001
        board.addChild(node)
        earth[spot] = node
        faces[spot] = now
    }

    private func bury(_ find: Outing.Buried) {
        let cells = CGFloat(find.cells.count), across = CGFloat((find.cells.last! % columns) - (find.cells.first! % columns) + 1), down = cells / across
        let long = find.isOnItsSide ? CGSize(width: down, height: across) : CGSize(width: across, height: down)
        let node = sprite(.buried(find.id), CGSize(width: long.width * cell, height: long.height * cell))
        node.position = middle(of: find.cells)
        node.zRotation = find.isOnItsSide ? -.pi / 2 : 0
        node.zPosition = 1
        board.addChild(node)
        finds[find.id] = node
    }

    /// The top layer breaks into lumps and dust. What's below was there all the time.
    private func crumble(_ spot: Spot, after delay: TimeInterval) {
        guard let node = earth[spot], let outing = host?.outing else { return }
        let before = layers(faces[spot]), now = face(spot, outing.state.cells[spot].earth), p = point(spot), width = faceWidth
        let somebody = shape.hasWorm(before, variant(spot)) && !shape.hasWorm(layers(now), variant(spot))
        faces[spot] = now
        if now == nil { earth[spot] = nil }
        node.removeAllActions()
        node.setScale(1)
        node.zRotation = 0
        node.colorBlendFactor = 0
        node.run(.sequence([
            .wait(forDuration: delay), .scaleX(to: 1.05, y: 0.94, duration: 0.05).eased(.easeOut),
            .run { [weak self, weak node] in
                guard let self else { return }
                scatter(at: p, layer: before)
                if somebody { surprise(at: p) }
                if let now { node?.texture = art.texture(.dig(now), width) }
            },
            now == nil ? .sequence([.group([.scale(to: 0.84, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()]) : .sequence([.scale(to: 0.96, duration: 0.05), .scale(to: 1, duration: 0.1).eased()]),
        ]))
    }

    private func scatter(at p: CGPoint, layer: Int) {
        let tone = shape.tones[min(max(layer, 1), shape.tones.count) - 1]
        func fly(_ node: SKSpriteNode, z: CGFloat, _ action: SKAction) {
            liveSparks += 1
            node.zPosition = z
            board.addChild(node)
            node.run(.sequence([action, .removeFromParent()])) { [weak self] in self?.liveSparks -= 1 }
        }
        for _ in 0..<(isCalm || liveSparks > 80 ? 0 : 4) {
            let s = cell * .random(in: 0.13...0.27), node = sprite(.clod(min(2, max(0, layer - 1)) + 3 * .random(in: 0...1)), CGSize(width: s, height: s))
            node.position = CGPoint(x: p.x + cell * .random(in: -0.34...0.34), y: p.y + cell * .random(in: -0.2...0.3))
            let side = cell * .random(in: -0.75...0.75), up = cell * .random(in: 0.25...0.75), life = Double.random(in: 0.4...0.6)
            fly(node, z: 46, .group([
                .sequence([.moveBy(x: side * 0.5, y: up, duration: life * 0.42).eased(.easeOut), .moveBy(x: side * 0.5, y: -up - cell * 0.55, duration: life * 0.58).eased(.easeIn)]),
                .rotate(byAngle: .random(in: -4...4), duration: life), .sequence([.wait(forDuration: life * 0.7), .fadeOut(withDuration: life * 0.3)]),
            ]))
        }
        for _ in 0..<(liveSparks > 95 ? 1 : 3) {
            let s = cell * .random(in: 0.5...0.85), node = sprite(.dust, CGSize(width: s, height: s))
            node.color = tone
            node.colorBlendFactor = 1
            node.alpha = 0.5
            node.setScale(0.4)
            node.position = CGPoint(x: p.x + cell * .random(in: -0.25...0.25), y: p.y + cell * .random(in: -0.25...0.15))
            fly(node, z: 40, .group([.moveBy(x: cell * .random(in: -0.25...0.25), y: cell * .random(in: 0.05...0.3), duration: 0.5).eased(.easeOut), .scale(to: 1.15, duration: 0.5).eased(.easeOut), .fadeOut(withDuration: 0.5)]))
        }
    }

    /// Somebody's roof has gone. They look round, think better of it and leave.
    private func surprise(at p: CGPoint) {
        guard !isCalm else { return }
        let s = cell * 0.82, node = sprite(.worm, CGSize(width: s, height: s))
        node.position = p
        node.zPosition = 47
        node.setScale(0)
        board.addChild(node)
        let way: CGFloat = p.x < size.width / 2 ? -1 : 1
        node.run(.sequence([
            .wait(forDuration: 0.12), .pop(1.2), .wait(forDuration: 0.45), .scaleX(to: -1, duration: 0.09), .wait(forDuration: 0.3), .scaleX(to: 1, duration: 0.09), .wait(forDuration: 0.25),
            .scaleX(to: -way, duration: 0.05),
            .group([.repeat(.sequence([.scaleX(to: -way * 1.16, y: 0.88, duration: 0.09), .scaleX(to: -way * 0.9, y: 1.06, duration: 0.09)]), count: 5), .moveBy(x: way * cell * 2.6, y: 0, duration: 0.9).eased(.easeIn), .sequence([.wait(forDuration: 0.7), .fadeOut(withDuration: 0.2)])]),
            .removeFromParent(),
        ]))
    }

    /// Crumbs and holes follow the finds. Everything else has been drawn already.
    private func refreshEarth(popping: Bool = false) {
        guard let cells = host?.outing.state.cells else { return }
        for (spot, state) in cells.enumerated() {
            let now = face(spot, state.earth)
            guard now != faces[spot] else { continue }
            let grown = layers(now) > layers(faces[spot])
            if let now, let node = earth[spot] {
                faces[spot] = now
                node.texture = art.texture(.dig(now), faceWidth)
            } else {
                earth.removeValue(forKey: spot)?.removeFromParent()
                faces[spot] = nil
                cover(spot)
            }
            if popping, grown, let node = earth[spot] {
                node.setScale(0.8)
                node.run(.scale(to: 1, duration: 0.16).eased(.easeOut))
            }
        }
    }

    // MARK: Lifting a find

    public func middle(of find: ItemID) -> CGPoint? { finds[find]?.position }

    /// Takes a find out of the pit and carries it there, `goal` in view points. `then` comes the moment it has arrived.
    public func lift(_ id: ItemID, to goal: CGRect, after delay: TimeInterval, then: @escaping () -> Void) {
        guard let node = finds.removeValue(forKey: id) else { return then() }
        onArrival = then
        let start = node.position, width = node.size.width, end = CGPoint(x: goal.midX, y: size.height - goal.midY), up = cell * 0.4
        node.run(.sequence([
            .wait(forDuration: delay),
            isCalm ? .wait(forDuration: 0.2) : .repeat(.sequence([.rotate(byAngle: 0.05, duration: 0.05), .rotate(byAngle: -0.1, duration: 0.1), .rotate(byAngle: 0.05, duration: 0.05)]), count: 2),
            .run { [weak self, weak node] in
                guard let self, let node else { return }
                fire(.find)
                node.zPosition = 90
                node.texture = art.texture(.dig(.dirty(id)), width)
                ring(at: start, scale: 2.6, tone: gold, duration: 0.5)
                ring(at: start, scale: 3.6, tone: .white, after: 0.12, duration: 0.5)
                burst(at: start, count: 22, reach: 1.9, tones: [gold, .white, shape.tones[0]])
            },
            .group([.moveBy(x: 0, y: up, duration: 0.24).eased(.easeOut), .scale(to: 1.16, duration: 0.24).eased(.easeOut), .rotate(toAngle: 0, duration: 0.3, shortestUnitArc: true).eased()]),
            .wait(forDuration: 0.3),
            .group([.move(to: end, duration: 0.42).eased(), .scale(to: goal.width / width, duration: 0.42).eased()]),
            .run { [weak self] in self?.arrived() },
            .wait(forDuration: 0.1), .fadeOut(withDuration: 0.12), .removeFromParent(),
        ]))
    }

    private func arrived() {
        let then = onArrival
        onArrival = nil
        then?()
    }

    // MARK: Playing what happened

    /// `run` is how many merges have come in quick succession.
    public func play(_ happenings: [Outing.Happening], run merges: Int = 1) {
        guard let host, area != .zero else { return }
        idleSince = clock
        var landing = 0.0, fallen = 0
        for h in happenings {
            let settled = landing + 0.035 * Double(fallen)
            switch h {
            case let .refused(why, spot): refuse(why, spot)
            case .pitOpened:
                rebuild()
                comeUp()
                return
            case let .spawned(piece, from, to): spawn(piece, from, to)
            case let .merged(piece, from, to, twin):
                merge(piece, from, to, run: merges, twin: twin, after: 0)
                landing = 0.07
            case let .loosened(spot, _, _):
                if fallen == 0 { run(.sequence([.wait(forDuration: landing + 0.03), .run { [weak self] in self?.fire(.earth) }])) }
                crumble(spot, after: settled)
                fallen += 1
            case let .turnedUp(piece, spot):
                let node = add(piece, at: spot), p = point(spot), tones = art.sparkTones(for: piece.item)
                node.setScale(0)
                node.run(.sequence([.wait(forDuration: settled + 0.16), .run { [weak self] in self?.burst(at: p, count: 6, reach: 0.8, tones: tones) }, .pop(1.25)]), withKey: "spawn")
            case let .moved(from, to):
                if let node = shown.removeValue(forKey: from) {
                    shown[to] = node
                    settle(node, to: point(to), 0.1)
                }
                fire(.drop)
            case let .swapped(a, b):
                let first = shown[a], second = shown[b]
                shown[a] = second
                shown[b] = first
                if let first { settle(first, to: point(b), 0.1) }
                if let second { settle(second, to: point(a), 0.2) }
                fire(.swap)
            case let .hopped(from, to):
                guard let node = shown.removeValue(forKey: from) else { break }
                shown[to] = node
                node.zPosition = 45
                node.run(.sequence([.wait(forDuration: settled + 0.2), .arc(from: point(from), to: point(to), lift: cell * 0.8, duration: 0.3), .run { [weak node] in node?.zPosition = 5; node?.squash() }]), withKey: "move")
            case let .wentToTray(_, spot): sendOff(spot, to: host.anchor(.tray), after: settled + 0.2)
            case let .tookFromTray(piece, spot): arrive(piece, spot, from: host.anchor(.tray))
            case let .putBack(_, spot, source):
                swallow(spot, into: source)
                fire(.store)
                shown[source]?.squash()
            case let .given(request, spots): for (i, s) in spots.enumerated() { sendOff(s, to: host.anchor(.asker(request.asker)), after: Double(i) * 0.08) }
            case let .discovered(id):
                guard let spot = host.outing.spots(holding: id).last else { break }
                run(.sequence([.wait(forDuration: settled + 0.3), .run { [weak self] in self?.announce(at: spot) }]))
            case .undone: goBack()
            default: break
            }
        }
        reconcile()
    }

    /// Fixes anything that doesn't match the outing.
    private func reconcile() {
        guard let host else { return }
        for spot in host.outing.state.cells.indices {
            guard let piece = host.outing.piece(at: spot) else {
                if let node = shown.removeValue(forKey: spot), node !== held { node.removeFromParent() }
                continue
            }
            if let node = shown[spot], node.piece.id == piece.id, node.piece.item == piece.item {} else { add(piece, at: spot).liven() }
        }
        refreshEarth()
        markWanted()
        hinted = -1
    }

    @discardableResult
    func add(_ piece: Piece, at spot: Spot) -> PieceNode {
        shown[spot]?.removeFromParent()
        let node = PieceNode(piece, host!.outing.book[piece.item], cell: cell, art: art)
        node.position = point(spot)
        node.zPosition = 5
        shown[spot] = node
        board.addChild(node)
        return node
    }

    private func markWanted() {
        guard let host else { return }
        let wanted = host.outing.wanted
        for node in shown.values { node.mark(wanted.contains(node.piece.item) && node !== held) }
    }

    /// Everything glides back to where it was one step ago, and the earth lies where it lay.
    private func goBack() {
        guard let host else { return }
        fire(.undo)
        var nodes: [Int: PieceNode] = [:]
        for node in shown.values where node !== held { nodes[node.piece.id] = node }
        shown = [:]
        for spot in host.outing.state.cells.indices {
            guard let piece = host.outing.piece(at: spot) else { continue }
            if let node = nodes.removeValue(forKey: piece.id), node.piece.item == piece.item {
                shown[spot] = node
                if node.position != point(spot) { settle(node, to: point(spot), 0.16) }
            } else {
                let node = add(piece, at: spot)
                node.setScale(0.5)
                node.run(.scale(to: 1, duration: 0.16).eased(.easeOut))
            }
        }
        for node in nodes.values { node.run(.sequence([.group([.scale(to: 0.3, duration: 0.14), .fadeOut(withDuration: 0.14)]), .removeFromParent()])) }
        for find in host.outing.state.buried where finds[find.id] == nil { bury(find) }
        refreshEarth(popping: true)
    }

    private func refuse(_ why: Refusal, _ spot: Spot?) {
        fire(.refuse)
        guard let spot, let node = shown[spot] else { return }
        node.position = point(spot)
        node.run(.wiggle)
        if why == .noRoom { puff("No room", at: spot, .warning, cue: nil) }
    }

    // MARK: Touch

    override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { if let p = touches.first?.location(in: board) { press(at: p) } }
    override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { if let p = touches.first?.location(in: board) { drag(to: p) } }
    override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { release() }
    override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { release() }

    /// A finger comes down. Also used by the debug remote to play finger paths.
    public func press(at p: CGPoint) {
        guard drag == nil, let host else { return }
        idleSince = clock
        stopHints()
        guard let spot = spot(at: p) else { return host.touched(p) }
        guard let node = shown[spot] else {
            host.selected = earth[spot] != nil || host.outing.state.buried.contains { $0.cells.contains(spot) } ? spot : nil
            earth[spot]?.run(.sequence([.scaleX(to: 1.04, y: 0.96, duration: 0.06), .scale(to: 1, duration: 0.12).eased()]))
            if host.selected != nil { fire(.hover) }
            return
        }
        Hand.pickUp(node, at: point(spot))
        drag = Drag(spot: spot, node: node, start: p, finger: p)
        fire(.pickUp)
        let twins = Set(shown.keys.filter { host.outing.canMerge(spot, $0) })
        guard !twins.isEmpty else { return }
        for (s, other) in shown where s != spot { other.stand(out: twins.contains(s)) }
    }

    public func drag(to p: CGPoint) {
        guard var d = drag, let host, host.outing.isLoose(d.spot) else { return }
        d.finger = p
        if !d.moved, hypot(p.x - d.start.x, p.y - d.start.y) > Hand.start {
            d.moved = true
            host.selected = nil
            d.node.mark(false)
        }
        if d.moved {
            let match = bestMatch(for: d.spot, at: CGPoint(x: p.x, y: p.y + Hand.lift))
            if match != d.match {
                if let old = d.match { highlight(old, with: d.spot, false) }
                if let match {
                    highlight(match, with: d.spot, true)
                    fire(.hover)
                }
                d.match = match
            }
        }
        drag = d
    }

    private func bestMatch(for from: Spot, at p: CGPoint) -> Spot? {
        guard let outing = host?.outing else { return nil }
        let near = outing.state.cells.indices.filter { outing.canMerge(from, $0) }.map { spot in let c = point(spot); return (spot, hypot(c.x - p.x, c.y - p.y)) }
        return near.filter { $0.1 < cell * Hand.magnet }.min { $0.1 < $1.1 }?.0
    }

    /// The twin grows, and the earth that would come loose already trembles.
    private func highlight(_ spot: Spot, with other: Spot, _ on: Bool) {
        shown[spot]?.body.run(.scale(to: on ? 1.15 : 1, duration: 0.08).eased(.easeOut), withKey: "highlight")
        if on { ring(at: point(spot), scale: 1.15, tone: UIColor(red: 0.91, green: 0.65, blue: 0.23, alpha: 1)) }
        for s in trembling { calm(s) }
        guard on, let outing = host?.outing, let item = outing.item(at: other) else { return }
        for s in outing.earth(reachedFrom: spot, level: item.tier + 1) {
            guard let node = earth[s] else { continue }
            trembling.insert(s)
            node.color = UIColor(red: 1, green: 0.93, blue: 0.72, alpha: 1)
            node.run(.colorize(withColorBlendFactor: 0.32, duration: 0.1), withKey: "glow")
            guard !isCalm else { continue }
            node.run(.repeatForever(.sequence([.rotate(toAngle: 0.025, duration: 0.05), .rotate(toAngle: -0.025, duration: 0.1), .rotate(toAngle: 0, duration: 0.05)])), withKey: "tremble")
        }
    }

    private func calm(_ spot: Spot) {
        trembling.remove(spot)
        guard let node = earth[spot] else { return }
        node.removeAction(forKey: "tremble")
        node.run(.group([.rotate(toAngle: 0, duration: 0.08), .colorize(withColorBlendFactor: 0, duration: 0.12)]), withKey: "glow")
    }

    public func release() {
        guard let d = drag, let host else { return }
        if let match = d.match { highlight(match, with: d.spot, false) }
        drag = nil
        for node in shown.values { node.stand(out: nil) }
        d.node.zRotation = 0
        d.node.zPosition = 5
        guard d.moved else {
            d.node.position = point(d.spot)
            d.node.body.run(.sequence([.scale(to: 1, duration: 0.1), .run { [weak n = d.node] in n?.liven() }]))
            host.selected = d.spot
            if d.node.item.isProducer { host.send(.tap(d.spot)) }
            return
        }
        d.node.body.run(.scale(to: 1, duration: 0.1))
        let target = spot(at: d.node.position)
        if let match = d.match {
            host.send(.merge(from: d.spot, to: match))
        } else if let target, target == host.outing.source(of: d.node.item.chain) {
            host.send(.putBack(d.spot))
        } else if let target, target != d.spot, host.outing.isFree(target) || host.outing.isLoose(target) {
            host.send(.move(from: d.spot, to: target))
        } else if target != nil || !host.dropped(d.spot, at: d.finger) {
            fire(.drop)
        }
        // Nobody took it, so it goes back to where it was.
        guard shown[d.spot] === d.node else { return }
        settle(d.node, to: point(d.spot), 0.2)
        markWanted()
    }

    // MARK: Hints and every frame

    /// Two quick hops towards each other. Each call shows the next pair, the most useful first.
    public func hintAtPair(glowing: Bool = false) {
        guard let pairs = host?.outing.pairs, !pairs.isEmpty else { return wave() }
        hinted = (hinted + 1) % pairs.count
        guard let first = shown[pairs[hinted].from], let second = shown[pairs[hinted].to] else { return }
        hop(first, second, glowing: glowing)
    }

    /// Nothing to merge: the sources wave, because that's where new things come from.
    private func wave() { for (i, node) in shown.values.filter(\.item.isProducer).enumerated() { node.run(.sequence([.wait(forDuration: Double(i) * 0.12), .run { [weak node] in node?.squash() }])) } }

    override public func update(_ now: TimeInterval) {
        let dt = lastFrame == 0 ? 1 / 120 : min(now - lastFrame, 1 / 20)
        lastFrame = now
        clock = now
        if idleSince == 0 { idleSince = now }
        onFrame?(dt)
        guard let host else { return }
        if let d = drag, d.moved { Hand.follow(d.node, finger: d.finger, match: d.match.map(point), dt) }
        // One small sign of life at a time, and none while there's a pair to notice.
        if now > nextHop {
            nextHop = now + .random(in: 4...6)
            if drag == nil, host.outing.pairs.isEmpty, let node = shown.values.filter({ !$0.item.isProducer && !$0.hasActions() && !$0.body.hasActions() }).randomElement() { node.body.run(.fidget) }
        }
        if drag == nil, now - idleSince > 5 {
            idleSince = now + 1
            if !isCalm { hintAtPair() }
        }
        if let spot = host.selected, host.outing.state.cells.indices.contains(spot), drag?.moved != true {
            selection.isHidden = false
            selection.position = point(spot)
        } else {
            selection.isHidden = true
        }
    }
}
#endif
