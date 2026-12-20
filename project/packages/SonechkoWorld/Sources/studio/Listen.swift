import Accelerate
import AVFoundation
import Foundation
import HearthSound

/// Measures a finished recording the way a listener would notice it: how loud, how even, how bright, how repetitive.
struct Listen {
    let left: [Float], right: [Float]
    let sheet: LeadSheet
    private let loudness: Loudness
    /// Power of every bin of every frame.
    private let frames: [[Float]]
    private static let size = 8192, hop = 2048

    init(_ url: URL) throws {
        let file = try AVAudioFile(forReading: url), count = AVAudioFrameCount(file.length)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count) else { throw CocoaError(.fileReadCorruptFile) }
        try file.read(into: buffer)
        func channel(_ i: Int) -> [Float] { Array(UnsafeBufferPointer(start: buffer.floatChannelData![i], count: Int(buffer.frameLength))) }
        left = channel(0)
        right = channel(1)
        sheet = try JSONDecoder().decode(LeadSheet.self, from: Data(contentsOf: url.deletingPathExtension().appendingPathExtension("json")))
        loudness = Loudness(left, right)
        frames = Self.spectrum(zip(left, right).map { ($0 + $1) / 2 })
    }

    private static func spectrum(_ x: [Float]) -> [[Float]] {
        let half = size / 2, window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: size, isHalfWindow: false)
        guard let fft = vDSP.FFT(log2n: 13, radix: .radix2, ofType: DSPSplitComplex.self) else { return [] }
        var real = [Float](repeating: 0, count: half), imaginary = real
        return stride(from: 0, to: max(0, x.count - size), by: hop).map { start in
            let piece = vDSP.multiply(x[start..<start + size], window)
            var power = [Float](repeating: 0, count: half)
            real.withUnsafeMutableBufferPointer { r in
                imaginary.withUnsafeMutableBufferPointer { i in
                    var split = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!)
                    piece.withUnsafeBytes { vDSP_ctoz($0.bindMemory(to: DSPComplex.self).baseAddress!, 2, &split, 1, vDSP_Length(half)) }
                    fft.forward(input: split, output: &split)
                    vDSP.squareMagnitudes(split, result: &power)
                }
            }
            power[0] = 0
            return power
        }
    }

    var seconds: Double { Double(left.count) / Synth.rate }
    var whole: Double { loudness.whole }
    var peak: Double { 20 * log10(Double(max(vDSP.maximumMagnitude(left), vDSP.maximumMagnitude(right)))) }

    /// Loudness of three-second windows, leaving out the start, the end and the rests, where quiet is the point.
    private var windows: [(at: Double, level: Double)] {
        let silences = sheet.chords.indices.filter { sheet.chords[$0].tones.isEmpty }.map { (sheet.chords[$0].at, sheet.chords[$0 + 1].at) }
        return stride(from: 5.0, to: sheet.bars[sheet.bars.count - 3] - 2, by: 1).filter { t in !silences.contains { t + 3 > $0.0 && t < $0.1 + 1 } }.map { ($0, loudness.over($0, 3)) }
    }
    /// Between quiet and loud, without the extremes.
    var range: Double {
        let sorted = windows.map(\.level).sorted()
        return sorted[sorted.count * 95 / 100] - sorted[sorted.count / 10]
    }
    /// The biggest change that happens within 16 seconds.
    var swell: Double {
        let w = windows
        return w.map { a in w.filter { $0.at > a.at && $0.at <= a.at + 16 }.map { abs($0.level - a.level) }.max() ?? 0 }.max() ?? 0
    }
    /// The quietest second of the written rest, compared with the whole.
    var rest: Double {
        guard let i = sheet.chords.firstIndex(where: { $0.tones.isEmpty }) else { return 0 }
        return loudness.over(sheet.chords[i + 1].at - 1.2, 1) - whole
    }

    /// Part of the energy between two frequencies.
    func share(_ low: Double, _ high: Double) -> Double {
        let bin = Synth.rate / Double(Self.size), from = Int(low / bin), to = min(Self.size / 2, Int(high / bin))
        var part = 0.0, all = 0.0
        for frame in frames {
            part += Double(vDSP.sum(frame[from..<to]))
            all += Double(vDSP.sum(frame))
        }
        return part / all
    }

    /// Energy of every semitone from a low G to a high C over a stretch of time, as a direction rather than an amount.
    private func fingerprint(_ from: Double, _ to: Double) -> [Float] {
        let bin = Synth.rate / Double(Self.size), first = min(frames.count - 1, Int(from * Synth.rate) / Self.hop), last = min(frames.count, Int(to * Synth.rate) / Self.hop)
        var bands: [Float] = []
        for note in 43...96 {
            let low = 440 * pow(2, (Double(note) - 69.5) / 12), high = low * pow(2, 1 / 12.0)
            var sum: Float = 0
            for frame in frames[first..<max(first + 1, last)] { sum += vDSP.sum(frame[Int(low / bin)...Int(high / bin)]) }
            bands.append(sum.squareRoot())
        }
        return vDSP.divide(bands, max(vDSP.rootMeanSquare(bands) * Float(bands.count).squareRoot(), 1e-9))
    }

    /// How many groups of four bars sound almost exactly like an earlier group.
    var copies: Double {
        let bars = sheet.bars
        var groups: [[[Float]]] = []
        for first in stride(from: 0, to: bars.count - 4, by: 4) where (first..<first + 4).allSatisfy({ !sheet.tones(at: bars[$0] + 0.01).isEmpty }) {
            var group: [[Float]] = []
            for bar in first..<first + 4 {
                let beat = (bars[bar + 1] - bars[bar]) / 4
                for k in 0..<4 { group.append(fingerprint(bars[bar] + Double(k) * beat, bars[bar] + Double(k + 1) * beat)) }
            }
            groups.append(group)
        }
        func alike(_ a: [[Float]], _ b: [[Float]]) -> Float {
            var sum: Float = 0
            for (x, y) in zip(a, b) { sum += vDSP.dot(x, y) }
            return sum / Float(a.count)
        }
        let same = groups.indices.filter { i in groups[..<i].contains { alike($0, groups[i]) > 0.95 } }.count
        return Double(same) / Double(max(1, groups.count))
    }

    /// The sharpest corner in the wave where one bar meets the next. A click is one big step in an otherwise smooth line.
    var click: Double {
        var worst: Float = 0
        for bar in sheet.bars.dropFirst() {
            let i = Int(bar * Synth.rate)
            for x in [left, right] {
                for k in max(2, i - 40)..<min(x.count, i + 40) { worst = max(worst, abs(x[k] - 2 * x[k - 1] + x[k - 2])) }
            }
        }
        return Double(worst)
    }
}
