import HearthFigure

/// A point on each side of the body: given for our right, mirrored for our left.
struct Both: Numbers {
    var left = Point3(), right = Point3()
    init() {}
    init(_ x: Float, _ y: Float, _ z: Float) { (left, right) = (Point3(-x, y, z), Point3(x, y, z)) }
    subscript(i: Int) -> Point3 {
        get { i == 0 ? left : right }
        set { if i == 0 { left = newValue } else { right = newValue } }
    }
}

/// A number for each side.
struct Each: Numbers {
    var left: Float = 0, right: Float = 0
    init() {}
    init(_ both: Float) { (left, right) = (both, both) }
    subscript(i: Int) -> Float {
        get { i == 0 ? left : right }
        set { if i == 0 { left = newValue } else { right = newValue } }
    }
}

/// Everything that can move in a baby. x is our right, y is up from the floor and z is where it's heading.
/// The numbers as they stand here are a baby that sits and looks at us.
struct BabyPose: Numbers {
    var neck = Bead(34.5, -1.5, 14.5, 11.5), chest = Bead(27, -1, 18, 14), belly = Bead(17, 0, 20.5, 17.5), rump = Bead(8, -2, 20, 17)
    /// How round the bottom is.
    var round: Float = 0.43
    /// Where the tummy points, and how far shoulders and hips are turned against it, in degrees.
    var tummy = Point3(0, 0, 1), twist: Float = 0, waggle: Float = 0
    /// Where the head sits on the neck, and how it's held.
    var head = Point3(0, 47, 0), turn: Float = 0, nod: Float = -11, tilt: Float = 0
    var look = Point3()
    var hands = Both(27, 39, 8), knees = Both(19, 9, 10), feet = Both(26, 6, 16)
    /// Where the toes point.
    var toes = Both(0.25, 1, 0.1)
    /// How far the fingers are spread, and how near a thumb is to the mouth.
    var open = Each(), suck = Each()
    /// The whole baby on its round bottom, in degrees: to our right, and forward. `pivot` is how high the middle of the turn is.
    var roll: Float = 0, tip: Float = 0, pivot: Float = 11
    /// Off the floor in a hop, but the feet only come along if they're lifted.
    var hop: Float = 0
    /// 1 lies with the head to our left.
    var lie: Float = 0
    var yawn: Float = 0, squash: Float = 0

    var beads: [WritableKeyPath<BabyPose, Bead>] { [\.neck, \.chest, \.belly, \.rump] }
}

extension BabyPose {
    static let sit = BabyPose()

    // MARK: On all fours

    /// The bottom is the highest part of it.
    static let crawl = sit.with {
        $0.neck = Bead(27.5, 17, 11.5, 11); $0.chest = Bead(25.5, 10, 15.5, 13); $0.belly = Bead(24, -2.5, 18, 15); $0.rump = Bead(26.5, -15, 20, 17)
        $0.round = 0.62; $0.tummy = Point3(0, -1, 0); $0.pivot = 16
        $0.head = Point3(0, 33, 25); $0.nod = -13
        $0.hands = Both(12, 4.6, 19); $0.knees = Both(14, 6, -11); $0.feet = Both(14.5, 5, -26); $0.toes = Both(0, -0.15, -1)
    }
    /// Hands on the floor, the bottom still on it as well.
    static let lean = sit.with {
        $0.neck = Bead(28.5, 12, 12.5, 11); $0.chest = Bead(24, 7, 16.5, 13.5); $0.belly = Bead(16.5, 1, 19.5, 17); $0.rump = Bead(9.5, -4, 20, 17)
        $0.round = 0.5; $0.tummy = Point3(0, -0.45, 0.9)
        $0.head = Point3(0, 37, 20); $0.nod = -4
        $0.hands = Both(13, 4.6, 19); $0.knees = Both(22, 8, 8); $0.feet = Both(24, 6, 6); $0.toes = Both(0.7, 0.7, 0.1)
    }
    /// Half way between, with the knees wide apart.
    static let frog = sit.with {
        $0.neck = Bead(27, 14.5, 12, 11); $0.chest = Bead(24, 8, 16, 13); $0.belly = Bead(20, -2, 19, 16); $0.rump = Bead(17, -10, 20, 17)
        $0.round = 0.56; $0.tummy = Point3(0, -0.8, 0.6); $0.pivot = 13
        $0.head = Point3(0, 34, 23); $0.nod = -9
        $0.hands = Both(12.5, 4.6, 19); $0.knees = Both(20, 6.5, -1); $0.feet = Both(19, 5.5, -14); $0.toes = Both(0.5, 0.1, -0.9)
    }
    /// Pushing back from the hands onto the bottom.
    static let plump = sit.with {
        $0.neck = Bead(32, 4, 13.5, 11); $0.chest = Bead(25, 3, 17.5, 13.5); $0.belly = Bead(16, 0, 20.5, 17); $0.rump = Bead(8, -4, 20.5, 17.5)
        $0.tummy = Point3(0, -0.15, 1)
        $0.head = Point3(0, 43.5, 9); $0.nod = -4
        $0.hands = Both(21, 17, 18); $0.knees = Both(23, 9, 5); $0.feet = Both(26, 8, 5); $0.toes = Both(0.6, 0.8, -0.1)
    }

    // MARK: On its feet

    static let stand = sit.with {
        $0.neck = Bead(46, -1, 13.5, 11); $0.chest = Bead(38.5, -1, 16.8, 13.5); $0.belly = Bead(28.5, -0.5, 18.8, 16.5); $0.rump = Bead(19.5, -3, 18.8, 17)
        $0.round = 0.5; $0.pivot = 0
        $0.head = Point3(0, 58.5, 0)
        $0.hands = Both(29, 47, 8); $0.knees = Both(13, 11, 3); $0.feet = Both(11.5, 4.4, -1.5); $0.toes = Both(0.35, 0, 1)
    }
    /// Hands and feet on the floor and the bottom in the air.
    static let bear = sit.with {
        $0.neck = Bead(21, 15, 11.5, 11); $0.chest = Bead(24, 9, 15, 13); $0.belly = Bead(28.5, 0, 17.5, 15); $0.rump = Bead(32, -9, 19, 17)
        $0.round = 0.6; $0.tummy = Point3(0, -0.9, -0.4); $0.pivot = 10
        $0.head = Point3(0, 25, 24); $0.nod = 3
        $0.hands = Both(12, 4.6, 19); $0.knees = Both(14, 15, 1); $0.feet = Both(12, 4.6, -5); $0.toes = Both(0.35, 0, 1)
    }
    static let squat = sit.with {
        $0.neck = Bead(37.5, 6, 13, 11); $0.chest = Bead(31, 3, 16.8, 13.5); $0.belly = Bead(22.5, -2.5, 19, 16.5); $0.rump = Bead(15, -7, 19.5, 17)
        $0.round = 0.5; $0.tummy = Point3(0, -0.3, 0.95); $0.pivot = 4
        $0.head = Point3(0, 49, 11); $0.nod = -5
        $0.hands = Both(22, 26, 20); $0.knees = Both(17, 12, 6); $0.feet = Both(12, 4.4, -2); $0.toes = Both(0.35, 0, 1)
    }
    /// The knees give in.
    static let drop = sit.with {
        $0.neck = Bead(35, 1, 14, 11.5); $0.chest = Bead(27.5, 0, 17.5, 14); $0.belly = Bead(17.5, -2, 20.5, 17.5); $0.rump = Bead(8, -7, 20.5, 17.5)
        $0.head = Point3(0, 47, 4); $0.nod = -8
        $0.hands = Both(30, 44, 12); $0.knees = Both(17, 15, 7); $0.feet = Both(19, 11, 13); $0.toes = Both(0.3, 1, 0.5)
    }

    // MARK: Into a cot

    /// Holding on to something in front of it, up on its toes.
    static let reach = stand.with {
        $0.nod = -20; $0.hands = Both(15, 60, 18)
    }
    /// The tummy on the edge and the feet in the air.
    static let hang = stand.with {
        $0.neck = Bead(47, 3, 13, 11); $0.chest = Bead(39, 3, 16.5, 13); $0.belly = Bead(28.5, 1, 18.5, 16); $0.rump = Bead(19, -1, 19.5, 17)
        $0.pivot = 20
        $0.head = Point3(0, 59, 5); $0.nod = -6
        $0.hands = Both(14, 66, 17); $0.knees = Both(12, 11, 3); $0.feet = Both(12, 4, -6); $0.toes = Both(0.2, -0.9, -0.3)
    }

    // MARK: Lying down

    /// Pulling its ear, as they do when it has been a long day.
    static let tired = sit.with {
        $0.head = Point3(0, 47, -1); $0.nod = -17; $0.tilt = 9; $0.tip = -2
        $0.hands.left = Point3(-19, 20.5, 18); $0.hands.right = Point3(32, 53, 5)
        $0.yawn = 1
    }
    static let stretch = sit.with {
        $0.chest.y += 1; $0.neck.y += 1.5
        $0.head = Point3(0, 49, -2); $0.nod = -20; $0.tilt = -5; $0.tip = -4
        $0.hands = Both(34, 55, 0); $0.open = Each(0.8)
        $0.yawn = 0.8
    }

    /// Over to our left, onto one hand, because the head is the heaviest part of it.
    static let topple = sit.with {
        $0.neck = Bead(28, -0.5, 13.5, 11, x: -13); $0.chest = Bead(22.5, 0, 17, 13.5, x: -7); $0.belly = Bead(15.5, 0, 19.5, 16, x: 2); $0.rump = Bead(9.5, -1, 19, 16, x: 10)
        $0.round = 0.5; $0.tummy = Point3(0, 0.2, 1)
        $0.head = Point3(-19, 37, 2); $0.tilt = -30; $0.nod = -6
        $0.hands.left = Point3(-29, 5, 9); $0.hands.right = Point3(8, 26, 18)
        $0.knees = Both(19, 11, 10); $0.feet = Both(23, 9, 14)
        $0.knees.left = Point3(5, 9, 14); $0.feet.left = Point3(17, 6, 17); $0.knees.right.x = 27; $0.feet.right.x = 34
        $0.lie = 0.4
    }
    /// On its back and a little towards us, with the thumb where it belongs. One foot is always too warm.
    static let lie = sit.with {
        $0.neck = Bead(14, 0.5, 12, 10, x: -11); $0.chest = Bead(14.5, 0, 15, 12, x: -4); $0.belly = Bead(13.5, 0, 16, 13.5, x: 7); $0.rump = Bead(12, 0, 15, 13, x: 18)
        $0.round = 0.55; $0.tummy = Point3(0, 0.75, 0.65)
        $0.head = Point3(-20, 15.5, 4); $0.tilt = -42; $0.nod = -13; $0.turn = 4
        $0.hands.left = Point3(-12, 11, 24); $0.hands.right = Point3(6, 30, 15)
        $0.knees.left = Point3(24, 12, 12); $0.knees.right = Point3(27, 13, 4); $0.feet.left = Point3(32, 7, 11); $0.feet.right = Point3(45, 7.5, 8)
        $0.toes.left = Point3(0.5, 0.9, 0.2); $0.toes.right = Point3(0.35, 0.9, 0.2)
        $0.suck.left = 1
        $0.lie = 1
    }
}
