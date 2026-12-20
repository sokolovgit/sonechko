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

enum Screen: String { case home, board }

/// Something she opened herself.
enum Sheets: Equatable {
    case legend(ItemID), wish(Int), album, shop, energy, settings, family, daily, project(ProjectID)

    /// Without what's inside, for the play diary.
    var name: String { String("\(self)".prefix { $0 != "(" }) }
}

/// Something the story shows, one at a time.
enum Moment: Equatable {
    case title
    case create(PersonID)
    case talk([Line])
    case place(ProjectID)
    case levelUp(Int, Reward)
    case finale(Int)
    case note(Int)
}

enum AnchorID: Hashable { case coins, gems, energy, xp, storage, doorstep, wish(Int), project(ProjectID), board, home }

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let item: ItemID?
    let text: String
}

/// The one place that owns the game. Screens read from it and send it actions.
@Observable
final class GameStore: BoardHost {
    private(set) var engine: Engine
    var family: Family { didSet { if family != oldValue { scheduleSave(); home.familyChanged() } } }
    var settings: GameSettings { didSet { applySettings() } }
    var progress: StoryProgress { didSet { if progress != oldValue { scheduleSave() } } }

    var screen: Screen = .home { didSet { if screen != oldValue { diary.event("screen", screen.rawValue) } } }
    var selected: Spot?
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
    var storageOpen = false { didSet { if storageOpen != oldValue { diary.event(storageOpen ? "open" : "close", "cupboard") } } }
    /// The house is putting on a show, so controls stay out of the way.
    private(set) var isShowtime = false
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
    @ObservationIgnored let fx = FxScene()
    @ObservationIgnored private var saving: Task<Void, Never>?
    @ObservationIgnored private var heart: Task<Void, Never>?
    @ObservationIgnored private var lastLuckyTick = 0
    /// Set by screens that the debug remote can press buttons on.
    @ObservationIgnored var remoteControl: (([String]) -> Void)?
    /// Moves the game's clock forward. Only the debug remote changes it.
    @ObservationIgnored var clockOffset: TimeInterval = 0

    var now: Date { Date().addingTimeInterval(clockOffset) }
    var book: Rulebook { engine.book }
    var state: GameState { engine.state }
    var moment: Moment? { held > 0 ? nil : moments.first }
    /// Finished projects whose things are still flying away. The story waits for them.
    private var held = 0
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
        }
        engine = Engine(book: World.book, state: save.state)
        family = save.family
        settings = save.settings
        progress = save.progress
        programme = Programme(memory: save.music, seed: .random(in: 1...UInt64.max))
        moments = [.title]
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
        send(.tick)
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

    private func beat() {
        guard isActive else { return }
        var copy = engine
        let now = now, happened = copy.perform(.tick, at: now)
        if !happened.isEmpty || copy.state.energy != engine.state.energy {
            engine = copy
            diary.move(.tick, at: now)
            react(happened)
        }
        diary.flush()
        if let until = engine.state.luckyUntil {
            let left = Int(until.timeIntervalSince(now).rounded(.up))
            if left != lastLuckyTick, left <= 10, left > 0 { fire(.luckyTick(secondsLeft: left)) }
            lastLuckyTick = left
        }
    }

    func appear(active: Bool) {
        guard active != isActive else { return }
        isActive = active
        if active {
            // A new session in the diary can only be played again if nothing from before it can be undone.
            if diary.begin(state, at: now, anew: false) { engine.forget() }
            haptics.start()
            sound.start()
            send(.tick)
            if moment == nil || moment == .title { home.relight() }
            if screen == .board { send(.resumeLucky) }
        } else {
            send(.pauseLucky)
            haptics.stop()
            sound.stop()
            diary.pause(at: now)
            save()
        }
    }

    // MARK: Actions

    func send(_ action: HearthCore.Action) {
        let now = now, happened = engine.perform(action, at: now)
        diary.move(action, at: now)
        react(happened)
        scheduleSave()
    }

    func fire(_ cue: Cue) {
        sound.play(cue)
        haptics.play(cue)
    }

    private func react(_ happened: [Happening]) {
        guard !happened.isEmpty else { return }
        board.play(happened)
        home.play(happened)
        var earned: [Currency: Int] = [:]
        var origin: CGPoint?
        for h in happened {
            switch h {
            case let .collected(kind, amount, nil): earned[kind, default: 0] += amount
            case let .projectDone(project, _):
                origin = anchors[.project(project.id)].map { CGPoint(x: $0.midX, y: $0.midY) }
                let id = project.id
                progress.unrevealed.append(id)
                sheet = nil
                place(id, after: screen == .home ? 0.5 : 0.75)
            case let .wishGranted(wish, _):
                origin = anchors[.wish(wish.id)].map { CGPoint(x: $0.midX, y: $0.midY) }
                let spot = origin
                after(0.36) {
                    self.fire(.wish)
                    if let spot { self.fx.hearts(self.art.texture(.icon(.heart), 22), at: spot, count: 4) }
                }
            case let .leveledUp(level, reward): enqueue(.levelUp(level, reward))
            case let .chapterFinished(i): enqueue(.finale(i))
            // The fanfare comes first, then the new chapter's own theme.
            case .chapterStarted:
                programme.arrive()
                sound.makeWay(for: 4)
            case let .bought(what): if what == "daily" { fire(.gift); home.postChanged() } else if what.hasPrefix("deal") { fire(.coin) } else { fire(.gift) }
            case .slotBought: fire(.gift)
            case let .refused(why, nil): refuse(why)
            case .refused(.noEnergy, _): after(0.6) { if self.sheet == nil, self.moment == nil { self.sheet = .energy } }
            case .styled, .decorated: fire(.restyle)
            default: break
            }
        }
        // Level rewards are handed over in their own moment, so only plain earnings fly here.
        let levelUps = happened.compactMap { if case let .leveledUp(_, r) = $0 { r } else { nil } }
        for r in levelUps {
            earned[.coins, default: 0] -= r.coins
            earned[.gems, default: 0] -= r.gems
            earned[.energy, default: 0] -= r.energy
        }
        let start = origin ?? CGPoint(x: screenSize.width / 2, y: screenSize.height * 0.45)
        for (kind, amount) in earned where amount > 0 { flyReward(kind, amount, from: start, after: origin == nil ? 0 : 0.4) }
    }

    private func refuse(_ why: Refusal) {
        fire(.refuse)
        switch why {
        case .cantAfford: toast(nil, "Not enough yet")
        case .soldOut: toast(nil, "That's all for today")
        case .noRoom: toast(nil, "The board is full")
        case .storageFull: toast(nil, "The cupboard is full")
        default: break
        }
    }

    // MARK: Remarks

    /// Takes the picture first, then stops the clock of a lucky minute while she writes.
    func openRemark() {
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let picture = window.map { window in
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            return UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) }
        }
        send(.pauseLucky)
        remark = Remark(picture: picture)
    }

    func closeRemark(_ text: String?) {
        if let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            diary.remark(text, picture: remark?.picture, at: now)
            toast(nil, "Noted. Thank you!")
        }
        remark = nil
        if screen == .board { send(.resumeLucky) }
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
        case .gems: state.gems
        case .energy: state.energy
        case .xp: state.xp
        }
        return max(0, real - inFlight[kind, default: 0])
    }

    /// `point` in screen points, y down.
    func flyReward(_ kind: Currency, _ amount: Int, from point: CGPoint, after delay: TimeInterval = 0) {
        let id: AnchorID = switch kind {
        case .coins: .coins
        case .gems: .gems
        case .energy: .energy
        case .xp: .xp
        }
        guard amount > 0, let target = anchors[id] else { return }
        let icon: Icon = switch kind {
        case .coins: .coins
        case .gems: .gems
        case .energy: .energy
        case .xp: .star
        }
        inFlight[kind, default: 0] += amount
        let pieces = min(amount, kind == .coins ? 9 : 6)
        var left = amount
        for i in 0..<pieces {
            let share = i == pieces - 1 ? left : amount / pieces
            left -= share
            fx.fly(art.texture(.icon(icon), 26), from: point, to: CGPoint(x: target.minX + 16, y: target.midY), delay: delay + Double(i) * 0.05) { [weak self] in
                guard let self else { return }
                inFlight[kind, default: 0] -= share
                if i % 2 == 0 {
                    fire(kind == .coins ? .coin : kind == .gems ? .gem : kind == .energy ? .energy : .xp)
                }
            }
        }
    }

    func collected(_ kind: Currency, _ amount: Int, from point: CGPoint) {
        flyReward(kind, amount, from: CGPoint(x: point.x, y: board.size.height - point.y))
    }

    func toast(_ item: ItemID?, _ text: String) {
        let t = Toast(item: item, text: text)
        withAnimation(.spring(duration: 0.4, bounce: 0.35)) { toasts = Array((toasts + [t]).suffix(2)) }
        if item != nil { after(0.3) { self.fire(.discover) } }
        after(max(2.2, Double(text.count) * 0.07)) { withAnimation(.easeIn(duration: 0.25)) { self.toasts.removeAll { $0.id == t.id } } }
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
            moments[moments.count - 1] = .levelUp(level, Reward(coins: reward.coins + more.coins, gems: reward.gems + more.gems, energy: reward.energy + more.energy, items: reward.items + more.items))
        } else {
            moments.append(moment)
        }
    }

    private func place(_ id: ProjectID, after delay: TimeInterval) {
        // Placing comes before any level-up or finale that the same action caused.
        let i = moments.firstIndex { if case .levelUp = $0 { true } else if case .finale = $0 { true } else { false } } ?? moments.endIndex
        moments.insert(.place(id), at: i)
        held += 1
        after(delay) {
            self.held -= 1
            self.go(.home)
        }
    }

    func go(_ to: Screen) {
        guard to != screen else { return }
        storageOpen = false
        selected = nil
        withAnimation(.easeInOut(duration: 0.4)) { screen = to }
        fire(.open)
        send(to == .board ? .resumeLucky : .pauseLucky)
    }

    /// Ends the current moment and works out what the story needs next.
    func finishMoment() {
        guard !moments.isEmpty else { return }
        let done = moments.removeFirst()
        diary.event("seen", String("\(done)".prefix { $0 != "(" }))
        switch done {
        case .title:
            if let trouble { toast(nil, trouble) }
            trouble = nil
            if moments.isEmpty { catchUp() }
        case let .create(who):
            progress.created.insert(who)
            home.familyChanged()
            if moments.isEmpty { catchUp() }
        case let .place(id):
            progress.unrevealed.removeAll { $0 == id }
            if moments.isEmpty { catchUp() }
        case let .finale(i):
            progress.finales = max(progress.finales, i + 1)
            progress.pictures[i] = now
            moments.insert(.note(i), at: 0)
        case .note:
            home.relight()
            if engine.chapterDone, book.chapters.indices.contains(state.chapter + 1) {
                send(.startNextChapter)
                isShowtime = true
                home.chapterChanged()
                after(3.7) { self.catchUp(); self.isShowtime = false }
            } else {
                after(0.8) { self.toast(nil, "The house stays open. Stay as long as you like.") }
            }
        default: if moments.isEmpty { catchUp() }
        }
        scheduleSave()
    }

    /// Whatever part of the story hasn't been shown yet. Works from the save, so nothing is lost if the app closes.
    func catchUp() {
        guard moments.isEmpty else { return }
        if let waiting = progress.unrevealed.first { return enqueue(.place(waiting)) }
        if engine.chapterDone, progress.finales <= state.chapter { return enqueue(.finale(state.chapter)) }
        if engine.chapterDone, book.chapters.indices.contains(state.chapter + 1) {
            send(.startNextChapter)
            home.chapterChanged()
        }
        guard progress.opened <= state.chapter else { return }
        let chapter = Story.chapters[state.chapter]
        progress.opened = state.chapter + 1
        if !chapter.opening.isEmpty { enqueue(.talk(chapter.opening)) }
        if state.chapter == 4 { family.child.look.build = .child }
        for who in chapter.arrives { enqueue(.create(who)) }
        enqueue(.talk(chapter.welcome))
        home.refreshMarkers()
    }

    // MARK: Post

    var hasPost: Bool { !state.dailyClaimedToday }

    func openPost() {
        if hasPost { sheet = .daily } else { toast(nil, "Nothing new in the postbox.") }
    }

    /// Things found for the first time whose present hasn't been opened.
    var unopened: [ItemID] { state.seen.filter { !state.claimed.contains($0) && !book.specialChains.contains(book[$0].chain) } }

    func openAllFinds() { for id in unopened { send(.claimDiscovery(id)) } }

    /// Family members who live here by now.
    var residents: [PersonID] {
        var list: [PersonID] = []
        for (i, chapter) in Story.chapters.enumerated() where i <= state.chapter {
            for who in chapter.arrives where !list.contains(who) && progress.created.contains(who) { list.append(who) }
        }
        return list
    }

    // MARK: BoardHost

    func dropped(_ spot: Spot, at point: CGPoint) -> Bool {
        let p = CGPoint(x: point.x, y: board.size.height - point.y)
        guard let cupboard = anchors[.storage], cupboard.insetBy(dx: -30, dy: -34).contains(p) else { return false }
        guard state.storage.contains(where: { $0 == nil }) else { return false }
        send(.stow(spot, slot: nil))
        return true
    }

    func anchor(_ place: BoardAnchor) -> CGPoint {
        let id: AnchorID = switch place {
        case .storage: .storage
        case .doorstep: .doorstep
        case let .wish(i): .wish(i)
        case let .project(p): .project(p)
        case .coins: .coins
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

    func save() { saves.write(SaveFile(state: state, family: family, settings: settings, progress: progress, music: programme.memory)) }

    func startOver() {
        saves.erase()
        engine = Engine(book: World.book, seed: UInt64.random(in: 1...UInt64.max), now: now)
        family = Family()
        progress = StoryProgress()
        inFlight = [:]
        selected = nil
        sheet = nil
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
            guard let spot = state.cells.indices.first(where: { state.cells[$0].cover == .open && state.cells[$0].piece == nil }) ?? state.cells.indices.first(where: { state.cells[$0].cover == .covered }) else { return }
            let charges = engine.maxCharges(id)
            state.cells[spot] = CellState(cover: .open, piece: Piece(id: state.nextID, item: id, charges: charges))
            if name.hasPrefix("~") { state.cells[spot].piece?.bubbleUntil = now.addingTimeInterval(book.balance.bubbleLife) }
            state.nextID += 1
        }
        engine = Engine(book: book, state: state)
        board.rebuild()
        diary.begin(state, at: now)
    }

    /// Replaces the whole game, for scenarios and tests.
    func load(_ save: SaveFile) {
        engine = Engine(book: World.book, state: save.state)
        family = save.family
        progress = save.progress
        inFlight = [:]
        selected = nil
        sheet = nil
        moments = []
        toasts = []
        board.rebuild()
        home.rebuild()
        diary.begin(state, at: now)
    }
}
