import HearthInk
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// In front of the house. The brush works here as it does inside: tap something and change it.
struct FrontView: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        switch store.yard {
        case .looking: FrontBar().transition(.move(edge: .bottom).combined(with: .opacity))
        case let .painting(part): FrontPanel(part: part).transition(.move(edge: .bottom).combined(with: .opacity))
        case .naming:
            NameCard(title: "What's this house called?") { name in
                if name != store.house.front.name { store.nameHouse(name) }
                store.aim(.looking)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        case .leaving, nil: EmptyView()
        }
    }
}

/// Her own house on a round button.
struct FrontButton: View {
    @Environment(GameStore.self) private var store
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Art(.front(.icon(store.house.front)), 35).frame(width: 46, height: 46).paper(.paper, radius: 23)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("In front of the house")
    }
}

private struct FrontBar: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            if store.houseHistory.isEmpty { Text("Tap anything to change it.").font(.ui(15, 700)).foregroundStyle(Color.ink).padding(.horizontal, 14).padding(.vertical, 7).paper(.paper, radius: 16) }
            HStack(alignment: .bottom, spacing: 12) {
                side(.pencil, "Name") { store.aim(.naming) }
                Button { store.goInside() } label: {
                    HStack(spacing: 8) {
                        Art(.front(.icon(store.house.front)), 44)
                        Text("Go in").font(.ui(21, 800)).foregroundStyle(Color.ink)
                    }
                    .frame(maxWidth: .infinity).frame(height: 72)
                    .paper(Color(0xA9C77F as Tone), radius: 24, weight: 2, lift: 4)
                }
                .buttonStyle(Squish())
                side(.paint, "Decorate") { store.aim(.painting(.walls)) }
            }
            .padding(.horizontal, 12).padding(.bottom, 4)
        }
    }

    private func side(_ icon: Icon, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button { store.fire(.open); action() } label: {
            VStack(spacing: 0) {
                Art(icon, 40)
                Text(title).font(.ui(13, 700)).foregroundStyle(Color.ink)
            }
            .frame(width: 68, height: 72)
            .paper(.paper, radius: 20)
        }
        .buttonStyle(Squish())
    }
}

/// The paper that comes up from the bottom edge.
private struct Drawer: ViewModifier {
    func body(content: Content) -> some View {
        VStack {
            Spacer()
            content.frame(maxWidth: .infinity).padding(.top, 12).padding(.bottom, 30)
                .background(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.paper)
                        .overlay(alignment: .top) { InkEdge(radius: 28, weight: 2).fill(Color.ink).frame(height: 700) }
                        .ignoresSafeArea()
                }
        }
    }
}

// MARK: The brush

/// Shapes and colours of one part of the front. The house stays in view above it.
struct FrontPanel: View {
    static let height: CGFloat = 428
    @Environment(GameStore.self) private var store
    let part: Front.Part

    var body: some View {
        let look = store.house.front[part]
        VStack(spacing: 10) {
            header
            parts
            shapes(look)
            Colours(selected: look.shape == Front.Look.none ? -1 : look.paint, size: 32) { paint in store.dress(part, Front.Look(max(look.shape, 0), paint)) }
        }
        .modifier(Drawer())
        .ignoresSafeArea(edges: .bottom)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Art(.paint, 34)
            Text(part.name).font(.ui(20, 800)).foregroundStyle(Color.ink)
            Spacer(minLength: 0)
            HStack(spacing: 3) { Art(.coins, 20); Text(verbatim: "\(store.state.coins)").contentTransition(.numericText()) }.font(.ui(16, 800)).foregroundStyle(Color.ink).padding(.trailing, 4)
            IconButton(icon: .undo, label: "Undo", size: 40) { store.undoFront() }.opacity(store.houseHistory.isEmpty ? 0.35 : 1).disabled(store.houseHistory.isEmpty)
            IconButton(icon: .check, label: "Done", size: 44, fill: Color(0xA9C77F as Tone), cue: .close) { store.aim(.looking) }
        }
        .padding(.horizontal, 14)
    }

    /// Everything else she could change, and the plate at the end.
    private var parts: some View {
        HStack(spacing: 6) {
            ForEach(Front.Part.allCases, id: \.self) { other in
                small(isOn: other == part, other.name) { store.aim(.painting(other)) } picture: { Sample(part: other, look: store.house.front[other], height: 37) }
            }
            small(isOn: false, "Name") { store.aim(.naming) } picture: { Art(.pencil, 27) }
        }
        .padding(.horizontal, 12)
    }

    private func small(isOn: Bool, _ name: String, _ action: @escaping () -> Void, @ViewBuilder picture: () -> some View) -> some View {
        Button { store.fire(.tap); action() } label: {
            picture().frame(maxWidth: .infinity).frame(height: 46).paper(isOn ? Color(0xFFE5A6 as Tone) : .linen, radius: 14, weight: isOn ? 2.2 : 1.3, lift: isOn ? 0 : 2)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func shapes(_ look: Front.Look) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(part.isOptional ? Array(Front.Look.none..<part.shapes.count) : Array(part.shapes.indices), id: \.self) { i in
                    let isOwned = store.house.owns(i, of: part), isOn = look.shape == i, name = i == Front.Look.none ? "None" : part.shapes[i]
                    Button { if isOwned || store.buy(i, of: part) { store.dress(part, Front.Look(i, look.paint)) } } label: {
                        Sample(part: part, look: Front.Look(i, look.paint), height: 88)
                            .frame(width: 80, height: 104)
                            .paper(isOn ? Color(0xFFE5A6 as Tone) : .paper, radius: 17, weight: isOn ? 2.5 : 1.4, lift: isOn ? 0 : 3)
                            .overlay(alignment: .bottom) { if !isOwned { PriceTag(coins: store.price(part), size: 13).padding(.horizontal, 7).padding(.vertical, 1).paper(Color(0xFFF1C9 as Tone), radius: 9, weight: 1.2, lift: 0).offset(y: 4) } }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(isOwned ? name : "\(name), \(store.price(part)) coins")
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .id(part)
    }
}

/// One part of the front by itself, as tall as asked.
private struct Sample: View {
    let part: Front.Part, look: Front.Look, height: CGFloat
    var body: some View {
        let sprite = Sprite.front(.sample(part, look))
        Art(sprite, height * sprite.canvas.width / sprite.canvas.height)
    }
}

// MARK: The name

/// What she types shows on the plate over the door at once.
struct NameCard: View {
    @Environment(GameStore.self) private var store
    let title: String
    var onSkip: (() -> Void)?
    let onDone: (String) -> Void
    @State private var text = ""
    @FocusState private var typing: Bool

    init(title: String, onSkip: (() -> Void)? = nil, onDone: @escaping (String) -> Void) {
        self.title = title
        self.onSkip = onSkip
        self.onDone = onDone
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(.ui(20, 800)).foregroundStyle(Color.ink)
            HStack(spacing: 8) {
                Art(.pencil, 24)
                TextField("", text: $text).font(.ui(23, 800)).foregroundStyle(Color.ink).multilineTextAlignment(.center).focused($typing).submitLabel(.done).autocorrectionDisabled().onSubmit(done)
                    .accessibilityLabel("The name of the house")
                Color.clear.frame(width: 24, height: 1)
            }
            .padding(.horizontal, 14).frame(height: 52).paper(.linen, radius: 18, lift: 0)
            .onTapGesture { typing = true }
            HStack(spacing: 12) {
                if let onSkip { InkButton(title: "Later", kind: .quiet, size: 17) { typing = false; onSkip() } }
                InkButton(title: "Put it up", icon: .check, size: 18, cue: .hammer, action: done).opacity(canFinish ? 1 : 0.4).disabled(!canFinish)
            }
        }
        .padding(18).paper(.paper, radius: 28, weight: 2, lift: 4).padding(.horizontal, 12).padding(.bottom, 14)
        .frame(maxHeight: .infinity, alignment: .bottom)
        // Tapping the house keeps what's on the plate.
        .background { Color.clear.contentShape(Rectangle()).onTapGesture { if onSkip == nil { done() } } }
        .onAppear {
            text = store.house.front.name
            typing = true
            store.remoteControl = { words in
                if words.first == "type" { text = words.dropFirst().joined(separator: " ") } else if words.first == "later", let onSkip { onSkip() } else { done() }
            }
        }
        .onChange(of: text) {
            let fitting = Front.plate(text)
            if fitting != text { text = fitting }
            store.home.facade?.write(fitting)
        }
    }

    /// The plate may be wiped clean, but a question needs an answer or "Later".
    private var canFinish: Bool { onSkip == nil || !text.isEmpty }

    private func done() {
        guard canFinish else { return }
        typing = false
        onDone(Front.plate(text).trimmingCharacters(in: .whitespaces))
    }
}

/// Somebody asks what the house is called. She can answer, or leave it for later.
struct PlateView: View {
    @Environment(GameStore.self) private var store
    private enum Step: Equatable { case ask, write, answer(Line), leave }
    @State private var step = Step.ask

    var body: some View {
        ZStack(alignment: .bottom) {
            switch step {
            case .ask: TalkView(lines: Story.naming) { go(.write) }
            case .write:
                NameCard(title: "What's this house called?") {
                    store.home.facade?.write("")
                    go(.answer(Story.namedLater))
                } onDone: { name in
                    store.nameHouse(name)
                    go(.answer(Story.named))
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            case let .answer(line): TalkView(lines: [line], onDone: leave)
            case .leave: Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .onAppear {
            store.remoteControl = { _ in go(.write) }
            store.home.stepOutside(animated: true)
            store.after(1.1) { if step == .ask { store.home.lookAtFront(.naming) } }
        }
    }

    private func go(_ next: Step) {
        if case .answer = next { store.remoteControl = { _ in leave() } }
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) { step = next }
    }

    private func leave() {
        go(.leave)
        store.home.openFront { store.finishMoment() }
    }
}
