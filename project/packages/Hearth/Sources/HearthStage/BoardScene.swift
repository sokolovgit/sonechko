#if os(iOS)
import HearthCore
import SpriteKit

/// The merge board. It sends actions to the host and animates whatever the engine says happened.
/// It fills the screen, so pieces can fly to and from the controls around the board.
public final class BoardScene: SKScene {
    struct Drag {
        let spot: Spot
        let node: PieceNode
        let start: CGPoint
        var finger: CGPoint
        var moved = false
        var match: Spot?
    }

    public weak var host: BoardHost?
    let art: BoardArt
    let board = SKNode()
    let tray = SKNode()
    var shown: [Spot: PieceNode] = [:]
    var covers: [Spot: BoxNode] = [:]
    var bug: SKSpriteNode?
    var glow: SKSpriteNode?
    var lamps: [Spot: SKSpriteNode] = [:]
    var cat: BoardCatNode?
    private let selection = SKSpriteNode()
    var drag: Drag?
    private(set) var cell: CGFloat = 50
    private(set) var area = CGRect.zero
    private(set) var origin = CGPoint.zero
    private var lastFrame: TimeInterval = 0
    private var lastSecond = 0
    var idleSince: TimeInterval = 0
    private(set) var clock: TimeInterval = 0
    private var nextHop: TimeInterval = 0
    /// Which pair was shown last, so the next hint shows another one.
    var hinted = -1
    private var hasPairs = false
    var liveSparks = 0
    /// Warmth that's still on its way to these cells.
    var warming: Set<Spot> = []
    /// Producers whose piece is still flying in, and how long until it gets there.
    var feeding: [Spot: TimeInterval] = [:]
    /// When a full board or a closed parcel last answered, so quick taps don't repeat it.
    var answered: [Refusal: TimeInterval] = [:]

    private var aimedAt: Spot?

    /// How far above the finger a held piece floats.
    private let lift: CGFloat = 26
    private let magnet: CGFloat = 0.78

    var columns: Int { host?.engine.book.balance.columns ?? 7 }
    var rows: Int { host?.engine.book.balance.rows ?? 9 }

    public init(art: BoardArt) {
        self.art = art
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(tray)
        addChild(board)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Layout

    /// `rect` is where the tray goes, in view points with the origin at the top left.
    public func layout(in rect: CGRect) {
        guard rect != area, rect.width > 10 else { return }
        area = rect
        rebuild()
    }

    override public func didChangeSize(_ oldSize: CGSize) { if size != oldSize, area != .zero { rebuild() } }

    public static func trayInset(_ cell: CGFloat) -> CGFloat { cell * 0.16 }

    public func point(_ spot: Spot) -> CGPoint {
        CGPoint(x: origin.x + (CGFloat(spot % columns) + 0.5) * cell, y: origin.y - (CGFloat(spot / columns) + 0.5) * cell)
    }

    func spot(at p: CGPoint) -> Spot? {
        let c = Int(floor((p.x - origin.x) / cell)), r = Int(floor((origin.y - p.y) / cell))
        return (0..<columns).contains(c) && (0..<rows).contains(r) ? r * columns + c : nil
    }

    /// Throws everything away and shows the engine's state as it is.
    public func rebuild() {
        guard let host, area != .zero, size.width > 10 else { return }
        drag = nil
        bug = nil
        glow = nil
        cat = nil
        lamps = [:]
        aimedAt = nil
        warming = []
        feeding = [:]
        board.removeAllActions()
        board.removeAllChildren()
        tray.removeAllChildren()
        board.position = .zero
        shown = [:]
        covers = [:]
        liveSparks = 0

        cell = min(area.width / (CGFloat(columns) + 0.32), area.height / (CGFloat(rows) + 0.32))
        let w = cell * CGFloat(columns), h = cell * CGFloat(rows)
        origin = CGPoint(x: area.midX - w / 2, y: size.height - area.midY + h / 2)
        let inset = Self.trayInset(cell) * 2
        let base = SKSpriteNode(texture: art.texture(.tray(columns: columns, rows: rows), w + inset), size: CGSize(width: w + inset, height: h + inset))
        base.position = CGPoint(x: area.midX, y: size.height - area.midY)
        base.zPosition = -20
        tray.addChild(base)

        selection.texture = art.texture(.selection, cell)
        selection.size = CGSize(width: cell, height: cell)
        selection.zPosition = 1
        selection.isHidden = true
        selection.removeAllActions()
        selection.run(.repeatForever(.sequence([.scale(to: 1.04, duration: 0.5).eased(), .scale(to: 0.97, duration: 0.5).eased()])))
        board.addChild(selection)

        for (spot, state) in host.engine.state.cells.enumerated() {
            guard state.shows else { addCover(spot); continue }
            guard let piece = state.piece else { continue }
            let node = add(piece, at: spot)
            if state.cover == .wrapped { node.wrap() } else { node.liven() }
        }
        refreshAll()
        if host.engine.state.ladybugWaiting { ladybugArrives() }
        resumeCat()
        markWanted()
    }

    func addCover(_ spot: Spot) {
        guard let host else { return }
        let variant = (spot * 13 + spot / columns * 7) % 20
        let picture: BoardPicture = host.engine.state.cells[spot].cover == .shut ? .shut(variant, chapter: host.engine.chapterOpening(spot)) : .cover(variant)
        covers[spot]?.removeFromParent()
        let cover = BoxNode(picture, cell: cell, art: art)
        cover.position = point(spot)
        cover.zPosition = 3 + CGFloat(spot) * 0.01
        covers[spot] = cover
        board.addChild(cover)
    }

    @discardableResult
    func add(_ piece: Piece, at spot: Spot) -> PieceNode {
        shown[spot]?.removeFromParent()
        let node = PieceNode(piece, host!.engine.book[piece.item], cell: cell, art: art)
        node.refresh(piece, look(at: spot, piece))
        node.position = point(spot)
        node.zPosition = 5
        shown[spot] = node
        board.addChild(node)
        return node
    }

    private func look(at spot: Spot, _ piece: Piece) -> PieceNode.Look {
        guard let host else { return .init() }
        let engine = host.engine, isFree = engine.state.freeTaps > 0 || piece.free > 0
        return PieceNode.Look(ring: engine.ring(at: spot), price: isFree ? 0 : engine.state.isDouble ? 2 : 1)
    }

    private func refreshAll() {
        guard let host else { return }
        for (spot, cell) in host.engine.state.cells.enumerated() {
            if let piece = cell.piece, let node = shown[spot], cell.cover == .open { node.refresh(piece, look(at: spot, piece), delay: max(warming.contains(spot) ? 0.2 : 0, feeding[spot] ?? 0)) }
            if cell.cover == .covered { covers[spot]?.show(cell.warmth, of: host.engine.ring(at: spot), after: warming.contains(spot) ? 0.2 : 0) }
        }
        updateLight()
    }

    /// Fixes anything on screen that doesn't match the engine. Cheap, so it runs after every action.
    func reconcile() {
        guard let host else { return }
        for (spot, state) in host.engine.state.cells.enumerated() {
            guard state.shows else {
                shown.removeValue(forKey: spot)?.removeFromParent()
                if covers[spot] == nil || covers[spot]!.isShut != (state.cover == .shut) { addCover(spot) }
                continue
            }
            if let cover = covers.removeValue(forKey: spot) { cover.removeFromParent() }
            guard let piece = state.piece else {
                if let node = shown.removeValue(forKey: spot), node !== drag?.node { node.removeFromParent() }
                continue
            }
            if let node = shown[spot], node.piece.id == piece.id, node.piece.item == piece.item {} else { add(piece, at: spot).liven() }
            if state.cover == .wrapped { shown[spot]?.wrap() }
        }
        refreshAll()
        warming = []
        feeding = [:]
        markWanted()
        hinted = -1
    }

    func markWanted() {
        guard let host else { return }
        let wanted = host.engine.wanted
        for (spot, node) in shown { node.mark(wanted.contains(node.piece.item) && host.engine.state.cells[spot].cover == .open && node !== drag?.node) }
    }

    // MARK: Touch

    override public func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { if let p = touches.first?.location(in: board) { press(at: p) } }
    override public func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { if let p = touches.first?.location(in: board) { drag(to: p) } }

    /// A finger comes down. Also used by the debug remote to play finger paths.
    public func press(at p: CGPoint) {
        guard drag == nil, let host else { return }
        calmHints()
        if let bug, hypot(bug.position.x - p.x, bug.position.y - p.y) < cell * 0.85 { return host.send(.catchLadybug) }
        guard let spot = spot(at: p) else { return }
        if let booster = host.aiming {
            host.aiming = nil
            if host.engine.canUse(booster, on: spot) { return host.send(.useBooster(booster, on: spot)) }
        }
        if let cover = covers[spot] {
            cover.run(.wiggle)
            host.selected = spot
            return host.fire(.hover)
        }
        guard let node = shown[spot] else {
            host.selected = nil
            return
        }
        guard host.engine.state.cells[spot].cover == .open, node.piece.id != host.engine.state.nap?.on else {
            if node.isWrapped { node.run(.wiggle) } else { cat?.stir() }
            host.selected = spot
            return host.fire(node.isWrapped ? .hover : .nap)
        }
        node.removeAllActions()
        node.zRotation = 0
        node.setScale(1)
        node.alpha = 1
        node.zPosition = 50
        node.position = point(spot)
        node.calm()
        node.body.run(.scale(to: 1.16, duration: 0.08).eased(.easeOut))
        drag = Drag(spot: spot, node: node, start: p, finger: p)
        host.fire(.pickUp)
        showTwins(of: spot)
    }

    /// Twins light up the moment something is touched. With nothing to show, nothing changes.
    private func showTwins(of spot: Spot) {
        guard let host else { return }
        let engine = host.engine, twins = Set(shown.keys.filter { engine.canMerge(spot, $0) || engine.canUse(spot, on: $0) })
        guard !twins.isEmpty else { return }
        for (s, node) in shown where s != spot { node.stand(out: twins.contains(s)) }
    }

    public func drag(to p: CGPoint) {
        guard var d = drag, let host else { return }
        d.finger = p
        if !d.moved, hypot(d.finger.x - d.start.x, d.finger.y - d.start.y) > 8 {
            d.moved = true
            host.selected = nil
            d.node.mark(false)
        }
        if d.moved {
            let match = bestMatch(for: d.spot, at: CGPoint(x: d.finger.x, y: d.finger.y + lift))
            if match != d.match {
                if let old = d.match { highlight(old, false) }
                if let match {
                    highlight(match, true)
                    host.fire(.hover)
                }
                d.match = match
            }
        }
        drag = d
    }

    private func bestMatch(for from: Spot, at p: CGPoint) -> Spot? {
        guard let host else { return nil }
        let engine = host.engine, now = host.now
        var best: (Spot, CGFloat)?
        for spot in engine.state.cells.indices {
            let c = point(spot), d = hypot(c.x - p.x, c.y - p.y)
            guard d < cell * magnet, d < best?.1 ?? .infinity else { continue }
            let merges = engine.canMerge(from, spot)
            // Merging wins over feeding when both are close.
            guard merges || (d < cell * magnet * 0.8 && engine.canUse(from, on: spot)) else { continue }
            best = (spot, d)
        }
        return best?.0
    }

    private func highlight(_ spot: Spot, _ on: Bool) {
        if let node = shown[spot] { node.body.run(.scale(to: on ? 1.15 : node.isWrapped ? 0.8 : 1, duration: 0.08).eased(.easeOut), withKey: "highlight") }
        if on { ring(at: point(spot), scale: 1.15, tone: UIColor(red: 0.91, green: 0.65, blue: 0.23, alpha: 1)) }
        guard let host, let d = drag, host.engine.canMerge(d.spot, spot) else { return }
        for n in host.engine.neighbours(spot) {
            shown[n]?.expectWarmth(on)
            covers[n]?.expectWarmth(on)
        }
    }

    override public func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { release() }
    override public func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { release() }

    public func release() {
        guard let d = drag, let host else { return }
        if let match = d.match { highlight(match, false) }
        drag = nil
        for node in shown.values { node.stand(out: nil) }
        d.node.zRotation = 0
        d.node.zPosition = 5
        guard d.moved else {
            d.node.position = point(d.spot)
            d.node.body.run(.sequence([.scale(to: 1, duration: 0.1), .run { [weak n = d.node] in n?.liven() }]))
            let again = host.selected == d.spot
            host.selected = d.spot
            if d.node.piece.isBubble {
                if again { host.send(.popBubble(d.spot)) }
            } else if host.engine.reactsToTap(d.spot), again || !host.engine.isTrain(d.node.item) {
                // A train is used up, so it waits for a second tap.
                host.send(.tap(d.spot))
            }
            return
        }
        if let match = d.match { return host.send(host.engine.canMerge(d.spot, match) ? .merge(from: d.spot, to: match) : .use(from: d.spot, on: match)) }
        d.node.body.run(.sequence([.scale(to: 1, duration: 0.1), .run { [weak n = d.node] in n?.liven() }]))
        let target = spot(at: d.node.position)
        if target == nil, host.dropped(d.spot, at: d.finger) { return }
        if let target, target != d.spot, host.engine.state.cells[target].cover == .open, shown[target].map({ $0.piece.id != host.engine.state.nap?.on }) ?? true {
            host.send(.move(from: d.spot, to: target))
        } else {
            settle(d.node, to: point(d.spot), 0.2)
            host.fire(.drop)
            markWanted()
        }
    }

    func settle(_ node: PieceNode, to p: CGPoint, _ duration: TimeInterval) {
        node.zPosition = 20
        node.run(.sequence([.move(to: p, duration: duration).eased(.easeOut), .run { [weak node] in node?.zPosition = 5 }]), withKey: "move")
    }

    // MARK: Boosters from the belt

    public func showTargets() {
        guard let host else { return }
        if let old = aimedAt { highlight(old, false) }
        aimedAt = nil
        for (spot, node) in shown { node.stand(out: host.aiming.map { host.engine.canUse($0, on: spot) }) }
    }

    /// Follows a booster that's dragged over the board, in view points with the origin at the top left. Says what it would land on.
    public func aim(at p: CGPoint) -> Spot? {
        guard let host, let aiming = host.aiming else { return nil }
        let q = CGPoint(x: p.x, y: size.height - p.y + lift), found = spot(at: q).flatMap { host.engine.canUse(aiming, on: $0) ? $0 : nil }
        if found != aimedAt {
            if let aimedAt { highlight(aimedAt, false) }
            if let found {
                highlight(found, true)
                host.fire(.hover)
            }
            aimedAt = found
        }
        return found
    }

    // MARK: Frame

    override public func update(_ now: TimeInterval) {
        let dt = lastFrame == 0 ? 1 / 120 : min(now - lastFrame, 1 / 20)
        lastFrame = now
        clock = now
        if idleSince == 0 { idleSince = now }
        guard let host else { return }

        if let d = drag, d.moved {
            let held = CGPoint(x: d.finger.x, y: d.finger.y + lift)
            let goal = d.match.map { m in CGPoint(x: held.x * 0.55 + point(m).x * 0.45, y: held.y * 0.55 + point(m).y * 0.45) } ?? held
            let k = 1 - exp(-dt * 42), dx = (goal.x - d.node.position.x) * k
            d.node.position = CGPoint(x: d.node.position.x + dx, y: d.node.position.y + (goal.y - d.node.position.y) * k)
            let tilt = max(-0.22, min(0.22, -dx * 0.03))
            d.node.zRotation += (tilt - d.node.zRotation) * (1 - exp(-dt * 16))
        }
        if Int(now) != lastSecond {
            lastSecond = Int(now)
            updateLight()
            updateGlow()
        }
        // One small sign of life at a time, and none while there's a pair to notice.
        if now > nextHop {
            nextHop = now + .random(in: 4...6)
            hasPairs = !host.engine.pairs.isEmpty
            if !hasPairs, drag == nil, let node = shown.values.filter({ !$0.item.isProducer && !$0.isWrapped && !$0.hasActions() && !$0.body.hasActions() }).randomElement() { node.body.run(.fidget) }
        }
        if drag == nil, now - idleSince > 4 {
            idleSince = now + 1
            if !UIAccessibility.isReduceMotionEnabled, host.engine.state.pawsLeft == 0, !host.engine.pairs.isEmpty { hintAtPair() }
        }
        if let spot = host.selected, host.engine.state.cells.indices.contains(spot), host.engine.state.cells[spot].piece != nil || covers[spot] != nil, drag?.moved != true {
            selection.isHidden = false
            selection.position = point(spot)
        } else {
            selection.isHidden = true
        }
    }
}

/// A moving box. It opens when something is merged beside it, or when it's warm enough.
final class BoxNode: SKNode {
    private let box: SKSpriteNode
    private var ring: WarmRing?
    private let cell: CGFloat, art: BoardArt
    let isShut: Bool

    init(_ picture: BoardPicture, cell: CGFloat, art: BoardArt) {
        self.cell = cell
        self.art = art
        isShut = if case .shut = picture { true } else { false }
        box = SKSpriteNode(texture: art.texture(picture, cell), size: CGSize(width: cell, height: cell))
        super.init()
        addChild(box)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ warmth: Int, of needed: Int?, after delay: TimeInterval) {
        guard let needed, warmth > 0 else { return }
        if ring == nil {
            let r = WarmRing(cell: cell, art: art)
            r.zPosition = 0.1
            addChild(r)
            ring = r
        }
        ring?.show(warmth, of: needed, after: delay)
    }

    func expectWarmth(_ on: Bool) {
        guard !isShut else { return }
        box.run(.scale(to: on ? 1.05 : 1, duration: 0.1), withKey: "expect")
        ring?.expect(on)
    }
}
#endif
