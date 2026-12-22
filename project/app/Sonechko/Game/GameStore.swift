import HearthCore
import HearthDiary
import HearthSound
import HearthStage
import Observation
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SonechkoScore
import SwiftUI

enum Screen: String { case home, board, wall }

/// Something she opened herself.
enum Sheets: Equatable {
    case legend(ItemID), wish(Int), album, shop, energy, settings, family, post, road, project(ProjectID), person(PersonID), sewing
    /// Somebody would like something new for the house itself.
    case house

    /// Without what's inside, for the play diary.
    var name: String { String("\(self)".prefix { $0 != "(" }) }
}

/// Something the story shows, one at a time.
enum Moment: Equatable {
    case title
    /// Two buttons on the lid of a box: the very first merge.
    case box
    case create(PersonID)
    case talk([Line])
    case place(ProjectID)
    /// A new part of the story: these producers go to rest, these come back.
    case recast([ChainID], [ChainID])
    case lesson(Trick)
    case levelUp(Int, Reward)
    case finale(Int)
    case note(Int)
    /// Somebody asks what the house is called.
    case plate
    case habit(PersonID)
}

enum AnchorID: Hashable { case coins, energy, xp, storage, doorstep, wish(Int), project(ProjectID), board, home, belt, table }

struct Toast: Identifiable, Equatable {
    let id = UUID()
    var item: ItemID?
    var picture: Sprite?
    let text: String
}

/// The one place that owns the game. Screens read from it and send it actions.
@Observable
final class GameStore: BoardHost {
    private(set) var engine: Engine
    var family: Family {
        didSet {
            guard family != oldValue else { return }
            scheduleSave()
            art.cat = family.cat.look
            home.familyChanged()
        }
    }
    var house: House { didSet { if house != oldValue { scheduleSave() } } }
    var outings: Outings { didSet { if outings != oldValue { scheduleSave() } } }
    var settings: GameSettings { didSet { applySettings() } }
    var progress: StoryProgress { didSet { if progress != oldValue { scheduleSave() } } }

    var screen: Screen = .home {
        didSet {
            guard screen != oldValue else { return }
            diary.event("screen", screen.rawValue)
            if screen == .board { boardSince = .now }
        }
    }
    /// When the board last came into view.
    @ObservationIgnored private var boardSince = Date.distantFuture
    var selected: Spot?
    /// The drawing pad lies over everything else.
    var isDrawing = false
    /// The picture that's on the pad, or nil for a new one.
    @ObservationIgnored var redrawn: Int?
    /// A booster from the belt that's looking for its target.
    var aiming: Booster? { didSet { if aiming != oldValue { board.showTargets() } } }
    var sheet: Sheets? {
        didSet {
            guard sheet != oldValue else { return }
            if let sheet { diary.event("open", sheet.name) } else if let oldValue { diary.event("close", oldValue.name) }
            hush()
        }
    }
    private(set) var remark: Remark?
    private(set) var moments: [Moment] = [] { didSet { hush() } }
    private(set) var toasts: [Toast] = []
    /// Rewards still flying through the air, so counters tick up when they land.
    private(set) var inFlight: [Currency: Int] = [:]
    /// Level rewards the counters keep back until they're handed over.
    @ObservationIgnored private var kept: [Currency: Int] = [:]
    /// The level that's being celebrated has given its reward.
    @ObservationIgnored private var isHandedOver = false
    /// Out while she's decorating.
    var brush: BrushTarget?
    var wetWall: WetWall? { didSet { if wetWall != oldValue { home.wetChanged() } } }
    /// The house before each change, newest last.
    var houseHistory: [House] = []
    /// Set while she's in front of the house.
    var yard: Yard?
    var storageOpen = false { didSet { if storageOpen != oldValue { diary.event(storageOpen ? "open" : "close", "cupboard") } } }
    /// The house is putting on a show, so controls stay out of the way.
    private(set) var isShowtime = false
    /// The camera shows every room at once. The house says so whenever it moves the camera.
    var seesWholeHouse = false
    var isActive = true

    @ObservationIgnored var anchors: [AnchorID: CGRect] = [:]
    @ObservationIgnored let art = ArtStore.shared
    @ObservationIgnored let haptics = Haptics()
    @ObservationIgnored let sound = SoundBox()
    @ObservationIgnored private var programme: Programme
    @ObservationIgnored let diary = Diary()
    @ObservationIgnored private(set) lazy var board: BoardScene = {
        let scene = BoardScene(art: art)
        scene.host = self
        return scene
    }()
    @ObservationIgnored private(set) lazy var home = HomeScene(store: self)
    /// The afternoon behind the school, while there is one. Ask for `wall` instead.
    @ObservationIgnored var afternoon: Afternoon?
    @ObservationIgnored let fx = FxScene()
    @ObservationIgnored private var saving: Task<Void, Never>?
    @ObservationIgnored private var heart: Task<Void, Never>?
    /// Set by screens that the debug remote can press buttons on.
    @ObservationIgnored var remoteControl: (([String]) -> Void)?
    /// Moves the game's clock forward. Only the debug remote changes it.
    @ObservationIgnored var clockOffset: TimeInterval = 0

    var now: Date { Date().addingTimeInterval(clockOffset) }
    var book: Rulebook { engine.book }
    var state: GameState { engine.state }
    /// The story waits while the house puts on a show.
    var moment: Moment? { held > 0 || isShowtime ? nil : moments.first }
    /// Finished projects whose things are still flying away. The story waits for them.
    private var held = 0
    /// What the rules said while a new room was opening. It comes after everybody has said hello.
    @ObservationIgnored private var afterWelcome: [Moment] = []
    @ObservationIgnored private let saves = SaveFolder(URL.applicationSupportDirectory.appending(path: "Sonechko"))
    /// Something went wrong with the save while starting, and she should hear about it once.
    @ObservationIgnored private var trouble: String?

    init() {
        let save: SaveFile
        switch saves.load() {
        case let .save(found): save = found
        case .nothing: save = .fresh(seed: .random(in: 1...UInt64.max))
        case .putAside:
            save = .fresh(seed: .random(in: 1...UInt64.max))
            trouble = "The old game couldn't be opened. It's kept safe on this phone."
        case .fromBefore:
            save = .fresh(seed: .random(in: 1...UInt64.max))
            trouble = "Everything begins again with the first box. The old house is kept on this phone."
        }
        engine = Engine(book: World.book, state: save.state)
        family = save.family
        house = save.house
        outings = save.outings.caughtUp
        settings = save.settings
        var progress = save.progress
        if progress.lessons == nil { progress.lessons = Set(Engine(book: World.book, state: save.state).tricks) }
        self.progress = progress
        programme = Programme(memory: save.music, seed: .random(in: 1...UInt64.max))
        moments = [.title]
        art.cat = family.cat.look
    }

    func start() {
        haptics.start()
        applySettings()
        let sound = sound
        sound.programme = { [weak self] in self?.nextTurn() ?? .rest(60, then: nil) }
        Task {
            let effects = await Task.detached(priority: .userInitiated) { Effects.render() }.value
            for (name, samples) in effects { sound.load(name, samples) }
            sound.start()
        }
        diary.place = { [weak self] in self.map { $0.moment != nil ? "moment" : $0.sheet?.name ?? $0.screen.rawValue } ?? "" }
        diary.isOn = settings.diary
        diary.begin(state, at: now)
        heart = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                self?.beat()
            }
        }
        if mayTick { send(.tick) }
    }

    private func applySettings() {
        sound.effectVolume = settings.effects
        sound.musicVolume = settings.music
        programme.pace = settings.pace
        haptics.strength = settings.haptics
        if diary.isOn != settings.diary, heart != nil {
            diary.isOn = settings.diary
            diary.begin(state, at: now)
        }
        scheduleSave()
    }

    /// What the music does next depends on where she is and what time it is.
    private func nextTurn() -> Turn {
        let turn = programme.next(in: .init(time: now, hour: Calendar.current.component(.hour, from: now), chapter: state.chapter, isAtBoard: screen == .board))
        if case .play = turn { scheduleSave() }
        return turn
    }

    /// Nobody can set the volume of a rest, so it ends and something plays.
    func hearMusic() {
        guard !sound.isPlaying else { return }
        programme.endRest()
        sound.skip()
    }

    /// The music steps back for sheets and stories. Not for the title, and not where she sets its volume.
    private func hush() { sound.isHushed = ![nil, .settings].contains(sheet) || ![nil, .title].contains(moments.first) }

    // MARK: Time

    /// Pieces left lying in an older game go into their producers with the next move. Time waits until the board has come in, so she sees them hop.
    private var mayTick: Bool { engine.waitingPieces.isEmpty || screen == .board && board.isLaidOut && Date.now.timeIntervalSince(boardSince) > 0.6 }

    private func beat() {
        guard isActive else { return }
        if mayTick {
            var copy = engine
            let now = now, happened = copy.perform(.tick, at: now)
            if !happened.isEmpty || copy.state.energy != engine.state.energy {
                engine = copy
                diary.move(.tick, at: now, leaving: engine.state)
                react(happened)
            }
        }
        diary.flush()
    }

    func appear(active: Bool) {
        guard active != isActive else { return }
        isActive = active
        if active {
            // A new session in the diary can only be played again if nothing from before it can be undone.
            if diary.begin(state, at: now, anew: false) { engine.forget() }
            haptics.start()
            sound.start()
            if mayTick { send(.tick) }
            if moment == nil || moment == .title { home.relight() }
        } else {
            haptics.stop()
            sound.stop()
            diary.pause(at: now)
            save()
        }
    }

    // MARK: Actions

    func send(_ action: HearthCore.Action) { send(action, from: nil) }

    /// `point` is where on the screen whatever is earned comes from, if it comes from somewhere in particular.
    func send(_ action: HearthCore.Action, from point: CGPoint?) {
        let now = now, happened = engine.perform(action, at: now)
        diary.move(action, at: now, leaving: engine.state)
        if let plate, engine.item(at: plate).map({ engine.isLoose(plate) && $0.isGood }) != true { self.plate = nil }
        react(happened, from: point)
        scheduleSave()
    }

    func fire(_ cue: Cue) {
        sound.play(cue)
        haptics.play(cue)
        #if targetEnvironment(simulator)
        Remote.heard(cue)
        #endif
    }

    private func react(_ happened: [Happening], from point: CGPoint? = nil) {
        guard !happened.isEmpty else { return }
        board.play(happened)
        home.play(happened)
        var earned: [Currency: Int] = [:]
        var origin = point
        let opensRoom = happened.contains { if case .chapterStarted = $0 { true } else { false } }
        for h in happened {
            switch h {
            case let .earned(kind, amount, nil): earned[kind, default: 0] += amount
            case let .projectDone(project, _):
                origin = anchors[.project(project.id)].map { CGPoint(x: $0.midX, y: $0.midY) }
                let id = project.id
                if id == House.cats { celebrate(.paws) }
                progress.unrevealed.append(id)
                sheet = nil
                place(id, after: screen == .home ? 0.5 : 0.75)
            case let .handedIn(project, _, _):
                let spot = anchors[.project(project.id)].map { CGPoint(x: $0.midX, y: $0.midY) }
                after(0.4) {
                    self.fire(.wish)
                    if let spot { self.fx.hearts(self.art.texture(.icon(.star), 20), at: spot, count: 3) }
                }
            case let .thanked(piece, person, _):
                // Said out loud the first few times. After that it goes without saying.
                if state.stats.wishes <= 4 { after(0.9) { self.toast(piece.item, "\(self.family.name(person)) gives something back. A project needs it.") } }
            case let .wishGranted(wish, _):
                for item in wish.needs { receive(item, for: wish.person) }
                origin = anchors[.wish(wish.id)].map { CGPoint(x: $0.midX, y: $0.midY) }
                let spot = origin
                after(0.36) {
                    self.fire(.wish)
                    if let spot { self.fx.hearts(self.art.texture(.icon(.heart), 22), at: spot, count: 4) }
                }
            case let .discovered(item): if let pattern = House.pattern(from: item) { celebrate(pattern) }
            case let .leveledUp(level, reward):
                keepBack(reward)
                enqueue(.levelUp(level, reward))
            case let .learned(trick): enqueue(.lesson(trick))
            case let .recast(resting, back) where !state.placed.isEmpty:
                if opensRoom { afterWelcome.append(.recast(resting, back)) } else { enqueue(.recast(resting, back)) }
            case let .served(dish, isNew, _): supper(dish, isNew)
            case let .merged(piece, _, _, _, _) where piece.item == Sewing.garment:
                after(1) { if self.sheet == nil, self.moment == nil, self.engine.spots(holding: Sewing.garment).contains(where: self.engine.isLoose) { self.sheet = .sewing } }
            case let .wentHome(_, piece) where piece.item == Sewing.garment: break
            case let .wentHome(_, piece):
                if AtHome.fate(piece.item) == .worn { knit(piece.item, for: nil) }
                toast(piece.item, moveIn(piece.item, for: nil) ? "It's home now." : "There's one at home already. This one goes next door.")
            case let .chapterFinished(i): finish(i)
            // The fanfare comes first, then the new chapter's own theme.
            case .chapterStarted:
                programme.arrive()
                sound.makeWay(for: 4)
            case let .bought(what): if what.hasPrefix("deal") { fire(.coin) } else { fire(.gift) }
            case .slotBought: fire(.gift)
            case .postArrived, .postOpened: home.postChanged()
            case let .refused(why, nil): refuse(why)
            case .refused(.noEnergy, _): after(0.6) { if self.sheet == nil, self.moment == nil { self.sheet = .energy } }
            default: break
            }
        }
        if !progress.coachDone, state.stats.parcels > 0 || state.level > 6 { progress.coachDone = true }
        // Level rewards are handed over in their own moment, so only plain earnings fly here.
        let levelUps = happened.compactMap { if case let .leveledUp(_, r) = $0 { r } else { nil } }
        for r in levelUps {
            earned[.coins, default: 0] -= r.coins
            earned[.energy, default: 0] -= r.energy
        }
        let start = origin ?? CGPoint(x: screenSize.width / 2, y: screenSize.height * 0.45)
        for (kind, amount) in earned where amount > 0 { flyReward(kind, amount, from: start, after: origin == nil ? 0 : 0.4) }
    }

    /// What somebody does with a thing they've been given.
    private func receive(_ item: ItemID, for person: PersonID) {
        let name = book[item].name
        if moveIn(item, for: person) { return remember(.given, name, for: person) }
        switch AtHome.fate(item) {
        case .eaten: remember(.eaten, name, for: person)
        case .worn:
            remember(.worn, name, for: person)
            knit(item, for: person)
        case .nextDoor: remember(.nextDoor, name, for: person)
        case .used: break
        case .top, .floor, .hang: if Bool.random() { remember(.nextDoor, name, for: person) }
        }
    }

    private func supper(_ dish: Int, _ isNew: Bool) {
        remember(.cooked, World.dishes[dish])
        progress.supper = dish
        after(0.36) { self.fire(.supper) }
        toast(nil, isNew ? "New on the table: \(World.dishes[dish])" : World.dishes[dish])
    }

    private func refuse(_ why: Refusal) {
        // The board answers a full board itself, softly, and shows a pair.
        guard why != .noRoom else {
            let line = engine.pairs.isEmpty ? wayOut ?? "The board is full" : "Merge a pair to make room"
            if !toasts.contains(where: { $0.text == line }) { toast(nil, line) }
            return
        }
        fire(.refuse)
        switch why {
        case .cantAfford: toast(nil, "Not enough yet")
        case .soldOut: toast(nil, "That's all for today")
        case .storageFull: toast(nil, "The cupboard is full")
        default: break
        }
    }

    // MARK: Remarks

    func openRemark() {
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let picture = window.map { window in
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            return UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) }
        }
        remark = Remark(picture: picture)
    }

    func closeRemark(_ text: String?) {
        if let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            diary.remark(text, picture: remark?.picture, at: now)
            toast(nil, "Noted. Thank you!")
        }
        remark = nil
    }

    // MARK: Flying rewards

    /// The effects layer fills the screen, but it has no size yet while the app is starting.
    var screenSize: CGSize {
        if fx.size.width > 1, fx.size.height > 1 { return fx.size }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first?.screen.bounds.size ?? CGSize(width: 402, height: 874)
    }

    func shown(_ kind: Currency) -> Int {
        let real = switch kind {
        case .coins: state.coins
        case .energy: state.energy
        case .xp: state.xp
        }
        return max(0, real - inFlight[kind, default: 0])
    }

    /// `point` in screen points, y down. `keptBack` is how much of it the counters have left out already.
    func flyReward(_ kind: Currency, _ amount: Int, from point: CGPoint, after delay: TimeInterval = 0, keptBack: Int = 0) {
        let id: AnchorID = switch kind {
        case .coins: .coins
        case .energy: .energy
        case .xp: .xp
        }
        guard amount > 0 else { return }
        guard let target = anchors[id] else {
            inFlight[kind, default: 0] -= keptBack
            return
        }
        let icon: Icon = switch kind {
        case .coins: .coins
        case .energy: .energy
        case .xp: .star
        }
        inFlight[kind, default: 0] += amount - keptBack
        let pieces = min(amount, kind == .coins ? 9 : 6)
        var left = amount
        for i in 0..<pieces {
            let share = i == pieces - 1 ? left : amount / pieces
            left -= share
            fx.fly(art.texture(.icon(icon), 26), from: point, to: CGPoint(x: target.minX + 16, y: target.midY), delay: delay + Double(i) * 0.05) { [weak self] in
                guard let self else { return }
                inFlight[kind, default: 0] -= share
                if i % 2 == 0 {
                    fire(kind == .coins ? .coin : kind == .energy ? .energy : .xp)
                }
            }
        }
    }

    /// A new level's reward is in the rules at once, but the counters keep it back until it's handed over in its own moment.
    private func keepBack(_ reward: Reward) {
        for (kind, amount) in [(Currency.coins, reward.coins), (.energy, reward.energy)] {
            kept[kind, default: 0] += amount
            inFlight[kind, default: 0] += amount
        }
    }

    /// The reward of the level that's being celebrated flies to the counters. Without a point it simply shows, for a moment that was skipped.
    func handOver(_ reward: Reward, from point: CGPoint?) {
        guard !isHandedOver else { return }
        isHandedOver = true
        for (kind, amount, delay) in [(Currency.coins, reward.coins, 0.0), (.energy, reward.energy, 0.2)] {
            let share = min(amount, kept[kind, default: 0])
            kept[kind, default: 0] -= share
            if let point { flyReward(kind, amount, from: point, after: delay, keptBack: share) } else { inFlight[kind, default: 0] -= share }
        }
    }

    func collected(_ kind: Currency, _ amount: Int, from point: CGPoint, after delay: TimeInterval) {
        flyReward(kind, amount, from: CGPoint(x: point.x, y: board.size.height - point.y), after: delay)
    }

    func gained(_ booster: Booster, from point: CGPoint) {
        guard let belt = anchors[.belt] else { return }
        fx.fly(art.texture(booster.picture, 34), from: CGPoint(x: point.x, y: board.size.height - point.y), to: CGPoint(x: belt.midX, y: belt.midY), delay: 0) { [weak self] in self?.fire(.gift) }
    }

    func toast(_ item: ItemID?, _ text: String, picture: Sprite? = nil) {
        let t = Toast(item: item, picture: picture, text: text)
        withAnimation(.spring(duration: 0.4, bounce: 0.35)) { toasts = Array((toasts + [t]).suffix(2)) }
        if item != nil { after(0.3) { self.fire(.discover) } }
        after(max(2.2, Double(text.count) * 0.07)) { withAnimation(.easeIn(duration: 0.25)) { self.toasts.removeAll { $0.id == t.id } } }
    }

    /// The first thing of level 5 in a family brings a pattern for cloth and walls.
    private func celebrate(_ pattern: Cloth.Pattern) {
        after(1.1) {
            let i = Cloth.Pattern.allCases.firstIndex(of: pattern)!
            let t = Toast(picture: .swatch(Cloth(pattern, 8 + (i * 5) % 8, i.isMultiple(of: 3) ? 0 : (i * 3) % 8, size: 1)), text: "A new pattern: \(pattern.name.lowercased()). It's with the brush.")
            withAnimation(.spring(duration: 0.4, bounce: 0.35)) { self.toasts = Array((self.toasts + [t]).suffix(2)) }
            self.fire(.learn)
            self.after(4) { withAnimation(.easeIn(duration: 0.25)) { self.toasts.removeAll { $0.id == t.id } } }
        }
    }

    func after(_ seconds: TimeInterval, _ work: @escaping () -> Void) {
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            work()
        }
    }

    // MARK: Moments

    func enqueue(_ moment: Moment) {
        // Several levels at once are one celebration.
        if case let .levelUp(level, more) = moment, moments.count > 1, case let .levelUp(_, reward) = moments[moments.count - 1] {
            moments[moments.count - 1] = .levelUp(level, reward + more)
        } else {
            moments.append(moment)
        }
    }

    private func place(_ id: ProjectID, after delay: TimeInterval) {
        // Placing comes before everything else that the same action caused.
        let i = moments.firstIndex { switch $0 { case .levelUp, .finale, .lesson, .recast, .plate: true; default: false } } ?? moments.endIndex
        moments.insert(.place(id), at: i)
        held += 1
        after(delay) {
            self.held -= 1
            self.go(.home)
        }
    }

    /// Before the last evening somebody asks for a name for the house, once. The evening always comes between that and what's found after it.
    private func finish(_ chapter: Int) {
        if !progress.plate, house.front.name.isEmpty { enqueue(.plate) }
        enqueue(.finale(chapter))
    }

    func go(_ to: Screen) {
        guard to != screen else { return }
        storageOpen = false
        selected = nil
        withAnimation(.easeInOut(duration: 0.4)) { screen = to }
        fire(.open)
        aiming = nil
    }

    /// Ends the current moment and works out what the story needs next.
    func finishMoment() {
        guard !moments.isEmpty else { return }
        let done = moments.removeFirst()
        diary.event("seen", String("\(done)".prefix { $0 != "(" }))
        switch done {
        case .title:
            home.comeInside()
            if let trouble { toast(nil, trouble) }
            trouble = nil
            if moments.isEmpty { catchUp() }
        case let .create(who):
            progress.created.insert(who)
            home.familyChanged()
            if moments.isEmpty { catchUp() }
        case let .place(id):
            progress.unrevealed.removeAll { $0 == id }
            offerHouseWish()
            if moments.isEmpty { catchUp() }
        case let .lesson(trick):
            progress.lessons = (progress.lessons ?? []).union([trick])
            if moments.isEmpty { catchUp() }
        case let .levelUp(_, reward):
            handOver(reward, from: nil)
            isHandedOver = false
            if moments.isEmpty { catchUp() }
        case .plate:
            home.comeInside()
            progress.plate = true
            if moments.isEmpty { catchUp() }
        case let .finale(i):
            progress.finales = max(progress.finales, i + 1)
            progress.pictures[i] = now
            progress.evenings[i] = Evening(house: house, family: family)
            if isOpen(note: i) {
                moments.insert(.note(i), at: 0)
            } else {
                home.relight()
                after(0.8) { self.toast(nil, "The very last page comes with the finished game.") }
            }
        case let .note(i):
            // Nothing else happens now. She goes on when she likes.
            progress.notes.insert(i)
            home.relight()
            if !canGoOn { after(0.8) { self.toast(nil, "The house stays open. Stay as long as you like.") } }
        default: if moments.isEmpty { catchUp() }
        }
        scheduleSave()
    }

    /// Whatever part of the story hasn't been shown yet. Works from the save, so nothing is lost if the app closes.
    func catchUp() {
        guard moments.isEmpty else { return }
        if let waiting = progress.unrevealed.first { return enqueue(.place(waiting)) }
        if let trick = progress.unseen(engine.tricks).first { return enqueue(.lesson(trick)) }
        if engine.chapterDone, progress.finales <= state.chapter { return finish(state.chapter) }
        // A note can still be waiting if the app was closed, or if the last one has only just been allowed.
        if let i = (0..<progress.finales).first(where: { !progress.notes.contains($0) && isOpen(note: $0) }) { return enqueue(.note(i)) }
        guard progress.opened <= state.chapter else { return resume() }
        if progress.opened == 0, state.stats.merges == 0 { enqueue(.box) }
        let chapter = Story.chapters[state.chapter]
        progress.opened = state.chapter + 1
        if !chapter.opening.isEmpty { enqueue(.talk(chapter.opening)) }
        if state.chapter == 4 { family.child.look.build = .child }
        for who in chapter.arrives { enqueue(.create(who)) }
        enqueue(.talk(chapter.welcome))
        moments += afterWelcome
        afterWelcome = []
        home.refreshMarkers()
    }

    /// The app closed while a chapter was opening. Whoever hadn't been made yet comes back to be made, with the welcome after them.
    private func resume() {
        let waiting = progress.waiting(upTo: state.chapter), chapter = Story.chapters[state.chapter]
        guard !waiting.isEmpty else { return }
        if progress.created.isEmpty, state.stats.merges == 0 { enqueue(.box) }
        if !chapter.opening.isEmpty, chapter.arrives.allSatisfy(waiting.contains) { enqueue(.talk(chapter.opening)) }
        for who in waiting { enqueue(.create(who)) }
        enqueue(.talk(chapter.welcome))
        moments += afterWelcome
        afterWelcome = []
        home.refreshMarkers()
    }

    private func isOpen(note: Int) -> Bool { Story.isOpen(note: note, version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") }

    /// The room is finished and the note is read. Whatever comes next waits outside until she opens the door.
    var canGoOn: Bool { engine.chapterDone && book.chapters.indices.contains(state.chapter + 1) && progress.finales > state.chapter && progress.notes.contains(state.chapter) }

    func goOn() {
        guard canGoOn else { return }
        isShowtime = true
        send(.startNextChapter)
        home.chapterChanged()
        after(3.7) {
            self.catchUp()
            self.isShowtime = false
        }
    }

    // MARK: Habits

    /// Somebody who has settled in by now and has no habit yet. One question on a quiet evening, and none after a note.
    var habitDue: PersonID? {
        guard moments.isEmpty, sheet == nil, brush == nil, !progress.notes.contains(state.chapter), now.timeIntervalSince(progress.habitPicked ?? .distantPast) > 2400 else { return nil }
        return residents.first { who in
            guard family.habit(who) == nil, who == .cat || family[who].look.build != .baby else { return false }
            // The child has lived here for long, but hasn't been this big.
            let since = who == .child ? 4 : Story.chapters.firstIndex { $0.arrives.contains(who) } ?? 0
            return state.chapter > since || state.part > 0 && home.light != .day
        }
    }

    func pick(_ habit: Habit, for who: PersonID) {
        family.pick(habit, for: who)
        progress.habitPicked = now
        diary.event("habit", habit.id)
        home.show(habit, who)
    }

    // MARK: Memories

    func remember(_ kind: Memory.Kind, _ about: String = "", for person: PersonID? = nil) {
        let name = Remembering.inSentence(about)
        // Trying five colours on one armchair is one memory.
        progress.memories.removeAll { $0.kind == kind && $0.about == name && $0.person == person }
        progress.memories.append(Memory(kind, name, for: person))
        if progress.memories.count > Memory.kept { progress.memories.removeFirst(progress.memories.count - Memory.kept) }
    }

    /// What somebody says when they're tapped: something she did, or small talk.
    func chat(with who: PersonID) -> String? {
        let isBaby = who != .cat && family[who].look.build == .baby
        if let habit = family.habit(who), Double.random(in: 0...1) < (home.isAtIt(who) ? 0.75 : 0.15) { return habit.lines.randomElement().map(family.fill) }
        if Double.random(in: 0...1) < 0.6, let i = Remembering.pick(progress.memories, for: who, isBaby: isBaby),
           let line = Remembering.line(progress.memories[i], for: who, isBaby: isBaby, names: family.names, roll: .random(in: 0..<100)) {
            progress.memories[i].told += 1
            return line
        }
        return Story.chatter(who, chapter: state.chapter).randomElement().map(family.fill)
    }

    // MARK: Post

    var hasPost: Bool { postCount > 0 }

    func openPost() {
        if hasPost { sheet = .post } else { toast(nil, "Nothing new in the postbox.") }
    }

    /// Family members who live here by now.
    var residents: [PersonID] {
        var list: [PersonID] = []
        for (i, chapter) in Story.chapters.enumerated() where i <= state.chapter {
            for who in chapter.arrives where !list.contains(who) && progress.created.contains(who) { list.append(who) }
        }
        return list
    }

    // MARK: BoardHost

    /// Nothing is lost in the cupboard, and taking something home finds it a place, so selling comes last. Things come out of an open cupboard.
    var wayOut: String? {
        let loose = state.cells.indices.filter(engine.isLoose)
        if !storageOpen, state.storage.contains(where: { $0 == nil }) { return "Put something in the cupboard" }
        if loose.contains(where: canTakeHome) { return "Take something home" }
        if loose.contains(where: { engine.item(at: $0).map { !$0.isProducer && engine.sellPrice($0.id) != nil } ?? false }) { return "Sell something to make room" }
        return nil
    }

    func dropped(_ spot: Spot, at point: CGPoint) -> Bool {
        let p = CGPoint(x: point.x, y: board.size.height - point.y)
        if let table = anchors[.table], table.insetBy(dx: -14, dy: -14).contains(p) { return setTable(spot) }
        func isOver(_ id: AnchorID) -> Bool { anchors[id]?.insetBy(dx: -10, dy: -10).contains(p) ?? false }
        if let item = engine.item(at: spot)?.id {
            if let project = engine.openProjects.first(where: { isOver(.project($0.id)) && engine.needs(of: $0).contains(item) }) { send(.giveProject(project.id, from: spot)); return true }
            if let wish = state.wishes.first(where: { isOver(.wish($0.id)) && $0.needs.contains(item) && engine.spots(for: $0.needs) != nil }) { send(.giveWish(wish.id, from: spot)); return true }
        }
        guard let cupboard = anchors[.storage], cupboard.insetBy(dx: -30, dy: -34).contains(p) else { return false }
        guard state.storage.contains(where: { $0 == nil }) else { return false }
        send(.stow(spot, slot: nil))
        return true
    }

    /// What waits on the tray for its other half. The things stay on the board until supper is served.
    private(set) var plate: Spot?

    /// Something for supper. The second thing that fits serves it.
    @discardableResult
    func setTable(_ spot: Spot) -> Bool {
        guard engine.canServe, let item = engine.item(at: spot) else { return false }
        if let other = plate, other != spot, let first = engine.item(at: other) {
            if engine.dish(first.id, item.id) != nil { send(.serve(vessel: other, taste: spot)); plate = nil; return true }
            if engine.dish(item.id, first.id) != nil { send(.serve(vessel: spot, taste: other)); plate = nil; return true }
        }
        let kitchen = book.kitchen!, fits = (kitchen.vessels + kitchen.tastes).contains { $0.contains(item.id) }
        guard fits else { refuse(.notPossible); return false }
        // It stays on the board until supper is served, and the board says when it's back in its cell.
        plate = spot
        return false
    }

    func clearPlate() { plate = nil }

    func anchor(_ place: BoardAnchor) -> CGPoint {
        let id: AnchorID = switch place {
        case .storage: .storage
        case .doorstep: .doorstep
        case let .wish(i): .wish(i)
        case let .project(p): .project(p)
        case .coins: .coins
        case .home: .home
        case .table: .table
        }
        let rect = anchors[id] ?? CGRect(x: board.size.width / 2, y: 60, width: 1, height: 1)
        return CGPoint(x: rect.midX, y: board.size.height - rect.midY)
    }

    // MARK: Saving

    private func scheduleSave() {
        guard saving == nil else { return }
        saving = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            self?.saving = nil
            self?.save()
        }
    }

    var copy: SaveFile { SaveFile(state: state, family: family, house: house, outings: outings, settings: settings, progress: progress, music: programme.memory) }

    func save() { saves.write(copy) }

    /// A house from a file moves in. The one that's here goes into a file too, so nothing can be lost.
    func swap(for other: SaveFile) {
        save()
        saves.swap(for: other, now: now)
        load(other)
        programme = Programme(memory: other.music, seed: .random(in: 1...UInt64.max))
        programme.pace = settings.pace
        moments = [.title]
        screen = .home
        diary.event("seen", "swap")
    }

    func startOver() {
        saves.erase()
        engine = Engine(book: World.book, seed: UInt64.random(in: 1...UInt64.max), now: now)
        family = Family()
        house = House()
        outings = Outings()
        progress = StoryProgress()
        progress.lessons = []
        inFlight = [:]
        kept = [:]
        isHandedOver = false
        afterWelcome = []
        selected = nil
        sheet = nil
        yard = nil
        moments = [.title]
        screen = .home
        board.rebuild()
        home.rebuild()
        diary.begin(state, at: now)
    }

    /// Puts items straight on the board, for scenarios. `~cloth.5` comes in a bubble.
    func conjure(_ items: [String]) {
        var state = engine.state
        for name in items {
            let id = ItemID(name.replacingOccurrences(of: "~", with: ""))
            guard let spot = state.cells.indices.first(where: { state.cells[$0].cover == .open && state.cells[$0].piece == nil }) ?? state.cells.indices.first(where: { !state.cells[$0].shows }) else { return }
            let charges = engine.maxCharges(id)
            state.cells[spot] = CellState(cover: .open, piece: Piece(id: state.nextID, item: id, charges: charges))
            if name.hasPrefix("~") { state.cells[spot].piece?.bubble = book.balance.bubbleLife }
            state.nextID += 1
        }
        engine = Engine(book: book, state: state)
        board.rebuild()
        diary.begin(state, at: now)
    }

    /// For scenarios: a booster out of thin air, and warmth without merging.
    func grantBooster(_ booster: Booster) {
        var state = engine.state
        state.belt[booster, default: 0] += 1
        engine = Engine(book: book, state: state)
        diary.begin(state, at: now)
    }

    func warm(_ spot: Spot, _ amount: Int) {
        var state = engine.state
        state.cells[spot].piece?.warmth += amount
        state.cells[spot].warmth += amount
        engine = Engine(book: book, state: state)
        diary.begin(state, at: now)
        send(.tick)
        board.rebuild()
    }

    /// Replaces the whole game.
    func load(_ save: SaveFile) {
        engine = Engine(book: World.book, state: save.state)
        family = save.family
        house = save.house
        outings = save.outings.caughtUp
        progress = save.progress
        if progress.lessons == nil { progress.lessons = Set(engine.tricks) }
        inFlight = [:]
        kept = [:]
        isHandedOver = false
        afterWelcome = []
        selected = nil
        sheet = nil
        yard = nil
        moments = []
        toasts = []
        board.rebuild()
        home.rebuild()
        diary.begin(state, at: now)
    }
}
