import HearthCore
import HearthInk
import HearthOuting
import HearthStage
import SonechkoArt
import SonechkoContent
import SonechkoSave
import SwiftUI

/// Something has come out of the earth. She rubs it clean with her thumb, and a broken one gets a line that holds it together.
struct FindView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var isCalm
    let day: Afternoon, id: ItemID
    private enum Stage { case dirty, clean, apart, joined }
    @State private var stage = Stage.dirty
    @State private var dirt: Dirt?
    @State private var seam = Seam.gold
    /// How far the line has grown from the middle of the cracks.
    @State private var grown: CGFloat = 0
    @State private var leaving = false
    @State private var shine: CGFloat = -0.4
    @State private var lastSound = Date.distantPast

    private var find: Find { day.find(id) }
    private var relic: Relic { Relic[id.rawValue]! }

    /// Where it lies on the screen. The pit puts it exactly there. It's low enough for the others to look over the edge of the cloth.
    static func frame(of id: ItemID, in screen: CGSize) -> CGRect {
        let size = Relic[id.rawValue]!.size, k = min((screen.width - 84) / size.width, screen.height * 0.28 / size.height, 1.7), w = size.width * k, h = size.height * k
        return CGRect(x: (screen.width - w) / 2, y: screen.height * (screen.height < 740 ? 0.45 : 0.52) - h / 2, width: w, height: h)
    }

    private var isChoosing: Bool { stage == .apart || stage == .joined }
    /// All the colours need room, so it moves up for them.
    private func rise(_ screen: CGSize) -> CGFloat { isChoosing ? -screen.height * (screen.height < 740 ? 0.2 : 0.17) : 0 }

    var body: some View {
        GeometryReader { g in
            let rect = Self.frame(of: id, in: g.size)
            ZStack(alignment: .topLeading) {
                Color(Hue.walnut.deep).opacity(0.42)
                cloth(rect).offset(y: rise(g.size))
                picture(rect.size)
                    .frame(width: rect.width, height: rect.height)
                    .scaleEffect(leaving ? 0.12 : 1).offset(x: leaving ? day.shelf.midX - rect.midX : 0, y: leaving ? day.shelf.midY - rect.midY : rise(g.size)).opacity(leaving ? 0.4 : 1)
                    .position(x: rect.midX, y: rect.midY)
                    .allowsHitTesting(false)
                if stage == .dirty { rubbing(rect, g.size) }
                VStack(spacing: 0) {
                    Spacer()
                    panel.padding(.horizontal, 12).padding(.bottom, 30)
                }
            }
        }
        .onAppear { dirt = Dirt(id, size: Self.frame(of: id, in: store.screenSize).size) }
        .onAppear { store.remoteControl = { words in remote(words) } }
    }

    // MARK: The thing itself

    /// A soft cloth, so that nothing gets scratched.
    private func cloth(_ rect: CGRect) -> some View {
        let w = max(rect.width + 56, 250), h = max(rect.height + 62, 180)
        return RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color(0xF3E6CF as Tone))
            .overlay { Art(.swatch(Cloth(.gingham, 1, 14, size: 2)), max(w, h) * 1.3).opacity(0.5).frame(width: w, height: h).clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous)) }
            .overlay(InkEdge(radius: 30, weight: 2).fill(Color.ink))
            .frame(width: w, height: h).rotationEffect(.degrees(-1.2))
            .position(x: rect.midX, y: rect.midY)
            .opacity(leaving ? 0 : 1)
            .accessibilityHidden(true)
    }

    @ViewBuilder private func picture(_ size: CGSize) -> some View {
        let w = size.width
        ZStack {
            switch stage {
            case .dirty:
                Art(look(.dirty), w)
                if let dirt { Art(look(.clean), w).mask { Image(decorative: dirt.mask, scale: 1).resizable() } }
            case .clean:
                Art(look(.clean), w)
            case .apart:
                ForEach(0..<3, id: \.self) { i in
                    let way = relic.drift(i)
                    Art(look(.shard(i)), w).offset(x: way.dx * 13, y: way.dy * 13).rotationEffect(.degrees(isCalm ? 0 : [2.4, -2, 1.6][i]))
                }
            case .joined:
                Art(look(.clean), w)
                Art(look(.mended(seam.paint)), w).mask {
                    GeometryReader { g in
                        let far = hypot(g.size.width, g.size.height) * 2
                        Circle().frame(width: far * grown, height: far * grown).position(x: relic.heart.x * g.size.width, y: relic.heart.y * g.size.height)
                    }
                }
            }
            if stage == .clean || stage == .joined {
                // One glint runs over it.
                LinearGradient(colors: [.clear, .white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 0.28).rotationEffect(.degrees(18)).scaleEffect(y: 2).offset(x: shine * w)
                    .mask { Art(look(.clean), w) }
            }
        }
        .transition(.identity)
        .accessibilityElement()
        .accessibilityLabel(stage == .dirty ? "\(find.name), covered in earth" : find.name)
    }

    private func look(_ look: FindLook) -> Sprite { .wall(.find(id.rawValue, look)) }

    // MARK: Rubbing

    private func rubbing(_ rect: CGRect, _ screen: CGSize) -> some View {
        Color.clear.contentShape(Rectangle())
            .frame(width: screen.width, height: rect.maxY + 60)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).onChanged { rub($0.location, rect) }.onEnded { _ in dirt?.lift() })
            .accessibilityElement()
            .accessibilityLabel("\(find.name), covered in earth")
            .accessibilityHint("Rub over it with a finger")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Rub it clean") { finish() }
            .accessibilityAction { finish() }
    }

    private func rub(_ p: CGPoint, _ rect: CGRect) {
        guard stage == .dirty, var now = dirt else { return }
        let moved = now.rub(CGPoint(x: p.x - rect.minX, y: p.y - rect.minY))
        dirt = now
        guard moved else { return }
        if Date.now.timeIntervalSince(lastSound) > 0.17 {
            lastSound = .now
            store.fire(.rub)
            let tones = WallArt.earthTones.prefix(4).map { UIColor(cgColor: $0.cg) }
            store.fx.burst([store.art.texture(.wall(.clod(.random(in: 0..<6))), 20)], at: p, tones: tones, count: isCalm ? 1 : 3, reach: 46)
        }
        if now.isClean { finish() }
    }

    /// Whatever is left comes off by itself.
    private func finish() {
        guard stage == .dirty else { return }
        day.clean(id)
        withAnimation(.easeOut(duration: 0.45)) { stage = .clean }
        glint()
    }

    private func takeApart() {
        store.fire(.swap)
        withAnimation(.spring(duration: 0.5, bounce: 0.4)) { stage = .apart }
    }

    private func glint() {
        shine = -0.75
        withAnimation(.easeInOut(duration: 0.9).delay(0.15)) { shine = 0.75 }
    }

    // MARK: The line

    private func join(_ choice: Seam) {
        let isFirst = stage == .apart
        seam = choice
        store.fire(isFirst ? .drop : .restyle)
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { grown = 0 }
        withAnimation(.spring(duration: 0.32, bounce: 0.45)) { stage = .joined }
        withAnimation(.easeInOut(duration: isCalm ? 0.2 : 0.8).delay(isFirst ? 0.2 : 0)) { grown = 1 }
        if isFirst { store.after(0.75) { store.fire(.ready); glint() } }
    }

    /// Only once it's clean, and mended if it was broken. Before that it would fly away and the afternoon couldn't go on.
    private func done() {
        guard !leaving, stage == (relic.isBroken ? .joined : .clean) else { return }
        if relic.isBroken { day.mend(id, seam) }
        withAnimation(.spring(duration: 0.5, bounce: 0.1)) { leaving = true }
        store.after(0.42) { day.putAway(id) }
    }

    // MARK: Words and colours

    private var panel: some View {
        VStack(spacing: 10) {
            Text(find.name).font(.ui(24, 800)).foregroundStyle(Color.ink)
            switch stage {
            case .dirty:
                Text(find.note).font(.ui(16, 600)).foregroundStyle(Color.ink).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Label { Text("Rub it clean with your thumb").font(.ui(14.5, 700)).foregroundStyle(Color.soft) } icon: { Thumb() }.padding(.top, 2)
            case .clean:
                Text(find.gift == nil ? find.story : find.note).font(.ui(15.5, 600)).foregroundStyle(Color.ink).lineSpacing(2).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                if let gift = find.gift { RewardStrip(reward: gift, size: 26) }
                if relic.isBroken { InkButton(title: "Mend it", icon: .paint, size: 19) { takeApart() } } else { InkButton(title: find.gift == nil ? "Lovely" : "Thank you", size: 19) { done() } }
            case .apart, .joined:
                Text("What should hold it together?").font(.ui(15, 800)).foregroundStyle(Color(Hue.terracotta.deep))
                SeamPicker(seam: stage == .joined ? seam : nil, size: 33) { join($0) }
                if stage == .joined { InkButton(title: "That's the one", icon: .check, size: 18) { done() }.transition(.scale) }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .paper(.paper, radius: 26, weight: 2, lift: 4)
        .opacity(leaving ? 0 : 1)
        .animation(.spring(duration: 0.4, bounce: 0.2), value: stage)
    }

    /// For the debug remote: `rub 0.5`, `rub all`, `mend`, `seam 12`, `done`
    private func remote(_ words: [String]) {
        let number = Double(words.last ?? "")
        switch words.first {
        case "rub" where number != nil:
            let rect = Self.frame(of: id, in: store.screenSize)
            for i in 0..<Int(number! * 260) { rub(CGPoint(x: rect.minX + rect.width * (0.5 + 0.48 * sin(Double(i) * 0.24)), y: rect.minY + rect.height * (0.1 + 0.8 * (Double(i) / 130).truncatingRemainder(dividingBy: 1))), rect) }
        case "rub": finish()
        case "mend": takeApart()
        case "seam": join(number.map { .paint(Int($0)) } ?? (words.last == "white" ? .white : .gold))
        default: done()
        }
    }
}

/// Gold, white, or any of her paints.
struct SeamPicker: View {
    @Environment(GameStore.self) private var store
    let seam: Seam?
    var size: CGFloat = 34
    let onPick: (Seam) -> Void
    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 10) {
                choice("Gold", Hue.gold, .gold)
                choice("White", Paint.tone(0), .white)
            }
            Colours(selected: { if case let .paint(i) = seam { i } else { -1 } }(), size: size) { onPick(.paint($0)) }
        }
    }

    private func choice(_ title: String, _ tone: Tone, _ value: Seam) -> some View {
        Button { onPick(value) } label: {
            HStack(spacing: 7) {
                Capsule().fill(Color(tone)).frame(width: 34, height: 12).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1.2)).rotationEffect(.degrees(-12))
                Text(title).font(.ui(15, 800)).foregroundStyle(Color.ink)
            }
            .padding(.horizontal, 14).frame(height: 44)
            .paper(seam == value ? Color(0xFFE5A6 as Tone) : .linen, radius: 14, weight: seam == value ? 2.2 : 1.4, lift: seam == value ? 0 : 2)
        }
        .buttonStyle(Squish())
        .accessibilityAddTraits(seam == value ? .isSelected : [])
    }
}

/// Shows the movement once in a while.
private struct Thumb: View {
    @Environment(\.accessibilityReduceMotion) private var isCalm
    @State private var right = false
    var body: some View {
        Capsule().fill(Color(0xF0C6A4 as Tone)).frame(width: 15, height: 22).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1.5))
            .overlay(alignment: .top) { Capsule().fill(Color.paper).frame(width: 8, height: 8).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1)).padding(.top, 3) }
            .rotationEffect(.degrees(right ? 14 : -14)).offset(x: right ? 7 : -7)
            .frame(width: 36)
            .onAppear { if !isCalm { withAnimation(.easeInOut(duration: 0.42).repeatForever(autoreverses: true)) { right = true } } }
            .accessibilityHidden(true)
    }
}

/// How much earth is still on a find. It gets thinner wherever she rubs, and it can only get less.
private struct Dirt {
    /// White where it's clean.
    private(set) var mask: CGImage
    private let paper: CGContext, size: CGSize
    /// Where the thing is at all, on a coarse grid, and how clean each of these spots is.
    private var spots: [CGPoint] = [], clean: [Double] = []
    private var last: CGPoint?, way: CGFloat = 0
    /// How much one touch takes off. Big things aren't more work than small ones.
    private let strength: CGFloat
    private static let thumb: CGFloat = 36, scale: CGFloat = 1.5
    /// A finger that goes this far has done enough, wherever it went. Most of the time it takes between three and five seconds.
    private static let work: CGFloat = 3600

    init?(_ id: ItemID, size: CGSize) {
        let w = Int(size.width * Self.scale), h = Int(size.height * Self.scale)
        guard let paper = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let blank = paper.makeImage(), let picture = ArtStore.shared.cgImage(.wall(.find(id.rawValue, .clean)), size.width) else { return nil }
        self.paper = paper
        self.size = size
        mask = blank
        paper.translateBy(x: 0, y: CGFloat(h))
        paper.scaleBy(x: Self.scale, y: -Self.scale)
        // A small picture of it says where there's something to clean.
        let step: CGFloat = 9, columns = max(1, Int(size.width / step)), rows = max(1, Int(size.height / step))
        var alpha = [UInt8](repeating: 0, count: columns * rows * 4)
        CGContext(data: &alpha, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(picture, in: CGRect(x: 0, y: 0, width: columns, height: rows))
        for row in 0..<rows { for column in 0..<columns where alpha[(row * columns + column) * 4 + 3] > 110 { spots.append(CGPoint(x: (CGFloat(column) + 0.5) * size.width / CGFloat(columns), y: (CGFloat(row) + 0.5) * size.height / CGFloat(rows))) } }
        clean = Array(repeating: 0, count: spots.count)
        let area = CGFloat(spots.count) * size.width * size.height / CGFloat(columns * rows)
        strength = min(0.5, area / 260_000)
    }

    /// Enough of it can be seen, or she has rubbed long enough anyway.
    var isClean: Bool { clean.isEmpty || clean.reduce(0, +) / Double(clean.count) > 0.8 || way > Self.work }

    /// The finger is here now. Answers whether it moved.
    mutating func rub(_ p: CGPoint) -> Bool {
        let from = last ?? p, far = hypot(p.x - from.x, p.y - from.y)
        guard last == nil || far > 2 else { return false }
        // A touch that doesn't go anywhere counts a little, too.
        way += last == nil ? 24 : far
        last = p
        let steps = max(1, Int(far / 6))
        for i in 1...steps { dab(CGPoint(x: from.x + (p.x - from.x) * CGFloat(i) / CGFloat(steps), y: from.y + (p.y - from.y) * CGFloat(i) / CGFloat(steps))) }
        if let new = paper.makeImage() { mask = new }
        return true
    }

    mutating func lift() { last = nil }

    private mutating func dab(_ p: CGPoint) {
        let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: strength), clear = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0)
        if let soft = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [white, white, clear] as CFArray, locations: [0, 0.45, 1]) { paper.drawRadialGradient(soft, startCenter: p, startRadius: 0, endCenter: p, endRadius: Self.thumb, options: []) }
        for i in spots.indices {
            let d = hypot(spots[i].x - p.x, spots[i].y - p.y) / Self.thumb
            guard d < 1 else { continue }
            clean[i] += (1 - clean[i]) * Double(strength * (d < 0.45 ? 1 : (1 - d) / 0.55))
        }
    }
}
