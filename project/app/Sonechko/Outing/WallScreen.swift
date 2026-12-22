import HearthCore
import HearthInk
import HearthOuting
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Behind the school: the wall, the two who came along, the pit, and whatever has come out of it.
struct WallScreen: View {
    @Environment(GameStore.self) private var store
    let day: Afternoon
    @State private var hole = CGRect.zero

    private var isPosing: Bool { day.step == .goodbye }
    private var isTalking: Bool { if case .talk = day.step { true } else { false } }
    /// The phones with a button below the screen. Everybody is a little smaller there, so there's still room for what they say.
    static func isSmall(_ height: CGFloat) -> Bool { height < 740 }

    var body: some View {
        ZStack {
            BehindTheSchool(step: day.progress, season: day.season, ground: hole.minY)
            if day.step == .choose {
                CompanionPicker(day: day).transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                afternoon.transition(.opacity)
            }
            VStack {
                HStack(spacing: 8) {
                    if day.step != .choose, !isPosing { IconButton(icon: .house, label: "Go home. Everything stays as it is", size: 46, cue: .close) { store.go(.home) } }
                    if day.step == .dig { PitTag(day: day).transition(.opacity) }
                    Spacer()
                    if store.remark == nil { RemarkButton(size: 40) }
                }
                .padding(.horizontal, 12)
                Spacer()
            }
        }
        .onAppear { store.after(0.6) { day.moveOn() } }
    }

    private var afternoon: some View {
        let isSmall = Self.isSmall(store.screenSize.height)
        return ZStack {
            VStack(spacing: 5) {
                Color.clear.frame(minHeight: isSmall ? 236 : 190, maxHeight: .infinity)
                Color.clear
                    .aspectRatio(DigScene.ratio(day.outing.book.rules, .wall), contentMode: .fit)
                    .padding(.horizontal, -6)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { rect in
                        hole = rect
                        day.pit.layout(in: rect)
                    }
                    .layoutPriority(1)
                FindsRow(day: day)
                WallInfo(day: day)
            }
            .padding(.bottom, isSmall ? 6 : -8)
            .opacity(isPosing || isTalking ? 0 : 1)
            Stage(day.pit, hotArea: day.step == .dig ? CGRect(x: 0, y: hole.minY - 108, width: 2000, height: hole.height + 108) : .zero).ignoresSafeArea().accessibilityHidden(true)
            if day.step == .dig, hole.width > 0 { Bubbles(day: day, ground: hole.minY).ignoresSafeArea().transition(.opacity) }
            switch day.step {
            case .talk: TalkView(lines: day.talk, occasion: .out) { day.finishTalk() }.id(day.talk.first?.text).transition(.opacity)
            case let .find(id): FindView(day: day, id: id).id(id).ignoresSafeArea().transition(.opacity)
            case .goodbye: GoodbyeView(day: day, ground: hole.minY).transition(.opacity)
            default: EmptyView()
            }
        }
    }
}

/// The school and the wall. The grass begins at `ground`, where everybody stands.
private struct BehindTheSchool: View {
    @Environment(GameStore.self) private var store
    let step: Int, season: Season, ground: CGFloat
    @State private var picture: CGImage?

    private struct Look: Equatable { let step: Int, season: Season, width: CGFloat }

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / Place.wallSize.width, top = ground > 0 ? ground - Place.wallGround * k : 0
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color(Place.sky(season, .day).top), Color(Place.lawn(season, .day))], startPoint: UnitPoint(x: 0.5, y: 0.3), endPoint: UnitPoint(x: 0.5, y: 0.42))
                if let picture {
                    Image(decorative: picture, scale: 1).resizable()
                        .frame(width: g.size.width, height: Place.wallSize.height * k)
                        .id(step).transition(.opacity)
                        .offset(y: min(0, top))
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .top)
            .clipped()
            .task(id: Look(step: step, season: season, width: g.size.width)) {
                guard g.size.width > 10, let new = await store.art.picture(.wall(.place(step, season)), g.size.width) else { return }
                withAnimation(.easeInOut(duration: picture == nil ? 0.2 : 1.1)) { picture = new }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Where she is, and how many pits this afternoon has.
private struct PitTag: View {
    let day: Afternoon
    var body: some View {
        let now = day.outing.state.pit, pits = day.outing.visit.pits, title = day.outing.pit?.title ?? OldWall.title
        HStack(spacing: 8) {
            Text(title).font(.ui(16, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 3) { ForEach(pits.indices, id: \.self) { i in Art(.wall(.mark(i < now ? .done : i == now ? .now : .later)), 25) } }
        }
        .padding(.horizontal, 11).frame(height: 44)
        .paper(.paper, radius: 15, weight: 1.5, lift: 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), pit \(now + 1) of \(pits.count)")
    }
}

// MARK: Who asks for what

private struct Bubbles: View {
    let day: Afternoon
    let ground: CGFloat
    var body: some View {
        GeometryReader { g in
            ForEach(0..<2, id: \.self) { side in
                if let request = day.request(day.bubbles[side]) {
                    AskBubble(day: day, request: request, side: side, screen: g.size.width)
                        .frame(width: g.size.width, height: max(0, ground - (WallScreen.isSmall(g.size.height) ? 80 : 98)), alignment: .bottom)
                        .id(request.id)
                        .transition(.asymmetric(insertion: .scale(scale: 0.3, anchor: UnitPoint(x: Afternoon.place(request.asker), y: 1)).combined(with: .opacity), removal: .scale(scale: 0.6).combined(with: .opacity)))
                }
            }
        }
    }
}

/// What somebody needs, with their own words for a while. Tapped when it's all there, it takes everything.
private struct AskBubble: View {
    @Environment(GameStore.self) private var store
    let day: Afternoon, request: Request, side: Int, screen: CGFloat

    /// With words it fills its half of the screen. Afterwards it sits right above whoever asked.
    private func middle(talking: Bool) -> CGFloat {
        let half = screen * (side == 0 ? 0.255 : 0.745), place = Afternoon.place(request.asker), room: CGFloat = 26 + CGFloat(request.needs.count) * 24 + (day.isReady(request) ? 34 : 0)
        guard !talking, (place > 0.5) == (side == 1) || place == 0.5 else { return half }
        return place == 0.5 ? screen / 2 + (side == 0 ? -room : room) * 0.8 : min(screen - room - 6, max(room + 6, screen * place))
    }

    var body: some View {
        let isSmall = WallScreen.isSmall(store.screenSize.height), have = day.outing.readiness(request.needs), ready = day.isReady(request), talks = day.spoken.contains(request.id), who = day.who(asks: request), line = day.line(request), middle = middle(talking: talks), width = screen / 2 - 14
        GeometryReader { g in
            Button { day.touch(request) } label: {
                VStack(spacing: 5) {
                    if talks { Text(line).font(.ui(isSmall ? 12 : 13.5, 600)).foregroundStyle(Color.ink).multilineTextAlignment(.center).lineLimit(6).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true).transition(.opacity.animation(.easeOut(duration: 0.1))) }
                    HStack(spacing: 5) {
                        ForEach(Array(zip(request.needs, have).enumerated()), id: \.offset) { _, need in NeedTile(item: need.0, have: need.1 ? .here : .missing, size: isSmall ? 36 : 42) }
                        if ready { Text("Give").font(.ui(16, 800)).foregroundStyle(Color.ink).padding(.horizontal, 10).frame(height: 34).paper(Color(0xA9C77F as Tone), radius: 12, weight: 1.5, lift: 2).transition(.scale) }
                    }
                }
                .padding(.horizontal, 9).padding(.vertical, 8)
                .frame(maxWidth: talks ? width : nil)
                .background { Balloon(tail: g.size.width * Afternoon.place(request.asker), middle: middle, isReady: ready) }
                .modifier(Bob(on: ready))
            }
            .buttonStyle(Squish(depth: 0.96))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { day.balloons[request.id] = $0 }
            .frame(width: width + 10)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .position(x: middle, y: g.size.height / 2)
            .animation(.spring(duration: 0.35, bounce: 0.3), value: ready)
            .accessibilityLabel("\(store.family.name(who)) would like \(request.needs.map { day.outing.book[$0].name }.formatted())\(ready ? ". It's all there" : "")")
            .accessibilityHint(ready ? "Hands it over" : line)
        }
    }
}

/// Paper with a tail that points at whoever is talking.
private struct Balloon: View {
    /// In points across the screen.
    let tail: CGFloat, middle: CGFloat, isReady: Bool
    var body: some View {
        GeometryReader { g in
            let x = min(g.size.width - 20, max(20, g.size.width / 2 + tail - middle)), lean = min(14, max(-14, g.size.width / 2 + tail - middle - x)), fill = isReady ? Color(0xF2F5DC as Tone) : Color.paper, y = g.size.height
            ZStack(alignment: .topLeading) {
                Color.clear.paper(fill, radius: 17, weight: 1.6, lift: 2.5)
                Path { p in
                    p.move(to: CGPoint(x: x - 8, y: y - 2.5))
                    p.addLine(to: CGPoint(x: x + lean, y: y + 11))
                    p.addLine(to: CGPoint(x: x + 8, y: y - 2.5))
                }
                .fill(fill).overlay { Path { p in
                    p.move(to: CGPoint(x: x - 8, y: y - 1.4))
                    p.addLine(to: CGPoint(x: x + lean, y: y + 11))
                    p.addLine(to: CGPoint(x: x + 8, y: y - 1.4))
                }.stroke(Color.ink, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)) }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Under the pit

/// Undo, a hint, and everything that has come out this afternoon. What's still in the ground here is only an outline.
private struct FindsRow: View {
    @Environment(GameStore.self) private var store
    let day: Afternoon
    var body: some View {
        let hasPairs = !day.outing.pairs.isEmpty, canUndo = day.outing.undoSteps > 0 && !day.isBusy
        HStack(spacing: 6) {
            tool(.icon(.undo), canUndo, "Undo") { day.send(.undo) }
            tool(.icon(.twins), hasPairs, "Show a pair") {
                store.fire(.tap)
                day.pit.hintAtPair(glowing: true)
            }
            Spacer(minLength: 4)
            FindsShelf(day: day)
        }
        .frame(height: 46)
        .padding(.horizontal, 10)
    }

    private func tool(_ sprite: Sprite, _ isOn: Bool, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Art(sprite, 24).frame(width: 46, height: 42).paper(isOn ? .paper : .linen, radius: 14, weight: 1.4, lift: isOn ? 2 : 0).opacity(isOn ? 1 : 0.6)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
    }
}

/// A plank with the finds of this afternoon.
private struct FindsShelf: View {
    @Environment(GameStore.self) private var store
    let day: Afternoon
    var body: some View {
        let outing = day.outing, order = outing.visit.pits.flatMap(\.finds).map(\.id), hidden = outing.state.buried.map(\.id).sorted { order.firstIndex(of: $0)! < order.firstIndex(of: $1)! }
        // Seven of them still have to fit beside the buttons on a narrow phone.
        let size: CGFloat = outing.state.bag.count + hidden.count <= 5 ? 40 : store.screenSize.width < 400 ? 30 : 33
        HStack(spacing: 2) {
            ForEach(outing.state.bag) { find in
                Art(find.isClean ? find.sprite : .wall(.keepsake(find.id.rawValue, .dirty)), size).transition(.scale).accessibilityElement().accessibilityLabel(day.find(find.id).name)
            }
            ForEach(hidden, id: \.self) { id in
                Art(.wall(.keepsake(id.rawValue, .clean)), size).colorMultiply(.black).opacity(0.2).transition(.scale).accessibilityElement().accessibilityLabel("Something that's still in the earth")
            }
        }
        .padding(.horizontal, 8).padding(.bottom, 4)
        .frame(height: 46)
        .background(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 3).fill(Color(Hue.wood)).frame(height: 7).overlay(InkEdge(radius: 3, weight: 1.3).fill(Color.ink)).offset(y: 1)
        }
        .animation(.spring(duration: 0.4, bounce: 0.35), value: outing.state.bag)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { day.shelf = $0 }
    }
}

/// What's selected and what can be done with it. Right of it wait things that had no room.
private struct WallInfo: View {
    @Environment(GameStore.self) private var store
    let day: Afternoon

    var body: some View {
        HStack(spacing: 8) {
            Group {
                if let spot = day.selected, let item = day.outing.item(at: spot) { details(spot, item) } else { Text(message).font(.ui(14, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.center).padding(.horizontal, 12).id(message).transition(.opacity) }
            }
            .frame(maxWidth: .infinity, minHeight: 62, maxHeight: 62)
            .paper(.paper, radius: 18)
            if let piece = day.outing.state.tray.first { tray(piece) }
        }
        .padding(.horizontal, 10)
        .animation(.spring(duration: 0.35, bounce: 0.3), value: day.outing.state.tray.count)
    }

    private func details(_ spot: Spot, _ item: Item) -> some View {
        HStack(spacing: 8) {
            Art(item.id, 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).font(.ui(15, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                Text(item.note).font(.ui(12, 500)).foregroundStyle(Color.soft).lineLimit(3).minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
            if day.outing.isLoose(spot) {
                Button { day.send(.putBack(spot)) } label: {
                    Text("Put back").font(.ui(13.5, 800)).foregroundStyle(Color.ink).padding(.horizontal, 10).frame(height: 44).paper(Color(0xF3C876 as Tone), radius: 13, weight: 1.5, lift: 2)
                }
                .buttonStyle(Squish()).fixedSize()
            }
        }
        .padding(.horizontal, 9)
    }

    /// What helps right now, said in the order she needs it.
    private var message: String {
        let outing = day.outing, cells = outing.state.cells
        if let spot = day.selected, cells.indices.contains(spot) {
            let isOver = outing.state.buried.contains { $0.cells.contains(spot) }
            guard cells[spot].earth > 0 else { return "Something's stuck here. It comes out once all the earth above it is gone." }
            if isOver { return "Bits of old pots, and lots of them. Something is right here." }
            if outing.hasCrumbs(spot) { return "Bits of old pots. Something lies beside this." }
            return cells[spot].earth > 2 ? "Deep earth. Merge right beside it, and a layer comes loose." : "Earth. Merge right beside it, and it comes loose."
        }
        guard outing.state.postcards.isEmpty, outing.state.pit == 0 else { return "Tap something to see what it is." }
        if outing.state.seen.isEmpty { return "Tap the tool roll and the sieve. There's always more in there." }
        if outing.requests.contains(where: day.isReady) { return "Tap the bubble to hand it over." }
        if outing.state.bag.isEmpty, cells.map(\.earth).reduce(0, +) == outing.pit.map({ $0.earth.reduce(0, +) * outing.book.rules.columns }) { return "Put two of the same together, right beside the earth. A layer comes loose." }
        return "The light bits in the earth show where something lies."
    }

    private func tray(_ piece: Piece) -> some View {
        let more = day.outing.state.tray.count
        return Button { day.send(.takeFromTray(0)) } label: {
            Art(piece.item, 46).frame(width: 62, height: 62).paper(Color(0xE8CFA4 as Tone), radius: 16)
                .overlay(alignment: .topTrailing) { if more > 1 { CountBadge(count: more).offset(x: 5, y: -5) } }
        }
        .buttonStyle(Squish())
        .transition(.scale)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { day.tray = $0 }
        .accessibilityLabel("On the side: \(day.outing.book[piece.item].name)")
        .accessibilityHint("Puts it on the board")
    }
}

extension Keepsake {
    /// On a shelf, with the colour she chose.
    var sprite: Sprite { .wall(.keepsake(id.rawValue, seam.map { .mended($0.paint) } ?? .clean)) }
}
