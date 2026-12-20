import HearthCore
import HearthInk
import SonechkoArt
import SonechkoSave
import SwiftUI

/// Level, sunshine, coins and dewdrops. The same on both main screens.
struct Hud: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        HStack(spacing: 6) {
            LevelBadge()
            Pill(.energy, store.shown(.energy), id: .energy, detail: energyDetail, plus: true) { store.sheet = .energy }
            Pill(.coins, store.shown(.coins), id: .coins) { store.sheet = .shop }
            Pill(.gems, store.shown(.gems), id: .gems) { store.sheet = .shop }
            Spacer(minLength: 0)
            RemarkButton(size: 36)
            IconButton(icon: .gear, label: "Settings", size: 36) { store.sheet = .settings }
        }
        .padding(.horizontal, 10)
    }

    private var energyDetail: String? {
        guard let wait = store.engine.energyWait(at: store.now) else { return nil }
        return Duration.seconds(wait.rounded(.up)).formatted(.time(pattern: .minuteSecond))
    }
}

private struct LevelBadge: View {
    @Environment(GameStore.self) private var store
    var body: some View {
        let need = Double(store.engine.xpForNextLevel ?? 1), part = min(1, Double(store.shown(.xp)) / max(1, need))
        Button { store.fire(.tap); store.sheet = .album } label: {
            ZStack {
                Circle().stroke(Color.linen, lineWidth: 5)
                Circle().trim(from: 0, to: part).stroke(Color(Hue.honey), style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
                Circle().strokeBorder(Color.ink, lineWidth: 1.3).padding(-3.4)
                Art(.star, 38)
                Text("\(store.state.level)").font(.ui(store.state.level > 9 ? 13 : 15, 800)).foregroundStyle(Color.ink).offset(y: 2)
            }
            .frame(width: 44, height: 44)
            .background(Circle().fill(Color.paper))
        }
        .buttonStyle(Squish())
        .animation(.spring(duration: 0.5), value: part)
        .anchor(.xp, store)
        .accessibilityLabel("Level \(store.state.level), \(Int(part * 100)) percent to the next")
    }
}

private struct Pill: View {
    @Environment(GameStore.self) private var store
    let icon: Icon, value: Int, id: AnchorID
    var detail: String?
    var plus = false
    let action: () -> Void
    @State private var bump = false

    init(_ icon: Icon, _ value: Int, id: AnchorID, detail: String? = nil, plus: Bool = false, action: @escaping () -> Void) {
        self.icon = icon
        self.value = value
        self.id = id
        self.detail = detail
        self.plus = plus
        self.action = action
    }

    var body: some View {
        Button { store.fire(.tap); action() } label: {
            HStack(spacing: 4) {
                Art(icon, 25).scaleEffect(bump ? 1.25 : 1)
                VStack(alignment: .leading, spacing: -2) {
                    Text(verbatim: "\(value)").font(.ui(16, 800)).foregroundStyle(Color.ink).contentTransition(.numericText(value: Double(value))).monospacedDigit()
                    if let detail { Text(detail).font(.ui(9.5, 600)).foregroundStyle(Color.soft).monospacedDigit() }
                }
                if plus { Art(.plus, 14) }
            }
            .padding(.leading, 5).padding(.trailing, 8)
            .frame(height: 36)
            .paper(.paper, radius: 14, weight: 1.5, lift: 2)
        }
        .buttonStyle(Squish())
        .fixedSize()
        .anchor(id, store)
        .onChange(of: value) { old, new in
            guard new > old else { return }
            withAnimation(.spring(duration: 0.15)) { bump = true }
            withAnimation(.spring(duration: 0.3, bounce: 0.5).delay(0.12)) { bump = false }
        }
        .animation(.snappy(duration: 0.25), value: value)
        .accessibilityLabel("\(value) \(icon.rawValue)")
    }
}
