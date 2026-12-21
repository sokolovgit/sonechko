import AVFoundation
import CoreText
import Foundation
import HearthInk
import HearthSound
import SonechkoLab
import SonechkoScore

/// Renders recordings side by side and writes each as .m4a with its lead sheet next to it.
func renderMusic(to path: String, only names: [String]) {
    let folder = URL(fileURLWithPath: path), start = Date()
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    if names.isEmpty {
        // Recordings that don't exist any more would still end up in the app. Ours have a sheet next to them, all but the first three.
        for file in (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] where file.pathExtension == "m4a" {
            let sheet = file.deletingPathExtension().appendingPathExtension("json")
            guard ["home.m4a", "board.m4a", "evening.m4a"].contains(file.lastPathComponent) || FileManager.default.fileExists(atPath: sheet.path) else { continue }
            try? FileManager.default.removeItem(at: file)
            try? FileManager.default.removeItem(at: sheet)
        }
    }
    let jobs = Theme.all.flatMap { theme in theme.forms.indices.map { (theme, $0 + 1) } }.filter { theme, form in names.isEmpty || names.contains { "\(theme.name)-\(form)".hasPrefix($0) } }
    let lock = NSLock()
    nonisolated(unsafe) var next = 0
    // Five at a time: each holds about 200 MB while it's being made.
    DispatchQueue.concurrentPerform(iterations: min(5, jobs.count)) { _ in
        while let (theme, form) = lock.withLock({ next < jobs.count ? { next += 1; return jobs[next - 1] }() : nil }) {
            autoreleasepool {
                let piece = Arrangement(theme, form: form), mix = Music.render(piece), name = "\(theme.name)-\(form)"
                do {
                    try write(mix, to: folder.appending(path: "\(name).m4a"))
                    try JSONEncoder().encode(piece.sheet).write(to: folder.appending(path: "\(name).json"))
                } catch { print("✘ \(name): \(error)") }
                print("\(name): \(Int(piece.length)) s")
            }
        }
    }
    print("\(jobs.count) recordings in \(Int(Date().timeIntervalSince(start))) s")
}

private func write(_ mix: Mix, to url: URL) throws {
    try? FileManager.default.removeItem(at: url)
    let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: Synth.rate, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 80000, AVEncoderAudioQualityKey: AVAudioQuality.max.rawValue]
    let file = try AVAudioFile(forWriting: url, settings: settings), step = 1 << 16
    guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(step)), let channels = buffer.floatChannelData else { return }
    for from in stride(from: 0, to: mix.left.count, by: step) {
        let count = min(step, mix.left.count - from)
        for i in 0..<count {
            channels[0][i] = mix.left[from + i]
            channels[1][i] = mix.right[from + i]
        }
        buffer.frameLength = AVAudioFrameCount(count)
        try file.write(from: buffer)
    }
}

// MARK: Looking

/// What a roll is drawn with.
private struct Sheet {
    let c: CGContext
    func fill(_ tone: Tone, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        c.setFillColor(tone.cg)
        c.fill(CGRect(x: x, y: y, width: w, height: h))
    }
    func write(_ text: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 11, _ tone: Tone = 0x3A2E2A) {
        let font = CTFontCreateWithName("Helvetica" as CFString, size, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.init(kCTFontAttributeName as String): font, .init(kCTForegroundColorAttributeName as String): tone.cg]))
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.scaleBy(x: 1, y: -1)
        c.textPosition = .zero
        CTLineDraw(line, c)
        c.restoreGState()
    }
    /// The black keys as stripes.
    func keys(_ pitches: Range<Int>, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ step: CGFloat) {
        for p in pitches where [1, 3, 6, 8, 10].contains((p % 12 + 12) % 12) { fill(0xF3EDE0, x, y + CGFloat(pitches.upperBound - 1 - p) * step, w, step) }
    }
}

private func draw(_ size: CGSize, to path: String, _ body: (Sheet) -> Void) {
    save(Raster.image(size, scale: 1, grain: 0) { c in
        let sheet = Sheet(c: c)
        sheet.fill(0xFFFDF6, 0, 0, size.width, size.height)
        body(sheet)
    }, to: path)
}

/// Draws every tune of a theme as a piano roll, and under them how its four recordings are built.
/// Blue notes belong to the chord, yellow ones pass by, red ones rub.
func writeRoll(_ theme: Theme, to path: String) {
    let beats = theme.metre.beats, names = ["A", "A2", "B", "hook"], width: CGFloat = 1500, height: CGFloat = 210, strip: CGFloat = 46
    draw(CGSize(width: width, height: height * CGFloat(names.count) + strip * CGFloat(theme.forms.count) + 20), to: path) { sheet in
        for (row, name) in names.enumerated() {
            let tune = Notation.tune(theme.tunes[name]!), chords = Notation.chords(theme.chords[name]!, beats: Double(beats))
            let pitches = tune.notes.map(\.pitch).min()! - 2..<tune.notes.map(\.pitch).max()! + 3, top = CGFloat(row) * height + 34, left: CGFloat = 60
            let step = (height - 48) / CGFloat(pitches.count), beat = (width - 90) / CGFloat(tune.bars.count * beats)
            sheet.write("\(theme.name)  \(name)", 8, top - 20, 14)
            sheet.keys(pitches, left, top, width - 90, step)
            for b in 0...tune.bars.count * beats { sheet.fill(b % (beats * 4) == 0 ? 0x6B5A52 : b % beats == 0 ? 0xA89A8E : 0xE4DCCD, left + CGFloat(b) * beat, top, 1, step * CGFloat(pitches.count)) }
            for chord in chords { sheet.write(chord.name, left + CGFloat(chord.at) * beat + 4, top - 5, 10, 0x7A6A60) }
            for note in tune.notes {
                let chord = chords.last { $0.at <= max(0, note.at) + 0.001 }!, y = top + CGFloat(pitches.upperBound - 1 - note.pitch) * step
                sheet.fill(chord.has(note.pitch) ? 0x4B7BA8 : chord.clashes(with: note.pitch) ? 0xC8503C : 0xDDA53A, left + CGFloat(note.at) * beat + 1, y, CGFloat(note.length) * beat - 3, max(3, step - 1))
            }
        }
        for form in theme.forms.indices {
            let piece = Arrangement(theme, form: form + 1), y = height * CGFloat(names.count) + CGFloat(form) * strip + 14, scale = (width - 90) / 170
            sheet.write("\(form + 1)", 30, y + 16, 14)
            for section in piece.sections {
                let from = piece.sheet.bars[section.bars.lowerBound], to = piece.sheet.bars[section.bars.upperBound], x = 60 + CGFloat(from) * scale
                sheet.fill(section.chords.isEmpty ? 0xFFFFFF : section.tune != nil ? 0xF2C879 : 0xDDE5D2, x, y, CGFloat(to - from) * scale - 2, strip - 14)
                sheet.write([section.part.tune ?? section.part.chords ?? "rest", section.part.lead?.instrument.rawValue ?? ""].joined(separator: " "), x + 4, y + 13, 11)
                sheet.write(section.part.figures.joined(separator: " "), x + 4, y + 26, 8, 0x7A6A60)
            }
        }
    }
}

/// Draws one whole recording, a colour for each instrument and the tune in red.
func writeRoll(_ theme: Theme, form: Int, to path: String) {
    let piece = Arrangement(theme, form: form), rows = 3, span = piece.length / Double(rows), width: CGFloat = 1800, height: CGFloat = 330
    let tones: [Instrument: Tone] = [.felt: 0x6C8FB5, .lowFelt: 0x46688C, .string: 0x7FA36B, .bandura: 0xC49A3C, .kalimba: 0xB07CC6, .musicBox: 0x8FC3C9, .mutedBox: 0x5FA8B0, .reed: 0xA86F52, .whistle: 0x4FB08A, .pad: 0xE3D9EE, .strings: 0xEBD9CE, .bass: 0x8A8078]
    let pitches = -20..<32, step = (height - 40) / CGFloat(pitches.count), scale = (width - 20) / span
    draw(CGSize(width: width, height: height * CGFloat(rows)), to: path) { sheet in
        for row in 0..<rows {
            let start = span * Double(row), top = CGFloat(row) * height + 26
            func x(_ t: Double) -> CGFloat { 10 + CGFloat(t - start) * scale }
            func inRow(_ t: Double) -> Bool { t >= start && t < start + span }
            sheet.keys(pitches, 10, top, width - 20, step)
            for (i, bar) in piece.sheet.bars.enumerated() where inRow(bar) { sheet.fill(i % 4 == 0 ? 0x9A8A7E : 0xDDD3C4, x(bar), top, 1, step * CGFloat(pitches.count)) }
            for section in piece.sections {
                let at = piece.sheet.bars[section.bars.lowerBound]
                if inRow(at) { sheet.write("\(section.part.tune.map { "\u{266A} " + $0 } ?? section.part.chords ?? "rest")  \(section.part.figures.joined(separator: " "))", x(at) + 3, top - 8, 11) }
            }
            for sound in piece.sounds.sorted(by: { $0.hold > $1.hold }) where inRow(sound.at) && pitches.contains(sound.pitch) && sound.instrument != .shaker && sound.instrument != .bird {
                sheet.fill(sound.part == .tune ? 0xC8503C : tones[sound.instrument] ?? 0x999999, x(sound.at), top + CGFloat(pitches.upperBound - 1 - sound.pitch) * step, max(3, CGFloat(sound.hold) * scale - 1), step)
            }
        }
        for (i, name) in Set(piece.sounds.map(\.instrument)).sorted(by: { $0.rawValue < $1.rawValue }).enumerated() {
            sheet.fill(tones[name] ?? 0x999999, width - 130 * CGFloat(i + 1), 3, 10, 10)
            sheet.write(name.rawValue, width - 130 * CGFloat(i + 1) + 14, 12, 10)
        }
    }
}

// MARK: Checking

/// What there is to say about one recording.
private struct Heard {
    var line = "", flaws: [String] = []
    /// Every four bars, and whether somebody sings there.
    var blocks: [(isSung: Bool, sound: Listen.Block)] = []
}

/// Listens to every recording in a folder and says what's wrong. Returns how many problems there are.
func checkMusic(in path: String) -> Int {
    let folder = URL(fileURLWithPath: path), score = ScoreCheck()
    let jobs = Theme.all.flatMap { theme in theme.forms.indices.map { (theme, $0 + 1) } }
    score.notes.forEach { print($0) }
    let lock = NSLock()
    nonisolated(unsafe) var heard = [Heard](repeating: Heard(), count: jobs.count), next = 0
    DispatchQueue.concurrentPerform(iterations: 4) { _ in
        while let i = lock.withLock({ next < jobs.count ? { next += 1; return next - 1 }() : nil }) {
            autoreleasepool {
                let one = listen(to: Arrangement(jobs[i].0, form: jobs[i].1), "\(jobs[i].0.name)-\(jobs[i].1)", in: folder)
                lock.withLock { heard[i] = one }
            }
        }
    }
    print("recording        length  LUFS  range swell  peak | rest  back  sag | <120   mud  mid  bright | copies click | tune above the rest")
    heard.forEach { print($0.line) }
    var problems = score.problems + heard.flatMap(\.flaws)
    for theme in Theme.all {
        let forms = jobs.indices.filter { jobs[$0].0.name == theme.name }.map { heard[$0].blocks }
        let bare = forms.indices.flatMap { i in forms[i].filter { !$0.isSung }.map { one in forms.indices.contains { $0 != i && forms[$0].contains { Listen.isCopy(one.sound, $0.sound) } } } }
        let share = Double(bare.filter { $0 }.count) / Double(max(1, bare.count))
        print("\(theme.name): \(Int(share * 100))% of the bars without a tune sound like some in another form")
        if share > 0.4 { problems.append("\(theme.name): the four forms sound alike") }
    }
    problems.forEach { print("✘ \($0)") }
    print(problems.isEmpty ? "✔ the music is fine" : "\(problems.count) problems")
    return problems.count
}

private func listen(to score: Arrangement, _ name: String, in folder: URL) -> Heard {
    guard let piece = try? Listen(folder.appending(path: "\(name).m4a")) else { return Heard(line: "\(name): missing", flaws: ["\(name): can't be read"]) }
    var heard = Heard()
    for section in score.sections where !section.chords.isEmpty {
        heard.blocks += stride(from: section.bars.lowerBound, to: section.bars.upperBound - 3, by: 4).map { (section.tune != nil, piece.block(from: $0)) }
    }
    let copies = heard.blocks.indices.filter { i in heard.blocks[..<i].contains { Listen.isCopy($0.sound, heard.blocks[i].sound) } }.count, same = Double(copies) / Double(heard.blocks.count)
    let low = piece.share(20, 120), mud = piece.share(150, 400), middle = piece.share(400, 2000), bright = piece.share(2000, 5000), balance = Balance(score).parts
    heard.line = name.padding(toLength: 16, withPad: " ", startingAt: 0) + String(format: "%6.0f %6.1f %5.1f %5.1f %6.1f | %4.0f %5.1f %4.1f | %3.0f%% %4.0f%% %4.0f%% %5.1f%% | %3.0f%% %6.3f | ", piece.seconds, piece.whole, piece.range, piece.swell, piece.peak, piece.rest, piece.comeback, piece.sag, low * 100, mud * 100, middle * 100, bright * 100, same * 100, piece.click)
        + balance.map { "\($0.tune) \($0.lead) " + String(format: "%.1f", $0.above) }.joined(separator: ", ")
    func expect(_ fine: Bool, _ flaw: String) { if !fine { heard.flaws.append("\(name): \(flaw)") } }
    let isNight = score.theme.place == .night
    expect(abs(piece.whole + 20) <= 1, "isn't as loud as the others")
    expect(piece.range <= 5, "has quiet and loud parts")
    expect(piece.swell <= 5, "swells")
    expect(piece.peak <= -3, "peaks too high")
    expect(piece.rest < -15, "doesn't really rest")
    expect(low <= 0.2, "has more bass than a phone can play")
    expect(mud <= (isNight ? 0.6 : 0.45), "is muddy")
    expect(bright >= (isNight ? 0.003 : 0.01), "is muffled")
    expect(bright <= 0.05, "is harsh")
    expect(same <= 0.25, "copies itself")
    expect(piece.click < 0.006, "clicks")
    if isNight {
        expect(piece.comeback < -4, "comes back too suddenly after the silence")
        expect(piece.sag < 5, "sags at every new chord")
    }
    for part in balance { expect((2...7).contains(part.above), "the tune \(part.tune) is \(part.above < 2 ? "hard to follow" : "too far in front")") }
    return heard
}
