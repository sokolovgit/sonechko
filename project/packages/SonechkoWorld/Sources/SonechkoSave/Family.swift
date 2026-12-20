import HearthCore
import SonechkoArt
import SonechkoContent

/// The people she made, and the cat. Everything here can be changed at any time.
public struct Family: Codable, Equatable, Sendable {
    public struct Member: Codable, Equatable, Sendable {
        public var name: String
        public var look: PersonLook
    }
    public struct Cat: Codable, Equatable, Sendable {
        public var name: String
        public var look: CatLook
    }

    public var a = Member(name: "Robin", look: PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1))
    public var b = Member(name: "Alex", look: PersonLook(skin: 2, hair: 0, hairColor: 0, outfit: 0, color: 2))
    public var child = Member(name: "Pip", look: PersonLook(build: .baby, skin: 2, hair: 5, hairColor: 2, outfit: 1, color: 0))
    public var gran = Member(name: "Nana", look: PersonLook(build: .elder, skin: 1, hair: 3, hairColor: 5, outfit: 3, color: 4, glasses: true))
    public var cat = Cat(name: "Biscuit", look: CatLook())

    /// Not one of the family, and nobody she can change.
    private static let caretaker = Member(name: "The caretaker", look: PersonLook(skin: 3, hair: 8, hairColor: 5, outfit: 1, color: 6))

    public init() {}

    public subscript(who: PersonID) -> Member {
        get {
            switch who {
            case .b: b
            case .child: child
            case .gran: gran
            case .caretaker: Self.caretaker
            default: a
            }
        }
        set {
            switch who {
            case .b: b = newValue
            case .child: child = newValue
            case .gran: gran = newValue
            case .caretaker: break
            default: a = newValue
            }
        }
    }

    public func name(_ who: PersonID) -> String { who == .cat ? cat.name : self[who].name }

    public var names: [PersonID: String] { [.a: a.name, .b: b.name, .cat: cat.name, .child: child.name, .gran: gran.name] }

    public func fill(_ text: String) -> String { Story.filled(text, names) }
}
