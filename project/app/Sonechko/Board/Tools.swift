import HearthCore
import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Small helpers between the board and the bar, within reach of a thumb.
struct ToolRow: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let pairs = store.engine.pairs.count
        HStack(spacing: 6) {
            Tool(.icon(.undo), nil, isOn: store.engine.canUndo, label: "Undo") { store.send(.undo) }
            Tool(.icon(.twins), "\(pairs)", isOn: pairs > 0, label: "\(pairs) pairs to merge") {
                store.fire(.tap)
                store.board.hintAtPair(glowing: true)
            }
            if store.state.level >= store.book.balance.doubleFrom { DoubleSwitch() }
            Spacer(minLength: 0)
            if store.state.pawsLeft > 0 {
                Button { store.send(.stopPaws) } label: {
                    HStack(spacing: 6) {
                        Art(.extra(.paws), 22)
                        Text("\(store.state.pawsLeft) · Enough!").font(.ui(13.5, 700)).foregroundStyle(Color.ink).contentTransition(.numericText())
                    }
                    .padding(.horizontal, 10).frame(height: 36).paper(Color(0xF8DDC4 as Tone), radius: 13, weight: 1.4, lift: 2)
                }
                .buttonStyle(Squish())
            } else {
                Belt()
            }
        }
        .frame(height: 38)
        .padding(.horizontal, 10)
        .anchor(.belt, store)
    }
}

private struct Tool: View {
    let sprite: Sprite, title: String?, isOn: Bool, label: String, action: () -> Void
    init(_ sprite: Sprite, _ title: String?, isOn: Bool, label: String, action: @escaping () -> Void) {
        self.sprite = sprite
        self.title = title
        self.isOn = isOn
        self.label = label
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Art(sprite, 23)
                if let title { Text(title).font(.ui(15, 800)).foregroundStyle(Color.ink).contentTransition(.numericText()).monospacedDigit() }
            }
            .padding(.horizontal, 9).frame(minWidth: 42).frame(height: 36)
            .paper(isOn ? .paper : .linen, radius: 13, weight: 1.4, lift: isOn ? 2 : 0)
            .opacity(isOn ? 1 : 0.55)
        }
        .buttonStyle(Squish())
        .animation(.snappy(duration: 0.2), value: title)
        .accessibilityLabel(label)
    }
}

/// Two sunshine a tap, everything one level better.
private struct DoubleSwitch: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let on = store.state.isDouble
        Button {
            store.fire(.tap)
            store.send(.setDouble(!on))
        } label: {
            HStack(spacing: 4) {
                Art(.extra(.doubleBadge), 25)
                Text("×2").font(.ui(15, 800)).foregroundStyle(Color.ink)
            }
            .padding(.horizontal, 9).frame(height: 36)
            .paper(on ? Color(0xFFD982 as Tone) : .paper, radius: 13, weight: on ? 2 : 1.4, lift: on ? 0 : 2)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Double sunshine")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Boosters that wait to be used. Tap one and then its target, or drag it there.
private struct Belt: View {
    @Environment(GameStore.self) private var store
    @State private var held: (Booster, CGPoint)?
    @State private var aiming: Booster?

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Booster.allCases.filter { store.state.belt[$0] != nil }, id: \.self) { booster in
                let isPicked = aiming == booster
                Art(booster.picture, 30)
                    .frame(width: 42, height: 36)
                    .paper(isPicked ? Color(0xFFD982 as Tone) : .paper, radius: 13, weight: isPicked ? 2 : 1.4, lift: isPicked ? 0 : 2)
                    .overlay(alignment: .topTrailing) { if store.state.belt[booster, default: 0] > 1 { CountBadge(count: store.state.belt[booster, default: 0]).scaleEffect(0.78).offset(x: 7, y: -8) } }
                    .opacity(held?.0 == booster ? 0.35 : 1)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).onChanged { drag(booster, $0) }.onEnded { drop(booster, $0) })
                    .transition(.scale)
                    .accessibilityElement()
                    .accessibilityLabel("\(booster.name), \(store.state.belt[booster, default: 0])")
                    .accessibilityHint(booster.note)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { use(booster) }
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.4), value: store.state.belt)
        .overlay {
            if let held {
                GeometryReader { g in
                    let o = g.frame(in: .global).origin
                    Art(held.0.picture, 52).position(x: held.1.x - o.x, y: held.1.y - o.y - 34)
                }
                .allowsHitTesting(false)
            }
        }
        .onChange(of: store.board.aiming) { aiming = store.board.aiming }
    }

    private var needsTarget: Set<Booster> { [.joker, .scissors] }

    private func drag(_ booster: Booster, _ value: DragGesture.Value) {
        guard needsTarget.contains(booster), hypot(value.translation.width, value.translation.height) > 9 else { return }
        if held == nil {
            store.fire(.pickUp)
            store.board.aiming = booster
            aiming = booster
        }
        held = (booster, value.location)
        _ = store.board.aim(at: value.location)
    }

    private func drop(_ booster: Booster, _ value: DragGesture.Value) {
        guard held != nil else { return use(booster) }
        held = nil
        let target = store.board.aim(at: value.location)
        store.board.aiming = nil
        aiming = nil
        if let target { store.send(.useBooster(booster, on: target)) } else { store.fire(.drop) }
    }

    private func use(_ booster: Booster) {
        guard needsTarget.contains(booster) else { return store.send(.useBooster(booster, on: nil)) }
        store.fire(.tap)
        store.selected = nil
        store.board.aiming = store.board.aiming == booster ? nil : booster
        aiming = store.board.aiming
        if aiming != nil { store.toast(nil, booster == .joker ? "Tap what should get a level better" : "Tap what you want to cut in two") }
    }
}

/// What hangs on the big wish.
struct RibbonTag: View {
    let prize: Loot
    var body: some View {
        let sprite: Sprite = switch prize {
        case let .thing(id): .item(id.rawValue)
        case let .booster(booster): booster.picture
        case .give(.energy, _): .icon(.energy)
        case .give(.xp, _): .icon(.star)
        case .give(.coins, _): .icon(.coins)
        }
        Art(sprite, 27)
            .frame(width: 34, height: 34)
            .background(Circle().fill(Color(0xF6CFC6 as Tone)))
            .overlay(Circle().strokeBorder(Color.ink, lineWidth: 1.4))
            .rotationEffect(.degrees(6))
            .accessibilityLabel("with a prize")
    }
}

// MARK: Supper

/// The tray for supper: something to eat from, and something to put into it.
struct SupperCard: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let wait = store.state.mergesToSupper, plate = store.plate.flatMap { store.engine.item(at: $0) }
        Button {
            store.fire(.tap)
            if store.plate != nil { store.clearPlate() } else { store.toast(nil, wait > 0 ? "Everybody's full. \(wait) merges until supper." : "Drag a cup or a bowl here, and something to eat.") }
        } label: {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    plateTile(plate.map { .item($0.id.rawValue) } ?? .item("clay.3"), filled: plate != nil)
                    Text("+").font(.ui(17, 800)).foregroundStyle(Color.soft)
                    plateTile(.item("bake.4"), filled: false)
                }
                Text(wait > 0 ? "Supper in \(wait)" : plate == nil ? "Supper" : "And to eat?").font(.ui(13, 700)).foregroundStyle(Color.ink).contentTransition(.numericText())
            }
            .padding(.horizontal, 10)
            .frame(height: 112)
            .paper(wait > 0 ? .linen : Color(0xF8DDC4 as Tone), radius: 18)
            .opacity(wait > 0 ? 0.75 : 1)
        }
        .buttonStyle(Squish())
        .anchor(.table, store)
        .accessibilityLabel(wait > 0 ? "Supper in \(wait) merges" : "Supper tray")
    }

    private func plateTile(_ sprite: Sprite, filled: Bool) -> some View {
        Art(sprite, 38).opacity(filled ? 1 : 0.28)
            .frame(width: 46, height: 46)
            .background(RoundedRectangle(cornerRadius: 13).fill(filled ? Color(0xDCE8C2 as Tone) : .paper.opacity(0.7)))
            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color.ink.opacity(0.3), style: StrokeStyle(lineWidth: 1.2, dash: filled ? [] : [4, 4])))
    }
}
