import Foundation

/// A tone control: turns one part of the sound up or down and leaves the rest alone.
struct Filter {
    private let b: (Double, Double, Double), a: (Double, Double)
    private var one = 0.0, two = 0.0

    init(b: (Double, Double, Double), a: (Double, Double)) {
        self.b = b
        self.a = a
    }

    /// Changes everything around a frequency by some decibels.
    static func bell(_ f: Double, _ decibels: Double, width: Double = 0.7) -> Filter {
        let w = 2 * .pi * f / Synth.rate, size = pow(10, decibels / 40), s = sin(w) / (2 * width), c = cos(w), all = 1 + s / size
        return Filter(b: ((1 + s * size) / all, -2 * c / all, (1 - s * size) / all), a: (-2 * c / all, (1 - s / size) / all))
    }

    /// Changes everything above a frequency by some decibels.
    static func top(_ f: Double, _ decibels: Double) -> Filter {
        let w = 2 * .pi * f / Synth.rate, size = pow(10, decibels / 40), c = cos(w), s = 2 * size.squareRoot() * sin(w) * 0.5.squareRoot(), up = size + 1, down = size - 1, all = up - down * c + s
        return Filter(b: (size * (up + down * c + s) / all, -2 * size * (down + up * c) / all, size * (up + down * c - s) / all), a: (2 * (down - up * c) / all, (up - down * c - s) / all))
    }

    mutating func callAsFunction(_ x: Double) -> Double {
        let y = b.0 * x + one
        one = b.1 * x - a.0 * y + two
        two = b.2 * x - a.1 * y
        return y
    }
}
