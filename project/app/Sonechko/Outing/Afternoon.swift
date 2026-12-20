import HearthCore
import HearthOuting
import HearthStage
import Observation
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// An afternoon at the old wall. It owns the outing, keeps it in the save after every step and knows what comes next.
@Observable
final class Afternoon: DigHost {
    /// What she sees. It follows from the outing, so nothing is lost when the app closes in the middle.
    enum Step: Equatable {
        case choose, dig, find(ItemID), goodbye
        /// Everybody says something: on arriving, and after each pit.
        case talk(Int)
    }

    @ObservationIgnored unowned let store: GameStore
    private(set) var outing: Outing
    private(set) var step = Step.choose
    var selected: Spot?
    /// What's asked for on the left and on the right.
    private(set) var bubbles: [RequestID?] = [nil, nil]
    /// Whose words can be seen. After a while only what they need is left.
    private(set) var spoken: Set<RequestID> = []
    /// Something is on its way out of the earth, or everybody is cheering. Nothing can be taken back now.
    private(set) var isBusy = false

    @ObservationIgnored private(set) lazy var pit: DigScene = {
        let scene = DigScene(art: store.art, shape: .wall)
        scene.host = self
        scene.look = season.rawValue
        scene.onFrame = { [weak self] dt in self?.company.live(dt, watching: self?.pit.grasp) }
        scene.onLayout = { [weak self] in self?.settle() }
        return scene
    }()
    @ObservationIgnored private(set) lazy var company = Company(on: pit.bank)
    /// Where things are on the screen: the bubbles, the tray and the plank with the finds.
    @ObservationIgnored var balloons: [RequestID: CGRect] = [:]
    @ObservationIgnored var tray = CGRect.zero
    @ObservationIgnored var shelf = CGRect.zero
    @ObservationIgnored private var lastWords: [RequestID: Date] = [:]
    @ObservationIgnored private var lastMerge = Date.distantPast
    @ObservationIgnored private var run = 0
    /// They come walking when the afternoon begins. Later they're simply there.
    @ObservationIgnored private var isArriving = false

    init(store: GameStore) {
        self.store = store
        outing = Outing(book: OldWall.book, state: store.outings.wall)
        step = ahead
    }

    // MARK: What's there

    var season: Season { store.home.season }
    /// How much of the wall can be seen: every finished pit frees a bit more. In the end the children take over.
    var progress: Int {
        let visit = outing.visitNumber
        return visit > 1 ? 6 : visit * 3 + outing.state.pit + (outing.isPitDone ? 1 : 0)
    }

    /// Whatever comes next, worked out from the outing alone.
    private var ahead: Step {
        guard outing.isUnderway else { return .choose }
        if let find = outing.state.bag.first(where: { !$0.isClean }) { return .find(find.id) }
        return outing.isPitDone ? .talk(outing.state.pit + 1) : .dig
    }

    func find(_ id: ItemID) -> Find { outing.book.finds[id]! }

    func who(asks request: Request) -> PersonID { outing.guest(request) ?? .caretaker }

    func line(_ request: Request) -> String { store.family.fill(OldWall.line(request, by: outing.guest(request), chapter: store.state.chapter)) }

    var talk: [Line] {
        guard case let .talk(stage) = step else { return [] }
        return OldWall.talk(visit: outing.visitNumber, stage: stage, with: outing.state.guests, chapter: store.state.chapter)
    }

    // MARK: Getting there and going on

    func setOut(with guests: [PersonID]) {
        guard !outing.isUnderway else { return }
        perform(.setOut(with: guests, seed: .random(in: 1...UInt64.max)))
        guard outing.isUnderway else { return }
        store.diary.event("wall", "visit \(outing.state.postcards.count + 1)")
        store.home.signpostChanged()
        isArriving = true
        go(to: .talk(0))
    }

    /// The pit has found its place on the screen, so everybody else can find theirs.
    private func settle() {
        guard outing.isUnderway else { return }
        company.gather(outing.state.guests, store.family, walking: isArriving)
        isArriving = false
        prepareEarth()
        if step == .dig { hangUpBubbles() }
    }

    func finishTalk() {
        guard case let .talk(stage) = step else { return }
        if stage == 0 || !outing.isPitDone { return go(to: ahead) }
        guard !outing.isLastPit else { return go(to: .goodbye) }
        perform(.goOn)
        store.diary.event("wall", "pit \(outing.state.pit + 1)")
        go(to: ahead)
    }

    func goHome() {
        let before = outing.state.kept.count
        var copy = outing
        for case let .wentHome(_, present) in copy.perform(.goHome(store.now)) {
            store.diary.event("wall", "home")
            store.comeHome(from: copy, with: Array(copy.state.kept.dropFirst(before)), present: present)
        }
    }

    /// What the caretaker has for her, with everything that was in the tins.
    var present: Reward { outing.state.bag.compactMap { outing.book.finds[$0.id]?.gift }.reduce(outing.visit.present, +) }

    private func go(to next: Step) {
        selected = nil
        withAnimation(.easeInOut(duration: 0.35)) { step = next }
        if next == .dig { store.after(0.5) { self.hangUpBubbles() } }
        if next == .goodbye {
            pit.fillIn()
            company.pose()
        }
    }

    // MARK: On the board

    func send(_ action: Outing.Action) {
        guard step == .dig, !isBusy || !action.canBeUndone else { return }
        perform(action)
        moveOn()
    }

    private func perform(_ action: Outing.Action) {
        let happened = outing.perform(action)
        store.outings.wall = outing.state
        react(happened)
    }

    private func react(_ happened: [Outing.Happening]) {
        for case .merged in happened {
            run = store.now.timeIntervalSince(lastMerge) <= store.book.balance.runWindow ? run + 1 : 1
            lastMerge = store.now
        }
        pit.play(happened, run: run)
        for h in happened {
            switch h {
            case let .merged(piece, _, spot, _):
                company.watch(pit.point(spot))
                if outing.book[piece.item].tier >= 5 || run >= 4 { company.cheer(nil) }
            case .spawned, .putBack, .moved, .swapped: if let spot = selected, outing.piece(at: spot) == nil { selected = nil }
            case let .given(request, _): thank(request)
            case .asked: store.after(0.7) { self.hangUpBubbles() }
            case .cameOut: prepareEarth()
            case .undone: hangUpBubbles()
            case .refused(.noRoom, nil): store.toast(nil, "No room. Merge something, or drop it back where it came from.")
            default: break
            }
        }
    }

    /// Finds come out one at a time, and when everything is done they talk. Also called when she comes back, in case she left in between.
    func moveOn() {
        guard step == .dig, !isBusy, ahead != .dig else { return }
        isBusy = true
        switch ahead {
        case let .find(id):
            store.diary.event("wall", id.rawValue)
            company.watch(pit.middle(of: id))
            pit.lift(id, to: FindView.frame(of: id, in: store.screenSize), after: 0.45) {
                self.isBusy = false
                self.go(to: .find(id))
            }
        case let next:
            store.after(0.7) {
                self.store.fire(.finished)
                self.company.cheer(nil, for: 1.8)
            }
            store.after(2.4) {
                self.isBusy = false
                self.go(to: next)
            }
        }
    }

    // MARK: Caring for a find

    /// It's clean. Broken ones still wait for their line.
    func clean(_ id: ItemID) {
        store.fire(.discover)
        company.cheer(nil, for: 1.6)
        if !find(id).isBroken { perform(.rub(id)) }
    }

    func mend(_ id: ItemID, _ seam: Seam) { perform(.mend(id, seam)) }

    /// She has looked at it long enough.
    func putAway(_ id: ItemID) {
        guard step == .find(id), ahead != step else { return }
        store.fire(.drop)
        go(to: .dig)
        company.cheer(nil, for: 1)
        store.after(0.5) { self.moveOn() }
    }

    // MARK: Who asks for what

    /// From 0 at the left edge to 1 at the right one.
    static func place(_ asker: Request.Asker) -> CGFloat { switch asker { case .host: 0.5; case let .guest(i): i == 0 ? 0.17 : 0.83 } }

    func request(_ id: RequestID?) -> Request? { outing.requests.first { $0.id == id } }

    /// The two who came along each ask on their own side. The caretaker in the middle takes the side that's left, the same one as before if it can.
    private func hangUpBubbles() {
        guard step == .dig else { return }
        let open = outing.requests
        var new: [RequestID?] = [nil, nil]
        for request in open { if case let .guest(i) = request.asker, new.indices.contains(i), new[i] == nil { new[i] = request.id } }
        for request in open where !new.contains(request.id) {
            let free = new.indices.filter { new[$0] == nil }
            guard let side = free.first(where: { bubbles[$0] == request.id }) ?? free.first else { continue }
            new[side] = request.id
        }
        for id in new.compactMap(\.self) where !bubbles.contains(id) { speak(id) }
        company.asking = Set(open.map(who))
        guard new != bubbles else { return }
        withAnimation(.spring(duration: 0.45, bounce: 0.3)) { bubbles = new }
    }

    func speak(_ id: RequestID) {
        guard let request = request(id) else { return }
        let now = Date()
        lastWords[id] = now
        withAnimation(.snappy(duration: 0.25)) { _ = spoken.insert(id) }
        store.after(4 + Double(line(request).count) * 0.06) {
            guard self.lastWords[id] == now else { return }
            withAnimation(.snappy(duration: 0.25)) { _ = self.spoken.remove(id) }
        }
    }

    func isReady(_ request: Request) -> Bool { outing.spots(for: request.needs) != nil }

    /// A tap on a bubble hands everything over, or says once more what's missing.
    func touch(_ request: Request) {
        if isReady(request) { return send(.give(request.id)) }
        store.fire(.tap)
        if spoken.contains(request.id) { withAnimation(.snappy(duration: 0.2)) { _ = spoken.remove(request.id) } } else { speak(request.id) }
    }

    private func thank(_ request: Request) {
        let who = who(asks: request)
        withAnimation(.easeIn(duration: 0.2)) { bubbles = bubbles.map { $0 == request.id ? nil : $0 } }
        store.after(0.4) {
            self.store.fire(.wish)
            self.hearts(over: who)
            self.company.cheer(who)
        }
    }

    private func hearts(over who: PersonID) {
        guard let p = company.head(of: who, in: pit) else { return }
        store.fx.hearts(store.art.texture(.icon(.heart), 22), at: CGPoint(x: p.x, y: pit.size.height - p.y), count: 4)
    }

    // MARK: DigHost

    func fire(_ cue: Cue) { store.fire(cue) }

    /// Anything can be held out to somebody who asks for it.
    func dropped(_ spot: Spot, at point: CGPoint) -> Bool {
        guard let item = outing.item(at: spot)?.id else { return false }
        let p = CGPoint(x: point.x, y: pit.size.height - point.y), who = company.who(at: point, in: pit)
        let request = outing.requests.first { $0.needs.contains(item) && (who == self.who(asks: $0) || balloons[$0.id]?.insetBy(dx: -8, dy: -8).contains(p) == true) }
        guard let request else { return false }
        if isReady(request) { send(.give(request.id)); return true }
        speak(request.id)
        return false
    }

    func touched(_ point: CGPoint) {
        guard let who = company.who(at: point, in: pit) else { return selected = nil }
        company.greet(who)
        hearts(over: who)
        if who == .cat { store.fire(.purr) } else { store.fire(.heart) }
        if let request = outing.requests.first(where: { self.who(asks: $0) == who }) { speak(request.id) }
    }

    func anchor(_ place: DigAnchor) -> CGPoint {
        if case let .asker(asker) = place { return company.head(of: outing.guest(Request("", asker)) ?? .caretaker, in: pit) ?? CGPoint(x: pit.size.width * Self.place(asker), y: pit.size.height * 0.65) }
        return tray.width > 0 ? CGPoint(x: tray.midX, y: pit.size.height - tray.midY) : CGPoint(x: pit.size.width - 46, y: 74)
    }

    /// Draws what lies below before anybody can see it.
    private func prepareEarth() { store.art.prepare(pit.faceSupply.map { Sprite($0) }, pit.faceWidth) }
}

private extension Outing.Action {
    var canBeUndone: Bool { switch self { case .tap, .merge, .move, .putBack, .takeFromTray, .undo: true; default: false } }
}
