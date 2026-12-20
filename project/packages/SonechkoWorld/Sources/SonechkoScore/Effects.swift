import Foundation
import HearthSound

/// Every short sound in the game, by cue name. Several takes under one name play at random.
public enum Effects {
    private static let scale: [Double] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28].map { $0 + 12 }
    private static func k(_ t: Double, _ f: Double, _ d: Double) -> Double { Synth.kalimba(t, f, decay: d) }
    private static func bell(_ t: Double, _ f: Double, _ d: Double) -> Double { Synth.bell(t, f, decay: d) }
    private static func sine(_ f: Double, _ t: Double) -> Double { Synth.sine(f, t) }

    public static func render() -> [(String, [Float])] { board() + rewards() + home() }

    private static func noise(_ seed: UInt64, _ seconds: Double, _ softness: Double, _ shape: @escaping (Double) -> Double) -> [Float] {
        var n = Noise(seed)
        return Synth.render(seconds) { n.soft(softness) * shape($0) }
    }

    private static func board() -> [(String, [Float])] {
        var out: [(String, [Float])] = []
        for run in 1...scale.count {
            let f = Synth.hz(scale[run - 1])
            out.append(("merge\(run)", Synth.render(0.8) { t in
                var x = Synth.kalimba(t, f) * 0.5
                if run >= 3 { x += Synth.kalimba(t - 0.07, f * 2, decay: 8) * 0.14 }
                if run >= 5 { x += Synth.kalimba(t, f * 1.5, decay: 5) * 0.2 }
                if run >= 6 { x += Synth.kalimba(t - 0.14, f * 3, decay: 9) * 0.12 }
                return x * (1 + Double(min(run, 8)) * 0.03)
            }))
        }
        for base in [330.0, 370, 415] {
            out.append(("spawn", Synth.render(0.1, gain: 0.42) { t in sin(2 * .pi * (base * t + 2400 * t * t)) * exp(-38 * t) }))
        }
        out.append(("pickUp", Synth.render(0.03, gain: 0.16) { sine(1500, $0) * exp(-190 * $0) }))
        out.append(("hover", Synth.render(0.07, gain: 0.13) { sine(1250, $0) * exp(-70 * $0) }))
        out.append(("drop", Synth.render(0.12, gain: 0.5) { sin(2 * .pi * (210 * $0 - 350 * $0 * $0)) * exp(-34 * $0) }))
        out.append(("refuse", Synth.render(0.24, gain: 0.4) { t in
            let first: Double = sine(196, t) * exp(-26 * t)
            let second: Double = t > 0.09 ? sine(175, t) * exp(-26 * (t - 0.09)) : 0
            return first + second
        }))
        out.append(("uncover", noise(3, 0.2, 0.16) { sin(.pi * min(1, $0 / 0.2)) * 0.75 }))
        for seed in [11, 12] as [UInt64] {
            out.append(("paper", noise(seed, 0.26, 0.5) { t in (exp(-30 * t) + 0.7 * exp(-40 * abs(t - 0.09)) + 0.5 * exp(-36 * abs(t - 0.17))) * 0.22 }))
        }
        out.append(("feed", Synth.render(0.2, gain: 0.5) { t in sin(2 * .pi * (180 * t + 500 * t * t)) * exp(-18 * t) + 0.3 * Synth.kalimba(t - 0.06, 523, decay: 14) }))
        out.append(("grow", Synth.arpeggio([0, 7, 12, 16, 19, 24], gap: 0.06, tail: 1.1, gain: 0.34, decay: 3.5, k)))
        out.append(("drain", Synth.render(0.4, gain: 0.3) { t in sin(2 * .pi * (330 * t - 230 * t * t)) * exp(-7 * t) }))
        out.append(("ready", Synth.arpeggio([19, 24], gap: 0.09, tail: 0.5, gain: 0.24, decay: 6, bell)))
        out.append(("snip", noise(21, 0.2, 0.9) { t in (exp(-120 * t) + 0.8 * exp(-120 * abs(t - 0.09))) * 0.4 }))
        out.append(("bubble", Synth.render(0.3, gain: 0.25) { t in sin(2 * .pi * (420 * t + 900 * t * t)) * sin(.pi * min(1, t / 0.3)) }))
        out.append(("pop", Synth.render(0.09, gain: 0.5) { t in sin(2 * .pi * (900 * t - 3500 * t * t)) * exp(-45 * t) }))
        out.append(("undo", Synth.render(0.2, gain: 0.3) { t in sin(2 * .pi * (640 * t - 1150 * t * t)) * sin(.pi * min(1, t / 0.2)) }))
        out.append(("ladybug", Synth.arpeggio([31, 36, 40], gap: 0.09, tail: 0.5, gain: 0.2, decay: 7, k)))
        out.append(("lucky", Synth.arpeggio([12, 16, 19, 24, 28, 31, 36], gap: 0.055, tail: 0.9, gain: 0.28, k)))
        out.append(("luckyEnd", Synth.arpeggio([24, 19], gap: 0.16, tail: 0.6, gain: 0.3, k)))
        out.append(("tick", Synth.render(0.06, gain: 0.2) { sine(980, $0) * exp(-80 * $0) }))
        out.append(("tickUrgent", Synth.render(0.08, gain: 0.34) { sine(1310, $0) * exp(-60 * $0) }))
        return out
    }

    private static func rewards() -> [(String, [Float])] {
        var out: [(String, [Float])] = []
        for f in [1568.0, 1760, 1976] {
            out.append(("coin", Synth.render(0.35, gain: 0.16) { t in Synth.bell(t, f, decay: 13) + Synth.bell(t - 0.05, f * 1.335, decay: 10) }))
            out.append(("star", Synth.render(0.4, gain: 0.14) { t in Synth.bell(t, f * 1.2, decay: 9) + 0.6 * Synth.bell(t - 0.06, f * 1.5, decay: 9) }))
        }
        out.append(("gem", Synth.render(0.5, gain: 0.26) { t in sin(2 * .pi * (880 * t + 260 * sin(min(t, 0.1) * 12))) * exp(-9 * t) * 0.7 + Synth.bell(t - 0.04, 2093, decay: 8) * 0.4 }))
        out.append(("energy", Synth.arpeggio([16, 21, 28], gap: 0.05, tail: 0.5, gain: 0.22, decay: 7, bell)))
        out.append(("gift", Synth.arpeggio([12, 19, 16, 24], gap: 0.07, tail: 0.7, gain: 0.26, decay: 5, k)))
        out.append(("wish", Synth.arpeggio([16, 19, 24], gap: 0.085, tail: 0.7, gain: 0.34, k)))
        out.append(("discover", Synth.arpeggio([24, 31, 28, 36], gap: 0.075, tail: 0.8, gain: 0.2, decay: 5, bell)))
        out.append(("levelUp", Synth.render(2.6, gain: 0.26) { t in
            var x = 0.0
            for (i, n) in ([12, 16, 19, 24, 19, 24, 28, 31] as [Double]).enumerated() { x += Synth.kalimba(t - Double(i) * 0.1, Synth.hz(n), decay: 3) }
            for n in [0, 7, 16, 24] as [Double] { x += Synth.bell(t - 0.84, Synth.hz(n + 12), decay: 1.8) * 0.8 }
            return x
        }))
        return out
    }

    private static func home() -> [(String, [Float])] {
        var out: [(String, [Float])] = []
        for (seed, f) in [(31, 260.0), (32, 285), (33, 240)] as [(UInt64, Double)] {
            var n = Noise(seed)
            out.append(("hammer", Synth.render(0.14, gain: 0.6) { t in sine(f, t) * exp(-40 * t) * 0.7 + sine(f * 2.7, t) * exp(-70 * t) * 0.3 + n.white() * exp(-160 * t) * 0.35 }))
        }
        var knock = Noise(41)
        out.append(("land", Synth.render(0.4) { t in
            let body: Double = sin(2 * .pi * (150 * t - 130 * t * t)) * exp(-11 * t)
            return body * 0.85 + knock.white() * exp(-65 * t) * 0.22
        }))
        // Earth gives way in a few soft bits, a thumb goes over dry clay, and something comes out that nobody has seen for a very long time.
        for (seed, at) in [(61, [0, 0.05, 0.12, 0.17]), (62, [0, 0.07, 0.1, 0.2]), (63, [0, 0.04, 0.09, 0.15])] as [(UInt64, [Double])] {
            var grit = Noise(seed)
            out.append(("earth", Synth.render(0.34, gain: 0.8) { t in
                let bits = at.reduce(0) { $0 + (t >= $1 ? exp(-34 * (t - $1)) : 0) }, thump: Double = sin(2 * .pi * (105 * t - 90 * t * t)) * exp(-20 * t)
                return grit.soft(0.12) * bits * 0.8 + thump * 0.5
            }))
        }
        for (seed, softness) in [(71, 0.3), (72, 0.36), (73, 0.26)] as [(UInt64, Double)] { out.append(("rub", noise(seed, 0.17, softness) { sin(.pi * min(1, $0 / 0.17)) * 0.26 })) }
        out.append(("find", Synth.render(1.7, gain: 0.34) { t in
            var x: Double = sin(2 * .pi * (90 * t + 130 * t * t)) * exp(-9 * t) * 0.8
            for (i, n) in ([7, 14, 19, 26] as [Double]).enumerated() { x += Synth.kalimba(t - 0.22 - Double(i) * 0.1, Synth.hz(n), decay: 2.6) * 0.8 }
            return x + Synth.bell(t - 0.62, Synth.hz(31), decay: 2.2) * 0.5
        }))
        out.append(("restyle", Synth.render(0.25, gain: 0.28) { Synth.kalimba($0, Synth.hz(19), decay: 14) }))
        out.append(("finished", Synth.arpeggio([12, 16, 19, 24, 19, 24, 28, 31], gap: 0.13, tail: 1.5, gain: 0.3, decay: 2.8, k)))
        out.append(("chapter", Synth.render(5.2, gain: 0.24) { t in
            var x = 0.0
            for (i, n) in ([12, 19, 16, 24, 19, 28, 24, 31, 36] as [Double]).enumerated() { x += Synth.kalimba(t - Double(i) * 0.12, Synth.hz(n), decay: 2.4) }
            for (i, n) in ([0, 7, 12, 16, 19, 24] as [Double]).enumerated() { x += Synth.bell(t - 1.08 - Double(i) * 0.02, Synth.hz(n + 12), decay: 1.1) * 0.7 }
            for (i, n) in ([31, 28, 31, 36] as [Double]).enumerated() { x += Synth.kalimba(t - 1.9 - Double(i) * 0.24, Synth.hz(n), decay: 2) * 0.7 }
            return x
        }))
        out.append(("heart", Synth.arpeggio([19, 26], gap: 0.1, tail: 0.5, gain: 0.2, decay: 7, k)))
        out.append(("hop", Synth.render(0.14, gain: 0.28) { sin(2 * .pi * (260 * $0 + 700 * $0 * $0)) * exp(-26 * $0) }))
        var rumble = Noise(51)
        out.append(("purr", Synth.render(2.8) { t in
            let pulse = 0.5 + 0.5 * sine(26, t), breath = 0.6 + 0.4 * sine(1 / 1.4, t)
            return rumble.soft(0.07) * pulse * breath * min(1, t / 0.2) * min(1, (2.8 - t) / 0.5) * 1.6
        }))
        for (length, top) in [(0.42, 1.0), (0.6, 1.16), (0.3, 1.28)] {
            out.append(("meow", Synth.render(length, gain: 0.2) { t in
                let x = t / length, f: Double = (520 + 260 * sin(.pi * pow(x, 0.7))) * top
                let mouth: Double = sin(.pi * min(1, x * 1.15)), phase: Double = 2 * .pi * f * t
                let voice: Double = sin(phase) + 0.55 * mouth * sin(2 * phase) + 0.4 * mouth * sin(3 * phase) + 0.14 * sin(4 * phase)
                return voice * sin(.pi * pow(x, 0.6)) * (1 + 0.04 * sine(28, t))
            }))
        }
        for pitch in [1.0, 1.12, 0.9] { out.append(("step", Synth.render(0.05, gain: 0.1) { sine(170 * pitch, $0) * exp(-75 * $0) })) }
        out.append(("tap", Synth.render(0.06, gain: 0.3) { sin(2 * .pi * (520 * $0 + 800 * $0 * $0)) * exp(-60 * $0) }))
        out.append(("open", Synth.arpeggio([19, 24], gap: 0.045, tail: 0.25, gain: 0.16, decay: 14, k)))
        out.append(("close", Synth.arpeggio([24, 19], gap: 0.045, tail: 0.2, gain: 0.13, decay: 16, k)))
        return out
    }
}
