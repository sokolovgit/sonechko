import HearthCore
import HearthInk
import SonechkoArt
import SonechkoSave
import SwiftUI

/// What hangs in somebody's wardrobe, and what they wear when.
struct WardrobeView: View {
    @Environment(GameStore.self) private var store
    @Binding var member: Family.Member
    @Binding var occasion: Occasion
    @State private var rail = Garment.Slot.top
    /// The garment whose cloth is being chosen.
    @State private var held: String?

    private var wearing: [Clothes] { member.clothes(occasion) }
    private var rails: [Garment.Slot] { Garment.Slot.allCases.filter { slot in member.wardrobe.all.contains { Garment.all[$0]?.slot == slot } }.sorted { $0.place < $1.place } }

    var body: some View {
        VStack(spacing: 8) {
            row(rails, isOn: { $0 == rail }, name: \.name) { rail = $0; held = wearing.first { $0.slot == rail }?.garment }
            let hanging = member.wardrobe.all.filter { Garment.all[$0]?.slot == rail }
            Picks(title: "", count: hanging.count, names: hanging.map { Garment.all[$0]!.name }, isOn: { i in wearing.contains { $0.garment == hanging[i] } }) { pick(hanging[$0]) } picture: { .clothes(cloth(of: hanging[$0])) }
                .padding(.horizontal, 12)
            if let now = wearing.first(where: { $0.garment == held }) ?? wearing.first(where: { $0.slot == rail }) {
                ClothPicker(cloth: now.cloth, room: store.home.focus) { cloth in
                    store.fire(.restyle)
                    change { $0.map { $0.garment == now.garment ? Clothes(now.garment, cloth) : $0 } }
                }
            } else {
                Text("Pick something from the rail.").font(.note(22)).foregroundStyle(Color.soft).padding(.top, 50)
            }
        }
        .padding(.bottom, 12)
        .onChange(of: occasion) { held = nil }
        // wear best dress flowers 12 0: the occasion, a garment, and its cloth
        .onAppear { let other = store.remoteControl; store.remoteControl = { words in
            guard words.first == "wear" else { other?(words); return }
            if words.count > 1, let o = Occasion(rawValue: words[1]) { occasion = o }
            guard words.count > 2, let slot = Garment.all[words[2]]?.slot else { return }
            rail = slot
            held = words[2]
            var new = cloth(of: words[2])
            if words.count > 5 { new.cloth = Cloth(.init(rawValue: words[3]) ?? .plain, Int(words[4]) ?? 0, Int(words[5]) ?? 0) }
            change { Clothes.putOn(new, over: $0) }
        } }
    }

    private func row<T: Hashable>(_ all: [T], isOn: @escaping (T) -> Bool, name: KeyPath<T, String>, _ action: @escaping (T) -> Void) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(all, id: \.self) { one in
                    Button { store.fire(.tap); action(one) } label: {
                        Text(one[keyPath: name]).font(.ui(14, 700)).foregroundStyle(Color.ink).padding(.horizontal, 12).frame(height: 36)
                            .paper(isOn(one) ? Color(0xFFE5A6 as Tone) : .linen, radius: 13, weight: isOn(one) ? 2 : 1.2, lift: isOn(one) ? 0 : 2)
                    }
                    .buttonStyle(Squish())
                    .accessibilityAddTraits(isOn(one) ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
    }

    private func change(_ edit: ([Clothes]) -> [Clothes]) { member.wardrobe.outfits[occasion] = edit(wearing) }

    /// The cloth it was in last, wherever it was worn.
    private func cloth(of garment: String) -> Clothes {
        if let on = wearing.first(where: { $0.garment == garment }) { return on }
        for other in Occasion.allCases { if let c = member.wardrobe.outfits[other]?.first(where: { $0.garment == garment }) { return c } }
        return Clothes(garment, member.firstCloth(garment))
    }

    /// Puts it on, or takes it off if it was the one in her hand.
    private func pick(_ garment: String) {
        if wearing.contains(where: { $0.garment == garment }) {
            if held == garment { change { $0.filter { $0.garment != garment } }; held = nil } else { held = garment }
        } else {
            let new = cloth(of: garment)
            change { Clothes.putOn(new, over: $0) }
            held = garment
        }
    }
}

extension Occasion {
    var name: String {
        switch self {
        case .home: "Every day"
        case .best: "For best"
        case .bed: "In bed"
        case .out: "Out and about"
        }
    }
}

extension Garment.Slot {
    var name: String {
        switch self {
        case .top: "Tops"
        case .bottom: "Trousers"
        case .dress: "Dresses"
        case .coat: "Over it"
        case .hat: "Hats"
        case .glasses: "Glasses"
        case .accessory: "Extras"
        case .shoes: "Shoes"
        }
    }
    /// The order on the rail.
    var place: Int { [.top, .dress, .bottom, .coat, .hat, .accessory, .glasses, .shoes].firstIndex(of: self) ?? 9 }
}
