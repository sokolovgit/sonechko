import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Makes or changes one family member.
struct CreateView: View {
    @Environment(GameStore.self) private var store
    let who: PersonID
    var isEditing = false
    let onDone: () -> Void
    @FocusState private var typing: Bool
    @State private var shown = false

    private var heading: (String, String) {
        if isEditing { return (store.family.name(who), "Anything can change.") }
        return switch who {
        case .a: ("Who's moving in?", "The first of two. Somebody handy.")
        case .b: ("And with whom?", "Somebody with an eye for cushions.")
        case .cat: ("Somebody's at the door", "Four paws. No luggage.")
        case .child where store.state.chapter >= 4: ("Look who's grown!", "A few springs later.")
        case .child: ("Somebody very small", "Brand new. Slightly wrinkled.")
        default: ("Forty boxes and a hat", "Arriving Tuesday.")
        }
    }

    var body: some View {
        ZStack {
            Color(0xF6E6C6 as Tone).ignoresSafeArea()
            VStack(spacing: 10) {
                VStack(spacing: 0) {
                    Text(heading.0).font(.ui(27, 800)).foregroundStyle(Color.ink)
                    Text(heading.1).font(.note(22)).foregroundStyle(Color.soft)
                }
                .padding(.top, 8)
                preview
                nameField
                ScrollView {
                    VStack(spacing: 14) { if who == .cat { catOptions } else { personOptions } }
                        .padding(.horizontal, 16).padding(.vertical, 6)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                HStack(spacing: 12) {
                    InkButton(title: "Surprise me", icon: .swap, kind: .warm, size: 17, cue: .restyle, action: surprise)
                    InkButton(title: isEditing ? "Done" : "That's the one", icon: .check, size: 18, cue: .finished) {
                        typing = false
                        if store.family.name(who).trimmingCharacters(in: .whitespaces).isEmpty { rename(defaultName) }
                        onDone()
                    }
                }
                .padding(.bottom, 10)
            }
            .offset(y: shown ? 0 : 40).opacity(shown ? 1 : 0)
        }
        .onAppear { withAnimation(.spring(duration: 0.5, bounce: 0.25)) { shown = true } }
    }

    private var preview: some View {
        TimelineView(.periodic(from: .now, by: 0.11)) { t in
            let f = Int(t.date.timeIntervalSinceReferenceDate / 0.11)
            if who == .cat {
                let act: CatAct = [.sit, .wash, .stretch, .bat][f / 40 % 4]
                Art(.cat(store.family.cat.look, act, f % act.frames), 200)
            } else {
                let act: PersonAct = [.idle, .wave, .idle, .dance][f / 30 % 4]
                Art(.person(store.family[who].look, act, f % act.frames), store.family[who].look.build == .baby ? 270 : 190)
            }
        }
        .frame(height: 226, alignment: .bottom)
        .clipped()
        .background(alignment: .bottom) { Ellipse().fill(Color.ink.opacity(0.1)).frame(width: 130, height: 22).offset(y: -2) }
    }

    private var defaultName: String { Family().name(who) }
    private func rename(_ s: String) { if who == .cat { store.family.cat.name = s } else { store.family[who].name = s } }

    private var nameField: some View {
        let name = Binding(get: { store.family.name(who) }, set: { rename(String($0.prefix(14))) })
        return HStack(spacing: 8) {
            Art(.pencil, 24)
            TextField("Name", text: name).font(.ui(23, 800)).foregroundStyle(Color.ink).multilineTextAlignment(.center).focused($typing).submitLabel(.done).autocorrectionDisabled()
            Color.clear.frame(width: 24, height: 1)
        }
        .padding(.horizontal, 14).frame(width: 260, height: 50)
        .paper(.paper, radius: 18)
        .onTapGesture { typing = true }
    }

    // MARK: Options

    private func look<T>(_ key: WritableKeyPath<PersonLook, T>) -> Binding<T> {
        Binding(get: { store.family[who].look[keyPath: key] }, set: { store.family[who].look[keyPath: key] = $0 })
    }

    @ViewBuilder private var personOptions: some View {
        Swatches(title: "Skin", tones: PersonLook.skins, selection: look(\.skin))
        Swatches(title: "Hair colour", tones: PersonLook.hairs, selection: look(\.hairColor))
        if store.family[who].look.build != .baby {
            Picks(title: "Hair", count: PersonLook.hairNames.count, names: PersonLook.hairNames, selection: look(\.hair)) { i in
                var l = store.family[who].look
                l.hair = i
                return .portrait(l, .happy, blink: false)
            }
            Picks(title: "Clothes", count: PersonLook.outfitNames.count, names: PersonLook.outfitNames, selection: look(\.outfit)) { i in
                var l = store.family[who].look
                l.outfit = i
                return .person(l, .idle, 0)
            }
        }
        Swatches(title: "Colour", tones: PersonLook.cloths, selection: look(\.color))
        if store.family[who].look.build != .baby {
            Toggle(isOn: look(\.glasses)) { Text("Glasses").font(.ui(17, 700)).foregroundStyle(Color.ink) }.tint(Color(Hue.leaf)).padding(.horizontal, 4)
        }
    }

    @ViewBuilder private var catOptions: some View {
        Picks(title: "Coat", count: CatLook.Coat.allCases.count, names: ["Ginger", "Cream", "Grey", "Black", "Calico", "Brown"], selection: Binding(get: { store.family.cat.look.coat.rawValue }, set: { store.family.cat.look.coat = .init(rawValue: $0) ?? .ginger })) { i in
            .cat(CatLook(coat: .init(rawValue: i) ?? .ginger, marks: store.family.cat.look.marks), .sit, 0)
        }
        Picks(title: "Markings", count: 4, names: ["Plain", "Stripes", "Patches", "Socks"], selection: Binding(get: { store.family.cat.look.marks }, set: { store.family.cat.look.marks = $0 })) { i in
            .cat(CatLook(coat: store.family.cat.look.coat, marks: i), .sit, 0)
        }
    }

    private func surprise() {
        if who == .cat {
            store.family.cat.look = CatLook(coat: CatLook.Coat.allCases.randomElement()!, marks: Int.random(in: 0...3))
            store.sound.play("meow")
        } else {
            let build = store.family[who].look.build
            store.family[who].look = PersonLook(
                build: build, skin: .random(in: 0..<PersonLook.skins.count), hair: .random(in: 0..<PersonLook.hairNames.count),
                hairColor: build == .elder ? Int.random(in: 5...6) : .random(in: 0..<PersonLook.hairs.count), outfit: .random(in: 0..<PersonLook.outfitNames.count),
                color: .random(in: 0..<PersonLook.cloths.count), glasses: Double.random(in: 0...1) < (build == .elder ? 0.7 : 0.25)
            )
        }
    }
}

private struct Swatches: View {
    @Environment(GameStore.self) private var store
    let title: String, tones: [Tone]
    @Binding var selection: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.ui(15, 700)).foregroundStyle(Color.soft)
            HStack(spacing: 0) {
                ForEach(tones.indices, id: \.self) { i in
                    Button { store.fire(.restyle); selection = i } label: {
                        Circle().fill(Color(tones[i])).frame(width: 32, height: 32)
                            .overlay(Circle().strokeBorder(Color.ink, lineWidth: i == selection ? 3 : 1.2))
                            .scaleEffect(i == selection ? 1.12 : 1)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("\(title) \(i + 1)")
                    .accessibilityAddTraits(i == selection ? .isSelected : [])
                }
            }
        }
        .animation(.spring(duration: 0.25, bounce: 0.5), value: selection)
    }
}

private struct Picks: View {
    @Environment(GameStore.self) private var store
    let title: String, count: Int, names: [String]
    @Binding var selection: Int
    let sprite: (Int) -> Sprite
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.ui(15, 700)).foregroundStyle(Color.soft)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(0..<count, id: \.self) { i in
                        Button { store.fire(.restyle); selection = i } label: {
                            VStack(spacing: 2) {
                                Art(sprite(i), 60).frame(width: 64, height: 66).clipped()
                                Text(names[i]).font(.ui(11, 600)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .frame(width: 70, height: 88)
                            .paper(i == selection ? Color(0xFFE5A6 as Tone) : .paper, radius: 15, weight: i == selection ? 2.2 : 1.3, lift: i == selection ? 0 : 2)
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(names[i])
                        .accessibilityAddTraits(i == selection ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4).padding(.horizontal, 3)
            }
            .scrollIndicators(.hidden).scrollClipDisabled()
        }
    }
}

/// Everyone, to be renamed or restyled.
struct FamilySheet: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var editing: PersonID?
    var body: some View {
        ZStack {
            Sheet(title: "The family", icon: .people, tall: false, onClose: onClose) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(store.residents, id: \.self) { who in
                        Button { store.fire(.tap); editing = who } label: {
                            VStack(spacing: 4) {
                                Face(who, .happy, 84)
                                Text(store.family.name(who)).font(.ui(15, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
                            }
                            .padding(8).frame(maxWidth: .infinity).paper(.linen, radius: 18, weight: 1.4, lift: 2)
                        }
                        .buttonStyle(Squish())
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            if let editing { CreateView(who: editing, isEditing: true) { self.editing = nil } }
        }
    }
}
