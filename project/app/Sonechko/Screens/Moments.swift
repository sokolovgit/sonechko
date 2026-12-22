import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

// MARK: Title

/// Her own house from outside, in the light of the real hour. A tap opens the door, and so does waiting.
struct TitleView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var shown = false
    @State private var leaving = false
    @State private var light = Daylight.day
    @State private var words = "a house that grows"

    /// The very first time she opens the door herself.
    private var isFirst: Bool { store.progress.opened == 0 }

    var body: some View {
        let letters: Color = light == .night ? .paper : .ink, halo: Color = light == .night ? Color(Place.sky(store.home.season, light).top) : .paper, door = doorOnScreen, isShort = store.screenSize.height < 760
        ZStack(alignment: .top) {
            Color.clear.contentShape(Rectangle()).onTapGesture(perform: open)
            VStack(spacing: -13) {
                Text("Sonechko").font(.ui(isShort ? 46 : 56, 800)).shadow(color: halo, radius: 0, x: 0, y: 3).shadow(color: halo, radius: 5)
                Text(words).font(.note(isShort ? 23 : 27)).shadow(color: halo, radius: 4)
            }
            .foregroundStyle(letters)
            .scaleEffect(shown || calm ? 1 : 0.8).opacity(shown && !leaving ? 1 : 0)
            .padding(.top, isShort ? 6 : 52)
            .allowsHitTesting(false)
            Button(action: open) { Color.clear.contentShape(Rectangle()) }
                .accessibilityLabel(isFirst ? "Move in" : "Go in")
                .frame(width: door.width, height: door.height).position(x: door.midX, y: door.midY)
            if isFirst, shown, !leaving {
                Art(.ornament(.hand), 58).modifier(Bob(on: true)).position(x: door.midX + 24, y: door.midY + 44).allowsHitTesting(false).accessibilityHidden(true)
                Text("It's yours. Tap the door.").font(.ui(17, 700)).foregroundStyle(Color.ink)
                    .padding(.horizontal, 16).padding(.vertical, 9).paper(.paper, radius: 17)
                    .position(x: store.screenSize.width / 2, y: door.maxY + 66).allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            store.home.stepOutside(animated: false)
            light = store.home.light
            if let who = store.home.facade?.greeter { words = store.family.fill(Story.homecoming(who, hour: light.rawValue)) }
            store.remoteControl = { _ in open() }
            withAnimation(.spring(duration: 0.8, bounce: 0.3).delay(0.2)) { shown = true }
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            if !isFirst { open() }
        }
    }

    private func open() {
        guard !leaving else { return }
        withAnimation(.easeOut(duration: 0.25)) { leaving = true }
        store.home.openFront { withAnimation(.easeInOut(duration: 0.4)) { store.finishMoment() } }
    }

    private var doorOnScreen: CGRect {
        let plan = FrontPlan(stage: min(store.state.chapter, 4)), screen = store.screenSize, view = plan.view(on: screen), d = plan.doorFrame
        return CGRect(x: (d.minX - view.centre.x) / view.scale + screen.width / 2, y: (d.minY - view.centre.y) / view.scale + screen.height / 2, width: d.width / view.scale, height: d.height / view.scale)
    }
}

// MARK: Talking

/// People talking, one line at a time. Tap anywhere to go on.
struct TalkView: View {
    @Environment(GameStore.self) private var store
    let lines: [Line]
    /// What everybody is wearing while they talk.
    var occasion = Occasion.home
    let onDone: () -> Void
    @State private var index = 0
    @State private var letters = 0

    var body: some View {
        let line = lines[min(index, lines.count - 1)], text = store.family.fill(line.text)
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.14).ignoresSafeArea().contentShape(Rectangle()).onTapGesture(perform: next)
            VStack(alignment: .leading, spacing: -14) {
                if let who = line.who {
                    HStack(alignment: .bottom, spacing: 0) {
                        if isRight(who) { Spacer() }
                        Face(who, Mood(rawValue: line.mood) ?? .calm, 150, in: occasion)
                            .id("\(who)\(line.mood)")
                            .transition(.scale(scale: 0.86, anchor: .bottom).combined(with: .opacity))
                        if !isRight(who) { Spacer() }
                    }
                    .padding(.horizontal, 18)
                }
                VStack(alignment: .leading, spacing: 4) {
                    if let who = line.who { Text(store.family.name(who)).font(.ui(15, 800)).foregroundStyle(Color(Hue.terracotta.deep)) }
                    ZStack(alignment: .topLeading) {
                        Text(text).opacity(0)
                        // Letters come one by one, and never fade in or out.
                        Text(String(text.prefix(letters))).contentTransition(.identity)
                    }
                    .font(line.who == nil ? .note(25) : .ui(20, 600)).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .topLeading)
                    HStack {
                        Button("Skip") {
                            store.diary.event("skip", "\(lines.count - index) lines")
                            onDone()
                        }.font(.ui(14, 600)).foregroundStyle(Color.soft).frame(minWidth: 44, minHeight: 30, alignment: .leading)
                        Spacer()
                        Art(.next, 18).modifier(Bob(on: true))
                    }
                }
                .padding(18)
                .paper(.paper, radius: 24, weight: 2, lift: 4)
                .padding(.horizontal, 12)
                .onTapGesture(perform: next)
            }
            .padding(.bottom, 26)
        }
        .task(id: index) { await type(text, cat: line.who == .cat) }
        .accessibilityElement(children: .contain)
        // line: the same as a tap
        .onAppear { let other = store.remoteControl; store.remoteControl = { words in if words.first == "line" { next() } else { other?(words) } } }
    }

    private func isRight(_ who: PersonID) -> Bool { who == .b || who == .child }

    private func type(_ text: String, cat: Bool) async {
        if cat { store.sound.play("meow", volume: 0.8) } else { store.fire(.page) }
        while letters < text.count {
            letters += 1
            try? await Task.sleep(for: .seconds(0.018))
            if Task.isCancelled { return }
        }
    }

    private func next() {
        let text = store.family.fill(lines[index].text)
        if letters < text.count {
            letters = text.count
        } else if index + 1 < lines.count {
            // The next line starts empty in the same moment it comes, or it would show whole for a frame.
            letters = 0
            withAnimation(.spring(duration: 0.3, bounce: 0.3)) { index += 1 }
        } else {
            onDone()
        }
    }
}

// MARK: Placing a finished piece

struct PlaceView: View {
    @Environment(GameStore.self) fileprivate var store
    let id: ProjectID
    fileprivate enum Step { case choose, build, talk }
    @State fileprivate var step = Step.choose
    @State fileprivate var choice = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            if step == .choose {
                VStack(spacing: 14) {
                    Text("How should it look?").font(.ui(21, 800)).foregroundStyle(Color.ink)
                    OfferPicker(piece: piece, selected: choice) { i in
                        choice = i
                        store.home.tryOn(id, piece.offers[i])
                    }
                    Text("Tap it later to change its shape, wood and colours.\nWalls and floors too.").font(.ui(13, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                    InkButton(title: "Build it", icon: .paint, size: 20, action: build)
                }
                .padding(18)
                .paper(.paper, radius: 28, weight: 2, lift: 4)
                .padding(.horizontal, 10).padding(.bottom, 18)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if step == .talk, let story = Story.projects[id] {
                TalkView(lines: story.done) {
                    store.home.focus(on: store.book.chapterIndex(of: id))
                    store.finishMoment()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .onAppear {
            store.remoteControl = { words in
                if words.first == "style", let i = Int(words.last ?? "") { choice = i; store.home.tryOn(id, piece.offers[i]) } else { build() }
            }
            store.home.beginPlacing(id)
            store.after(0.5) { if step == .choose { store.home.tryOn(id, piece.offers[choice]) } }
        }
    }
}

private extension PlaceView {
    var piece: Furnishing { Furnishing.byProject[id.rawValue]! }

    func build() {
        store.restyle(id, piece.offers[choice], quietly: true)
        withAnimation(.easeIn(duration: 0.2)) { step = .build }
        Task {
            await store.home.build(id, by: store.book.projects[id]?.person ?? .a)
            withAnimation { step = .talk }
        }
    }
}

// MARK: Level up

struct LevelUpView: View {
    @Environment(GameStore.self) private var store
    let level: Int, reward: Reward
    @State private var shown = false
    @State private var leaving = false
    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.38 : 0).ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Rays().fill(Color(Hue.sunshine).opacity(0.5)).frame(width: 330, height: 330).rotationEffect(.degrees(shown ? 40 : 0)).animation(.linear(duration: 14), value: shown)
                    Art(.star, 190)
                    Text("\(level)").font(.ui(64, 800)).foregroundStyle(Color.ink).offset(y: 10)
                }
                .frame(height: 220)
                .scaleEffect(shown ? 1 : 0.2)
                VStack(spacing: 14) {
                    Text("Level \(level)!").font(.ui(30, 800)).foregroundStyle(Color.ink)
                    RewardStrip(reward: reward, size: 30)
                    if !reward.items.isEmpty { Text("Parcels are waiting on the doorstep.").font(.ui(14, 500)).foregroundStyle(Color.soft) }
                    InkButton(title: "Lovely", size: 20, cue: .gift) { collect() }
                }
                .padding(22)
                .paper(.paper, radius: 28, weight: 2, lift: 4)
                .scaleEffect(shown ? 1 : 0.6).opacity(shown ? 1 : 0)
            }
            .offset(y: leaving ? 60 : 0).opacity(leaving ? 0 : 1)
        }
        .onAppear {
            store.remoteControl = { _ in collect() }
            store.fire(.levelUp)
            withAnimation(.spring(duration: 0.6, bounce: 0.45)) { shown = true }
            store.fx.confetti(store.art.texture(.ornament(.petal), 14), tones: confettiTones)
        }
    }

    private func collect() {
        guard !leaving else { return }
        withAnimation(.easeIn(duration: 0.22)) { leaving = true; shown = false }
        store.handOver(reward, from: CGPoint(x: store.screenSize.width / 2, y: store.screenSize.height * 0.58))
        store.after(0.24) { store.finishMoment() }
    }
}

let confettiTones: [UIColor] = [Hue.terracotta, Hue.sunshine, Hue.teal, Hue.rose, Hue.leaf, Hue.lilac].map { UIColor(cgColor: $0.cg) }

struct Rays: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), n = 12
        for i in 0..<n {
            let a = CGFloat(i) / CGFloat(n) * 2 * .pi, w = CGFloat.pi / CGFloat(n) * 0.55
            p.move(to: c)
            p.addLine(to: CGPoint(x: c.x + cos(a - w) * r.width / 2, y: c.y + sin(a - w) * r.width / 2))
            p.addLine(to: CGPoint(x: c.x + cos(a + w) * r.width / 2, y: c.y + sin(a + w) * r.width / 2))
            p.closeSubpath()
        }
        return p
    }
}

// MARK: The end of a chapter

struct FinaleView: View {
    @Environment(GameStore.self) private var store
    let chapter: Int
    @State private var showsPicture = false
    /// Covers the moment when the light changes.
    @State private var curtain = 1.0
    var body: some View {
        ZStack {
            Color.linen.opacity(curtain).ignoresSafeArea()
            if showsPicture {
                Color.black.opacity(0.4).ignoresSafeArea()
                VStack(spacing: 18) {
                    ChapterPicture(chapter: chapter, width: 290).rotationEffect(.degrees(-2.5))
                    VStack(spacing: 12) {
                        Text("\(store.book.chapters[chapter].title) is finished").font(.ui(22, 800)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                        RewardStrip(reward: store.book.chapters[chapter].reward, size: 26)
                        InkButton(title: "Into the album", icon: .album, size: 19, cue: .page) { withAnimation { store.finishMoment() } }
                    }
                    .padding(20)
                    .paper(.paper, radius: 26, weight: 2, lift: 4)
                }
                .transition(.scale(scale: 0.7).combined(with: .opacity))
            } else {
                TalkView(lines: Story.chapters[chapter].finale) {
                    store.fire(.chapter)
                    store.fx.confetti(store.art.texture(.ornament(.petal), 14), tones: confettiTones, count: 140)
                    withAnimation(.spring(duration: 0.6, bounce: 0.35)) { showsPicture = true }
                }
            }
        }
        .onAppear {
            store.remoteControl = { _ in showsPicture = true }
            store.home.focus(on: chapter)
            store.after(0.05) {
                store.home.relight(chapter == 2 ? .night : .evening)
                store.home.gather(in: chapter)
                withAnimation(.easeOut(duration: 0.9)) { curtain = 0 }
            }
        }
    }
}

/// The room as it was when the chapter ended, like a photograph.
struct ChapterPicture: View {
    @Environment(GameStore.self) private var store
    let chapter: Int, width: CGFloat
    var body: some View {
        VStack(spacing: 8) {
            RoomPicture(room: chapter, width: width - 24, evening: store.progress.evenings[chapter])
                .clipShape(RoundedRectangle(cornerRadius: 4))
            Text(Story.chapters[chapter].caption).font(.note(width * 0.085)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(12).padding(.bottom, 4)
        .frame(width: width)
        .background(Color.white)
        .overlay(InkEdge(radius: 4, weight: 1.6).fill(Color.ink))
        .shadow(color: .black.opacity(0.2), radius: 6, y: 4)
    }
}

/// A still of a room with the family in it, as it is or as it was on an evening she remembers.
struct RoomPicture: View {
    @Environment(GameStore.self) private var store
    let room: Int, width: CGFloat
    var evening: Evening?

    private var house: House { evening?.house ?? store.house }
    private var family: Family { evening?.family ?? store.family }

    var body: some View {
        let size = Place.size(room), k = width / size.width
        let season: Season = [.spring, .summer, .autumn, .winter, .spring][room]
        let placed = Furnishing.all.filter { $0.room == room && store.engine.isPlaced(ProjectID($0.project)) && $0.project != "wallpaper" }
        let order = placed.sorted { rank($0) < rank($1) }
        ZStack(alignment: .topLeading) {
            if room == 4 {
                Color(0xA9D3E0 as Tone)
                Art(.garden(season, .day, stage: 9), width)
            } else {
                Art(.room(room, house.wall(room), house.floor(room), season, .day), width)
            }
            if let quilt = house.quilt, quilt.room == room {
                let size = Quilt.size(house.scraps.count)
                Art(.quilt(house.scraps.map(\.cloth)), size.width * k).offset(x: (quilt.x - size.width / 2) * k, y: (quilt.y - size.height / 2) * k)
            }
            ForEach(house.pictures.filter { $0.room == room }) { p in
                Art(.drawing(p.drawing, framed: true), Picture.width * k).offset(x: (p.x - Picture.width / 2) * k, y: (p.y - Picture.width / 2) * k)
            }
            ForEach(order, id: \.project) { f in
                Art(.furniture(f.project, house.finish(f), 0, bare: house.bare(f)), f.canvas.width * k)
                    .scaleEffect(x: house.shifts[ProjectID(f.project)]?.flipped == true ? -1 : 1)
                    .offset(x: (house.spot(f).x - f.canvas.width / 2) * k, y: (house.spot(f).y - f.canvas.height + f.bleed) * k)
            }
            ForEach(house.things.filter { $0.perch?.room == room }) { thing in
                let perch = thing.perch!, at = house.spot(perch), w = perch.width(of: thing.item)
                Art(house.sprite(thing, family, cast), w * k).offset(x: (at.x - w / 2) * k, y: (at.y - (perch.kind == .hang ? 0 : w * 0.94)) * k)
            }
            ForEach(Array(cast.enumerated()), id: \.offset) { i, who in
                let x = size.width * (0.5 + (CGFloat(i) - CGFloat(cast.count - 1) / 2) * (room == 4 ? 0.1 : 0.19)), y = size.height - (room == 4 ? 150 : 12)
                guest(who, waves: i.isMultiple(of: 2), k).offset(x: x * k, y: y * k)
            }
        }
        .frame(width: width, height: size.height * k, alignment: .topLeading)
        .clipped()
        .drawingGroup()
        .accessibilityHidden(true)
    }

    /// Dressed for best, standing with the feet at the corner of a frame without size.
    private func guest(_ who: PersonID, waves: Bool, _ k: CGFloat) -> some View {
        let model = family.model(who, .best), unit = who == .cat ? FigureResident.catUnit : FigureResident.personUnit, box = Crop.whole.box(model)
        return Group {
            if let image = ArtStore.shared.still(.somebody(model, .happy, heading: 0, .whole, act: waves ? .wave : .idle), box.width * unit * k) {
                Image(decorative: image, scale: ArtStore.shared.scale).resizable().frame(width: box.width * unit * k, height: box.height * unit * k).offset(y: -box.minY * unit * k)
            }
        }
        .frame(width: 0, height: 0, alignment: .bottom)
    }

    private var cast: [PersonID] { [[.a, .b], [.a, .b, .cat], [.a, .b, .cat, .child], [.a, .b, .gran, .child, .cat], [.a, .b, .gran, .child, .cat]][room] }
    private func rank(_ f: Furnishing) -> CGFloat { f.layer == .wall ? f.y - 2000 : f.layer == .floor ? -1000 : f.layer == .hanging ? 2000 : f.y }
}

// MARK: The ladybug's note

struct NoteView: View {
    @Environment(GameStore.self) private var store
    let chapter: Int
    @State private var landed = false
    @State private var open = false
    var body: some View {
        ZStack {
            Color.black.opacity(open ? 0.45 : 0.12).ignoresSafeArea()
            if open {
                VStack(spacing: 18) {
                    NotePaper(chapter: chapter)
                    InkButton(title: store.book.chapters.indices.contains(chapter + 1) ? "Keep it safe" : "Keep it forever", icon: .heart, size: 19, cue: .heart) {
                        withAnimation { store.finishMoment() }
                    }
                }
                .transition(.scale(scale: 0.3).combined(with: .opacity))
            } else {
                VStack(spacing: 8) {
                    TimelineView(.periodic(from: .now, by: 0.07)) { t in
                        let f = Int(t.date.timeIntervalSinceReferenceDate / 0.07) % 8
                        Art(.ladybug(open: landed ? 0 : 10, f), 92)
                    }
                    if landed {
                        Text("She's sitting on something.").font(.ui(17, 700)).foregroundStyle(Color.ink)
                            .padding(.horizontal, 14).padding(.vertical, 8).paper(.paper, radius: 16)
                    }
                }
                .offset(x: landed ? 0 : -260, y: landed ? 0 : -330)
                .contentShape(Rectangle())
                .onTapGesture {
                    guard landed else { return }
                    store.fire(.unwrap)
                    withAnimation(.spring(duration: 0.5, bounce: 0.35)) { open = true }
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("A ladybug sitting on a note")
            }
        }
        .onAppear {
            store.remoteControl = { _ in withAnimation { open = true } }
            withAnimation(.easeOut(duration: 1.6)) { landed = true }
            store.after(1.6) { store.fire(.ladybug) }
        }
    }
}

struct NotePaper: View {
    let chapter: Int
    var body: some View {
        Text(Notes.text(chapter)).font(.note(27)).foregroundStyle(Color(0x4A5A78 as Tone)).lineSpacing(5)
            .multilineTextAlignment(.leading)
            .padding(26).frame(width: 310, alignment: .leading)
            .background {
                ZStack {
                    Color(0xFFFDF4 as Tone)
                    Canvas { c, s in for y in stride(from: CGFloat(48), to: s.height, by: 33) { c.fill(Path(CGRect(x: 14, y: y, width: s.width - 28, height: 1)), with: .color(Color(0xBFD4DC as Tone).opacity(0.7))) } }
                }
            }
            .overlay(InkEdge(radius: 5, weight: 1.6, seed: 4).fill(Color.ink))
            .overlay(alignment: .topTrailing) { Art(.ladybug(open: 0, 0), 38).rotationEffect(.degrees(24)).offset(x: 10, y: -14) }
            .rotationEffect(.degrees(1.5))
            .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
    }
}
