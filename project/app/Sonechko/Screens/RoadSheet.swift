import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// The lane to the house. Every level is a stepping stone with something lying on it.
struct RoadSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    private let step: CGFloat = 92, ahead = 24

    var body: some View {
        let level = store.state.level, first = max(1, level - 3), last = level + ahead
        Sheet(title: "The lane home", icon: .star, onClose: onClose) {
            VStack(spacing: 10) {
                progress(level)
                ScrollViewReader { reader in
                    ScrollView {
                        ZStack(alignment: .top) {
                            Lane(last: last, rows: last - first + 1, step: step, top: step + 16)
                            VStack(spacing: 0) {
                                Art(.icon(.house), 92).frame(height: step + 16)
                                ForEach((first...last).reversed(), id: \.self) { n in
                                    stone(n, level).frame(height: step).id(n)
                                }
                            }
                        }
                        .padding(.bottom, 60)
                    }
                    .scrollIndicators(.hidden)
                    .onAppear { reader.scrollTo(level, anchor: .center) }
                }
            }
        }
    }

    private func progress(_ level: Int) -> some View {
        let need = store.engine.xpForNextLevel ?? 1, have = min(need, store.state.xp)
        return HStack(spacing: 10) {
            Art(.star, 30)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.linen)
                GeometryReader { g in Capsule().fill(Color(Hue.honey)).frame(width: max(14, g.size.width * CGFloat(have) / CGFloat(need))) }
                InkEdge(radius: 9, weight: 1.4).fill(Color.ink)
            }
            .frame(height: 18)
            Text("\(need - have) to go").font(.ui(14, 700)).foregroundStyle(Color.ink).fixedSize()
        }
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Level \(level), \(need - have) stars to the next")
    }

    /// The lane wanders from side to side, and the stones lie on it.
    static func sway(_ n: CGFloat) -> CGFloat { sin(n * 0.9) * 58 }

    private func stone(_ n: Int, _ level: Int) -> some View {
        let done = n <= level, next = n == level + 1, x = Self.sway(CGFloat(n))
        return ZStack {
            Ellipse().fill(Color(done ? 0xE9DDC5 : next ? 0xFFE5A6 : 0xF4ECDB as Tone)).frame(width: 74, height: 54)
            InkEdge(radius: 27, weight: next ? 2.2 : 1.4, seed: UInt64(n)).fill(Color.ink.opacity(done || next ? 1 : 0.55)).frame(width: 74, height: 54)
            Text("\(n)").font(.ui(21, 800)).foregroundStyle(Color.ink.opacity(done || next ? 1 : 0.6))
            if n == level { Art(.ladybug(open: 0, 0), 34).offset(x: 24, y: -24) }
            gifts(store.engine.reward(forLevel: n), done, trailing: x > 0).offset(x: x > 0 ? -108 : 108)
        }
        .offset(x: x)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(n)\(done ? ", reached" : "")")
    }

    private func gifts(_ reward: Reward, _ done: Bool, trailing: Bool) -> some View {
        HStack(spacing: 4) {
            if done {
                Art(.ornament(.tick), 24)
            } else {
                ForEach(reward.items, id: \.self) { Art($0, 40) }
                ForEach(reward.boosters, id: \.self) { Art($0.picture, 34) }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 2) { Art(.energy, 17); Text("\(reward.energy)") }
                    HStack(spacing: 2) { Art(.coins, 17); Text("\(reward.coins)") }
                }
                .font(.ui(12.5, 700)).foregroundStyle(Color.ink)
            }
        }
        .frame(width: 124, alignment: trailing ? .trailing : .leading)
    }
}

/// The lane itself, and a little grass beside it.
private struct Lane: View {
    let last: Int, rows: Int, step: CGFloat, top: CGFloat
    var body: some View {
        Canvas { c, size in
            c.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(0xD3DFB4 as Tone)))
            for i in 0..<(rows * 5) {
                let x = CGFloat((i * 137) % 100) / 100 * size.width, y = CGFloat(i) * step / 5 + 12
                c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 5, height: 5)), with: .color(Color(i.isMultiple(of: 3) ? 0xF3C1B4 : 0xB7CB8E as Tone)))
            }
            var path = Path()
            path.move(to: CGPoint(x: size.width / 2, y: top * 0.6))
            for y in stride(from: top, through: size.height + 40, by: 10) {
                let n = CGFloat(last) - (y - top - step / 2) / step
                path.addLine(to: CGPoint(x: size.width / 2 + RoadSheet.sway(n), y: y))
            }
            c.stroke(path, with: .color(Color(0xE8D3A6 as Tone)), style: StrokeStyle(lineWidth: 108, lineCap: .round, lineJoin: .round))
            c.stroke(path, with: .color(Color(0xF3E4C1 as Tone)), style: StrokeStyle(lineWidth: 90, lineCap: .round, lineJoin: .round))
        }
        .frame(height: top + CGFloat(rows) * step + 60)
    }
}
