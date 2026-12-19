import SpriteKit

final class PieceNode: SKNode {
    let body: SKSpriteNode
    let shade: SKSpriteNode

    init(_ piece: Piece, cell: CGFloat) {
        let size = cell * 0.92
        body = SKSpriteNode(texture: Images.texture(piece.sprite, size), size: CGSize(width: size, height: size))
        shade = SKSpriteNode(texture: Images.texture(.shadow, size), size: CGSize(width: size, height: size))
        shade.position.y = -cell * 0.36
        shade.alpha = 0.7
        shade.zPosition = -1
        super.init()
        addChild(shade)
        addChild(body)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
}

final class BoardScene: SKScene {
    private struct Drag {
        let id: Int
        let node: PieceNode
        let from: Int
        let start: CGPoint
        var finger: CGPoint
        var moved = false
        var match: Int?
    }

    private let game: Game
    private let tuning: Tuning
    private let feedback: Feedback

    private let board = SKNode()
    private var pieces: [Int: PieceNode] = [:]
    private var covers: [Int: SKSpriteNode] = [:]
    private var ladybug: SKSpriteNode?
    private var glow: SKSpriteNode?
    private var selection = SKSpriteNode()
    private var drag: Drag?
    private var cell: CGFloat = 50
    private var origin = CGPoint.zero
    private var lastUpdate: TimeInterval = 0
    private var liveSparks = 0

    /// Called when a wish was fulfilled with a top-tier piece.
    var onFurniture: ((Chain) -> Void)?

    init(game: Game, tuning: Tuning, feedback: Feedback) {
        self.game = game
        self.tuning = tuning
        self.feedback = feedback
        super.init(size: CGSize(width: 390, height: 500))
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(board)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func t(_ seconds: Double) -> TimeInterval { seconds / max(0.2, tuning.v.speed) }

    // MARK: Layout

    override func didMove(to view: SKView) { rebuild() }
    override func didChangeSize(_ oldSize: CGSize) { if view != nil, size != oldSize { rebuild() } }

    private func point(_ i: Int) -> CGPoint {
        CGPoint(x: origin.x + (CGFloat(i % Game.cols) + 0.5) * cell, y: origin.y - (CGFloat(i / Game.cols) + 0.5) * cell)
    }

    private func index(at p: CGPoint) -> Int? {
        let c = Int(floor((p.x - origin.x) / cell)), r = Int(floor((origin.y - p.y) / cell))
        return (0..<Game.cols).contains(c) && (0..<game.rows).contains(r) ? r * Game.cols + c : nil
    }

    func rebuild() {
        guard size.width > 10, size.height > 10 else { return }
        drag = nil
        ladybug = nil
        glow = nil
        board.removeAllActions()
        board.removeAllChildren()
        board.position = .zero
        pieces = [:]
        covers = [:]
        liveSparks = 0

        cell = floor(min((size.width - 32) / CGFloat(Game.cols), (size.height - 16) / CGFloat(game.rows)))
        let w = cell * CGFloat(Game.cols), h = cell * CGFloat(game.rows)
        origin = CGPoint(x: (size.width - w) / 2, y: (size.height + h) / 2)

        let backing = CGSize(width: w + 16, height: h + 16)
        let image = UIGraphicsImageRenderer(size: backing).image { r in
            let c = r.cgContext
            let pen = Pen(c: c)
            pen.fill(pen.box(0, 0, backing.width, backing.height, 18), 0xC99A62)
            pen.fill(pen.box(3, 3, backing.width - 6, backing.height - 6, 15), 0xFFF3DC)
            for i in 0..<game.cells.count {
                let x = 8 + CGFloat(i % Game.cols) * cell, y = 8 + CGFloat(i / Game.cols) * cell
                let tone: UInt32 = (i % Game.cols + i / Game.cols).isMultiple(of: 2) ? 0xF5E5C8 : 0xF9ECD4
                pen.fill(pen.box(x + 1.5, y + 1.5, cell - 3, cell - 3, 9), tone)
            }
        }
        let base = SKSpriteNode(texture: SKTexture(image: image), size: backing)
        base.position = CGPoint(x: size.width / 2, y: size.height / 2)
        base.zPosition = -10
        board.addChild(base)

        let frame = UIGraphicsImageRenderer(size: CGSize(width: cell, height: cell)).image { r in
            let pen = Pen(c: r.cgContext)
            pen.stroke(pen.box(2.5, 2.5, cell - 5, cell - 5, 10), 0xD9744F, 2.5)
        }
        selection = SKSpriteNode(texture: SKTexture(image: frame))
        selection.zPosition = 0
        selection.isHidden = true
        board.addChild(selection)

        for i in game.cells.indices {
            if game.covered[i] {
                let cover = SKSpriteNode(texture: Images.texture(.cover(i * 7 % 3), cell), size: CGSize(width: cell, height: cell))
                cover.position = point(i)
                cover.zPosition = 2
                covers[i] = cover
                board.addChild(cover)
            } else if let piece = game.cells[i] {
                add(piece, at: i)
            }
        }
    }

    @discardableResult
    private func add(_ piece: Piece, at i: Int) -> PieceNode {
        let node = PieceNode(piece, cell: cell)
        node.position = point(i)
        node.zPosition = 5
        pieces[piece.id] = node
        board.addChild(node)
        if case .producer = piece.kind { breathe(node) }
        return node
    }

    private func breathe(_ node: PieceNode) {
        node.body.run(.repeatForever(.sequence([
            eased(.scale(to: 1.045, duration: 0.95)), eased(.scale(to: 1, duration: 0.95)),
        ])), withKey: "breathe")
    }

    // MARK: Motion helpers

    private func eased(_ action: SKAction, _ mode: SKActionTimingMode = .easeInEaseOut) -> SKAction {
        action.timingMode = mode
        return action
    }

    private func pop(_ peak: CGFloat) -> SKAction {
        .sequence([
            eased(.scale(to: peak, duration: t(0.09)), .easeOut),
            eased(.scale(to: 0.92, duration: t(0.09))),
            eased(.scale(to: 1.04, duration: t(0.08))),
            eased(.scale(to: 1, duration: t(0.08))),
        ])
    }

    private func settle(_ node: SKNode, to p: CGPoint, duration: Double = 0.16) {
        let go = eased(.move(to: p, duration: t(duration)), .easeOut)
        node.run(go, withKey: "move")
    }

    private func squash(_ node: PieceNode) {
        node.body.removeAction(forKey: "breathe")
        node.body.run(.sequence([
            eased(.scaleX(to: 1.14, y: 0.84, duration: t(0.06)), .easeOut),
            eased(.scaleX(to: 0.95, y: 1.07, duration: t(0.08))),
            eased(.scale(to: 1, duration: t(0.08))),
        ]))
    }

    private func burst(at p: CGPoint, count: Int, reach: CGFloat, colors: [UInt32]) {
        let n = min(Int(Double(count) * tuning.v.particles), 90 - liveSparks)
        guard n > 0 else { return }
        for k in 0..<n {
            let s = cell * .random(in: 0.12...0.3)
            let spark = SKSpriteNode(texture: Images.texture(.spark, 24), size: CGSize(width: s, height: s))
            spark.color = UIColor(cgColor: rgb(colors[k % colors.count]))
            spark.colorBlendFactor = 1
            spark.position = p
            spark.zPosition = 60
            let a = CGFloat.random(in: 0...(2 * .pi)), d = cell * reach * .random(in: 0.55...1.1)
            let life = t(.random(in: 0.4...0.7))
            liveSparks += 1
            board.addChild(spark)
            spark.run(.sequence([
                .group([
                    eased(.moveBy(x: cos(a) * d, y: sin(a) * d - cell * 0.12, duration: life), .easeOut),
                    .rotate(byAngle: .random(in: -2...2), duration: life),
                    .sequence([.wait(forDuration: life * 0.45), .group([.fadeOut(withDuration: life * 0.55), .scale(to: 0.2, duration: life * 0.55)])]),
                ]),
                .removeFromParent(),
            ])) { [weak self] in self?.liveSparks -= 1 }
        }
    }

    private func ring(at p: CGPoint, scale: CGFloat, color: UInt32) {
        let ring = SKSpriteNode(texture: Images.texture(.ring, cell), size: CGSize(width: cell, height: cell))
        ring.color = UIColor(cgColor: rgb(color))
        ring.colorBlendFactor = 1
        ring.position = p
        ring.zPosition = 4
        ring.setScale(0.5)
        board.addChild(ring)
        ring.run(.sequence([
            .group([eased(.scale(to: scale, duration: t(0.34)), .easeOut), .fadeOut(withDuration: t(0.34))]),
            .removeFromParent(),
        ]))
    }

    private func shake(_ amount: CGFloat) {
        guard amount > 0 else { return }
        board.removeAction(forKey: "shake")
        board.position = .zero
        let steps = (0..<5).map { i -> SKAction in
            let k = amount * CGFloat(5 - i) / 5
            return .move(to: CGPoint(x: .random(in: -k...k), y: .random(in: -k...k)), duration: 0.028)
        }
        board.run(.sequence(steps + [.move(to: .zero, duration: 0.03)]), withKey: "shake")
    }

    private func label(_ text: String, at p: CGPoint, size: CGFloat, color: UInt32) {
        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = size
        label.fontColor = UIColor(cgColor: rgb(color))
        label.position = p
        label.zPosition = 70
        label.setScale(0.4)
        board.addChild(label)
        label.run(.sequence([
            eased(.scale(to: 1.15, duration: t(0.1)), .easeOut), .scale(to: 1, duration: t(0.08)),
            .group([.moveBy(x: 0, y: cell * 0.5, duration: t(0.55)), .sequence([.wait(forDuration: t(0.3)), .fadeOut(withDuration: t(0.25))])]),
            .removeFromParent(),
        ]))
    }

    private func wiggle(_ node: SKNode) {
        node.run(.repeat(.sequence([.rotate(toAngle: 0.1, duration: 0.05), .rotate(toAngle: -0.1, duration: 0.1), .rotate(toAngle: 0, duration: 0.05)]), count: 2), withKey: "wiggle")
    }

    private func clearHint() {
        for node in pieces.values where node.action(forKey: "hint") != nil {
            node.removeAction(forKey: "hint")
            node.zRotation = 0
        }
    }

    // MARK: Touch

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard drag == nil, let p = touches.first?.location(in: board) else { return }
        if let bug = ladybug, hypot(bug.position.x - p.x, bug.position.y - p.y) < cell * 0.8 {
            beginLucky(from: bug.position)
            return
        }
        guard let i = index(at: p) else { return }
        if let cover = covers[i] {
            wiggle(cover)
            feedback.fire(.hoverMatch)
            return
        }
        guard let piece = game.piece(at: i), let node = pieces[piece.id] else {
            game.selected = nil
            return
        }
        clearHint()
        node.removeAllActions()
        node.zRotation = 0
        node.setScale(1)
        node.zPosition = 50
        node.position = point(i)
        node.body.removeAllActions()
        node.body.run(eased(.scale(to: 1.16, duration: t(0.08)), .easeOut))
        drag = Drag(id: piece.id, node: node, from: i, start: p, finger: p)
        feedback.fire(.pickUp)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard var d = drag, let touch = touches.first else { return }
        d.finger = touch.location(in: board)
        if !d.moved, hypot(d.finger.x - d.start.x, d.finger.y - d.start.y) > 8 { d.moved = true }
        if d.moved {
            let held = CGPoint(x: d.finger.x, y: d.finger.y + tuning.v.lift)
            let match = bestMatch(for: d.from, at: held)
            if match != d.match {
                if let old = d.match { highlight(old, false) }
                if let match {
                    highlight(match, true)
                    feedback.fire(.hoverMatch)
                }
                d.match = match
            }
        }
        drag = d
    }

    private func bestMatch(for from: Int, at p: CGPoint) -> Int? {
        let reach = cell * tuning.v.magnet
        return game.cells.indices
            .filter { game.canMerge(from, $0) }
            .map { ($0, hypot(point($0).x - p.x, point($0).y - p.y)) }
            .filter { $0.1 < reach }
            .min { $0.1 < $1.1 }?.0
    }

    private func highlight(_ i: Int, _ on: Bool) {
        guard let id = game.cells[i]?.id, let node = pieces[id] else { return }
        node.body.run(eased(.scale(to: on ? 1.15 : 1, duration: t(0.08)), .easeOut), withKey: "highlight")
        if on { ring(at: point(i), scale: 1.15, color: 0xE9A63A) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { release() }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { release() }

    private func release() {
        guard let d = drag else { return }
        drag = nil
        d.node.zRotation = 0

        if !d.moved {
            d.node.zPosition = 5
            d.node.position = point(d.from)
            game.selected = d.from
            if case .producer? = game.piece(at: d.from)?.kind { spawn(from: d.from) } else { d.node.body.run(eased(.scale(to: 1, duration: t(0.1)))) }
            return
        }
        if let match = d.match {
            merge(d, into: match)
            return
        }
        d.node.body.run(eased(.scale(to: 1, duration: t(0.1))))
        let target = index(at: CGPoint(x: d.node.position.x, y: d.node.position.y)) ?? d.from
        if target != d.from, !game.covered[target] {
            let other = game.cells[target].flatMap { pieces[$0.id] }
            game.moveOrSwap(from: d.from, to: target)
            settle(d.node, to: point(target), duration: 0.1)
            if let other { settle(other, to: point(d.from), duration: 0.2) }
            feedback.fire(other == nil ? .drop : .swap)
        } else {
            settle(d.node, to: point(d.from), duration: 0.2)
            feedback.fire(.drop)
        }
        d.node.run(.sequence([.wait(forDuration: t(0.2)), .run { [weak self] in
            d.node.zPosition = 5
            if let self, case .producer? = self.game.index(of: d.id).flatMap({ self.game.piece(at: $0)?.kind }) { self.breathe(d.node) }
        }]))
    }

    #if targetEnvironment(simulator)
    func demoMerge(_ a: Int, _ b: Int) {
        guard let piece = game.piece(at: a), let node = pieces[piece.id] else { return }
        node.zPosition = 50
        merge(Drag(id: piece.id, node: node, from: a, start: .zero, finger: .zero), into: b)
    }
    func demoTap(_ i: Int) { spawn(from: i) }
    func demoLucky() { if let bug = ladybug { beginLucky(from: bug.position) } }
    #endif

    // MARK: Merge

    private func merge(_ d: Drag, into target: Int) {
        guard let old = game.cells[target], let targetNode = pieces[old.id], let result = game.merge(from: d.from, to: target) else {
            settle(d.node, to: point(d.from))
            return
        }
        pieces[d.id] = nil
        pieces[old.id] = nil
        let p = point(target)
        let close = t(0.05)
        d.node.run(eased(.move(to: p, duration: close), .easeIn))
        d.node.body.run(.scale(to: 0.75, duration: close))
        targetNode.body.removeAllActions()
        targetNode.body.run(.scaleX(to: 1.2, y: 0.8, duration: close))

        board.run(.sequence([.wait(forDuration: close), .run { [weak self] in
            guard let self else { return }
            d.node.removeFromParent()
            targetNode.removeFromParent()
            self.land(result, at: target, p)
        }]))
    }

    private func land(_ result: MergeResult, at target: Int, _ p: CGPoint) {
        // A fast player may already have moved or merged this piece.
        guard case let .item(chain, tier) = result.piece.kind else { return }
        let run = tuning.v.escalation ? result.run : 1
        let tones: [Chain: [UInt32]] = [
            .sewing: [0xF6C667, 0xFFF1D6, 0xE07A5F],
            .candle: [0xFFE27A, 0xFFF8DC, 0xF58A3C],
            .book: [0x9CC3A6, 0xFFF1D6, 0x6D9DC5],
        ]
        feedback.fire(.merge(run: run, tier: tier))

        if let i = game.index(of: result.piece.id) {
            let node = add(result.piece, at: i)
            node.body.setScale(0.35)
            node.body.run(pop(1.22 + 0.05 * CGFloat(min(run, 7))))
            node.zPosition = 30
            node.run(.sequence([.wait(forDuration: t(0.35)), .run { [weak node] in node?.zPosition = 5 }]), withKey: "drop")
        }
        ring(at: p, scale: 1.5 + 0.22 * CGFloat(min(run, 7)), color: tones[chain]![0])
        burst(at: p, count: 6 + run * 4, reach: 0.95 + 0.14 * CGFloat(min(run, 7)), colors: tones[chain]!)
        if run >= 2 { label("×\(run)", at: CGPoint(x: p.x, y: p.y + cell * 0.55), size: 15 + CGFloat(min(run, 8)) * 2.5, color: run >= 5 ? 0xD9744F : 0x4E3629) }
        if run >= 4 { shake(CGFloat(min(run, 8)) * 0.8) }

        for (k, i) in result.uncovered.enumerated() {
            board.run(.sequence([.wait(forDuration: t(0.09 + 0.07 * Double(k))), .run { [weak self] in self?.uncover(i) }]))
        }
        if tuning.v.hints, let twin = result.twin, let id = game.cells[twin]?.id, let node = pieces[id] {
            node.run(.sequence([
                .wait(forDuration: 0.18),
                .repeatForever(.sequence([
                    .rotate(toAngle: 0.11, duration: 0.06), .rotate(toAngle: -0.11, duration: 0.12), .rotate(toAngle: 0, duration: 0.06),
                    .wait(forDuration: 0.75),
                ])),
            ]), withKey: "hint")
        }
    }

    private func uncover(_ i: Int) {
        guard let cover = covers.removeValue(forKey: i) else { return }
        feedback.fire(.uncover)
        cover.zPosition = 40
        cover.run(.sequence([
            .group([
                eased(.moveBy(x: .random(in: -14...14), y: cell * 0.8, duration: t(0.32)), .easeOut),
                .rotate(byAngle: .random(in: -0.6...0.6), duration: t(0.32)),
                eased(.scaleX(to: 1.15, y: 0.7, duration: t(0.32))),
                .sequence([.wait(forDuration: t(0.12)), .fadeOut(withDuration: t(0.2))]),
            ]),
            .removeFromParent(),
        ]))
        if let piece = game.cells[i], pieces[piece.id] == nil {
            let node = add(piece, at: i)
            node.body.setScale(0.6)
            node.body.run(pop(1.1))
        }
    }

    // MARK: Producers

    private func spawn(from i: Int) {
        guard let result = game.spawn(from: i), let id = game.cells[i]?.id, let producer = pieces[id] else { return }
        squash(producer)
        producer.run(.sequence([.wait(forDuration: 0.5), .run { [weak self, weak producer] in
            if let self, let producer, self.drag?.node !== producer { self.breathe(producer) }
        }]), withKey: "breatheAgain")
        switch result {
        case .noRoom:
            feedback.fire(.refuse)
            wiggle(producer)
            label("No room", at: CGPoint(x: point(i).x, y: point(i).y + cell * 0.5), size: 15, color: 0xB9573F)
        case .noEnergy:
            feedback.fire(.refuse)
            wiggle(producer)
            label("Out of sunshine", at: CGPoint(x: size.width / 2, y: point(i).y + cell * 0.5), size: 15, color: 0xB9573F)
        case let .spawned(piece, target):
            feedback.fire(.spawn)
            let node = add(piece, at: target)
            let a = point(i), b = point(target)
            node.position = a
            node.zPosition = 45
            node.setScale(0.3)
            let path = CGMutablePath()
            path.move(to: a)
            path.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: max(a.y, b.y) + cell * 0.9))
            node.run(.sequence([
                .group([eased(.follow(path, asOffset: false, orientToPath: false, duration: t(0.2)), .easeIn), eased(.scale(to: 1, duration: t(0.16)), .easeOut)]),
                .run { [weak self, weak node] in
                    guard let self, let node, self.drag?.node !== node else { return }
                    node.zPosition = 5
                    self.squash(node)
                },
            ]), withKey: "spawn")
        }
    }

    // MARK: Wishes

    /// `x` is the centre of the wish card, in scene coordinates.
    func deliver(_ wish: Wish, toX x: CGFloat) {
        guard drag == nil, let i = game.cell(for: wish), let id = game.cells[i]?.id, game.take(for: wish) != nil, let node = pieces.removeValue(forKey: id) else { return }
        node.removeAllActions()
        node.zPosition = 80
        node.shade.isHidden = true
        let end = CGPoint(x: x, y: size.height + cell)
        let path = CGMutablePath()
        path.move(to: node.position)
        path.addQuadCurve(to: end, control: CGPoint(x: node.position.x, y: node.position.y - cell * 1.1))
        node.run(.sequence([
            .group([eased(.follow(path, asOffset: false, orientToPath: false, duration: t(0.42)), .easeIn), .scale(to: 1.25, duration: t(0.2))]),
            .removeFromParent(),
        ])) { [weak self] in
            guard let self else { return }
            self.feedback.fire(.wishDone)
            self.game.complete(wish)
            if wish.isFurniture { self.onFurniture?(wish.chain) }
        }
    }

    func giveAwaySelected() {
        guard let i = game.selected, case .item? = game.piece(at: i)?.kind, let id = game.cells[i]?.id, let node = pieces.removeValue(forKey: id) else { return }
        game.giveAway(i)
        feedback.fire(.drop)
        node.run(.sequence([.group([.scale(to: 0.1, duration: t(0.16)), .fadeOut(withDuration: t(0.16))]), .removeFromParent()]))
    }

    // MARK: Lucky Minute

    private func ladybugArrives() {
        let open = game.cells.indices.filter { !game.covered[$0] }
        let spot = point(open.randomElement() ?? 31)
        let end = CGPoint(x: spot.x + cell * 0.3, y: spot.y + cell * 0.3)
        let s = cell * 0.62
        let bug = SKSpriteNode(texture: Images.texture(.ladybug, s), size: CGSize(width: s, height: s))
        bug.position = CGPoint(x: -cell, y: size.height * 0.8)
        bug.zPosition = 90
        ladybug = bug
        board.addChild(bug)
        let path = CGMutablePath()
        path.move(to: bug.position)
        path.addCurve(to: end, control1: CGPoint(x: size.width * 0.9, y: size.height), control2: CGPoint(x: size.width, y: end.y - cell * 2))
        bug.run(.sequence([
            eased(.follow(path, asOffset: false, orientToPath: false, duration: 1.5), .easeOut),
            .run { [weak self] in self?.feedback.fire(.ladybugLands) },
            .repeatForever(.sequence([
                eased(.scale(to: 1.18, duration: 0.28)), eased(.scale(to: 1, duration: 0.28)),
                .rotate(byAngle: 0.25, duration: 0.12), .rotate(byAngle: -0.25, duration: 0.12), .wait(forDuration: 0.6),
            ])),
        ]))
    }

    private func beginLucky(from p: CGPoint) {
        ladybug?.removeFromParent()
        ladybug = nil
        game.startLucky()
        feedback.fire(.luckyStart)
        burst(at: p, count: 40, reach: 3, colors: [0xF46B4E, 0xFFE27A, 0xFFFFFF])
        ring(at: p, scale: 7, color: 0xF6C667)
        shake(4)
        for case let .producer(chain) in game.cells.compactMap({ $0?.kind }) {
            if let id = game.cells.first(where: { $0?.kind == .producer(chain) })??.id, let node = pieces[id] { wiggle(node) }
        }
    }

    private func updateGlow() {
        if game.isLucky, glow == nil {
            let s = CGSize(width: cell * CGFloat(Game.cols) + 16, height: cell * CGFloat(game.rows) + 16)
            let image = UIGraphicsImageRenderer(size: s).image { r in
                let pen = Pen(c: r.cgContext)
                for k in 0..<7 {
                    let inset = CGFloat(k) * 3 + 1.5
                    pen.stroke(pen.box(inset, inset, s.width - inset * 2, s.height - inset * 2, 17), 0xFFC23C, 3.2, 1 - CGFloat(k) * 0.14)
                }
            }
            let node = SKSpriteNode(texture: SKTexture(image: image), size: s)
            node.position = CGPoint(x: size.width / 2, y: size.height / 2)
            node.zPosition = 48
            node.run(.repeatForever(.sequence([eased(.fadeAlpha(to: 0.5, duration: 0.5)), eased(.fadeAlpha(to: 1, duration: 0.5))])))
            board.addChild(node)
            glow = node
        } else if !game.isLucky, let node = glow {
            glow = nil
            node.removeAllActions()
            node.run(.sequence([.fadeOut(withDuration: 0.4), .removeFromParent()]))
        }
    }

    // MARK: Frame

    override func update(_ now: TimeInterval) {
        let dt = lastUpdate == 0 ? 1 / 120 : min(now - lastUpdate, 1 / 20)
        lastUpdate = now

        if let d = drag, d.moved {
            let goal = d.match.map { m in
                CGPoint(x: d.finger.x * 0.55 + point(m).x * 0.45, y: (d.finger.y + tuning.v.lift) * 0.55 + point(m).y * 0.45)
            } ?? CGPoint(x: d.finger.x, y: d.finger.y + tuning.v.lift)
            let k = 1 - exp(-dt * 42)
            let dx = (goal.x - d.node.position.x) * k
            d.node.position = CGPoint(x: d.node.position.x + dx, y: d.node.position.y + (goal.y - d.node.position.y) * k)
            let tilt = max(-0.22, min(0.22, -dx * 0.03))
            d.node.zRotation += (tilt - d.node.zRotation) * (1 - exp(-dt * 16))
        }
        if game.ladybugWaiting, ladybug == nil, drag == nil { ladybugArrives() }
        updateGlow()

        if let i = game.selected, game.piece(at: i) != nil, drag?.moved != true {
            selection.isHidden = false
            selection.position = point(i)
        } else {
            selection.isHidden = true
        }
    }
}
