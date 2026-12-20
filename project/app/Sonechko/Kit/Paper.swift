import HearthInk
import HearthStage
import SonechkoArt
import SwiftUI

/// A hand-inked rounded rectangle outline that fits any size.
struct InkEdge: Shape {
    var radius: CGFloat
    var weight: CGFloat = 1.7
    var seed: UInt64 = 1

    func path(in rect: CGRect) -> Path {
        guard rect.width > 4, rect.height > 4 else { return Path() }
        let r = min(radius, rect.width / 2, rect.height / 2)
        let base = CGPath(roundedRect: rect.insetBy(dx: weight * 0.6, dy: weight * 0.6), cornerWidth: r, cornerHeight: r, transform: nil)
        let out = CGMutablePath()
        for line in Rough.flatten(base, step: 2.4) {
            if let ribbon = Rough.ribbon(line, width: weight, wander: 0.5, seed: seed) { out.addPath(ribbon) }
        }
        return Path(out)
    }
}

struct Paper: ViewModifier {
    var fill: Color
    var radius: CGFloat
    var weight: CGFloat
    var lift: CGFloat

    func body(content: Content) -> some View {
        content.background {
            ZStack {
                if lift > 0 { RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.ink.opacity(0.22)).offset(y: lift) }
                RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill)
                InkEdge(radius: radius, weight: weight, seed: UInt64(radius * 7 + lift)).fill(Color.ink)
            }
        }
    }
}

extension View {
    func paper(_ fill: Color = .paper, radius: CGFloat = 16, weight: CGFloat = 1.7, lift: CGFloat = 2.5) -> some View {
        modifier(Paper(fill: fill, radius: radius, weight: weight, lift: lift))
    }

    /// Reports where this view is on screen.
    func anchor(_ id: AnchorID, _ store: GameStore) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { store.anchors[id] = $0 }
    }
}

/// Presses down like a soft rubber stamp.
struct Squish: ButtonStyle {
    var depth: CGFloat = 0.93
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? depth : 1)
            .animation(.spring(duration: 0.22, bounce: 0.5), value: configuration.isPressed)
            .contentShape(Rectangle())
    }
}

struct InkButton: View {
    @Environment(GameStore.self) private var store
    enum Kind { case go, plain, warm, quiet }
    let title: String
    var icon: Icon?
    var kind: Kind = .go
    var size: CGFloat = 17
    var cue: Cue = .tap
    let action: () -> Void

    private var fill: Color {
        switch kind {
        case .go: Color(0xA9C77F as Tone)
        case .plain: .paper
        case .warm: Color(0xF3C876 as Tone)
        case .quiet: .linen
        }
    }

    var body: some View {
        Button {
            store.fire(cue)
            action()
        } label: {
            HStack(spacing: size * 0.4) {
                if let icon { Art(icon, size * 1.35) }
                if !title.isEmpty { Text(title).font(.ui(size, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7) }
            }
            .padding(.horizontal, size * 0.95)
            .padding(.vertical, size * 0.5)
            .frame(minHeight: 44)
            .paper(fill, radius: size * 0.85)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(title.isEmpty ? (icon?.rawValue ?? "button") : title)
    }
}

/// A round picture button.
struct IconButton: View {
    @Environment(GameStore.self) private var store
    let icon: Icon
    let label: String
    var size: CGFloat = 46
    var badge = 0
    var fill: Color = .paper
    var cue: Cue = .tap
    let action: () -> Void

    var body: some View {
        Button {
            store.fire(cue)
            action()
        } label: {
            Art(icon, size * 0.66)
                .frame(width: size, height: size)
                .paper(fill, radius: size * 0.36)
                .overlay(alignment: .topTrailing) { if badge > 0 { CountBadge(count: badge).offset(x: 6, y: -6) } }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
    }
}

struct CountBadge: View {
    let count: Int
    var body: some View {
        Text("\(count)").font(.ui(12, 800)).foregroundStyle(Color.paper)
            .padding(.horizontal, 5).frame(minWidth: 20, minHeight: 20)
            .background(Capsule().fill(Color(Hue.terracotta)))
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1.2))
    }
}

/// Full-screen dimmed backdrop with a paper sheet that slides up.
struct Sheet<Content: View>: View {
    @Environment(GameStore.self) private var store
    let title: String
    var icon: Icon?
    var tall = true
    let onClose: () -> Void
    @ViewBuilder let content: Content
    @State private var shown = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(shown ? 0.32 : 0).ignoresSafeArea().onTapGesture(perform: close).accessibilityHidden(true)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    if let icon { Art(icon, 34) }
                    Text(title).font(.ui(23, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
                    Spacer()
                    if store.remark == nil { RemarkButton() }
                    IconButton(icon: .cross, label: "Close", size: 44, fill: .linen, cue: .close, action: close)
                }
                .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 8)
                content
            }
            .frame(maxWidth: .infinity, maxHeight: tall ? .infinity : nil, alignment: .top)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(Color.paper)
                    .overlay(alignment: .top) { InkEdge(radius: 28, weight: 2, seed: 9).fill(Color.ink).padding(.bottom, -60).clipped() }
                    .ignoresSafeArea(edges: .bottom)
            }
            .padding(.top, tall ? 74 : 0)
            .offset(y: shown ? 0 : 900)
        }
        .onAppear { withAnimation(.spring(duration: 0.42, bounce: 0.18)) { shown = true } }
    }

    private func close() {
        withAnimation(.easeIn(duration: 0.2)) { shown = false }
        Task {
            try? await Task.sleep(for: .seconds(0.18))
            onClose()
        }
    }
}
