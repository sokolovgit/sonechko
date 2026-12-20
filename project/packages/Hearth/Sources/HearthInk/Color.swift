import CoreGraphics

/// A plain sRGB colour that can be mixed and shaded.
public struct Tone: Hashable, Sendable, ExpressibleByIntegerLiteral {
    public var r, g, b, a: Double

    public init(_ hex: UInt32, _ alpha: Double = 1) {
        r = Double((hex >> 16) & 0xFF) / 255
        g = Double((hex >> 8) & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
        a = alpha
    }
    public init(integerLiteral value: UInt32) { self.init(value) }

    public var cg: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
    public func alpha(_ a: Double) -> Tone { var t = self; t.a = a; return t }

    public func mixed(_ other: Tone, _ k: Double) -> Tone {
        var t = self
        t.r += (other.r - r) * k
        t.g += (other.g - g) * k
        t.b += (other.b - b) * k
        return t
    }
    /// A warm, slightly mauve shadow of this colour, never just "darker".
    public var shade: Tone { mixed(Tone(0x7A4E5C), 0.26) }
    public var deep: Tone { mixed(Tone(0x5B3A44), 0.48) }
    public var light: Tone { mixed(Tone(0xFFFBEF), 0.42) }
}
