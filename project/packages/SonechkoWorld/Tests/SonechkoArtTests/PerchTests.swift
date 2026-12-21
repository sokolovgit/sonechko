import SonechkoArt
import Testing

/// Things at home remember their place by its name. New places may come, but a name never moves to another place or another kind of place.
@Test func placesAtHomeKeepTheirNames() {
    let names: [(String, Perch.Kind, Int)] = [
        ("shelf.0", .top, 0), ("shelf.1", .top, 0), ("shelf.2", .top, 0), ("stove.0", .top, 0), ("table.0", .top, 0), ("room0.0", .top, 0),
        ("room0.1", .top, 0), ("room0.2", .floor, 0), ("room0.3", .floor, 0), ("room0.4", .hang, 0), ("room0.5", .hang, 0), ("sink.0", .top, 1),
        ("cooker.0", .top, 1), ("dresser.0", .top, 1), ("dresser.1", .top, 1), ("dresser.2", .top, 1), ("dresser.3", .top, 1), ("larder.0", .top, 1),
        ("ktable.0", .top, 1), ("ktable.1", .top, 1), ("teacorner.0", .top, 1), ("room1.0", .hang, 1), ("room1.1", .hang, 1), ("room2.0", .top, 2),
        ("room2.1", .top, 2), ("changing.0", .top, 2), ("changing.1", .top, 2), ("changing.2", .top, 2), ("toyshelf.0", .top, 2),
        ("toyshelf.1", .top, 2), ("toyshelf.2", .top, 2), ("toyshelf.3", .top, 2), ("toyshelf.4", .top, 2), ("room2.2", .floor, 2),
        ("room2.3", .hang, 2), ("hearth.0", .top, 3), ("hearth.1", .top, 3), ("hearth.2", .top, 3), ("bookcase.0", .top, 3), ("bookcase.1", .top, 3),
        ("desk.0", .top, 3), ("room3.0", .floor, 3), ("room3.1", .hang, 3), ("room4.0", .floor, 4), ("room4.1", .floor, 4), ("room4.2", .floor, 4),
        ("room4.3", .floor, 4), ("room4.4", .floor, 4), ("room4.5", .hang, 4)
    ]
    for (id, kind, room) in names {
        let perch = Perch.all.first { $0.id == id }
        #expect(perch?.kind == kind && perch?.room == room, "\(id) is now \(perch.map { "\($0.kind) in room \($0.room)" } ?? "gone")")
    }
    #expect(Set(Perch.all.map(\.id)).count == Perch.all.count)
}
