import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

struct BoardScreen: View {
    @Environment(GameStore.self) private var store
    @State private var tray = CGRect.zero

    var body: some View {
        ZStack {
            Backdrop().ignoresSafeArea()
            VStack(spacing: 6) {
                Hud()
                WishRow().zIndex(2)
                Color.clear
                    .aspectRatio(7.32 / 9.32, contentMode: .fit)
                    .padding(.horizontal, 5)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { rect in
                        tray = rect
                        store.anchors[.board] = rect
                        store.board.layout(in: rect)
                    }
                ToolRow()
                BottomBar()
            }
            .padding(.top, 2).padding(.bottom, -12)
            Stage(store.board, hotArea: store.storageOpen ? .zero : tray).ignoresSafeArea()
            if tray.width > 0 { LuckyBar().position(x: tray.midX, y: tray.minY - 4).ignoresSafeArea() }
            if store.storageOpen { StorageDrawer() }
            CoachLayer(tray: tray)
        }
    }
}

/// A quiet patterned cloth behind the board, in the season's colour.
struct Backdrop: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let tones: [(Tone, Tone)] = [(0xDDE5C6, 0xC7D4A8), (0xF5DDB5, 0xEBC98F), (0xEFCBAE, 0xE2AF8A), (0xCBD8DF, 0xB1C5CF), (0xF2D3CB, 0xE6B9AE)]
        let (base, accent) = tones[min(store.state.chapter, 4)]
        Canvas { c, size in
            c.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(base)))
            var row = 0
            for y in stride(from: CGFloat(10), to: size.height + 30, by: 30) {
                for x in stride(from: CGFloat(row.isMultiple(of: 2) ? 6 : 27), to: size.width + 20, by: 42) {
                    c.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: .color(Color(accent).opacity(0.65)))
                    c.fill(Path(ellipseIn: CGRect(x: x + 18, y: y + 12, width: 3, height: 3)), with: .color(Color(accent).opacity(0.5)))
                }
                row += 1
            }
        }
        .drawingGroup()
    }
}

/// Time left in the lucky minute.
private struct LuckyBar: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        if store.state.luckyUntil != nil {
            TimelineView(.animation(minimumInterval: 0.05)) { _ in
                let left = max(0, store.state.luckyUntil?.timeIntervalSince(store.now) ?? 0)
                HStack(spacing: 8) {
                    Art(.ladybug(open: 0, 0), 26)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.linen)
                        Capsule().fill(Color(left < 10 ? Hue.terracotta : Hue.honey)).frame(width: max(8, 128 * left / 60))
                        InkEdge(radius: 8, weight: 1.4).fill(Color.ink)
                    }
                    .frame(width: 128, height: 14)
                    Text("\(Int(left.rounded(.up)))").font(.ui(17, 800)).foregroundStyle(Color.ink).monospacedDigit().frame(width: 26)
                }
                .padding(.horizontal, 12).padding(.vertical, 4)
                .paper(Color(0xFFF0C4 as Tone), radius: 16)
                .scaleEffect(left < 10 && Int(left * 2).isMultiple(of: 2) ? 1.05 : 1)
            }
            .allowsHitTesting(false)
            .transition(.scale)
            .accessibilityLabel("Lucky minute")
        }
    }
}

// MARK: Wishes

struct WishRow: View {
    @Environment(GameStore.self) private var store

    private enum Entry: Identifiable {
        case doorstep, project(Project), wish(Wish)
        var id: String {
            switch self {
            case .doorstep: "doorstep"
            case let .project(p): "p.\(p.id)"
            case let .wish(w): "w.\(w.id)"
            }
        }
    }

    private var entries: [Entry] {
        let projects = store.engine.openProjects, wishes = store.state.wishes
        func ready(_ needs: [ItemID]) -> Bool { store.engine.spots(for: needs) != nil }
        var list: [Entry] = store.state.doorstep.isEmpty ? [] : [.doorstep]
        list += projects.filter { ready($0.needs) }.map(Entry.project)
        list += wishes.filter { ready($0.needs) }.map(Entry.wish)
        list += projects.filter { !ready($0.needs) }.map(Entry.project)
        list += wishes.filter { !ready($0.needs) }.map(Entry.wish)
        return list
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(entries) { entry in
                    Group {
                        switch entry {
                        case .doorstep: DoorstepCard()
                        case let .project(p): AskCard(who: p.person, needs: p.needs, reward: p.reward, anchor: .project(p.id), isProject: true, onGive: { store.send(.giveProject(p.id)) }, onOpen: { store.sheet = .project(p.id) })
                        case let .wish(w): AskCard(who: w.person, needs: w.needs, reward: w.reward, anchor: .wish(w.id), isProject: false, onGive: { store.send(.giveWish(w.id)) }, onOpen: { openWish(w) })
                        }
                    }
                    .transition(.asymmetric(insertion: .scale(scale: 0.4).combined(with: .opacity), removal: .move(edge: .top).combined(with: .opacity)))
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 4)
            .animation(.spring(duration: 0.45, bounce: 0.25), value: entries.map(\.id))
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .frame(height: 120)
    }

    private func openWish(_ w: Wish) { store.sheet = .wish(w.id) }
}

/// One person asking for something. Items tick off one by one; when all are there, the card turns green.
private struct AskCard: View {
    @Environment(GameStore.self) private var store
    let who: PersonID, needs: [ItemID], reward: Reward, anchor: AnchorID, isProject: Bool
    let onGive: () -> Void, onOpen: () -> Void

    var body: some View {
        let have = store.engine.readiness(needs), ready = have.allSatisfy(\.self)
        let tile: CGFloat = needs.count > 3 ? 36 : 43
        Button {
            store.fire(.tap)
            if ready { onGive() } else { onOpen() }
        } label: {
            VStack(spacing: 2) {
                HStack(alignment: .bottom, spacing: 1) {
                    Face(who, ready ? .love : .happy, 52)
                    HStack(spacing: 3) {
                        ForEach(Array(zip(needs, have).enumerated()), id: \.offset) { _, need in NeedTile(item: need.0, have: need.1, size: tile) }
                    }
                }
                ZStack {
                    if ready {
                        Text(isProject ? "Build it!" : "Give").font(.ui(16, 800)).foregroundStyle(Color.ink)
                            .frame(maxWidth: .infinity).frame(height: 30)
                            .paper(Color(0xA9C77F as Tone), radius: 12, weight: 1.5, lift: 2)
                    } else {
                        HStack(spacing: 3) {
                            if isProject { Art(.house, 18) }
                            RewardStrip(reward: reward, size: 17, compact: true)
                        }
                        .frame(height: 30)
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 7).padding(.vertical, 6)
            .frame(height: 112)
            .paper(isProject ? Color(0xFFEBC0 as Tone) : .paper, radius: 18)
            .modifier(Bob(on: ready))
        }
        .buttonStyle(Squish(depth: 0.96))
        .anchor(anchor, store)
        .accessibilityLabel("\(store.family.name(who)) would like \(needs.map { store.book[$0].name }.formatted())\(ready ? ", ready" : "")")
    }
}

/// A gentle bounce for things that are ready.
struct Bob: ViewModifier {
    let on: Bool
    @State private var up = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(on && up ? 1.025 : 1)
            .offset(y: on && up ? -2.5 : 0)
            .onAppear { withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) { up = true } }
    }
}

struct NeedTile: View {
    @Environment(GameStore.self) private var store
    let item: ItemID, have: Bool
    var size: CGFloat = 44
    var body: some View {
        Art(item, size * 0.86)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.26).fill(have ? Color(0xDCE8C2 as Tone) : .linen))
            .overlay(alignment: .bottomTrailing) { if have { Art(.ornament(.tick), size * 0.38).offset(x: 3, y: 3).transition(.scale) } }
            .animation(.spring(duration: 0.3, bounce: 0.5), value: have)
    }
}

struct RewardStrip: View {
    let reward: Reward
    var size: CGFloat = 22
    var compact = false
    var body: some View {
        HStack(spacing: compact ? 4 : 9) {
            ForEach(Array(parts.prefix(compact ? 3 : 9).enumerated()), id: \.offset) { _, p in
                HStack(spacing: 1.5) {
                    Art(p.0, size)
                    Text("\(p.1)").font(.ui(size * 0.78, 700)).foregroundStyle(Color.ink)
                }
            }
            ForEach(Array(reward.items.prefix(compact ? 1 : 6).enumerated()), id: \.offset) { _, id in
                Art(id.rawValue.hasPrefix("?") ? .icon(.gift) : .item(id.rawValue), size * 1.15)
            }
        }
        .fixedSize()
    }
    private var parts: [(Icon, Int)] {
        [(.coins, reward.coins), (.gems, reward.gems), (.star, compact ? 0 : reward.xp), (.energy, reward.energy)].filter { $0.1 > 0 }
    }
}

/// Deliveries waiting outside until there's room on the board.
private struct DoorstepCard: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        if let first = store.state.doorstep.first {
            Button { store.send(.takeFromDoorstep) } label: {
                VStack(spacing: 2) {
                    Art(first.item, 54)
                    Text("Doorstep").font(.ui(13, 700)).foregroundStyle(Color.ink)
                    Text("Tap to take").font(.ui(11, 500)).foregroundStyle(Color.soft)
                }
                .padding(.horizontal, 8)
                .frame(height: 112)
                .paper(Color(0xDDEBEA as Tone), radius: 18)
                .overlay(alignment: .topTrailing) { if store.state.doorstep.count > 1 { CountBadge(count: store.state.doorstep.count).offset(x: 5, y: -5) } }
                .modifier(Bob(on: true))
            }
            .buttonStyle(Squish())
            .anchor(.doorstep, store)
            .accessibilityLabel("Doorstep: \(store.state.doorstep.count) things waiting")
        }
    }
}

// MARK: Tools

/// Small helpers between the board and the bar, within reach of a thumb.
private struct ToolRow: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let pairs = store.engine.pairs.count
        HStack(spacing: 7) {
            Tool(.undo, "Undo", isOn: store.engine.canUndo) { store.send(.undo) }
            Tool(.twins, pairs == 0 ? "All matched" : pairs == 1 ? "1 pair" : "\(pairs) pairs", isOn: pairs > 0) {
                store.fire(.tap)
                store.board.hintAtPair(glowing: true)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 38)
        .padding(.horizontal, 10)
    }
}

private struct Tool: View {
    let icon: Icon, title: String, isOn: Bool, action: () -> Void
    init(_ icon: Icon, _ title: String, isOn: Bool, action: @escaping () -> Void) {
        self.icon = icon
        self.title = title
        self.isOn = isOn
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Art(icon, 22)
                Text(title).font(.ui(13.5, 700)).foregroundStyle(Color.ink).contentTransition(.numericText())
            }
            .padding(.leading, 8).padding(.trailing, 11).frame(height: 36)
            .paper(isOn ? .paper : .linen, radius: 13, weight: 1.4, lift: isOn ? 2 : 0)
            .opacity(isOn ? 1 : 0.6)
        }
        .buttonStyle(Squish())
        .animation(.snappy(duration: 0.2), value: title)
    }
}

// MARK: Bottom

private struct BottomBar: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        HStack(spacing: 8) {
            Button { store.go(.home) } label: { BigIcon(icon: .house, title: "Home", highlight: projectReady) }
                .buttonStyle(Squish()).anchor(.home, store).accessibilityLabel("Home")
            InfoBar()
            Button {
                store.fire(.open)
                withAnimation(.spring(duration: 0.32, bounce: 0.2)) { store.storageOpen.toggle() }
            } label: {
                BigIcon(icon: .cupboard, title: "\(store.state.storage.compactMap(\.self).count)/\(store.state.storage.count)", highlight: false)
            }
            .buttonStyle(Squish()).anchor(.storage, store).accessibilityLabel("Cupboard")
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 2)
    }
    private var projectReady: Bool { store.engine.openProjects.contains { store.engine.spots(for: $0.needs) != nil } }
}

private struct BigIcon: View {
    let icon: Icon, title: String, highlight: Bool
    var body: some View {
        VStack(spacing: 0) {
            Art(icon, 40)
            Text(title).font(.ui(12.5, 700)).foregroundStyle(Color.ink)
        }
        .frame(width: 60, height: 68)
        .paper(highlight ? Color(0xCFE0A8 as Tone) : .paper, radius: 18)
        .modifier(Bob(on: highlight))
    }
}

/// What's selected, what it does, and what can be done with it.
private struct InfoBar: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        Group {
            if let spot = store.selected, let cell = Optional(store.state.cells[spot]), cell.cover == .covered {
                message("Still packed. Merge something next to it to open it.")
            } else if let spot = store.selected, let piece = store.state.cells[spot].piece {
                details(spot, piece, store.book[piece.item])
            } else {
                message("Tap something to see what it is.")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 68, maxHeight: 68)
        .paper(.paper, radius: 18)
    }

    private func message(_ text: String) -> some View {
        Text(text).font(.ui(14, 500)).foregroundStyle(Color.soft).multilineTextAlignment(.center).padding(.horizontal, 12)
    }

    private func details(_ spot: Spot, _ piece: Piece, _ item: Item) -> some View {
        HStack(spacing: 6) {
            Button { store.fire(.tap); store.sheet = .legend(item.id) } label: {
                HStack(spacing: 6) {
                    Art(item.id, 42).overlay(alignment: .bottomTrailing) { Art(.info, 17).offset(x: 3, y: 2) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name).font(.ui(15, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            Text(hint(spot, piece, item)).font(.ui(11.5, 500)).foregroundStyle(Color.soft).lineLimit(3).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Squish(depth: 0.97))
            Spacer(minLength: 0)
            tool(spot, piece, item)
        }
        .padding(.horizontal, 8)
    }

    private func hint(_ spot: Spot, _ piece: Piece, _ item: Item) -> String {
        let wrapped = store.state.cells[spot].cover == .wrapped
        if wrapped { return "Wrapped. Drag another \(item.name.lowercased()) here." }
        if let until = piece.bubbleUntil { return "A second one, in a bubble! Keep it, or pop it for coins. \(Duration.seconds(max(0, until.timeIntervalSince(store.now)).rounded(.up)).formatted(.time(pattern: .minuteSecond)))" }
        let now = store.now
        func time(_ date: Date) -> String { Duration.seconds(max(0, date.timeIntervalSince(now)).rounded(.up)).formatted(.time(pattern: .minuteSecond)) }
        switch item.role {
        case .producer:
            if let ready = piece.readyAt, ready > now { return "Resting for \(time(ready))" }
            let grow = store.engine.foodNeeded(item.id).map { " · grows \(piece.fed)/\($0)" } ?? ""
            return "Tap it. \(piece.charges) left\(grow)"
        case .parcel:
            if let ready = piece.readyAt, ready > now { return "Unwrapping: \(time(ready))" }
            return piece.readyAt == nil ? "Tap to start unwrapping." : "Tap! \(piece.charges) things inside."
        case .bundle: return "Tap it. \(piece.charges) left."
        case .booster, .currency: return item.note
        case .plain:
            if store.book.families.contains(item.chain) { return "Merge it, or feed it to your \(store.book[store.book.chains[item.chain]!.item(4)].name.lowercased())." }
            if store.engine.wanted.contains(item.id) { return "Somebody's waiting for this one!" }
            return item.next == nil ? "The very best of its kind." : "Level \(item.tier). \(item.note)"
        }
    }

    @ViewBuilder private func tool(_ spot: Spot, _ piece: Piece, _ item: Item) -> some View {
        if store.state.cells[spot].cover == .open {
            if piece.isBubble {
                SmallButton(icon: .coins, title: "\(store.engine.bubblePrice(item.id))", caption: "Keep") { store.send(.keepBubble(spot)) }
                SmallButton(icon: .coins, title: "+\(store.engine.popWorth(item.id))", caption: "Pop") {
                    store.send(.popBubble(spot))
                    store.selected = nil
                }
            } else if let price = store.engine.skipPrice(spot, at: store.now) {
                SmallButton(icon: .gems, title: "\(price)") { store.send(.skipWait(spot)) }
            } else if item.isPlain, let coins = store.engine.sellPrice(item.id) {
                SmallButton(icon: .coins, title: "+\(coins)", caption: "Sell") {
                    store.send(.sell(spot))
                    store.selected = nil
                }
            }
        }
    }
}

struct SmallButton: View {
    @Environment(GameStore.self) private var store
    let icon: Icon, title: String
    var caption: String?
    let action: () -> Void
    var body: some View {
        Button { store.fire(.tap); action() } label: {
            VStack(spacing: -1) {
                if let caption { Text(caption).font(.ui(11, 600)).foregroundStyle(Color.ink) }
                HStack(spacing: 3) {
                    Art(icon, 18)
                    Text(title).font(.ui(14, 800)).foregroundStyle(Color.ink)
                }
            }
            .padding(.horizontal, 8).frame(minWidth: 52, minHeight: 46)
            .paper(Color(0xF3C876 as Tone), radius: 13, weight: 1.5, lift: 2)
        }
        .buttonStyle(Squish())
        .fixedSize()
        .accessibilityLabel("\(caption ?? "") \(title) \(icon.rawValue)")
    }
}

// MARK: Cupboard

private struct StorageDrawer: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.001).ignoresSafeArea().onTapGesture { close() }.accessibilityHidden(true)
            VStack(spacing: 10) {
                HStack {
                    Text("Cupboard").font(.ui(19, 800)).foregroundStyle(Color.ink)
                    Spacer()
                    if let spot = store.selected, store.engine.piece(at: spot)?.isBubble == false {
                        InkButton(title: "Put away", icon: .next, kind: .go, size: 14, cue: .tap) {
                            store.send(.stow(spot, slot: nil))
                            store.selected = nil
                        }
                    }
                    IconButton(icon: .cross, label: "Close", size: 40, fill: .linen, cue: .close) { close() }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                    ForEach(store.state.storage.indices, id: \.self) { i in slot(i) }
                    if let price = store.engine.nextSlotPrice {
                        Button { store.send(.buySlot) } label: {
                            VStack(spacing: 0) {
                                Art(.plus, 22)
                                PriceTag(price: price, size: 13)
                            }
                            .frame(maxWidth: .infinity).frame(height: 62)
                            .paper(Color(0xDCE8C2 as Tone), radius: 14, weight: 1.4, lift: 1)
                        }
                        .buttonStyle(Squish()).accessibilityLabel("Buy another shelf")
                    }
                }
                Text("Drag things onto the cupboard, or select one and put it away.").font(.ui(12, 500)).foregroundStyle(Color.soft)
            }
            .padding(14)
            .paper(.paper, radius: 24, weight: 2)
            .padding(.horizontal, 8).padding(.bottom, 80)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func slot(_ i: Int) -> some View {
        Button { if store.state.storage[i] != nil { store.send(.unstow(slot: i, to: nil)) } } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(Color.linen)
                if let piece = store.state.storage[i] { Art(piece.item, 50).transition(.scale) }
            }
            .frame(height: 62)
        }
        .buttonStyle(Squish())
        .animation(.spring(duration: 0.25, bounce: 0.4), value: store.state.storage[i]?.id)
        .accessibilityLabel(store.state.storage[i].map { store.book[$0.item].name } ?? "Empty shelf")
    }

    private func close() {
        store.fire(.close)
        withAnimation(.easeIn(duration: 0.18)) { store.storageOpen = false }
    }
}

struct PriceTag: View {
    let price: Offer.Price
    var size: CGFloat = 15
    var body: some View {
        HStack(spacing: 3) {
            switch price {
            case let .coins(n): Art(.coins, size * 1.2); Text("\(n)")
            case let .gems(n): Art(.gems, size * 1.2); Text("\(n)")
            case let .promise(what): Art(.hug, size * 1.4); Text("1 \(what)")
            }
        }
        .font(.ui(size, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
    }
}

// MARK: First steps

/// Shows the first few moves, one at a time, and then never again.
private struct CoachLayer: View {
    @Environment(GameStore.self) private var store
    let tray: CGRect

    private var step: Story.Coach? {
        guard !store.progress.coachDone, store.moment == nil, store.sheet == nil else { return nil }
        let s = store.state.stats
        if s.merges == 0 { return .merge }
        if store.state.placed.isEmpty, store.engine.openProjects.contains(where: { store.engine.spots(for: $0.needs) != nil }) { return .deliver }
        if s.merges < 3, store.state.cells.contains(where: { $0.cover == .wrapped }) { return .wrapped }
        return s.taps < 4 ? .tap : nil
    }

    var body: some View {
        if let step, let line = Story.coaching[step], tray.width > 0 {
            ZStack {
                if let move = move(for: step) { CoachHand(from: move.0, to: move.1).id("\(step.rawValue)\(move.0.x)\(move.0.y)") }
                HStack(alignment: .bottom, spacing: 4) {
                    Face(line.who ?? .a, .happy, 70)
                    Text(store.family.fill(line.text)).font(.ui(16, 600)).foregroundStyle(Color.ink)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .paper(.paper, radius: 18)
                }
                .padding(.horizontal, 14)
                .position(x: tray.midX, y: tray.minY + 62)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .onChange(of: store.state.placed.count) { if store.state.stats.taps >= 4 { store.progress.coachDone = true } }
        }
    }

    /// Where the hand drags from and to, in screen points.
    private func move(for step: Story.Coach) -> (CGPoint, CGPoint)? {
        let engine = store.engine
        let cell = tray.width / 7.32
        func at(_ s: Spot) -> CGPoint { CGPoint(x: tray.minX + cell * (CGFloat(s % 7) + 0.66), y: tray.minY + cell * (CGFloat(s / 7) + 0.66)) }
        switch step {
        case .merge, .wrapped:
            for a in engine.state.cells.indices { if let b = engine.state.cells.indices.first(where: { engine.canMerge(a, $0) }) { return (at(a), at(b)) } }
            return nil
        case .tap:
            guard let s = engine.state.cells.indices.first(where: { engine.item(at: $0)?.isProducer == true && engine.piece(at: $0)?.readyAt == nil }) else { return nil }
            return (at(s), at(s))
        case .deliver:
            guard let p = store.engine.openProjects.first(where: { store.engine.spots(for: $0.needs) != nil }), let r = store.anchors[.project(p.id)] else { return nil }
            return (CGPoint(x: r.midX, y: r.maxY - 24), CGPoint(x: r.midX, y: r.maxY - 24))
        default: return nil
        }
    }
}

private struct CoachHand: View {
    let from: CGPoint, to: CGPoint
    @State private var there = false
    var body: some View {
        Art(.ornament(.hand), 54)
            .offset(x: 14, y: 26)
            .scaleEffect(from == to && there ? 0.75 : 1)
            .position(there ? to : from)
            .onAppear { withAnimation(.easeInOut(duration: from == to ? 0.45 : 0.95).repeatForever(autoreverses: from == to).delay(0.2)) { there = true } }
            .accessibilityHidden(true)
    }
}
