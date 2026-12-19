import Synchronization

/// A tagged name, so a chain can't be passed where an item is expected.
/// Stored as a small number, so boards are cheap to copy and compare; saved as readable text.
public struct ID<Tag>: RawRepresentable, Hashable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible, Comparable {
    private let number: Int32
    public init(rawValue: String) { number = Names.number(rawValue) }
    public init(_ rawValue: String) { number = Names.number(rawValue) }
    public init(stringLiteral value: String) { number = Names.number(value) }
    public var rawValue: String { Names.name(number) }
    public var description: String { rawValue }
    // Spelled out, because the defaults for RawRepresentable would compare the text.
    public static func == (a: Self, b: Self) -> Bool { a.number == b.number }
    public func hash(into hasher: inout Hasher) { hasher.combine(number) }
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

extension ID: Codable, CodingKeyRepresentable {
    private struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }
    public init(from decoder: any Decoder) throws { self.init(try decoder.singleValueContainer().decode(String.self)) }
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }
    public var codingKey: any CodingKey { Key(stringValue: rawValue) }
    public init?<T: CodingKey>(codingKey: T) { self.init(codingKey.stringValue) }
}

private enum Names {
    private struct Table {
        var numbers: [String: Int32] = [:]
        var names: [String] = []
    }
    private static let table = Mutex(Table())

    static func number(_ name: String) -> Int32 {
        table.withLock { t in
            if let n = t.numbers[name] { return n }
            let n = Int32(t.names.count)
            t.names.append(name)
            t.numbers[name] = n
            return n
        }
    }
    static func name(_ number: Int32) -> String { table.withLock { $0.names[Int(number)] } }
}
