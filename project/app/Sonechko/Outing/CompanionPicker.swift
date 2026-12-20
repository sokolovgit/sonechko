import HearthCore
import HearthInk
import HearthOuting
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Two of the family come along. Whoever was chosen first makes room for a third.
struct CompanionPicker: View {
    @Environment(GameStore.self) private var store
    let day: Afternoon
    @State private var chosen: [PersonID] = []

    var body: some View {
        let family = store.residents, columns = min(family.count, 3)
        VStack {
            Spacer()
            VStack(spacing: 14) {
                Text("Who's coming along?").font(.ui(23, 800)).foregroundStyle(Color.ink)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
                    ForEach(family, id: \.self) { who in card(who) }
                }
                .padding(.horizontal, columns < 3 ? 50 : 0)
                HStack(spacing: 10) {
                    InkButton(title: "Another day", kind: .quiet, size: 17, cue: .close) { store.go(.home) }
                    InkButton(title: "Let's go", icon: .next, size: 20, cue: .open) { day.setOut(with: chosen) }
                        .disabled(chosen.count < 2).opacity(chosen.count < 2 ? 0.45 : 1)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .paper(.paper, radius: 28, weight: 2, lift: 4)
            .padding(.horizontal, 10).padding(.bottom, 10)
        }
        .onAppear {
            if chosen.isEmpty, family.count == 2 { chosen = family }
            store.remoteControl = { words in
                for word in words.dropFirst() { choose(PersonID(word)) }
                day.setOut(with: chosen)
            }
        }
    }

    private func card(_ who: PersonID) -> some View {
        let on = chosen.contains(who), look = store.family[who].look
        return Button { store.fire(on ? .drop : .pickUp); choose(who) } label: {
            VStack(spacing: 2) {
                Group {
                    if who == .cat { Art(.cat(store.family.cat.look, .sit, 0), 92).frame(height: 104, alignment: .bottom) } else {
                        Art(.person(look, look.build == .baby ? .sit : on ? .wave : .idle, 2), 104).frame(height: 104, alignment: .bottom).clipped()
                    }
                }
                .padding(.bottom, 2)
                Text(store.family.name(who)).font(.ui(16, 800)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 6).padding(.vertical, 8).frame(maxWidth: .infinity)
            .paper(on ? Color(0xFFE5A6 as Tone) : .linen, radius: 18, weight: on ? 2.4 : 1.4, lift: on ? 0 : 3)
            .overlay(alignment: .topTrailing) { if on { Art(.ornament(.tick), 26).offset(x: 5, y: -7).transition(.scale) } }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(store.family.name(who))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func choose(_ who: PersonID) {
        withAnimation(.spring(duration: 0.25, bounce: 0.4)) { if chosen.contains(who) { chosen.removeAll { $0 == who } } else { chosen = (chosen + [who]).suffix(2) } }
    }
}
