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
            if tray.width > 0 { FreeTapsBar().position(x: tray.midX, y: tray.minY - 4).ignoresSafeArea() }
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

/// Free taps that are left from the ladybug.
private struct FreeTapsBar: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let left = store.state.freeTaps, all = max(left, store.book.balance.freeTaps)
        if left > 0 {
            HStack(spacing: 8) {
                Art(.ladybug(open: 0, 0), 26)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.linen)
                    Capsule().fill(Color(Hue.honey)).frame(width: max(8, 118 * CGFloat(left) / CGFloat(all)))
                    InkEdge(radius: 8, weight: 1.4).fill(Color.ink)
                }
                .frame(width: 118, height: 14)
                Text("\(left) free").font(.ui(15, 800)).foregroundStyle(Color.ink).monospacedDigit().contentTransition(.numericText())
            }
            .padding(.horizontal, 12).padding(.vertical, 4)
            .paper(Color(0xFFF0C4 as Tone), radius: 16)
            .animation(.snappy(duration: 0.2), value: left)
            .allowsHitTesting(false)
            .transition(.scale)
            .accessibilityLabel("\(left) free taps")
        }
    }
}

// MARK: Wishes

struct WishRow: View {
    @Environment(GameStore.self) private var store

    private enum Entry: Identifiable {
        case doorstep, project(Project), wish(Wish), table, house(HouseRequest)
        var id: String {
            switch self {
            case .doorstep: "doorstep"
            case .table: "table"
            case let .project(p): "p.\(p.id)"
            case let .wish(w): "w.\(w.id)"
            case let .house(h): "h.\(h.id)"
            }
        }
    }

    private var entries: [Entry] {
        let projects = store.engine.openProjects, wishes = store.state.wishes
        func takes(_ p: Project) -> Bool { !store.engine.ready(for: p).isEmpty }
        func ready(_ w: Wish) -> Bool { store.engine.spots(for: w.needs) != nil }
        var list: [Entry] = store.state.doorstep.isEmpty ? [] : [.doorstep]
        list += projects.filter(takes).map(Entry.project)
        list += wishes.filter(ready).map(Entry.wish)
        if let wish = store.houseWishShown { list.append(.house(wish)) }
        list += projects.filter { !takes($0) }.map(Entry.project)
        list += wishes.filter { !ready($0) }.map(Entry.wish)
        if store.engine.hasKitchen { list.append(.table) }
        return list
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(entries) { entry in
                    Group {
                        switch entry {
                        case .doorstep: DoorstepCard()
                        case .table: SupperCard()
                        case let .house(wish): HouseCard(wish: wish)
                        case let .project(p): AskCard(who: p.person, needs: p.needs, have: store.engine.progress(of: p), reward: p.reward, anchor: .project(p.id), isProject: true, onGive: { store.send(.giveProject(p.id)) }, onOpen: { store.sheet = .project(p.id) })
                        case let .wish(w): AskCard(who: w.person, needs: w.needs, have: store.engine.readiness(w.needs).map { $0 ? .here : .missing }, reward: w.reward, anchor: .wish(w.id), isProject: false, ribbon: w.ribbon, thanks: store.engine.thanks(for: w), onGive: { store.send(.giveWish(w.id)) }, onOpen: { openWish(w) })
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

/// One person asking for something. A wish takes everything at once, a project takes its parts as they come.
private struct AskCard: View {
    @Environment(GameStore.self) private var store
    let who: PersonID, needs: [ItemID], have: [Engine.Need], reward: Reward, anchor: AnchorID, isProject: Bool
    var ribbon: Loot?
    /// What comes back for a wish.
    var thanks: ItemID?
    let onGive: () -> Void, onOpen: () -> Void

    var body: some View {
        let isLast = !have.contains(.missing), ready = isLast || isProject && have.contains(.here)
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
                        HStack(spacing: 5) {
                            Text(!isProject ? "Give" : isLast ? "Build it!" : "Bring it").font(.ui(16, 800)).foregroundStyle(Color.ink)
                            if let thanks { Art(thanks, 25) }
                        }
                            .frame(maxWidth: .infinity).frame(height: 30)
                            .paper(Color(0xA9C77F as Tone), radius: 12, weight: 1.5, lift: 2)
                    } else {
                        HStack(spacing: 3) {
                            if isProject { Art(.house, 18) }
                            RewardStrip(reward: reward, size: 17, compact: true)
                            if let thanks { Art(thanks, 24) }
                        }
                        .frame(height: 30)
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 7).padding(.vertical, 6)
            .frame(height: 112)
            .paper(isProject ? Color(0xFFEBC0 as Tone) : .paper, radius: 18)
            .overlay(alignment: .topTrailing) { if let ribbon { RibbonTag(prize: ribbon).offset(x: 7, y: -7) } }
            .modifier(Bob(on: ready))
        }
        .buttonStyle(Squish(depth: 0.96))
        .anchor(anchor, store)
        .accessibilityLabel("\(store.family.name(who)) would like \(needs.map { store.book[$0].name }.formatted())\(ready ? ", ready" : "")\(thanks.map { ". Gives back: " + store.book[$0].name } ?? "")")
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

/// One thing somebody needs: missing, lying on the board, or already brought.
struct NeedTile: View {
    @Environment(GameStore.self) private var store
    let item: ItemID, have: Engine.Need
    var size: CGFloat = 44
    var body: some View {
        Art(item, size * 0.86)
            .opacity(have == .given ? 0.45 : 1)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.26).fill(have == .missing ? .linen : have == .here ? Color(0xFFE3A0 as Tone) : Color(0xC9DDA6 as Tone)))
            .overlay(alignment: .bottomTrailing) { if have != .missing { Art(.ornament(.tick), size * 0.38).offset(x: 3, y: 3).transition(.scale) } }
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
            ForEach(reward.boosters.prefix(compact ? 1 : 4), id: \.self) { Art($0.picture, size * 1.15) }
        }
        .fixedSize()
    }
    private var parts: [(Icon, Int)] {
        [(.coins, reward.coins), (.energy, reward.energy), (.star, compact ? 0 : reward.xp)].filter { $0.1 > 0 }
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
    private var projectReady: Bool { store.engine.openProjects.contains(where: store.engine.canFinish) }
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

struct SmallButton: View {
    @Environment(GameStore.self) private var store
    let icon: Icon, title: String
    var caption: String?
    /// What VoiceOver says, if the caption and title don't say it.
    var label: String?
    let action: () -> Void
    var body: some View {
        Button { store.fire(.tap); action() } label: {
            VStack(spacing: -1) {
                if let caption { Text(caption).font(.ui(11, 600)).foregroundStyle(Color.ink) }
                HStack(spacing: 3) {
                    Art(icon, title.isEmpty ? 22 : 18)
                    if !title.isEmpty { Text(title).font(.ui(14, 800)).foregroundStyle(Color.ink) }
                }
            }
            .padding(.horizontal, 8).frame(minWidth: 52, minHeight: 46)
            .paper(Color(0xF3C876 as Tone), radius: 13, weight: 1.5, lift: 2)
        }
        .buttonStyle(Squish())
        .fixedSize()
        .accessibilityLabel(label ?? "\(caption ?? "") \(title) \(icon.rawValue)")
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
                                PriceTag(coins: price, size: 13)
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
    let coins: Int
    var size: CGFloat = 15
    var body: some View {
        HStack(spacing: 3) {
            Art(.coins, size * 1.2)
            Text("\(coins)")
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
        if store.state.placed.isEmpty, store.engine.openProjects.contains(where: store.engine.canFinish) { return .deliver }
        if s.merges < 3, store.state.cells.contains(where: { $0.cover == .wrapped }) { return .wrapped }
        if s.taps < 4 { return .tap }
        // The first parcel explains warmth.
        return s.parcels == 0 && closedParcel != nil ? .warmth : nil
    }

    private var closedParcel: Spot? { store.state.cells.indices.first { store.engine.item(at: $0)?.isParcel == true && !store.engine.piece(at: $0)!.isOpen } }

    var body: some View {
        if let step, let line = Story.coaching[step], tray.width > 0 {
            ZStack {
                if let move = move(for: step) { CoachHand(from: move.0, to: move.1).id("\(step.rawValue)\(move.0.x)\(move.0.y)") }
                CoachLine(line: line)
                    .position(x: tray.midX, y: tray.minY + 62)
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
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
            guard let s = engine.state.cells.indices.first(where: { engine.item(at: $0)?.isProducer == true }) else { return nil }
            return (at(s), at(s))
        case .deliver:
            guard let p = store.engine.openProjects.first(where: store.engine.canFinish), let r = store.anchors[.project(p.id)] else { return nil }
            return (CGPoint(x: r.midX, y: r.maxY - 24), CGPoint(x: r.midX, y: r.maxY - 24))
        case .warmth:
            // Any pair will do, as long as it ends up beside the parcel.
            guard let parcel = closedParcel, let pair = engine.pairs.first else { return nil }
            let beside = engine.neighbours(parcel)
            if beside.contains(pair.to) { return (at(pair.from), at(pair.to)) }
            guard let free = beside.first(where: engine.isFree) else { return nil }
            return (at(pair.from), at(free))
        default: return nil
        }
    }
}

/// Somebody from the family says what to do.
struct CoachLine: View {
    @Environment(GameStore.self) private var store
    let line: Line
    var body: some View {
        HStack(alignment: .bottom, spacing: 4) {
            Face(line.who ?? .a, .happy, 70)
            Text(store.family.fill(line.text)).font(.ui(16, 600)).foregroundStyle(Color.ink)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .paper(.paper, radius: 18)
        }
        .padding(.horizontal, 14)
    }
}

/// Drags from one point to the other, or taps where they're the same.
struct CoachHand: View {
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
