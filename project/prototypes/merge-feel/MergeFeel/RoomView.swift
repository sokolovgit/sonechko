import SwiftUI

/// The corner of the room. With `arriving` set it plays the payoff for a finished piece;
/// without it, it's a visit where furniture can be restyled.
struct RoomView: View {
    let game: Game
    let feedback: Feedback
    let arriving: Chain?
    let close: () -> Void

    private enum Step { case empty, falling, choosing, cat, done }

    @State private var step = Step.empty
    @State private var dropY: CGFloat = -900
    @State private var squash = CGSize(width: 1, height: 1)
    @State private var dust = false
    @State private var catX: CGFloat = 1.2
    @State private var catPose = CatPose.walkA
    @State private var catOnSeat = false
    @State private var hearts = false
    @State private var sparkle = false
    @State private var editing: Chain?

    private static let order: [Chain] = [.book, .sewing, .candle]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let floorY = h * 0.64
            ZStack {
                backdrop(w, h, floorY)
                ForEach(Self.order, id: \.self) { chain in
                    if let style = game.placed[chain] { furniture(chain, style, w, floorY) }
                }
                if arriving != nil { cat(w, floorY) }
                VStack {
                    header
                    Spacer()
                    controls
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
        .background(Color(hex: 0xC99A62))
        .task { if let arriving { await play(arriving) } }
    }

    // MARK: Room

    private func backdrop(_ w: CGFloat, _ h: CGFloat, _ floorY: CGFloat) -> some View {
        ZStack {
            VStack(spacing: 0) {
                LinearGradient(colors: [Color(hex: 0xF9E3C3), Color(hex: 0xF3D2AE)], startPoint: .top, endPoint: .bottom)
                    .frame(height: floorY - 34)
                Rectangle().fill(Color(hex: 0xFFF6E3)).frame(height: 14)
                Rectangle().fill(Color.ink.opacity(0.25)).frame(height: 2)
                LinearGradient(colors: [Color(hex: 0xD9A86F), Color(hex: 0xB9854F)], startPoint: .top, endPoint: .bottom)
                    .overlay(alignment: .top) {
                        VStack(spacing: 0) {
                            ForEach(1..<7) { k in
                                Rectangle().fill(Color.ink.opacity(0.16)).frame(height: 1.5).padding(.top, CGFloat(k) * 11 + 6)
                            }
                        }
                    }
            }
            .ignoresSafeArea()
            Art(.window, 170).position(x: w * 0.5, y: floorY - 310)
            Ellipse().fill(RadialGradient(colors: [Color(hex: 0xFFF1C9).opacity(0.75), .clear], center: .center, startRadius: 0, endRadius: 190))
                .frame(width: 380, height: 420)
                .position(x: w * 0.5, y: floorY - 200)
                .blendMode(.softLight)
            Art(.rug, 330).position(x: w * 0.5, y: floorY + 28)
        }
    }

    private func place(_ chain: Chain) -> (x: CGFloat, size: CGFloat) {
        switch chain {
        case .book: (0.16, 165)
        case .sewing: (0.5, 190)
        case .candle: (0.85, 165)
        }
    }

    private func furniture(_ chain: Chain, _ style: Int, _ w: CGFloat, _ floorY: CGFloat) -> some View {
        let spot = place(chain)
        let isNew = chain == arriving
        return ZStack {
            Art(.shadow, spot.size * 1.1).offset(y: spot.size * 0.45).opacity(isNew && dropY < -20 ? 0.3 : 1)
            Art(.item(chain, chain.top, style: style), spot.size)
                .scaleEffect(x: isNew || editing == chain ? squash.width : 1, y: isNew || editing == chain ? squash.height : 1, anchor: .bottom)
                .offset(y: isNew ? dropY : 0)
            if isNew, dust {
                ForEach(0..<10) { k in DustPuff(index: k).offset(y: spot.size * 0.45) }
            }
            if isNew, sparkle {
                ForEach(0..<14) { k in SparkleBit(index: k, reach: spot.size * 0.85) }
            }
        }
        .position(x: w * spot.x, y: floorY - spot.size * 0.42 + (chain == .sewing ? 22 : 0))
        .onTapGesture {
            guard arriving == nil else { return }
            feedback.fire(.pickUp)
            editing = editing == chain ? nil : chain
        }
    }

    private func cat(_ w: CGFloat, _ floorY: CGFloat) -> some View {
        let chain = arriving ?? .sewing
        let seat = place(chain)
        let seatLift: CGFloat = switch chain { case .sewing: 72; case .book: 168; case .candle: 12 }
        let y = floorY - 8 - (catOnSeat ? seatLift : -14)
        return ZStack {
            Art(.cat(catPose), chain == .book ? 92 : 108)
            if hearts {
                ForEach(0..<5) { k in HeartBit(index: k) }
            }
        }
        .position(x: w * (catOnSeat ? seat.x : catX), y: y)
    }

    // MARK: Words and buttons

    private var header: some View {
        HStack {
            if let line {
                Text(line)
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 16).padding(.vertical, 11)
                    .background(Color.paper, in: .rect(cornerRadius: 18))
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
                    .id(line)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.spring(duration: 0.35, bounce: 0.35), value: line)
    }

    private var line: String? {
        guard let arriving else { return game.placed.isEmpty ? "Nothing here yet. Grant a wish for furniture." : "Tap a piece to change it." }
        switch step {
        case .empty, .falling: return nil
        case .choosing: return "\(arriving.names.last!)! Which one is us?"
        case .cat: return "Oh. Here comes somebody."
        case .done:
            switch arriving {
            case .sewing: return "It has been ours for ten seconds."
            case .candle: return "The cat likes it warm."
            case .book: return "Sorted by height, then by cat."
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if let chain = arriving {
            switch step {
            case .choosing:
                VStack(spacing: 14) {
                    swatches(chain)
                    BigButton("This one") { Task { await finish(chain) } }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            case .done:
                BigButton("Back to the board", action: close).transition(.move(edge: .bottom).combined(with: .opacity))
            default:
                EmptyView()
            }
        } else {
            VStack(spacing: 14) {
                if let editing { swatches(editing) }
                BigButton("Back to the board", action: close)
            }
        }
    }

    private func swatches(_ chain: Chain) -> some View {
        HStack(spacing: 12) {
            ForEach(Fabric.all.indices, id: \.self) { i in
                let on = game.placed[chain] == i
                Button {
                    guard !on else { return }
                    game.restyle(chain, i)
                    feedback.fire(.restyle)
                    bounce(CGSize(width: 1.07, height: 0.92))
                } label: {
                    VStack(spacing: 4) {
                        Art(.item(chain, chain.top, style: i), 66)
                        Text(Fabric.all[i].name).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(Color.ink)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.paper, in: .rect(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(on ? Color.clay : .clear, lineWidth: 3.5))
                    .scaleEffect(on ? 1.04 : 1)
                }
                .buttonStyle(.plain)
                .animation(.spring(duration: 0.25, bounce: 0.4), value: on)
            }
        }
    }

    // MARK: The show

    private func bounce(_ shape: CGSize) {
        withAnimation(.easeOut(duration: 0.06)) { squash = shape }
        withAnimation(.spring(duration: 0.45, bounce: 0.55).delay(0.06)) { squash = CGSize(width: 1, height: 1) }
    }

    private func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

    private func play(_ chain: Chain) async {
        await pause(0.55)
        step = .falling
        withAnimation(.easeIn(duration: 0.36)) { dropY = 0 }
        await pause(0.36)
        feedback.fire(.furnitureLands)
        dust = true
        bounce(CGSize(width: 1.2, height: 0.76))
        await pause(0.75)
        withAnimation(.spring(duration: 0.4, bounce: 0.3)) { step = .choosing }
        #if targetEnvironment(simulator)
        if Demo.on {
            for style in [1, 2] { await pause(0.8); game.restyle(chain, style); bounce(CGSize(width: 1.07, height: 0.92)) }
            await pause(0.8)
            await finish(chain)
        }
        #endif
    }

    private func finish(_ chain: Chain) async {
        withAnimation(.easeOut(duration: 0.2)) { step = .cat }
        feedback.fire(.furnitureFinished)
        sparkle = true
        bounce(CGSize(width: 1.1, height: 1.08))
        await pause(1.25)

        let goal = place(chain).x + (chain == .candle ? 0 : 0.26)
        withAnimation(.linear(duration: 1.5)) { catX = goal }
        for k in 0..<10 {
            catPose = k.isMultiple(of: 2) ? .walkA : .walkB
            await pause(0.15)
        }
        catPose = .sit
        await pause(0.45)
        withAnimation(.spring(duration: 0.38, bounce: 0.35)) { catOnSeat = true }
        await pause(0.3)
        feedback.fire(.catHops)
        bounce(CGSize(width: 1.06, height: 0.93))
        await pause(0.4)
        catPose = .curl
        feedback.fire(.catPurrs)
        hearts = true
        withAnimation(.spring(duration: 0.4, bounce: 0.3)) { step = .done }
    }
}

private struct DustPuff: View {
    let index: Int
    @State private var out = false
    var body: some View {
        let side: CGFloat = index.isMultiple(of: 2) ? 1 : -1
        Circle().fill(Color(hex: 0xFFF1DC)).frame(width: CGFloat(14 + index % 4 * 6))
            .scaleEffect(out ? 1.5 : 0.4)
            .opacity(out ? 0 : 0.95)
            .offset(x: side * (out ? CGFloat(70 + index * 9) : 30), y: out ? CGFloat(-index % 3 * 9) : 0)
            .onAppear { withAnimation(.easeOut(duration: 0.6)) { out = true } }
    }
}

private struct SparkleBit: View {
    let index: Int
    let reach: CGFloat
    @State private var out = false
    var body: some View {
        let a = CGFloat(index) / 14 * 2 * .pi
        Art(.spark, 26)
            .colorMultiply([Color(hex: 0xFFE27A), Color(hex: 0xF5BDB4), .white][index % 3])
            .scaleEffect(out ? 0.2 : 1.2)
            .opacity(out ? 0 : 1)
            .offset(x: cos(a) * (out ? reach : 20), y: sin(a) * (out ? reach : 20))
            .onAppear { withAnimation(.easeOut(duration: 1).delay(Double(index % 4) * 0.06)) { out = true } }
    }
}

private struct HeartBit: View {
    let index: Int
    @State private var up = false
    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: CGFloat(15 + index % 3 * 5)))
            .foregroundStyle(Color(hex: 0xE8958C))
            .opacity(up ? 0 : 1)
            .offset(x: CGFloat(index - 2) * 17, y: up ? -120 : -30)
            .onAppear { withAnimation(.easeOut(duration: 1.7).delay(Double(index) * 0.22)) { up = true } }
    }
}

struct BigButton: View {
    let title: String
    let action: () -> Void
    init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.clay, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}
