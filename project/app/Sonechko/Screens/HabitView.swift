import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// One question on a quiet evening: what does somebody do when nobody's looking? They show it while she chooses.
struct HabitView: View {
    @Environment(GameStore.self) private var store
    let who: PersonID
    let onDone: () -> Void
    @State private var picked: Habit?
    @State private var shown = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(shown ? 0.3 : 0).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("When nobody's looking, \(store.family.name(who))…").font(.ui(21, 800)).foregroundStyle(Color.ink).multilineTextAlignment(.center)
                LiveFigure(model: store.family.model(who), isPlayful: false, act: picked?.acts.first).frame(height: 190)
                    .background(alignment: .bottom) { Ellipse().fill(Color.ink.opacity(0.1)).frame(width: 110, height: 18).offset(y: -6) }
                HabitRows(who: who, picked: picked?.id) { picked = $0 }
                InkButton(title: "Yes, that's \(store.family.name(who))", icon: .heart, size: 18, cue: .finished) {
                    guard let picked else { return }
                    store.pick(picked, for: who)
                    onDone()
                }
                .opacity(picked == nil ? 0.4 : 1).disabled(picked == nil).padding(.top, 2)
            }
            .padding(20)
            .paper(.paper, radius: 28, weight: 2, lift: 4)
            .padding(.horizontal, 12).padding(.bottom, 22)
            .offset(y: shown ? 0 : 620)
        }
        .onAppear {
            picked = store.family.habit(who)
            withAnimation(.spring(duration: 0.55, bounce: 0.25)) { shown = true }
            store.remoteControl = { words in
                if let i = words.last.flatMap(Int.init), let all = Habit.all[who], all.indices.contains(i) { picked = all[i] }
                if words.last == "done", let picked { store.pick(picked, for: who); onDone() }
            }
        }
    }
}

struct HabitRows: View {
    @Environment(GameStore.self) private var store
    let who: PersonID, picked: String?
    let onPick: (Habit) -> Void
    var body: some View {
        VStack(spacing: 11) {
            ForEach(Habit.all[who] ?? []) { habit in
                let isOn = habit.id == picked
                Button { store.fire(.tap); withAnimation(.easeOut(duration: 0.15)) { onPick(habit) } } label: {
                    Text("…\(habit.text).").font(.ui(17, 700)).foregroundStyle(Color.ink).lineLimit(2).multilineTextAlignment(.center)
                        .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 50)
                        .paper(isOn ? Color(0xFFE5A6 as Tone) : .linen, radius: 17, weight: isOn ? 2.4 : 1.4, lift: isOn ? 0 : 3)
                }
                .buttonStyle(Squish())
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}
