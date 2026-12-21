import Foundation
import HearthSound

/// Every short sound in the game, by cue name. Several takes under one name play at random.
public enum Effects {
    private static func k(_ t: Double, _ f: Double, _ d: Double) -> Double { Synth.kalimba(t, f, decay: d) }
    private static func bell(_ t: Double, _ f: Double, _ d: Double) -> Double { Synth.bell(t, f, decay: d) }
    private static func sine(_ f: Double, _ t: Double) -> Double { Synth.sine(f, t) }

    public static func render() -> [(String, [Float])] { merges() + board() + rewards() + home() + room() }

    /// Every note a merge can play: the ladder with its sparkles, and those of chords, tunes and hooks.
    private static func merges() -> [(String, [Float])] {
        func note(_ pitch: Int, _ sparkle: Int) -> (String, [Float]) {
            let f = Synth.hz(Double(pitch))
            var out = Synth.ring([.init(f, 0.5, 5.5), .init(f * 2.76, 0.16, 16), .init(f * 5.4, 0.06, 38)], 0.8)
            func add(_ partials: [Synth.Partial], after delay: Double) {
                let start = Int(delay * Synth.rate)
                for (i, x) in Synth.ring(partials, 0.8 - delay).enumerated() { out[start + i] += x }
            }
            if sparkle >= 1 { add([.init(f * 2, 0.14, 8), .init(f * 5.5, 0.045, 18)], after: 0.07) }
            if sparkle >= 2 { add([.init(f * 1.5, 0.2, 5), .init(f * 4.1, 0.064, 16)], after: 0) }
            if sparkle >= 3 { add([.init(f * 3, 0.12, 9), .init(f * 8.3, 0.038, 20)], after: 0.14) }
            return (Duet.sound(pitch, sparkle: sparkle), out.map { Float(Synth.soft(Double($0) * (1 + Double(sparkle) * 0.07))) })
        }
        let tunes = Set(Theme.all.flatMap(Arrangement.pitches)), plain = tunes.union(Duet.singles).union(Duet.ladder), one = tunes.union(Duet.ladder.dropFirst(2))
        return plain.sorted().map { note($0, 0) } + one.sorted().map { note($0, 1) } + [2, 3].flatMap { sparkle in Duet.ladder.dropFirst(sparkle + 1).map { note($0, sparkle) } }
    }

    private static func noise(_ seed: UInt64, _ seconds: Double, _ softness: Double, _ shape: @escaping (Double) -> Double) -> [Float] {
        var n = Noise(seed)
        return Synth.render(seconds) { n.soft(softness) * shape($0) }
    }

    private static func board() -> [(String, [Float])] {
        var out: [(String, [Float])] = []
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
        // A full board says so softly: one round note that doesn't fall.
        out.append(("full", Synth.render(0.18, gain: 0.2) { t in (sine(262, t) + 0.3 * sine(524, t)) * min(1, t / 0.012) * exp(-20 * t) }))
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
        // Something beside a merge gets a little warmer. It happens often, so it's hardly more than a breath.
        for f in [349.2, 392, 440] { out.append(("warm", Synth.render(0.32, gain: 0.055) { t in (sine(f, t) + 0.5 * sine(f * 1.5, t) + 0.22 * sine(f * 2, t)) * sin(.pi * pow(min(1, t / 0.32), 0.7)) })) }
        out.append(("strike", Synth.ring([.init(392, 0.34, 2.4), .init(787, 0.16, 3.6), .init(1085, 0.1, 6), .init(2110, 0.04, 14)], 1.9).map { $0 * 0.8 }))
        out.append(("train", train()))
        out.append(("learn", Synth.arpeggio([12, 19, 16, 24, 28], gap: 0.1, tail: 1, gain: 0.26, decay: 4, k)))
        out.append(("tick", Synth.render(0.06, gain: 0.2) { sine(980, $0) * exp(-80 * $0) }))
        out.append(("tickUrgent", Synth.render(0.08, gain: 0.34) { sine(1310, $0) * exp(-60 * $0) }))
        return out
    }

    /// A toy train: four puffs, quicker and quicker, and a whistle that thinks it's bigger than it is.
    private static func train() -> [Float] {
        var steam = Noise(91)
        let puffs = [0.02, 0.24, 0.42, 0.57]
        return Synth.render(1.5, gain: 0.55) { t in
            let hiss = steam.soft(0.34), puff = puffs.reduce(0.0) { sum, at in t < at ? sum : sum + exp(-17 * (t - at)) * min(1, (t - at) * 160) }
            let w = t - 0.74, open = w < 0 ? 0 : min(1, w * 22) * min(1, max(0, (0.58 - w) * 9)), bend = 1 + 0.004 * sine(6, t) - 0.03 * exp(-16 * max(0, w))
            let whistle = sine(932 * bend, t) + 0.8 * sine(1174.7 * bend, t) + 0.2 * sine(1864 * bend, t)
            return hiss * puff * 0.8 + (whistle * 0.14 + hiss * 0.05) * open
        }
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
        // A spoon on a glass, and everybody comes to the table.
        out.append(("supper", Synth.render(1.9, gain: 0.3) { t in
            var x = 0.0
            for at in [0.0, 0.17, 0.34] { x += Synth.bell(t - at, 2093, decay: 9) * 0.5 }
            for (i, n) in ([12, 16, 19, 24, 28] as [Double]).enumerated() { x += Synth.kalimba(t - 0.6 - Double(i) * 0.07, Synth.hz(n), decay: 3) * 0.8 }
            return x
        }))
        for (seed, long) in [(71, 0.34), (72, 0.28), (73, 0.4)] as [(UInt64, Double)] {
            out.append(("brush", noise(seed, long, 0.42) { t in pow(sin(.pi * min(1, t / long)), 0.8) * (0.7 + 0.3 * sine(31, t)) * 0.3 }))
        }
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
        // The latch, the wood, and then the house says hello.
        var latch = Noise(61)
        out.append(("door", Synth.render(1.9, gain: 0.3) { t in
            var x: Double = latch.white() * (exp(-260 * t) + 0.6 * exp(-220 * abs(t - 0.06))) * 0.5
            x += sin(2 * .pi * (170 * t - 120 * t * t)) * exp(-22 * t) * 0.8
            for (i, n) in ([7, 12, 16, 19, 24] as [Double]).enumerated() { x += Synth.kalimba(t - 0.36 - Double(i) * 0.13, Synth.hz(n), decay: 3.2) * 0.62 }
            return x
        }))
        out.append(("tap", Synth.render(0.06, gain: 0.3) { sin(2 * .pi * (520 * $0 + 800 * $0 * $0)) * exp(-60 * $0) }))
        out.append(("open", Synth.arpeggio([19, 24], gap: 0.045, tail: 0.25, gain: 0.16, decay: 14, k)))
        out.append(("close", Synth.arpeggio([24, 19], gap: 0.045, tail: 0.2, gain: 0.13, decay: 16, k)))
        return out
    }

    /// Small sounds of a quiet house, for the rests between two pieces. A little softer than the music, but clear enough that nobody thinks it broke.
    private static func room() -> [(String, [Float])] {
        var out: [(RoomSound, [Float])] = []
        func add(_ sound: RoomSound, _ seconds: Double, _ draw: (inout [Float], inout Noise) -> Void) {
            var x = [Float](repeating: 0, count: Int(seconds * Synth.rate)), dice = Noise(UInt64(out.count + 61))
            draw(&x, &dice)
            out.append((sound, x))
        }
        func put(_ sound: [Float], _ x: inout [Float], at time: Double, _ gain: Double) {
            let start = Int(time * Synth.rate)
            for i in 0..<min(sound.count, max(0, x.count - start)) { x[start + i] += sound[i] * Float(gain) }
        }
        for ticks in [4, 3] {
            add(.clock, Double(ticks) - 0.7) { x, _ in
                for k in 0..<ticks {
                    let f = k.isMultiple(of: 2) ? 1.0 : 0.84, near = sin(.pi * (Double(k) + 0.8) / (Double(ticks) + 0.6))
                    put(Synth.ring([.init(1850 * f, 0.5, 130), .init(2930 * f, 0.3, 170), .init(430 * f, 0.6, 55)], 0.15, attack: 0.001), &x, at: Double(k) + 0.05, 0.44 * near)
                }
            }
        }
        for seed in [5, 8, 13] as [UInt64] {
            add(.bird, 1.6) { x, _ in
                let call = Instrument.bird.play(0, 0, seed: seed)
                for (delay, gain) in [(0.0, 0.21), (0.11, 0.075), (0.27, 0.038)] { put(call, &x, at: 0.05 + delay, gain) }
            }
        }
        for drops in [34, 52] {
            add(.rain, 4.5) { x, dice in
                for i in x.indices { x[i] = Float(dice.soft(0.25) * 0.1) }
                for _ in 0..<drops { put(Synth.ring([.init(1500 + 1300 * abs(dice.white()), 0.5, 160), .init(620 + 200 * dice.white(), 0.3, 90)], 0.06, attack: 0.001), &x, at: 4.3 * abs(dice.white()), 0.12 + 0.18 * abs(dice.white())) }
                for i in x.indices { x[i] *= Float(sin(.pi * Double(i) / Double(x.count))) }
            }
        }
        for rattles in [2, 3] {
            add(.kettle, 3.4) { x, dice in
                for i in x.indices { x[i] = Float(dice.soft(0.1) * 0.09) }
                for _ in 0..<26 {
                    let f = 260 + 240 * abs(dice.white())
                    put(Synth.render(0.07) { sin(2 * .pi * (f * $0 + 2100 * $0 * $0)) * sin(.pi * $0 / 0.07) }, &x, at: 3.2 * abs(dice.white()), 0.1)
                }
                for k in 0..<rattles { put(Synth.ring([.init(2210, 0.4, 60), .init(3470, 0.25, 80)], 0.12), &x, at: 2.1 + Double(k) * 0.13, 0.06) }
                for i in x.indices { x[i] *= Float(sin(.pi * Double(i) / Double(x.count))) }
            }
        }
        for (slow, high) in [(0.034, 1.0), (0.041, 0.82)] {
            // Wood that sticks and slips, quicker and quicker.
            add(.floorboard, 0.9) { x, dice in
                var t = 0.02, gap = slow
                while t < 0.6 {
                    put(Synth.ring([.init(330 * high, 0.5, 45), .init(540 * high, 0.4, 60), .init(910 * high, 0.2, 90)], 0.1), &x, at: t, 0.19 * sin(.pi * t / 0.62) * (1 + 0.3 * dice.white()))
                    gap *= 0.95
                    t += gap
                }
            }
        }
        for turns in [2, 1] {
            // A blanket, and then a long breath out.
            add(.cat, 2.4) { x, dice in
                for i in x.indices {
                    let t = Double(i) / Synth.rate
                    let cloth = (0..<turns).reduce(0.0) { $0 + exp(-pow((t - 0.25 - Double($1) * 0.38) / 0.11, 2)) }, breath = t > 1 ? sin(.pi * min(1, (t - 1) / 1.1)) : 0
                    x[i] = Float(dice.soft(0.3) * cloth * 0.2 + dice.soft(0.06) * breath * 0.225)
                }
            }
        }
        return out.map { ($0.0.rawValue, $0.1) }
    }
}
