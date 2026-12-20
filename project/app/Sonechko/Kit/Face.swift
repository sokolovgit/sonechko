import HearthCore
import SonechkoArt
import SonechkoSave
import SwiftUI

/// A portrait of a family member. Small ones are pictures that blink now and then, and big ones are alive.
struct Face: View {
    @Environment(GameStore.self) private var store
    let who: PersonID, mood: Mood, size: CGFloat
    init(_ who: PersonID, _ mood: Mood, _ size: CGFloat) {
        self.who = who
        self.mood = mood
        self.size = size
    }

    var body: some View {
        let model = store.family.model(who)
        Group {
            if !model.isPainted, size >= 120 {
                LiveFigure(model: model, crop: .bust, mood: mood, isPlayful: false)
            } else {
                TimelineView(.periodic(from: .now, by: 0.16)) { time in
                    let phase = (time.date.timeIntervalSinceReferenceDate + Double(who.rawValue.unicodeScalars.first!.value) * 0.7).truncatingRemainder(dividingBy: 3.7), shut = phase < 0.17
                    if model.isPainted {
                        Art(.portrait(store.family[who].look, mood, blink: shut), size)
                    } else {
                        Still(.somebody(model, shut && [.calm, .thinking, .surprised].contains(mood) ? .sleepy : mood, heading: 10, .bust), size)
                    }
                }
            }
        }
        .frame(width: size, height: size, alignment: .bottom)
        .clipped()
        .accessibilityHidden(true)
    }
}
