import HearthCore
import HearthFigure
import HearthOuting
import HearthPuppet
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SpriteKit

/// The two who came along and the caretaker, at the edge of the pit. They follow her hand with their eyes, and they're easily pleased.
final class Company {
    private final class Member {
        let who: PersonID, node: SKNode, shadow: SKSpriteNode
        let person: PersonLife?, cat: CatLife?, baby: BabySprite?
        /// On the bank, in points.
        var home = CGPoint.zero
        /// Seconds until they've had enough of what they're doing, and until they get an idea of their own.
        var busy: TimeInterval = 0, whim = Double.random(in: 5...12)

        init(_ who: PersonID, _ family: Family, scale: CGFloat) {
            self.who = who
            let look = family[who].look, isBaby = who != .cat && look.build == .baby
            person = who == .cat || isBaby ? nil : PersonLife(look, seed: Int(who.rawValue.unicodeScalars.first!.value))
            cat = who == .cat ? CatLife(family.cat.look, seed: 5) : nil
            baby = isBaby ? BabySprite(look) : nil
            let puppet: Puppet? = person ?? cat
            node = puppet.map { FigureNode($0, unit: (who == .cat ? 0.62 : who == .caretaker ? 0.7 : 0.8) * scale) } ?? baby!
            baby?.setScale(scale)
            let w: CGFloat = (who == .cat ? 66 : isBaby ? 58 : 62) * scale
            shadow = SKSpriteNode(texture: ArtStore.shared.texture(.ornament(.shadow), w), size: CGSize(width: w, height: w * 0.36))
        }

        var figure: FigureNode? { node as? FigureNode }

        /// Where a point of the bank is on their floor.
        func floor(_ p: CGPoint) -> V2 { figure!.floor(p) }

        func rest() {
            person?.begin(.idle)
            cat?.begin(.sit)
            baby?.show(.sit)
        }

        func look(at p: CGPoint?) {
            guard let figure else { return }
            let seen = p.map { figure.floor($0) - (person?.place ?? cat!.place) }
            person?.interest = seen.map { .point(V3($0.x, 12, $0.y)) } ?? .nothing
            cat?.interest = seen.map { .point(V3($0.x, 4, $0.y)) } ?? .nothing
        }
    }

    private let bank: SKNode
    private var members: [Member] = []
    private var width: CGFloat = 0, scale: CGFloat = 1
    private var target: CGPoint?, attention: TimeInterval = 0
    /// Whoever wants something waits in their own place.
    var asking: Set<PersonID> = [] {
        didSet {
            for m in members where asking.contains(m.who) && !oldValue.contains(m.who) { if let cat = m.cat, abs(m.node.position.x - m.home.x) > 8 { cat.go(to: m.floor(m.home), run: true, heading: m.home.x < width / 2 ? 24 : -24) } }
        }
    }

    init(on bank: SKNode) { self.bank = bank }

    // MARK: Being there

    /// Puts everybody in their place. On arriving they come walking from both sides.
    func gather(_ guests: [PersonID], _ family: Family, walking: Bool) {
        guard let scene = bank.scene, members.isEmpty || scene.size.width != width else { return }
        width = scene.size.width
        bank.removeAllChildren()
        scale = WallScreen.isSmall(scene.size.height) ? 0.8 : 1
        members = ([.caretaker] + guests).map { Member($0, family, scale: scale) }
        for m in members {
            let asker: Request.Asker = m.who == .caretaker ? .host : .guest(guests.firstIndex(of: m.who) ?? 0), x = width * Afternoon.place(asker), isHost = asker == .host
            m.home = CGPoint(x: x, y: isHost ? 24 : 9)
            let side: CGFloat = x < width / 2 ? -70 : width + 70, from = walking && !isHost ? CGPoint(x: side, y: 14) : m.home, turn: Float = x < width / 2 ? 12 : isHost ? 0 : -12
            m.shadow.zPosition = isHost ? 0 : 2
            m.node.zPosition = isHost ? 1 : 3
            bank.addChild(m.shadow)
            bank.addChild(m.node)
            if let person = m.person {
                person.settle(at: m.floor(from), heading: from == m.home ? turn : side < 0 ? 90 : -90, isHost ? .sweep : .idle)
                if from != m.home { person.go(to: m.floor(m.home), heading: turn, then: .wave) }
            } else if let cat = m.cat {
                cat.settle(at: m.floor(from), heading: from == m.home ? turn * 2 : side < 0 ? 90 : -90)
                if from != m.home { cat.go(to: m.floor(m.home), heading: turn * 2) }
            } else {
                m.node.position = m.home
                m.baby?.show(.sit)
            }
            m.busy = walking ? 5 : isHost ? 4 : 0
            m.figure?.wakeUp()
        }
    }

    /// One frame. `hand` is where she's dragging something, in scene points.
    func live(_ dt: TimeInterval, watching hand: CGPoint?) {
        if let hand { watch(hand, for: 1.2) }
        attention -= dt
        if attention < 0, target != nil {
            target = nil
            for m in members { m.look(at: nil) }
        }
        for m in members {
            m.shadow.position = CGPoint(x: m.node.position.x, y: m.node.position.y - 1)
            if m.busy > 0 {
                m.busy -= dt
                if m.busy <= 0 { m.rest() }
            } else {
                m.whim -= dt
                if m.whim < 0 { haveAnIdea(m) }
            }
        }
    }

    /// Something small to do while nothing happens.
    private func haveAnIdea(_ m: Member) {
        m.whim = .random(in: 7...16)
        if let cat = m.cat {
            let acts: [CatAct] = [.wash, .stretch, .loaf, .bat], act = acts.randomElement()!
            if Bool.random(), !asking.contains(.cat) {
                // It owns the whole edge.
                cat.go(to: m.floor(CGPoint(x: .random(in: width * 0.12...width * 0.88), y: m.home.y)), heading: .random(in: -25...25))
                m.busy = 0
            } else {
                cat.begin(act)
                m.busy = .random(in: 3...6)
            }
        } else if let person = m.person {
            if m.who == .caretaker {
                person.begin(.sweep)
                m.busy = .random(in: 4...8)
            } else {
                let x = min(width - 34, max(34, m.home.x + .random(in: -12...12)))
                person.go(to: m.floor(CGPoint(x: x, y: m.home.y)), heading: x < width / 2 ? 12 : -12)
            }
        } else {
            m.baby?.show([.idle, .wave].randomElement()!)
            m.busy = 3
        }
    }

    // MARK: Taking part

    func watch(_ p: CGPoint?, for seconds: TimeInterval = 2.4) {
        guard let p, let scene = bank.scene else { return }
        target = bank.convert(p, from: scene)
        attention = seconds
        for m in members { m.look(at: target) }
    }

    /// Somebody is happy, or everybody is.
    func cheer(_ who: PersonID?, for seconds: TimeInterval = 1.5) {
        for m in members where who == nil ? m.who != .caretaker || seconds > 1.5 : m.who == who {
            m.person?.begin(.cheer)
            if let cat = m.cat { cat.jump(to: cat.place, height: 0) }
            m.baby?.show(.cheer)
            m.busy = seconds
        }
    }

    /// A tap on somebody.
    func greet(_ who: PersonID) {
        guard let m = members.first(where: { $0.who == who }) else { return }
        m.person?.interest = .us
        m.person?.begin(.wave)
        m.cat?.interest = .us
        m.cat?.blinkSlowly()
        m.baby?.show(.wave)
        m.busy = 2.2
    }

    /// For the picture everybody comes together in the middle and stands still, more or less.
    func pose() {
        guard width > 0 else { return }
        attention = 0
        for (i, m) in members.enumerated() {
            let x = width * [0.5, 0.27, 0.73][min(i, 2)]
            m.home = CGPoint(x: x, y: m.home.y)
            m.person?.go(to: m.floor(m.home), heading: 0, then: i == 0 ? .idle : .wave)
            m.person?.interest = .us
            m.cat?.go(to: m.floor(m.home), heading: 0)
            m.cat?.interest = .us
            if m.baby != nil { m.node.run(.moveTo(x: x, duration: 0.8).eased()) }
            (m.busy, m.whim) = (0, .infinity)
        }
    }

    // MARK: Where they are

    var report: [String] { members.map { "\($0.who) \(Int($0.node.position.x)) \(Int($0.node.position.y)) in \(bank.position) \($0.figure?.quads ?? -1)" } }

    private func frame(_ m: Member) -> CGRect {
        let h: CGFloat = m.who == .cat ? 62 : m.baby != nil ? 66 : m.person.map { 126 * 0.8 * CGFloat($0.size) } ?? 100
        return CGRect(x: m.node.position.x - 34 * scale, y: m.node.position.y - 4, width: 68 * scale, height: h * scale)
    }

    func who(at p: CGPoint, in scene: SKScene) -> PersonID? {
        let q = bank.convert(p, from: scene)
        return members.filter { frame($0).insetBy(dx: -6, dy: -6).contains(q) }.max { $0.node.zPosition < $1.node.zPosition }?.who
    }

    /// A point over somebody's head, in scene points.
    func head(of who: PersonID, in scene: SKScene) -> CGPoint? {
        guard let m = members.first(where: { $0.who == who }) else { return nil }
        let f = frame(m)
        return bank.convert(CGPoint(x: f.midX, y: f.maxY - 18), to: scene)
    }
}

/// Babies don't have a living figure yet, so this one is drawn frame by frame, as at home.
private final class BabySprite: SKSpriteNode {
    private let look: PersonLook, side: CGFloat = 122
    private var act: PersonAct?

    init(_ look: PersonLook) {
        self.look = look
        super.init(texture: ArtStore.shared.texture(.person(look, .sit, 0), side), color: .clear, size: CGSize(width: side, height: side * 190 / 150))
        anchorPoint = CGPoint(x: 0.5, y: 10 / 190)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func show(_ act: PersonAct) {
        guard act != self.act else { return }
        self.act = act
        Task {
            let frames = await ArtStore.shared.frames((0..<act.frames).map { .person(look, act, $0) }, side)
            guard act == self.act, !frames.isEmpty else { return }
            run(.repeatForever(.animate(with: frames, timePerFrame: 1 / 9)), withKey: "act")
        }
    }
}
