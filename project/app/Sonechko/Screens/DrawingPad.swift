import HearthInk
import HearthStage
import SonechkoArt
import SwiftUI

/// A sheet of paper, a few pens and all the colours. A line turns into our own ink when the finger lifts.
struct DrawingPad: View {
    @Environment(GameStore.self) private var store
    @State var drawing = Drawing()
    /// Nil if she only looked.
    let onDone: (Drawing?) -> Void

    @State private var line: [CGPoint] = []
    @State private var colour: Int?
    @State private var width = 0
    @State private var gone: [Drawing.Stroke] = []
    @State private var page = Page.colour

    private enum Page: String, CaseIterable { case colour = "Colour", paper = "Paper", frame = "Frame" }
    private let widths: [CGFloat] = [1.5 * 1.5, 1.5 * 3.4, 11]

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width - 44, 370)
            ZStack {
                Color(0xE9DCC3 as Tone).ignoresSafeArea()
                VStack(spacing: 14) {
                    HStack {
                        round(.undo, "Take back the last line", isOn: !drawing.strokes.isEmpty) { if let last = drawing.strokes.popLast() { gone.append(last) } }
                        round(.undo, flipped: true, "Put it back", isOn: !gone.isEmpty) { if let last = gone.popLast() { drawing.strokes.append(last) } }
                        Spacer()
                        InkButton(title: "Never mind", kind: .quiet, size: 15) { onDone(nil) }
                        InkButton(title: "Hang it up", icon: .house, size: 16) { onDone(drawing.strokes.isEmpty ? nil : drawing) }
                    }
                    .padding(.horizontal, 18)
                    sheet(side)
                    HStack(spacing: 8) {
                        ForEach(Page.allCases, id: \.self) { p in
                            Button { store.fire(.tap); withAnimation(.snappy(duration: 0.2)) { page = p } } label: {
                                Text(p.rawValue).font(.ui(15, 700)).foregroundStyle(Color.ink).frame(maxWidth: .infinity, minHeight: 38)
                                    .paper(p == page ? Color(0xFFE5A6 as Tone) : .linen, radius: 13, weight: 1.4, lift: p == page ? 0 : 2)
                            }
                            .buttonStyle(Squish())
                        }
                    }
                    .padding(.horizontal, 18)
                    switch page {
                    case .colour:
                        HStack(spacing: 12) {
                            ForEach(0..<3, id: \.self) { w in
                                Button { store.fire(.tap); width = w } label: {
                                    Circle().fill(Color(colour.map(Paint.tone) ?? Hue.ink)).frame(width: [7, 13, 25][w]).frame(width: 46, height: 40)
                                        .paper(width == w ? Color(0xFFE5A6 as Tone) : .paper, radius: 13, weight: width == w ? 2 : 1.3, lift: width == w ? 0 : 2)
                                }
                                .buttonStyle(Squish())
                                .accessibilityLabel(["Pen", "Felt tip", "Brush"][w])
                            }
                            Button { store.fire(.tap); colour = nil } label: {
                                Text("Ink").font(.ui(14, 800)).foregroundStyle(Color.paper).frame(width: 54, height: 40).background(RoundedRectangle(cornerRadius: 13).fill(Color.ink))
                                    .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color(0xFFD982 as Tone), lineWidth: colour == nil ? 3 : 0))
                            }
                            .buttonStyle(Squish())
                        }
                        Colours(selected: colour ?? -1) { colour = $0 }.padding(.horizontal, 14)
                    case .paper: Colours(selected: drawing.paper) { drawing.paper = $0 }.padding(.horizontal, 14)
                    case .frame:
                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                ForEach(Timber.all.indices, id: \.self) { i in
                                    Button { store.fire(.restyle); drawing.frame = i } label: {
                                        RoundedRectangle(cornerRadius: 11).fill(Color(Timber.tone(i))).frame(height: 38)
                                            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(Color.ink, lineWidth: drawing.frame == i ? 3 : 1.2))
                                    }
                                    .buttonStyle(Squish())
                                    .accessibilityLabel(Timber.all[i].name)
                                }
                            }
                            Colours(selected: drawing.frame - Timber.all.count) { drawing.frame = Timber.painted($0) }
                        }
                        .padding(.horizontal, 14)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, 8)
            }
        }
        .onAppear { store.remoteControl = { words in scribble(words) } }
    }

    private func sheet(_ side: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            if page == .frame {
                Art(.drawing(drawing, framed: true), side)
            } else {
                Art(.drawing(drawing, framed: false), side)
                Path { p in p.addLines(line) }
                    .stroke(Color(colour.map(Paint.tone) ?? Hue.ink), style: StrokeStyle(lineWidth: widths[width] * side / 100, lineCap: .round, lineJoin: .round))
                    .frame(width: side, height: side).clipped().allowsHitTesting(false)
            }
        }
        .frame(width: side, height: side)
        .overlay { if page != .frame { InkEdge(radius: 3, weight: 2, seed: 8).fill(Color.ink) } }
        .shadow(color: Color.ink.opacity(page == .frame ? 0 : 0.18), radius: 8, y: 6)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { g in if page != .frame, line.last.map({ hypot($0.x - g.location.x, $0.y - g.location.y) > 1.5 }) ?? true { line.append(g.location) } }
            .onEnded { _ in
                guard page != .frame else { return }
                drawing.add(line, on: side, colour: colour, width: width)
                line = []
                gone = []
                store.fire(.brush)
            })
        .accessibilityLabel("A sheet of paper to draw on")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func round(_ icon: Icon, flipped: Bool = false, _ label: String, isOn: Bool, _ action: @escaping () -> Void) -> some View {
        Button { store.fire(.page); action() } label: {
            Art(icon, 24).scaleEffect(x: flipped ? -1 : 1).frame(width: 42, height: 42).paper(.paper, radius: 21, weight: 1.4, lift: 2).opacity(isOn ? 1 : 0.4)
        }
        .buttonStyle(Squish())
        .disabled(!isOn)
        .accessibilityLabel(label)
    }

    /// For the debug remote: a house with a sun, or the page with the frames.
    private func scribble(_ words: [String]) {
        if words.last == "frame" { page = .frame; return }
        if words.last == "done" { return onDone(drawing) }
        func add(_ pts: [(CGFloat, CGFloat)], _ c: Int?, _ w: Int) { drawing.add(pts.map { CGPoint(x: $0.0, y: $0.1) }, on: 100, colour: c, width: w) }
        add([(2, 84), (20, 86), (45, 83), (70, 86), (98, 84)], 15, 2)
        add([(28, 78), (28, 48), (70, 47), (71, 78), (28, 78)], nil, 1)
        add([(22, 50), (49, 24), (77, 49), (22, 50)], 27, 1)
        add([(44, 78), (44, 62), (55, 62), (55, 78)], 30, 1)
        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> [(CGFloat, CGFloat)] {
            (0...24).map { i in
                let a = CGFloat(i) / 24 * 2 * CGFloat.pi
                return (x + cos(a) * r, y + sin(a) * r)
            }
        }
        add(circle(82, 20, 8), 18, 1)
        for i in stride(from: 0, to: 24, by: 4) { add([circle(82, 20, 11)[i], circle(82, 20, 15)[i]], 18, 0) }
        add([(12, 84), (11, 70), (14, 60)], 25, 1)
        add(circle(14, 54, 9), 23, 1)
    }
}
