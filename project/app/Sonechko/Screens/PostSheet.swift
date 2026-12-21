import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// A card from somebody in town about the newest furniture, and the small thing that came with it.
struct PostSheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var out = false

    var body: some View {
        Sheet(title: "In the postbox", icon: .letter, tall: false, onClose: onClose) {
            if store.hasWallCard {
                WallCard { if store.state.post.isEmpty { onClose() } else { withAnimation(.easeInOut(duration: 0.25)) { store.readWallCard() }; slide() } }
            } else if let project = store.state.post.first {
                VStack(spacing: 18) {
                    PostCard(project: project)
                        .rotationEffect(.degrees(out ? -1.4 : 5)).offset(y: out ? 0 : 60)
                        .id(project)
                    RewardStrip(reward: store.book.post[store.state.postOpened % store.book.post.count], size: 26)
                    InkButton(title: "Take it in", icon: .gift, size: 20, cue: .gift) {
                        let isLast = store.state.post.count == 1
                        store.send(.openPost)
                        if isLast { onClose() } else { slide() }
                    }
                    if store.state.post.count > 1 { Text("\(store.state.post.count - 1) more in the box").font(.ui(13, 600)).foregroundStyle(Color.soft) }
                }
                .padding(.horizontal, 18).padding(.bottom, 26)
            }
        }
        .onAppear { if !store.hasWallCard { slide() } }
    }

    private func slide() {
        out = false
        store.fire(.page)
        withAnimation(.spring(duration: 0.5, bounce: 0.35).delay(0.05)) { out = true }
    }
}

/// Printed on the left, stamped on the right.
private struct PostCard: View {
    @Environment(GameStore.self) private var store
    let project: ProjectID

    var body: some View {
        let card = Story.card(project)
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Text(card.text).font(.ui(17, 600)).foregroundStyle(Color.ink).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text(card.from).font(.ui(14, 800)).foregroundStyle(Color.soft)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Rectangle().fill(Color.ink.opacity(0.18)).frame(width: 1.2).padding(.vertical, 4)
            VStack(alignment: .trailing, spacing: 16) {
                stamp
                VStack(spacing: 13) { ForEach(0..<3, id: \.self) { _ in Rectangle().fill(Color.ink.opacity(0.22)).frame(width: 78, height: 1.2) } }
            }
            .frame(width: 84)
        }
        .padding(16)
        .frame(minHeight: 176)
        .paper(.paper, radius: 8, weight: 1.5, lift: 5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A card. \(card.text) From: \(card.from)")
    }

    private var stampPicture: some View {
        let piece = Furnishing.byProject[project.rawValue]!, size = piece.canvas, k = min(52 / size.width, 56 / size.height)
        return Art(.furniture(project.rawValue, store.house.finish(piece), 0), size.width * k)
    }

    private var stamp: some View {
        stampPicture
            .frame(width: 58, height: 62).clipped()
            .background(Color(0xDDE8C6 as Tone))
            .padding(5).background(Color.paper)
            .overlay(Rectangle().strokeBorder(Color.ink.opacity(0.55), style: StrokeStyle(lineWidth: 1.6, dash: [3, 2.4])))
            .rotationEffect(.degrees(2))
            .overlay(alignment: .bottomLeading) {
                ZStack { ForEach([34, 25] as [CGFloat], id: \.self) { Circle().stroke(Color(0xB4543F as Tone).opacity(0.5), lineWidth: 1.5).frame(width: $0) } }.offset(x: -16, y: 12)
            }
    }
}
