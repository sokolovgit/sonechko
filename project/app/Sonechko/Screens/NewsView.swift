import HearthInk
import SonechkoArt
import SonechkoContent
import SwiftUI

/// One page, shown once, for a house that's older than the last big change.
struct NewsView: View {
    @Environment(GameStore.self) private var store
    @State private var shown = 0
    var body: some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("What's new at home").font(.ui(26, 800)).foregroundStyle(Color.ink)
                ForEach(Array(News.entries.enumerated()), id: \.offset) { i, entry in
                    HStack(spacing: 12) {
                        Art(entry.picture, 52)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.title).font(.ui(16.5, 800)).foregroundStyle(Color.ink)
                            Text(entry.text).font(.ui(14, 500)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .opacity(i < shown ? 1 : 0).offset(x: i < shown ? 0 : -24)
                }
                InkButton(title: "Let's have a look", icon: .house, size: 19) { withAnimation { store.finishMoment() } }.padding(.top, 4)
            }
            .padding(20).paper(.paper, radius: 28, weight: 2, lift: 4).padding(.horizontal, 14)
        }
        .onAppear {
            store.fire(.page)
            for i in 0..<News.entries.count { store.after(0.25 + Double(i) * 0.16) { withAnimation(.spring(duration: 0.4, bounce: 0.3)) { shown = i + 1 } } }
        }
    }
}
