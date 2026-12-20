import HearthCore
import SonechkoArt
import SonechkoSave
import SwiftUI

/// A portrait of a family member that blinks now and then.
struct Face: View {
    @Environment(GameStore.self) private var store
    let who: PersonID, mood: Mood, size: CGFloat
    init(_ who: PersonID, _ mood: Mood, _ size: CGFloat) {
        self.who = who
        self.mood = mood
        self.size = size
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.16)) { time in
            let phase = (time.date.timeIntervalSinceReferenceDate + Double(who.rawValue.unicodeScalars.first!.value) * 0.7).truncatingRemainder(dividingBy: 3.7)
            if who == .cat {
                Art(.cat(store.family.cat.look, .sit, Int(phase * 5) % 10), size * 1.02)
            } else {
                Art(.portrait(store.family[who].look, mood, blink: phase < 0.17), size)
            }
        }
        .frame(width: size, height: size, alignment: .bottom)
        .clipped()
        .accessibilityHidden(true)
    }
}
