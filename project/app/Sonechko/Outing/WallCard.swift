import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// The caretaker's card, with a picture the children have improved. It waits in the postbox for as long as it has to.
struct WallCard: View {
    @Environment(GameStore.self) private var store
    let onLater: () -> Void
    @State private var out = false

    var body: some View {
        let card = OldWall.invitation
        VStack(spacing: 18) {
            VStack(spacing: 12) {
                Art(.wall(.invitation), 306).clipShape(RoundedRectangle(cornerRadius: 5)).overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.ink.opacity(0.35), lineWidth: 1))
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.text).font(.ui(16.5, 600)).foregroundStyle(Color.ink).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    Text(card.from).font(.ui(14, 800)).foregroundStyle(Color.soft)
                }
                .frame(width: 306, alignment: .leading)
            }
            .padding(14)
            .paper(.paper, radius: 8, weight: 1.5, lift: 5)
            .rotationEffect(.degrees(out ? -1 : 5)).offset(y: out ? 0 : 60)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("A card. \(card.text) From: \(card.from)")
            HStack(spacing: 10) {
                InkButton(title: "Later", kind: .quiet, size: 17, cue: .close, action: onLater)
                InkButton(title: "Let's go", icon: .next, size: 20, cue: .open) { store.goToWall() }
            }
            Text("A signpost by the path will show you the way.").font(.ui(13, 600)).foregroundStyle(Color.soft)
        }
        .padding(.horizontal, 18).padding(.bottom, 24)
        .onAppear {
            store.fire(.page)
            withAnimation(.spring(duration: 0.5, bounce: 0.35).delay(0.05)) { out = true }
        }
        .onDisappear { store.readWallCard() }
    }
}
