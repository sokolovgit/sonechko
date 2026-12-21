import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Makes or changes one family member: the face, the hair, and everything in the wardrobe.
/// All changes are made to a copy, so the house stays as it is until she's done.
struct CreateView: View {
    @Environment(GameStore.self) private var store
    var isEditing = false
    let onDone: () -> Void
    @State private var who: PersonID
    @State private var draft: Family.Member
    @State private var cat: Family.Cat
    @State private var tab = 0
    @State private var occasion = Occasion.home
    @State private var shown = false
    @FocusState private var typing: Bool

    init(who: PersonID, family: Family, isEditing: Bool = false, onDone: @escaping () -> Void) {
        self.isEditing = isEditing
        self.onDone = onDone
        _who = State(initialValue: who)
        _draft = State(initialValue: family[who])
        _cat = State(initialValue: family.cat)
    }

    private var isBaby: Bool { who != .cat && draft.look.build == .baby }
    private var heading: (String, String) {
        switch who {
        case .a: ("Who's moving in?", "The first of two. Somebody handy.")
        case .b: ("And with whom?", "Somebody with an eye for cushions.")
        case .cat: ("Somebody's at the door", "Four paws. No luggage.")
        case .child where store.state.chapter >= 4: ("Look who's grown!", "A few springs later.")
        case .child: ("Somebody very small", "Brand new. Slightly wrinkled.")
        default: ("Forty boxes and a hat", "Arriving Tuesday.")
        }
    }
    private enum Page: String { case clothes = "Clothes", hair = "Hair", face = "Face", all = "" }
    private var pages: [Page] { who == .cat || isBaby ? [.all] : isEditing ? [.clothes, .hair, .face] : [.face, .hair, .clothes] }
    private var page: Page { pages[min(tab, pages.count - 1)] }
    private var isDressing: Bool { page == .clothes && isEditing }

    var body: some View {
        ZStack {
            Color(0xF6E6C6 as Tone).ignoresSafeArea()
            VStack(spacing: 8) {
                if isEditing {
                    bar
                    HStack(alignment: .center, spacing: 0) {
                        if isDressing { occasions } else { Color.clear.frame(width: 92, height: 1) }
                        preview
                        relatives.frame(width: 92, alignment: .trailing)
                    }
                    .padding(.horizontal, 14)
                } else {
                    VStack(spacing: 0) {
                        Text(heading.0).font(.ui(27, 800)).foregroundStyle(Color.ink)
                        Text(heading.1).font(.note(22)).foregroundStyle(Color.soft)
                    }
                    .padding(.top, 8)
                    preview
                    nameField
                }
                if pages.count > 1 { Tabs(titles: pages.map(\.rawValue), selection: $tab).padding(.horizontal, 16) }
                ScrollView {
                    if isDressing {
                        WardrobeView(member: $draft, occasion: $occasion).id(who)
                    } else {
                        VStack(spacing: 14) {
                            if who == .cat { catOptions } else { personOptions }
                            if page != .hair { habits }
                        }
                            .padding(.horizontal, 16).padding(.vertical, 6)
                    }
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                if !isEditing { buttons }
            }
            .offset(y: shown ? 0 : 40).opacity(shown ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.2), value: page)
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.25)) { shown = true }
            store.remoteControl = { words in
                if words.first == "tab", let i = Int(words.last ?? "") { tab = i }
                if words.last == "surprise" { surprise() }
            }
        }
    }

    private func finish() {
        typing = false
        keep()
        onDone()
    }

    private var buttons: some View {
        HStack(spacing: 12) {
            InkButton(title: "Surprise me", icon: .swap, kind: .warm, size: 17, cue: .restyle, action: surprise)
            InkButton(title: "That's the one", icon: .check, size: 18, cue: .finished, action: finish)
        }
        .padding(.bottom, 10)
    }

    /// Somebody who already lives here: the name, a surprise, and done.
    private var bar: some View {
        HStack(spacing: 10) {
            IconButton(icon: .swap, label: "Surprise me", size: 46, fill: Color(0xF3C876 as Tone), cue: .restyle, action: surprise)
            nameField
            IconButton(icon: .check, label: "Done", size: 46, fill: Color(0xA9C77F as Tone), cue: .finished, action: finish)
        }
        .padding(.top, 6)
    }

    /// When the clothes are worn.
    private var occasions: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Occasion.allCases, id: \.self) { o in
                Button { store.fire(.tap); occasion = o } label: {
                    Text(o.name).font(.ui(13, 700)).foregroundStyle(Color.ink).multilineTextAlignment(.center).lineLimit(2).frame(width: 78, height: 44)
                        .paper(o == occasion ? Color(0xFFE5A6 as Tone) : .paper, radius: 14, weight: o == occasion ? 2.2 : 1.3, lift: o == occasion ? 0 : 2)
                }
                .buttonStyle(Squish())
                .accessibilityAddTraits(o == occasion ? .isSelected : [])
            }
        }
        .frame(width: 92, alignment: .leading)
    }

    private func keep() {
        var family = store.family
        if who == .cat { family.cat = cat } else { family[who] = draft }
        if family.name(who).trimmingCharacters(in: .whitespaces).isEmpty {
            if who == .cat { family.cat.name = Family().cat.name } else { family[who].name = Family().name(who) }
        }
        if family != store.family { store.diary.event("look", who.rawValue) }
        store.family = family
    }

    /// Everybody, to go from one to the next.
    private var relatives: some View {
        VStack(spacing: 6) {
            ForEach(store.residents, id: \.self) { other in
                Button {
                    guard other != who else { return }
                    keep()
                    store.fire(.tap)
                    draft = store.family[other]
                    cat = store.family.cat
                    tab = 0
                    occasion = .home
                    who = other
                } label: {
                    Face(other, .calm, 40).frame(width: 46, height: 42).paper(other == who ? Color(0xFFE5A6 as Tone) : .paper, radius: 16, weight: other == who ? 2.2 : 1.3, lift: other == who ? 0 : 2)
                }
                .buttonStyle(Squish())
                .accessibilityLabel(store.family.name(other))
                .accessibilityAddTraits(other == who ? .isSelected : [])
            }
        }
    }

    /// While somebody is being made, the clothes still go with the look.
    private var home: [Clothes]? { draft.wardrobe.outfits[.home] }
    private var model: Model { who == .cat ? .cat(cat.look) : draft.model(isDressing ? draft.clothes(occasion) : home) }

    private var preview: some View {
        LiveFigure(model: model).id(who)
        .frame(height: isEditing ? 238 : 236, alignment: .bottom)
        .frame(maxWidth: isEditing ? .infinity : 280)
        .clipped()
        .background(alignment: .bottom) { Ellipse().fill(Color.ink.opacity(0.1)).frame(width: 130, height: 22).offset(y: -8) }
    }

    private var nameField: some View {
        let name = Binding(get: { who == .cat ? cat.name : draft.name }, set: { if who == .cat { cat.name = String($0.prefix(14)) } else { draft.name = String($0.prefix(14)) } })
        return HStack(spacing: 8) {
            Art(.pencil, 24)
            TextField("Name", text: name).font(.ui(23, 800)).foregroundStyle(Color.ink).multilineTextAlignment(.center).focused($typing).submitLabel(.done).autocorrectionDisabled()
            Color.clear.frame(width: 24, height: 1)
        }
        .padding(.horizontal, 14).frame(height: 46).frame(maxWidth: 260)
        .paper(.paper, radius: 18)
        .onTapGesture { typing = true }
    }

    // MARK: Options

    private func face(_ edit: (inout PersonLook) -> Void) -> Still.Subject {
        var l = draft.look
        edit(&l)
        return .somebody(.person(l, home), .calm, heading: 10, .bust)
    }

    @ViewBuilder private var personOptions: some View {
        let look = draft.look
        if page != .hair, page != .clothes {
            Swatches(title: "Skin", tones: PersonLook.skins, selection: $draft.look.skin)
            if !isBaby {
                Picks(title: "Little things", wraps: true, count: extras.count, names: extras.map(\.name), isOn: { look.extras.contains(extras[$0]) }) { i in
                    if look.extras.contains(extras[i]) { draft.look.extras.remove(extras[i]) } else { draft.look.extras.insert(extras[i]) }
                } picture: { i in face { $0.extras = [extras[i]] } }
                Picks(title: "Build", count: PersonLook.Body.allCases.count, names: PersonLook.Body.allCases.map(\.name), isOn: { look.body.rawValue == $0 }) { draft.look.body = .init(rawValue: $0) ?? .usual } picture: { i in
                    var l = look
                    l.body = .init(rawValue: i) ?? .usual
                    return .somebody(.person(l, home), .calm, heading: 0, .whole)
                }
                Toggle(isOn: $draft.look.glasses) { Text("Glasses").font(.ui(17, 700)).foregroundStyle(Color.ink) }.tint(Color(Hue.leaf)).padding(.horizontal, 4)
            }
        }
        if page == .hair || isBaby {
            Swatches(title: "Hair colour", tones: PersonLook.hairs, selection: $draft.look.hairColor)
            if !isBaby {
                Picks(title: "Hair", wraps: true, count: PersonLook.hairNames.count, names: PersonLook.hairNames, isOn: { look.hair == $0 }) { draft.look.hair = $0 } picture: { i in face { $0.hair = i } }
            }
        }
        if page == .clothes || isBaby {
            if !isBaby {
                Picks(title: "Clothes", wraps: true, count: PersonLook.outfitNames.count, names: PersonLook.outfitNames, isOn: { look.outfit == $0 }) { draft.look.outfit = $0 } picture: { i in
                    var l = look
                    l.outfit = i
                    return .somebody(.person(l, nil), .calm, heading: 10, .whole)
                }
            }
            if isBaby, isEditing {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Onesie").font(.ui(15, 700)).foregroundStyle(Color.soft)
                    ClothPicker(cloth: draft.onesie ?? Cloth(.plain, draft.look.topPaint, 0), room: store.home.focus) { draft.onesie = $0; store.fire(.restyle) }.padding(.horizontal, -16)
                }
            } else {
                Swatches(title: "Colour", tones: PersonLook.cloths, selection: $draft.look.color)
            }
            if !isBaby { Text("There's more in the wardrobe at home.").font(.note(20)).foregroundStyle(Color.soft) }
        }
    }

    /// Once a habit has been picked, it can change like everything else.
    @ViewBuilder private var habits: some View {
        if isEditing, let now = who == .cat ? cat.habit : draft.habit {
            VStack(alignment: .leading, spacing: 8) {
                Text("When nobody's looking…").font(.ui(15, 700)).foregroundStyle(Color.soft)
                HabitRows(who: who, picked: now) { if who == .cat { cat.habit = $0.id } else { draft.habit = $0.id } }
            }
            .padding(.bottom, 14)
        }
    }

    private var extras: [PersonLook.Extra] { PersonLook.Extra.allCases.filter { draft.look.build != .child || ![.beard, .moustache].contains($0) } }

    @ViewBuilder private var catOptions: some View {
        Picks(title: "Coat", wraps: true, count: CatLook.Coat.allCases.count, names: ["Ginger", "Cream", "Grey", "Black", "Calico", "Brown"], isOn: { cat.look.coat.rawValue == $0 }) { cat.look.coat = .init(rawValue: $0) ?? .ginger } picture: { i in
            .somebody(.cat(CatLook(coat: .init(rawValue: i) ?? .ginger, marks: cat.look.marks)), nil, heading: 0, .bust)
        }
        Picks(title: "Markings", count: 4, names: ["Plain", "Stripes", "Patches", "Socks"], isOn: { cat.look.marks == $0 }) { cat.look.marks = $0 } picture: { i in
            .somebody(.cat(CatLook(coat: cat.look.coat, marks: i)), nil, heading: 0, .bust)
        }
    }

    private func surprise() {
        if who == .cat {
            cat.look = CatLook(coat: CatLook.Coat.allCases.randomElement()!, marks: Int.random(in: 0...3))
            store.sound.play("meow")
        } else if isDressing {
            draft.wardrobe.outfits[occasion] = draft.surprise(House.patterns(store.state))
        } else {
            let old = draft.look, some = extras.filter { _ in Double.random(in: 0...1) < 0.14 }
            draft.look = PersonLook(
                build: old.build, skin: .random(in: 0..<PersonLook.skins.count), hair: .random(in: 0..<PersonLook.hairNames.count),
                hairColor: old.build == .elder ? [5, 6, 11].randomElement()! : .random(in: 0..<PersonLook.hairs.count), outfit: isEditing ? old.outfit : .random(in: 0..<PersonLook.outfitNames.count),
                color: isEditing ? old.color : .random(in: 0..<PersonLook.cloths.count), glasses: Double.random(in: 0...1) < (old.build == .elder ? 0.7 : 0.25)
            )
            draft.look.body = PersonLook.Body.allCases.randomElement()!
            draft.look.extras = Set(some)
        }
    }
}

extension PersonLook.Extra {
    var name: String {
        switch self {
        case .freckles: "Freckles"
        case .spot: "Beauty spot"
        case .rosy: "Rosy cheeks"
        case .lashes: "Lashes"
        case .beard: "Beard"
        case .moustache: "Moustache"
        case .earrings: "Earrings"
        }
    }
}

extension PersonLook.Body {
    var name: String {
        switch self {
        case .usual: "As it comes"
        case .slim: "Slim"
        case .round: "Round"
        case .strong: "Strong"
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

/// Pictures to choose from, in a row or all at once.
struct Picks: View {
    @Environment(GameStore.self) private var store
    let title: String
    var wraps = false
    let count: Int, names: [String]
    let isOn: (Int) -> Bool, onPick: (Int) -> Void, picture: (Int) -> Still.Subject

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !title.isEmpty { Text(title).font(.ui(15, 700)).foregroundStyle(Color.soft) }
            if wraps {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 8) { ForEach(0..<count, id: \.self, content: card) }
            } else {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 8) { ForEach(0..<count, id: \.self) { card($0).frame(width: 72) } }.padding(.vertical, 4).padding(.horizontal, 3)
                }
                .frame(height: 98)
                .scrollIndicators(.hidden).scrollClipDisabled()
            }
        }
    }

    private func card(_ i: Int) -> some View {
        let on = isOn(i)
        return Button { store.fire(.restyle); onPick(i) } label: {
            VStack(spacing: 2) {
                Still(picture(i), 62).frame(height: 66).clipped()
                Text(names[i]).font(.ui(11, 600)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal, 5)
            }
            .frame(maxWidth: .infinity).frame(height: 90)
            .paper(on ? Color(0xFFE5A6 as Tone) : .paper, radius: 15, weight: on ? 2.2 : 1.3, lift: on ? 0 : 2)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(names[i])
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Everyone, to be renamed, restyled and dressed.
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
            if let editing { CreateView(who: editing, family: store.family, isEditing: true) { self.editing = nil } }
        }
    }
}
