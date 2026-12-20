import HearthCore
import SonechkoArt
import SonechkoContent

/// The people she made, and the cat. Everything here can be changed at any time.
struct Family: Codable, Equatable {
    struct Member: Codable, Equatable {
        var name: String
        var look: PersonLook
    }
    struct Cat: Codable, Equatable {
        var name: String
        var look: CatLook
    }

    var a = Member(name: "Robin", look: PersonLook(skin: 1, hair: 1, hairColor: 2, outfit: 1, color: 1))
    var b = Member(name: "Alex", look: PersonLook(skin: 2, hair: 0, hairColor: 0, outfit: 0, color: 2))
    var child = Member(name: "Pip", look: PersonLook(build: .baby, skin: 2, hair: 5, hairColor: 2, outfit: 1, color: 0))
    var gran = Member(name: "Nana", look: PersonLook(build: .elder, skin: 1, hair: 3, hairColor: 5, outfit: 3, color: 4, glasses: true))
    var cat = Cat(name: "Biscuit", look: CatLook())

    subscript(who: PersonID) -> Member {
        get {
            switch who {
            case .b: b
            case .child: child
            case .gran: gran
            default: a
            }
        }
        set {
            switch who {
            case .b: b = newValue
            case .child: child = newValue
            case .gran: gran = newValue
            default: a = newValue
            }
        }
    }

    func name(_ who: PersonID) -> String { who == .cat ? cat.name : self[who].name }

    var names: [PersonID: String] { [.a: a.name, .b: b.name, .cat: cat.name, .child: child.name, .gran: gran.name] }

    func fill(_ text: String) -> String { Story.filled(text, names) }
}
