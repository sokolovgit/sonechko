import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Everything the brush can change about one piece, wall or floor. The room stays in view above it.
struct BrushPanel: View {
    @Environment(GameStore.self) private var store
    @State private var tab = 0

    private var target: BrushTarget { store.brush ?? .basket }

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 12) {
                header
                if tabs.count > 1 { Tabs(titles: tabs, selection: $tab).padding(.horizontal, 14) }
                content.frame(height: 244, alignment: .top)
            }
            .padding(.top, 12).padding(.bottom, 30)
            .background(alignment: .top) {
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.paper)
                    .overlay(alignment: .top) { InkEdge(radius: 28, weight: 2).fill(Color.ink).frame(height: 700) }
                    .ignoresSafeArea()
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .onChange(of: target) { tab = 0 }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Art(.paint, 34)
            Text(title).font(.ui(20, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            if case let .piece(id) = target, let f = Furnishing.byProject[id.rawValue], store.home.canSlide(f) {
                IconButton(icon: .swap, label: "Turn around", size: 40) {
                    var shift = store.house.shifts[id] ?? Shift()
                    shift.flipped.toggle()
                    store.slide(id, shift)
                }
            }
            let inBasket = store.house.things.count { $0.place == nil }
            if !store.house.things.isEmpty, target != .basket { IconButton(icon: .gift, label: "The basket", size: 40, badge: inBasket) { store.openBrush(.basket) } }
            IconButton(icon: .undo, label: "Undo", size: 40) { store.undoDecorating() }.opacity(store.houseHistory.isEmpty ? 0.35 : 1).disabled(store.houseHistory.isEmpty)
            IconButton(icon: .check, label: "Done", size: 44, fill: Color(0xA9C77F as Tone)) { store.closeBrush() }
        }
        .padding(.horizontal, 14)
    }

    private var title: String {
        switch target {
        case let .piece(id): Story.pieceNames[id] ?? "This piece"
        case .wall: "The wall"
        case .floor: "The floor"
        case let .picture(id): id == HomeScene.quilt ? "The quilt" : "Your picture"
        case let .thing(id): store.name(of: id)
        case .basket: "The basket"
        }
    }

    private var tabs: [String] {
        switch target {
        case let .piece(id):
            guard let f = Furnishing.byProject[id.rawValue] else { return [] }
            return (f.shapes > 1 ? ["Shape"] : []) + f.materials(in: store.finish(of: id)?.shape ?? 0).map { $0 == .wood ? "Wood" : $0 == .paint ? "Paint" : "Cloth" }
        case .wall: return ["Paper", "Boards", "Murals", "Drawings"]
        case .floor: return ["Colour", "Kind"]
        case .basket, .picture, .thing: return []
        }
    }

    @ViewBuilder private var content: some View {
        switch target {
        case let .piece(id):
            if let f = Furnishing.byProject[id.rawValue], let finish = store.finish(of: id) { piece(id, f, finish) }
        case let .wall(room): wall(room)
        case let .floor(room): floor(room)
        case let .picture(id): picture(id)
        case let .thing(id): thing(id)
        case .basket: Basket()
        }
    }

    // MARK: Things

    @ViewBuilder private func thing(_ id: ItemID) -> some View {
        if let now = store.house.things.first(where: { $0.item == id }) {
            let relic = Relic[id.rawValue], takesColour = relic?.isBroken ?? true
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    if takesColour { InkButton(title: relic == nil ? "As it was made" : "Gold again", kind: now.paint == nil ? .quiet : .warm, size: 15) { store.paint(id, nil) }.disabled(now.paint == nil) }
                    InkButton(title: "Put it away", kind: .quiet, size: 15) {
                        store.place(id, at: nil)
                        store.fire(.store)
                        store.openBrush(.basket)
                    }
                }
                if takesColour {
                    Colours(selected: now.paint ?? -1, size: 34) { store.paint(id, $0) }
                } else {
                    Text("It has kept its own colours for a few hundred years. Let's not.").font(.ui(15, 600)).foregroundStyle(Color.soft).multilineTextAlignment(.center).padding(.horizontal, 24).padding(.top, 14)
                }
            }
        }
    }

    // MARK: Her drawings

    /// What every patch of the quilt is from.
    private var patches: some View {
        let scraps = store.house.scraps
        return VStack(spacing: 8) {
            Text(scraps.count < Scrap.quilt ? "\(scraps.count) of \(Scrap.quilt) patches. Every paper pattern leaves one." : "Every patch is from something you made.")
                .font(.ui(14, 600)).foregroundStyle(Color.soft)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                    ForEach(scraps.indices, id: \.self) { i in
                        HStack(spacing: 8) {
                            Art(.swatch(scraps[i].cloth), 40)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(Garment.all[scraps[i].garment]?.name ?? "").font(.ui(14, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                                Text(store.family.name(scraps[i].person)).font(.ui(12, 500)).foregroundStyle(Color.soft).lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(6).paper(.linen, radius: 14, weight: 1.2, lift: 1)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 10)
            }
            .scrollIndicators(.hidden)
        }
    }

    /// The frame changes right on the wall, everything else on the pad.
    @ViewBuilder private func picture(_ id: Int) -> some View {
        if id == HomeScene.quilt {
            patches
        } else if let now = store.house.pictures.first(where: { $0.id == id }) {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    InkButton(title: "Draw on it", icon: .pencil, size: 16) { store.draw(on: id) }
                    InkButton(title: "Take it down", kind: .quiet, size: 15) { store.takeDown(id) }
                }
                HStack(spacing: 8) {
                    ForEach(Timber.all.indices, id: \.self) { i in
                        Swatch(tone: Timber.tone(i), isOn: now.drawing.frame == i, size: 40, name: "\(Timber.all[i].name) frame") { frame(id, i) }
                    }
                }
                Colours(selected: now.drawing.frame - Timber.all.count, size: 31) { frame(id, Timber.painted($0)) }
            }
        }
    }

    private func frame(_ id: Int, _ tone: Int) {
        store.fire(.restyle)
        store.changePicture(id) { $0.drawing.frame = tone }
    }

    private func drawings(_ room: Int) -> some View {
        let here = store.house.pictures.filter { $0.room == room }
        return VStack(spacing: 14) {
            InkButton(title: "Draw something", icon: .pencil, size: 18) { store.draw() }
            if here.isEmpty {
                Text("It gets a frame and a nail of its own.").font(.note(22)).foregroundStyle(Color.soft)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(here) { p in
                            Button { store.fire(.tap); store.openBrush(.picture(p.id)) } label: { Art(.drawing(p.drawing, framed: true), 104) }.buttonStyle(Squish()).accessibilityLabel("Your picture")
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollIndicators(.hidden)
            }
        }
        .padding(.top, 8)
    }

    // MARK: A piece

    @ViewBuilder private func piece(_ id: ProjectID, _ f: Furnishing, _ finish: Finish) -> some View {
        let names = tabs
        switch names.indices.contains(tab) ? names[tab] : "" {
        case "Shape": Shapes(piece: f, finish: finish) { shape in change(id, finish) { $0.shape = shape } }
        case "Wood":
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(Timber.all.indices, id: \.self) { i in
                        Swatch(tone: Timber.tone(i), isOn: finish.wood == i, size: 50, name: Timber.all[i].name) { change(id, finish) { $0.wood = i } }
                    }
                }
                Text("or painted").font(.ui(13, 600)).foregroundStyle(Color.soft)
                Colours(selected: finish.wood - Timber.all.count, size: 34) { c in change(id, finish) { $0.wood = Timber.painted(c) } }
            }
        case "Paint": Colours(selected: finish.paint) { c in change(id, finish) { $0.paint = c } }
        case "Cloth": ClothPicker(cloth: finish.cloth, room: f.room) { cloth in change(id, finish) { $0.cloth = cloth } }
        default: Text("This one is just right as it is.").font(.note(22)).foregroundStyle(Color.soft).padding(.top, 60)
        }
    }

    private func change(_ id: ProjectID, _ finish: Finish, _ edit: (inout Finish) -> Void) {
        var new = finish
        edit(&new)
        store.restyle(id, new)
    }

    // MARK: Walls and floors

    @ViewBuilder private func wall(_ room: Int) -> some View {
        let now = store.wetWall?.room == room ? store.wetWall!.wall : store.wall(room)
        let pick = { (edit: (inout Wall) -> Void) in
            var new = now
            edit(&new)
            store.wetWall = new == store.wall(room) ? nil : WetWall(room: room, wall: new)
            store.fire(.restyle)
        }
        VStack(spacing: 8) {
            switch tab {
            case 0: ClothPicker(cloth: now.paper, room: room) { cloth in pick { $0.paper = cloth; $0.mural = nil } }
            case 1:
                VStack(spacing: 12) {
                    InkButton(title: now.panel == nil ? "No boards" : "Take the boards down", kind: .quiet, size: 15) { pick { $0.panel = nil } }
                    Colours(selected: now.panel ?? -1, size: 36) { c in pick { $0.panel = c } }
                }
            case 3: drawings(room)
            default:
                HStack(spacing: 12) {
                    ForEach(Wall.Mural.allCases, id: \.self) { mural in
                        Button { pick { $0.mural = mural } } label: {
                            VStack(spacing: 6) {
                                Art(.room(0, Wall(now.paper, mural: mural), store.floor(room), .summer, .day), 150).frame(width: 150, height: 112, alignment: .top).clipShape(RoundedRectangle(cornerRadius: 14))
                                    .overlay(InkEdge(radius: 14, weight: now.mural == mural ? 3 : 1.5).fill(Color.ink))
                                Text(mural.name).font(.ui(14, 700)).foregroundStyle(Color.ink)
                            }
                        }
                        .buttonStyle(Squish())
                    }
                }
                .padding(.top, 10)
            }
        }
        .overlay(alignment: .top) {
            if store.wetWall != nil {
                HStack(spacing: 10) {
                    Text("Paint it on with your finger").font(.ui(15, 700)).foregroundStyle(Color.ink)
                    InkButton(title: "All at once", icon: .paint, kind: .warm, size: 14) { store.home.finishPainting() }
                }
                .padding(.horizontal, 14).padding(.vertical, 6).paper(Color(0xFFF1C9 as Tone), radius: 18, weight: 1.5, lift: 2)
                .offset(y: -172)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: store.wetWall == nil)
    }

    @ViewBuilder private func floor(_ room: Int) -> some View {
        let now = store.floor(room)
        if tab == 0 {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(Timber.all.indices, id: \.self) { i in
                        Swatch(tone: Timber.tone(i), isOn: now.tone == i, size: 46, name: Timber.all[i].name) { store.lay(room, Floor(now.kind, i, now.second)) }
                    }
                }
                Colours(selected: now.tone - Timber.all.count, size: 34) { c in store.lay(room, Floor(now.kind, Timber.painted(c), now.second)) }
            }
        } else {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(Floor.Kind.allCases, id: \.self) { kind in
                        Button { store.lay(room, Floor(kind, now.tone, now.second)) } label: {
                            VStack(spacing: 5) {
                                Art(.room(0, .first(in: 0), Floor(kind, now.tone, now.second), .summer, .day), 190).frame(width: 78, height: 54, alignment: .bottom).clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(InkEdge(radius: 12, weight: now.kind == kind ? 3 : 1.4).fill(Color.ink))
                                Text(kind.name).font(.ui(12.5, 700)).foregroundStyle(Color.ink)
                            }
                        }
                        .buttonStyle(Squish())
                    }
                }
                if now.kind == .tiles || now.kind == .bricks { Colours(selected: now.second, size: 32) { c in store.lay(room, Floor(now.kind, now.tone, c)) } }
            }
        }
    }
}

// MARK: Pieces of the panel

/// One colour or wood to pick.
private struct Swatch: View {
    let tone: Tone, isOn: Bool
    var size: CGFloat = 36
    let name: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: size * 0.34, style: .continuous).fill(Color(tone)).frame(width: size, height: size)
                .overlay(InkEdge(radius: size * 0.34, weight: isOn ? 3.2 : 1.3, seed: UInt64(name.count)).fill(Color.ink))
                .overlay { if isOn { Art(.check, size * 0.55) } }
                .scaleEffect(isOn ? 1.08 : 1)
        }
        .buttonStyle(Squish(depth: 0.85))
        .accessibilityLabel(name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// All 32 colours, pale at the top and deep at the bottom.
struct Colours: View {
    let selected: Int
    var size: CGFloat = 38
    let onPick: (Int) -> Void
    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            ForEach(0..<Paint.all.count / Paint.columns, id: \.self) { row in
                GridRow {
                    ForEach(0..<Paint.columns, id: \.self) { col in
                        let i = row * Paint.columns + col
                        Swatch(tone: Paint.tone(i), isOn: i == selected, size: size, name: Paint.all[i].name) { onPick(i) }
                    }
                }
            }
        }
    }
}

/// The drawings of a piece. Two are free, the others cost coins once.
private struct Shapes: View {
    @Environment(GameStore.self) private var store
    let piece: Furnishing, finish: Finish
    let onPick: (Int) -> Void
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(0..<piece.shapes, id: \.self) { i in
                    let owned = store.house.owns(i, of: piece), on = finish.shape == i
                    Button { owned ? onPick(i) : buy(i) } label: {
                        VStack(spacing: 6) {
                            PieceThumb(piece: piece, finish: shaped(i), height: 130)
                            if !owned { PriceTag(coins: House.price(piece), size: 14) }
                        }
                        .padding(10).frame(minWidth: 108, minHeight: 180)
                        .paper(on ? Color(0xFFE5A6 as Tone) : .paper, radius: 18, weight: on ? 2.6 : 1.5, lift: on ? 0 : 3)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Shape \(i + 1)\(owned ? "" : ", \(House.price(piece)) coins")")
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
    }

    private func shaped(_ i: Int) -> Finish {
        var f = finish
        f.shape = i
        return f
    }

    private func buy(_ i: Int) {
        store.buyShape(i, of: piece)
        if store.house.owns(i, of: piece) { onPick(i) }
    }
}

/// Pattern, two colours and a size. Ready-made cloths first, for anybody in a hurry.
struct ClothPicker: View {
    @Environment(GameStore.self) private var store
    let cloth: Cloth, room: Int
    let onPick: (Cloth) -> Void
    @State private var printing = false

    var body: some View {
        let owned = House.patterns(store.state)
        VStack(spacing: 9) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Cloth.Pattern.allCases.sorted { rank($0, owned) < rank($1, owned) }, id: \.self) { p in pattern(p, owned.contains(p)) }
                    Rectangle().fill(Color.ink.opacity(0.2)).frame(width: 1.5, height: 44)
                    ForEach(suggestions, id: \.self) { c in
                        Button { onPick(c) } label: { tile(c, isOn: c == cloth) }.buttonStyle(Squish()).accessibilityLabel("Ready-made, \(c.pattern.name)")
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 3)
            }
            .scrollIndicators(.hidden)
            HStack(spacing: 8) {
                choice("Cloth", Paint.tone(cloth.base), !printing) { printing = false }
                choice("Print", Paint.tone(cloth.accent), printing) { printing = true }.opacity(cloth.pattern == .plain ? 0.35 : 1).disabled(cloth.pattern == .plain)
                Spacer(minLength: 4)
                ForEach(0..<3, id: \.self) { s in
                    Button { var c = cloth; c.size = s; onPick(c) } label: {
                        Circle().fill(Color.ink.opacity(cloth.size == s ? 1 : 0.35)).frame(width: 8 + CGFloat(s) * 6).frame(width: 34, height: 34)
                            .paper(cloth.size == s ? Color(0xFFE5A6 as Tone) : .linen, radius: 11, weight: 1.3, lift: 0)
                    }
                    .buttonStyle(Squish()).disabled(cloth.pattern == .plain).opacity(cloth.pattern == .plain ? 0.35 : 1)
                    .accessibilityLabel(["Small print", "Usual print", "Large print"][s])
                }
            }
            .padding(.horizontal, 16)
            Colours(selected: printing ? cloth.accent : cloth.base, size: 32) { i in
                var c = cloth
                if printing { c.accent = i } else { c.base = i }
                onPick(c)
            }
        }
        .onChange(of: cloth.pattern) { if cloth.pattern == .plain { printing = false } }
    }

    private func rank(_ p: Cloth.Pattern, _ owned: Set<Cloth.Pattern>) -> Int { (owned.contains(p) ? 0 : 100) + Cloth.Pattern.allCases.firstIndex(of: p)! }

    /// What's already in this room, then the ready-made ones.
    private var suggestions: [Cloth] {
        var list: [Cloth] = []
        for f in Furnishing.all where f.room == room && f.materials.contains(.cloth) && store.engine.isPlaced(ProjectID(f.project)) { list.append(store.house.finish(f).cloth) }
        for c in [store.wall(min(room, 3)).paper] + Cloth.readyMade { list.append(c) }
        return list.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    private func pattern(_ p: Cloth.Pattern, _ owned: Bool) -> some View {
        var c = cloth
        c.pattern = p
        if !owned { (c.base, c.accent) = (8, 16) }
        return Button {
            guard owned else {
                store.fire(.refuse)
                return store.toast(source(p), hint(p))
            }
            onPick(c)
        } label: {
            tile(c, isOn: owned && cloth.pattern == p).opacity(owned ? 1 : 0.45).overlay(alignment: .bottomTrailing) { if !owned { Art(.lock, 22).offset(x: 4, y: 4) } }
        }
        .buttonStyle(Squish())
        .accessibilityLabel("\(p.name)\(owned ? "" : ", not here yet. \(hint(p))")")
    }

    private func source(_ p: Cloth.Pattern) -> ItemID? { House.patternOf.first { $0.value == p }.map { ItemID("\($0.key).\(House.patternLevel)") } }

    private func hint(_ p: Cloth.Pattern) -> String {
        guard let item = source(p) else { return "The cat brings this one, once there's a cat." }
        return store.state.seen.contains(ItemID("\(store.book[item].chain).1")) ? "Comes with your first \(store.book[item].name.lowercased())." : "Comes with something you haven't met yet."
    }

    private func tile(_ c: Cloth, isOn: Bool) -> some View {
        Art(.swatch(c), 56).background { if isOn { RoundedRectangle(cornerRadius: 16).fill(Color(Hue.honey)).frame(width: 64, height: 64) } }.frame(width: 60, height: 62)
    }

    private func choice(_ title: String, _ tone: Tone, _ isOn: Bool, _ action: @escaping () -> Void) -> some View {
        Button { store.fire(.tap); action() } label: {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 7).fill(Color(tone)).frame(width: 22, height: 22).overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.ink, lineWidth: 1.2))
                Text(title).font(.ui(14, 700)).foregroundStyle(Color.ink)
            }
            .padding(.horizontal, 10).frame(height: 34)
            .paper(isOn ? Color(0xFFE5A6 as Tone) : .linen, radius: 12, weight: isOn ? 2 : 1.2, lift: 0)
        }
        .buttonStyle(Squish())
    }
}

/// Things without a place. One tap puts them into the room she's looking at.
private struct Basket: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let waiting = store.house.things.filter { $0.place == nil }, out = store.house.things.filter { $0.place != nil }
        ScrollView {
            VStack(spacing: 12) {
                if waiting.isEmpty {
                    Text(out.isEmpty ? "Whatever you give to somebody moves in. The first of everything stays for good." : "Everything has a place. Hold a thing to move it, or tap one here to put it away.")
                        .font(.ui(14, 600)).foregroundStyle(Color.soft).multilineTextAlignment(.center).padding(.horizontal, 24)
                } else {
                    Text("Tap to put it into this room. Hold it there to move it.").font(.ui(14, 600)).foregroundStyle(Color.soft)
                    grid(waiting) { thing in
                        guard let perch = store.freePerch(for: thing.item, in: store.home.focus) else {
                            store.fire(.refuse)
                            return store.toast(thing.item, "No free place for it in this room.")
                        }
                        store.place(thing.item, at: perch)
                        store.fire(.land)
                    }
                }
                if !out.isEmpty {
                    if !waiting.isEmpty { Text("Out already. Tap to put away.").font(.ui(13, 600)).foregroundStyle(Color.soft) }
                    grid(out) { thing in
                        store.place(thing.item, at: nil)
                        store.fire(.store)
                    }
                    .opacity(0.75)
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
        }
        .scrollIndicators(.hidden)
    }

    private func grid(_ list: [Thing], _ action: @escaping (Thing) -> Void) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(list) { thing in
                Button { action(thing) } label: {
                    Art(store.house.sprite(thing, store.family, store.residents), 42).frame(maxWidth: .infinity).frame(height: 52).paper(.linen, radius: 14, weight: 1.3, lift: 2)
                }
                .buttonStyle(Squish())
                .accessibilityLabel(store.name(of: thing.item))
            }
        }
    }
}
