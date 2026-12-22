import HearthCore
import HearthFigure
import HearthPuppet
import HearthStage
import SonechkoArt
import SonechkoSave
import SpriteKit
import SwiftUI

/// Who a figure shows, and in what. No clothes means the ones that go with the look.
enum Model: Hashable {
    case person(PersonLook, [Clothes]?), baby(PersonLook, Cloth?, blanket: Cloth? = nil), cat(CatLook)

    func puppet(seed: Int = 1) -> Puppet {
        switch self {
        case let .person(look, clothes): PersonLife(look, seed: seed, wearing: clothes.map(Clothes.outfit))
        case let .baby(look, onesie, blanket): BabyLife(look, seed: seed, cloth: onesie, blanket: blanket)
        case let .cat(look): CatLife(look, seed: seed)
        }
    }
}

extension Family {
    func model(_ who: PersonID, _ occasion: Occasion = .home) -> Model { who == .cat ? .cat(cat.look) : self[who].model(self[who].clothes(occasion)) }
}

extension Family.Member {
    /// A baby has one thing to wear, whatever the occasion.
    func model(_ clothes: [Clothes]?) -> Model { look.build == .baby ? .baby(look, onesie) : .person(look, clothes) }
}

enum Crop {
    case bust, whole

    /// The part of figure space that's shown.
    func box(_ model: Model) -> CGRect {
        switch (self, model) {
        case (.bust, .cat): CGRect(x: -55, y: -8, width: 110, height: 110)
        // High enough for two buns and a puff.
        case (.bust, .person): CGRect(x: -60, y: 32, width: 120, height: 120)
        case (.bust, .baby): BabyLife.bust
        case (.whole, .baby): BabyLife.whole
        case (.whole, .cat): CGRect(x: -66, y: -14, width: 132, height: 130)
        case (.whole, .person): CGRect(x: -58, y: -14, width: 116, height: 164)
        }
    }
}

/// Somebody alive on a clear background. A finger turns them round, and new clothes make them spin.
struct LiveFigure: View {
    let model: Model
    var crop = Crop.whole, mood: Mood?
    /// Waves, dances and looks about by themselves.
    var isPlayful = true
    /// Something to keep doing instead: the name of a `PersonAct` or a `CatAct`.
    var act: String?
    @StateObject private var holder = Holder()
    @State private var turned: CGFloat = 0

    private final class Holder: ObservableObject { let scene = FigureScene(size: CGSize(width: 100, height: 100)) }

    var body: some View {
        Stage(holder.scene, fps: 60)
            .allowsHitTesting(false)
            .overlay {
                Color.clear.contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 6).onChanged { g in
                        holder.scene.turn(by: Float(g.translation.width - turned))
                        turned = g.translation.width
                    }.onEnded { _ in
                        turned = 0
                        holder.scene.letGo()
                    })
                    .onTapGesture { holder.scene.greet() }
                    .allowsHitTesting(crop == .whole)
            }
            .onAppear {
                holder.scene.show(model, crop: crop, mood: mood, isPlayful: isPlayful)
                holder.scene.keep(act)
            }
            .onChange(of: act) { holder.scene.keep(act) }
            .onChange(of: model) { holder.scene.show(model, crop: crop, mood: mood, isPlayful: isPlayful) }
            .onChange(of: mood) { holder.scene.feel(mood) }
            .accessibilityHidden(true)
    }
}

final class FigureScene: SKScene {
    private var figure: FigureNode?, model: Model?, crop = Crop.whole, mood: Mood?, isPlayful = true
    private var heading: Float = 0, kept: String?
    private let stand = SKNode()
    private var person: (any Somebody)? { figure?.puppet as? any Somebody }
    private var cat: CatLife? { figure?.puppet as? CatLife }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(stand)
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func didChangeSize(_ old: CGSize) { arrange() }

    private func arrange() {
        guard let model, size.width > 1 else { return }
        let box = crop.box(model), k = min(size.width / box.width, size.height / box.height)
        stand.setScale(k)
        stand.position = CGPoint(x: size.width / 2 - box.midX * k, y: -box.minY * k)
    }

    func show(_ new: Model, crop: Crop, mood: Mood?, isPlayful: Bool) {
        (self.crop, self.mood, self.isPlayful) = (crop, mood, isPlayful)
        guard new != model else { return }
        let first = figure == nil
        model = new
        arrange()
        if first { return dress(new, heading: 0) }
        // The change happens while they've got their back to us.
        turn(to: heading + 170)
        removeAction(forKey: "dress")
        run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in
            guard let self, let model = self.model else { return }
            dress(model, heading: heading + 190)
            turn(to: heading)
            sparkle()
        }]), withKey: "dress")
    }

    private func dress(_ model: Model, heading: Float) {
        figure?.removeFromParent()
        // Children are shown nearly as big as their parents, so their clothes can be seen.
        let puppet = model.puppet(), node = FigureNode(puppet, unit: puppet is BabyLife ? 1 : CGFloat(1 / max(0.6, puppet.size).squareRoot()), sharpness: crop == .bust ? 5 : 4)
        figure = node
        stand.addChild(node)
        person?.settle(at: .zero, heading: heading)
        (node.puppet as? CatLife)?.settle(at: .zero, heading: heading == 0 ? -25 : heading)
        feel(mood)
        node.wakeUp()
        idle()
    }

    func keep(_ act: String?) {
        guard act != kept else { return }
        kept = act
        idle()
    }

    /// Something to do now and then.
    private func idle() {
        removeAction(forKey: "idle")
        if let kept {
            person?.begin(PersonAct(rawValue: kept) ?? .walk)
            cat?.begin(CatAct(rawValue: kept) ?? .sit)
            return
        }
        guard isPlayful else { return }
        run(.repeatForever(.sequence([.wait(forDuration: 3.4, withRange: 1.6), .run { [weak self] in
            guard let self, action(forKey: "dress") == nil else { return }
            person?.begin(person?.act == .idle ? [.wave, .dance, .cheer].randomElement()! : .idle)
            cat?.begin(cat?.act == .sit ? [.wash, .stretch, .bat, .loaf].randomElement()! : .sit)
        }])), withKey: "idle")
    }

    func feel(_ mood: Mood?) {
        self.mood = mood
        person?.mood = mood
        if crop == .bust {
            person?.interest = .us
            cat?.interest = .us
        }
    }

    private func turn(to heading: Float) {
        person?.turn(to: heading)
        cat?.turn(to: heading)
    }
    func turn(by points: Float) {
        heading += points * 1.1
        turn(to: heading)
        removeAction(forKey: "back")
    }
    /// They turn back to us after a while.
    func letGo() {
        run(.sequence([.wait(forDuration: 2.5), .run { [weak self] in
            self?.heading = 0
            self?.turn(to: self?.cat == nil ? 0 : -25)
        }]), withKey: "back")
    }

    func greet() {
        if let person { person.begin(person.act == .wave ? .cheer : .wave) }
        cat?.blinkSlowly()
    }

    private func sparkle() {
        for k in 0..<12 {
            let n = SKSpriteNode(texture: ArtStore.shared.texture(.ornament(.spark), 12), size: CGSize(width: 9, height: 9)), a = CGFloat(k) / 12 * 2 * .pi
            n.position = CGPoint(x: 0, y: 46)
            n.zPosition = 90
            n.run(.sequence([.group([.moveBy(x: cos(a) * 52, y: sin(a) * 52, duration: 0.5).eased(.easeOut), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))
            stand.addChild(n)
        }
    }
}

/// A picture of somebody, or of clothes with nobody in them.
struct Still: View {
    enum Subject: Hashable {
        case somebody(Model, Mood?, heading: Int, Crop, act: PersonAct = .idle)
        case clothes(Clothes)
    }
    let subject: Subject, width: CGFloat
    init(_ subject: Subject, _ width: CGFloat) {
        self.subject = subject
        self.width = width
    }

    var body: some View {
        Group { if let image = ArtStore.shared.still(subject, width) { Image(decorative: image, scale: ArtStore.shared.scale).resizable().scaledToFit() } else { Color.clear } }
            .frame(width: width, height: width)
    }
}
