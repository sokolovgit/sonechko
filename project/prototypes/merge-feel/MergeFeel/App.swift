import SpriteKit
import SwiftUI

@main
struct MergeFeelApp: App {
    @State private var session = Session()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            MainView(session: session)
                .preferredColorScheme(.light)
                .persistentSystemOverlays(.hidden)
        }
        .onChange(of: phase) {
            if phase == .active { session.feedback.start() }
            if phase == .background {
                session.game.save()
                session.feedback.stop()
            }
        }
    }
}

@Observable
final class Session {
    let tuning: Tuning
    let game: Game
    let feedback: Feedback
    @ObservationIgnored let scene: BoardScene
    var showing: Room?

    struct Room: Identifiable {
        let id = UUID()
        let arriving: Chain?
    }

    init() {
        tuning = Tuning()
        game = Game(tuning: tuning)
        feedback = Feedback(tuning: tuning)
        scene = BoardScene(game: game, tuning: tuning, feedback: feedback)
        scene.onFurniture = { [weak self] chain in self?.open(Room(arriving: chain)) }
        game.onLuckySecond = { [feedback] left in
            if left == 0 { feedback.fire(.luckyEnd) } else if left <= 10 { feedback.fire(.luckyTick(secondsLeft: left)) }
        }
    }

    func open(_ room: Room) {
        game.paused = true
        withAnimation(.easeInOut(duration: 0.3)) { showing = room }
    }

    func closeRoom() {
        withAnimation(.easeInOut(duration: 0.3)) { showing = nil }
        game.paused = false
    }
}

struct MainView: View {
    let session: Session
    @State private var tuningOpen = false
    @State private var receipt: String?
    @State private var boardShown = false

    private var game: Game { session.game }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xCFE3D2), Color(hex: 0xF7E3C4)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 8) {
                topBar
                wishes
                SpriteView(scene: session.scene, preferredFramesPerSecond: 120, options: [.allowsTransparency, .shouldCullNonVisibleNodes])
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(boardShown ? 1 : 0)
                    .task {
                        // SpriteView is grey until its first frame.
                        try? await Task.sleep(for: .milliseconds(350))
                        withAnimation(.easeOut(duration: 0.25)) { boardShown = true }
                    }
                infoBar
            }
            .padding(.vertical, 4)
            if let room = session.showing {
                RoomView(game: game, feedback: session.feedback, arriving: room.arriving) { session.closeRoom() }
                    .id(room.id)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        #if targetEnvironment(simulator)
        .task { if Demo.on { await Demo.play(session) } }
        #endif
        .task {
            session.feedback.start()
            while !Task.isCancelled {
                game.tick()
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
        .sheet(isPresented: $tuningOpen) { TuningPanel(session: session) }
        .alert("Paid in full", isPresented: .init(get: { receipt != nil }, set: { if !$0 { receipt = nil } })) {
            Button("A fair price") {}
        } message: { Text(receipt ?? "") }
    }

    // MARK: Top

    private var topBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sun.max.fill").foregroundStyle(Color.honey)
                Text("\(game.energy)").contentTransition(.numericText(value: Double(game.energy)))
                    .animation(.snappy(duration: 0.2), value: game.energy)
                if game.energy == 0, let s = game.secondsToNextEnergy {
                    Text("+1 in \(s)s").font(.system(.caption, design: .rounded)).opacity(0.6)
                }
            }
            .pill()
            Button { buySunshine() } label: {
                Label("\(game.refillsLeft)", systemImage: "cart.fill").pill()
            }
            .disabled(game.refillsLeft == 0)
            .accessibilityLabel("Buy sunshine for a hug, \(game.refillsLeft) left today")
            Spacer(minLength: 0)
            if game.isLucky { LuckyBar(left: game.luckyLeft, total: session.tuning.v.luckySeconds) }
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                Image(systemName: "heart.fill").foregroundStyle(Color.clay)
                Text("\(game.wishesDone)").contentTransition(.numericText())
            }
            .pill()
            Button { tuningOpen = true } label: { Image(systemName: "slider.horizontal.3").pill() }
                .accessibilityLabel("Tuning")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 12)
    }

    private func buySunshine() {
        guard game.refill() else { return }
        session.feedback.fire(.wishDone)
        receipt = ["That'll be one hug.", "Charged to your account: two kisses.", "Payment due: one compliment, sincere."].randomElement()
    }

    // MARK: Wishes

    private var wishes: some View {
        GeometryReader { geo in
            HStack(spacing: 8) {
                ForEach(Array(game.wishes.enumerated()), id: \.element.id) { slot, wish in
                    WishCard(wish: wish, ready: game.cell(for: wish) != nil) {
                        session.scene.deliver(wish, toX: geo.size.width * (CGFloat(slot) + 0.5) / 3)
                    }
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .scale(scale: 0.7).combined(with: .opacity)))
                }
            }
            .animation(.spring(duration: 0.4, bounce: 0.35), value: game.wishes)
        }
        .frame(height: 128)
        .padding(.horizontal, 12)
    }

    // MARK: Bottom

    private var infoBar: some View {
        HStack(spacing: 10) {
            if let i = game.selected, let piece = game.piece(at: i) {
                VStack(alignment: .leading, spacing: 1) {
                    switch piece.kind {
                    case let .item(chain, tier):
                        Text(chain.names[tier - 1]).font(.system(.headline, design: .rounded))
                        Text(tier < chain.top ? "\(tier) of \(chain.top)" : "Finished").font(.system(.caption, design: .rounded)).opacity(0.65)
                    case let .producer(chain):
                        Text(chain.producerName).font(.system(.headline, design: .rounded))
                        Text(game.isLucky ? "Free and better!" : "Tap for something new").font(.system(.caption, design: .rounded)).opacity(0.65)
                    }
                }
                Spacer()
                if case .item = piece.kind {
                    Button { session.scene.giveAwaySelected() } label: { Text("Give away").pill() }.buttonStyle(.plain)
                }
            } else {
                Text("Tap a basket, then drag two of a kind together.").font(.system(.subheadline, design: .rounded)).opacity(0.75)
                Spacer()
            }
            Button { session.open(.init(arriving: nil)) } label: { Label("Room", systemImage: "house.fill").pill() }.buttonStyle(.plain)
        }
        .foregroundStyle(Color.ink)
        .frame(height: 44)
        .padding(.horizontal, 16)
    }
}

private struct WishCard: View {
    let wish: Wish
    let ready: Bool
    let give: () -> Void

    var body: some View {
        Button(action: give) {
            VStack(spacing: 3) {
                HStack(spacing: 2) {
                    Art(.face(wish.person), 38)
                    Art(.item(wish.chain, wish.tier, style: 0), 46)
                        .phaseAnimator([1.0, 1.1], trigger: ready) { view, s in view.scaleEffect(ready ? s : 1) }
                }
                Text(wish.line)
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.85)
                Text(ready ? "Give" : "\(wish.tier) of \(wish.chain.top)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(ready ? .white : Color.ink.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                    .background(ready ? Color.sage : Color.sand, in: .capsule)
            }
            .foregroundStyle(Color.ink)
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.paper, in: .rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(ready ? Color.sage : .clear, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .allowsHitTesting(ready)
        .animation(.spring(duration: 0.3, bounce: 0.4), value: ready)
    }
}

private struct LuckyBar: View {
    let left: Double, total: Double
    var body: some View {
        let urgent = left <= 10
        HStack(spacing: 5) {
            Art(.ladybug, 22)
            Text("\(Int(left.rounded(.up)))").monospacedDigit().foregroundStyle(urgent ? .white : Color.ink)
        }
        .font(.system(.headline, design: .rounded))
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(alignment: .leading) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Color.paper
                    (urgent ? Color.clay : Color(hex: 0xF6C667)).frame(width: g.size.width * min(1, left / max(1, total)))
                }
            }
            .clipShape(.capsule)
        }
        .scaleEffect(urgent ? 1 + 0.08 * (left - left.rounded(.down)) : 1)
    }
}

extension View {
    func pill() -> some View {
        font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 11).padding(.vertical, 8)
            .background(Color.paper, in: .capsule)
            .contentShape(.capsule)
    }
}
