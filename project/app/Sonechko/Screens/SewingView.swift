import HearthCore
import HearthInk
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// The last step of a paper pattern: somebody, one of three garments, and any cloth she has.
struct SewingView: View {
    @Environment(GameStore.self) private var store
    let onClose: () -> Void
    @State private var who = PersonID.a
    @State private var garment = ""
    @State private var cloth = Cloth(.dots, 10, 0)
    @State private var thanks: String?
    @State private var shown = false

    private var page: [String] { Sewing.page(store.house.scraps.count, for: store.family[who].wardrobe) }
    private var occasion: Occasion { Sewing.occasion(garment) }
    private var model: Model {
        let member = store.family[who], worn = member.clothes(occasion)
        return .person(member.look, garment.isEmpty ? worn : Clothes.putOn(Clothes(garment, cloth), over: worn))
    }

    var body: some View {
        ZStack {
            Color(0xF6E6C6 as Tone).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    Text(thanks == nil ? "Who is it for?" : store.family.name(who)).font(.ui(25, 800)).foregroundStyle(Color.ink).frame(maxWidth: .infinity, minHeight: 44, alignment: thanks == nil ? .leading : .center)
                    if thanks == nil { IconButton(icon: .cross, label: "Later", size: 44, fill: .linen, cue: .close, action: onClose) }
                }
                .padding(.horizontal, 18).padding(.top, 8)
                if thanks == nil { people }
                LiveFigure(model: model, mood: thanks == nil ? nil : .love).id(who)
                    .frame(height: thanks == nil ? 218 : 380)
                    .frame(maxWidth: .infinity)
                    .background(alignment: .bottom) { Ellipse().fill(Color.ink.opacity(0.1)).frame(width: 130, height: 22).offset(y: -8) }
                if let thanks { thankYou(thanks) } else { choices }
            }
            .offset(y: shown ? 0 : 40).opacity(shown ? 1 : 0)
        }
        .onAppear {
            who = store.wearers.first ?? .a
            open()
            withAnimation(.spring(duration: 0.5, bounce: 0.25)) { shown = true }
            store.remoteControl = { words in
                if let p = words.dropFirst().first, store.wearers.contains(PersonID(p)) { who = PersonID(p); open() }
                if let i = words.last.flatMap(Int.init), page.indices.contains(i) { garment = page[i] }
                if words.last == "done" { sew() }
            }
        }
    }

    private var people: some View {
        HStack(spacing: 10) {
            ForEach(store.wearers, id: \.self) { p in
                Button { store.fire(.tap); who = p; open() } label: {
                    VStack(spacing: 0) {
                        Face(p, .calm, 50).frame(width: 64, height: 50)
                        Text(store.family.name(p)).font(.ui(12, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 4)
                    }
                    .padding(.bottom, 4)
                    .paper(p == who ? Color(0xFFE5A6 as Tone) : .paper, radius: 16, weight: p == who ? 2.2 : 1.3, lift: p == who ? 0 : 2)
                }
                .buttonStyle(Squish())
                .accessibilityAddTraits(p == who ? .isSelected : [])
            }
        }
    }

    private var choices: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(page, id: \.self) { id in
                    Button { store.fire(.restyle); garment = id } label: {
                        VStack(spacing: 1) {
                            Still(.clothes(Clothes(id, cloth)), 74)
                            Text(Garment.all[id]?.name ?? "").font(.ui(13, 700)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7)
                            Text(Sewing.occasion(id).name).font(.ui(11, 500)).foregroundStyle(Color.soft)
                        }
                        .padding(.vertical, 5).frame(maxWidth: .infinity)
                        .paper(id == garment ? Color(0xFFE5A6 as Tone) : .paper, radius: 17, weight: id == garment ? 2.4 : 1.4, lift: id == garment ? 0 : 3)
                    }
                    .buttonStyle(Squish())
                    .accessibilityAddTraits(id == garment ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
            // On a small phone the colours scroll, and the button stays.
            ScrollView { ClothPicker(cloth: cloth, room: store.home.focus) { cloth = $0; store.fire(.restyle) } }
                .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            InkButton(title: "Sew it", icon: .check, size: 20, cue: .snip, action: sew)
        }
    }

    private func thankYou(_ line: String) -> some View {
        VStack(spacing: 16) {
            Text(line).font(.ui(20, 600)).foregroundStyle(Color.ink).multilineTextAlignment(.center).padding(18).frame(maxWidth: .infinity)
                .paper(.paper, radius: 24, weight: 2, lift: 4).padding(.horizontal, 24)
            if let note = Garment.all[garment]?.name { Text("\(note), \(occasion.name.lowercased())").font(.note(24)).foregroundStyle(Color.soft) }
            InkButton(title: "You're welcome", icon: .heart, size: 19, cue: .close, action: onClose)
            Spacer(minLength: 0)
        }
    }

    /// A fresh page of the pattern book for somebody.
    private func open() { if !page.contains(garment) { garment = page.first ?? "" } }

    private func sew() {
        guard !garment.isEmpty, store.sew(Clothes(garment, cloth), for: who) else { return onClose() }
        store.fire(.wish)
        withAnimation(.spring(duration: 0.45, bounce: 0.2)) { thanks = Story.sewn.randomElement() }
    }
}
