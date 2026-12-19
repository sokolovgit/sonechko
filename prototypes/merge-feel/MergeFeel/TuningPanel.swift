import SwiftUI

struct TuningPanel: View {
    let session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        @Bindable var tuning = session.tuning
        NavigationStack {
            Form {
                Section("Try it now") {
                    action("Set up a 1→7 run", "play.fill") { session.game.setUpRun() }
                    action("Finish the armchair", "chair.lounge.fill") { session.game.grantArmchair() }
                    action("Call the ladybug", "ladybug.fill") { session.game.callLadybug() }
                    action("Crowd the board", "square.grid.3x3.fill") { session.game.crowd() }
                    action("Open every cell", "square.dashed") { session.game.openEverything() }
                    action("Start over", "arrow.counterclockwise") { session.game.reset() }
                }
                Section("Feel") {
                    slider("Vibration", $tuning.v.haptics, 0...1.6)
                    slider("Vibration delay, ms", $tuning.v.hapticDelayMs, 0...80, 0)
                    slider("Sound", $tuning.v.volume, 0...1)
                    slider("Animation speed", $tuning.v.speed, 0.4...2)
                    slider("Sparkles", $tuning.v.particles, 0...2.5)
                    slider("Lift above the thumb", $tuning.v.lift, 0...60, 0)
                    slider("Magnet", $tuning.v.magnet, 0.3...1.3)
                    Toggle("Runs build up", isOn: $tuning.v.escalation)
                    slider("Run window, s", $tuning.v.runWindow, 0.5...4)
                    Toggle("Wiggle the next pair", isOn: $tuning.v.hints)
                }
                Section("Rules") {
                    slider("Sunshine cap", $tuning.v.maxEnergy, 30...300, 0)
                    slider("Seconds per sunshine", $tuning.v.secondsPerEnergy, 5...180, 0)
                    slider("Sunshine back per wish", $tuning.v.wishRefund, 0...1.5)
                    slider("Mixed drops", $tuning.v.mixedDrops, 0...0.6)
                    slider("Chance of a level 2", $tuning.v.tier2Chance, 0...0.6)
                    slider("Board rows, after Start over", $tuning.v.rows, 5...9, 0)
                    slider("Lucky Minute, s", $tuning.v.luckySeconds, 15...120, 0)
                    slider("Merges per ladybug", $tuning.v.mergesPerLadybug, 5...120, 0)
                }
                Section {
                    Button(copied ? "Copied" : "Copy these settings") {
                        UIPasteboard.general.string = session.tuning.json
                        copied = true
                    }
                    Button("Reset sliders", role: .destructive) { session.tuning.v = TuningValues() }
                } footer: {
                    Text("When it feels right, copy the settings and paste them to Claude.")
                }
            }
            .navigationTitle("Tuning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .tint(.clay)
    }

    private func action(_ title: String, _ icon: String, _ run: @escaping () -> Void) -> some View {
        Button {
            run()
            session.scene.rebuild()
            dismiss()
        } label: { Label(title, systemImage: icon) }
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ digits: Int = 2) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            LabeledContent(title, value: value.wrappedValue.formatted(.number.precision(.fractionLength(digits))))
            Slider(value: value, in: range)
        }
    }
}
