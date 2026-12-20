import CoreGraphics
import HearthInk

/// Two things show her own home once they stand in it: the tapestry has her family in thread, the dolls' house has her walls.
public struct Likeness: Hashable, Sendable {
    public struct Figure: Hashable, Sendable {
        let hair: Tone, skin: Tone, cloth: Tone, height: Double
        public init(_ look: PersonLook, _ clothes: [Clothes]) {
            hair = look.hairTone
            skin = look.skinTone
            let main = [Garment.Slot.dress, .coat, .top, .bottom].lazy.compactMap { slot in clothes.first { $0.slot == slot } }.first
            cloth = main?.cloth.fabric.base ?? Hue.straw
            height = switch look.build { case .adult: 21; case .elder: 17.5; case .child: 14; case .baby: 10 }
        }
    }
    let people: [Figure], cat: Tone?, rooms: [Tone]
    public init(people: [Figure], cat: CatLook?, rooms: [Wall]) {
        self.people = people
        self.cat = cat?.base
        self.rooms = rooms.map { $0.mural == .night ? 0x47557F : $0.mural == .meadow ? 0xCFE3C0 : $0.paper.fabric.base }
    }
    public static let things: Set<String> = ["cloth.11", "toy.8"]
}
