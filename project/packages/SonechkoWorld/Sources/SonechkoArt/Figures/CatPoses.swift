import HearthFigure

/// One bead of the cat's spine: where it is, half its width and half its depth.
struct Bead: Numbers {
    var x: Float = 0, y: Float = 0, z: Float = 0, wide: Float = 0, deep: Float = 0
    init() {}
    init(_ y: Float, _ z: Float, _ wide: Float, _ deep: Float, x: Float = 0) { (self.x, self.y, self.z, self.wide, self.deep) = (x, y, z, wide, deep) }
}

struct Ear: Numbers { var fold: Float = 0, turn: Float = 0 }

/// Everything that can move in a cat. x is its left side, y is up from the floor and z is where it's heading.
/// The numbers as they stand here are a cat that sits and looks at us.
struct CatPose: Numbers {
    var rump = Bead(9.5, -10, 24, 18.5), loin = Bead(20, -8, 26, 18.5), back = Bead(33, -4, 21.5, 15.5), chest = Bead(44, 0, 15.5, 12.5), neck = Bead(52, 3, 9, 9)
    /// How round the hind end is.
    var round: Float = 0.42
    var head = Point3(0, 67, 7), turn: Float = 0, nod: Float = -11, tilt: Float = 0
    /// Where the eyes go before the head follows.
    var look = Point3()
    var lids: Float = 1, yawn: Float = 0
    var earLeft = Ear(), earRight = Ear()
    var frontLeft = Point3(10, 4.2, 9), frontRight = Point3(-10, 4.2, 9), backLeft = Point3(11, 3.8, -2), backRight = Point3(-11, 3.8, -2)
    var tail0 = Point3(16, 7, -14), tail1 = Point3(35.5, 7.5, -14), tail2 = Point3(39.5, 25, -12), tail3 = Point3(32.5, 39.5, -11)
    /// The whole cat: nose up, and flatter or taller.
    var pitch: Float = 0, squash: Float = 0

    var paws: [Point3] {
        get { [frontLeft, frontRight, backLeft, backRight] }
        set { (frontLeft, frontRight, backLeft, backRight) = (newValue[0], newValue[1], newValue[2], newValue[3]) }
    }
    var tail: [Point3] {
        get { [tail0, tail1, tail2, tail3] }
        set { (tail0, tail1, tail2, tail3) = (newValue[0], newValue[1], newValue[2], newValue[3]) }
    }
    var beads: [WritableKeyPath<CatPose, Bead>] { [\.rump, \.loin, \.back, \.chest, \.neck] }
}

extension CatPose {
    static let sit = CatPose()

    static let stand = sit.with {
        $0.rump = Bead(32.5, -21, 14.5, 16.5); $0.loin = Bead(31.5, -9, 16, 17); $0.back = Bead(30.5, 4, 16.5, 17); $0.chest = Bead(33.5, 16, 15, 17); $0.neck = Bead(40, 25, 11, 11.5)
        $0.round = 0.85
        $0.head = Point3(0, 51, 33); $0.nod = -7
        $0.paws = [Point3(8, 3.8, 18), Point3(-8, 3.8, 18), Point3(8, 3.8, -19), Point3(-8, 3.8, -19)]
        $0.tail = [Point3(0, 38, -30), Point3(0, 45, -45), Point3(0, 61, -46), Point3(0, 74, -38)]
    }

    static let crouch = stand.with {
        $0.rump = Bead(20, -19, 17, 16.5); $0.loin = Bead(19.5, -9, 18, 17); $0.back = Bead(19.5, 2, 17, 17); $0.chest = Bead(20, 13, 15, 16); $0.neck = Bead(26, 22, 11, 11)
        $0.head = Point3(0, 35, 30); $0.nod = -12
        $0.paws = [Point3(9, 3.8, 19), Point3(-9, 3.8, 19), Point3(12, 3.8, -8), Point3(-12, 3.8, -8)]
        $0.tail = [Point3(0, 20, -32), Point3(3, 14, -48), Point3(8, 14, -62), Point3(14, 20, -72)]
    }

    /// Lying on the belly with the paws in front.
    static let sphinx = crouch.with {
        $0.rump = Bead(19.5, -19, 19.5, 18.5); $0.loin = Bead(20.5, -8, 20.5, 20); $0.back = Bead(20.5, 4, 19, 19.5); $0.chest = Bead(22, 15, 16, 17); $0.neck = Bead(29, 22, 11.5, 11.5)
        $0.head = Point3(0, 41, 27); $0.nod = -10
        $0.paws = [Point3(7.5, 3.8, 33), Point3(-7.5, 3.8, 33), Point3(15, 3.8, -6), Point3(-15, 3.8, -6)]
        $0.tail = [Point3(6, 9, -33), Point3(20, 6, -38), Point3(34, 6, -28), Point3(40, 7, -13)]
    }

    /// A loaf of bread: a rounded box with every paw tucked in, and the tail laid along its side.
    static let loaf = sphinx.with {
        $0.rump = Bead(19.5, -21, 23.5, 20.5); $0.loin = Bead(20, -9, 24.5, 20.5); $0.back = Bead(20.5, 4, 24, 21); $0.chest = Bead(20, 14, 23, 20.5); $0.neck = Bead(26, 20, 14, 13.5)
        $0.round = 0.55
        $0.head = Point3(0, 43, 21); $0.nod = -8
        $0.paws = [Point3(7, 3.4, 12), Point3(-7, 3.4, 12), Point3(9, 3.4, -10), Point3(-9, 3.4, -10)]
        $0.tail = [Point3(9, 7, -33), Point3(19, 4.8, -28), Point3(23, 4.5, -14), Point3(22, 4.5, 1)]
    }

    /// Asleep, rolled up to the left, with the tail round the nose.
    static let curl = loaf.with {
        $0.rump = Bead(15, -22, 15.5, 15, x: 13); $0.loin = Bead(17.5, -18, 18, 17.5, x: -4); $0.back = Bead(19, -2, 19, 19, x: -11); $0.chest = Bead(17.5, 15, 17, 17, x: -5); $0.neck = Bead(17, 23, 12, 12, x: 6)
        $0.round = 0.85
        $0.head = Point3(15, 18.5, 21); $0.turn = 72; $0.nod = 4; $0.tilt = -6; $0.lids = 0
        $0.paws = [Point3(20, 3.8, 12), Point3(16, 3.8, 18), Point3(24, 3.8, -10), Point3(20, 3.8, -18)]
        $0.tail = [Point3(20, 8, -32), Point3(33, 5.5, -20), Point3(35, 5, 0), Point3(33, 5, 14)]
        $0.earLeft = Ear(fold: 0.15, turn: 0); $0.earRight = Ear(fold: 0.15, turn: 0)
    }

    /// The long stretch forward, with the rump up.
    static let bow = stand.with {
        $0.rump = Bead(37, -20, 14.5, 16); $0.loin = Bead(34, -9, 15.5, 16); $0.back = Bead(26.5, 4, 16, 15.5); $0.chest = Bead(18.5, 17, 15, 14); $0.neck = Bead(18, 27, 11, 11)
        $0.head = Point3(0, 25, 37); $0.nod = -14; $0.lids = 0
        $0.paws = [Point3(9, 3.8, 49), Point3(-9, 3.8, 49), Point3(8.5, 3.8, -18), Point3(-8.5, 3.8, -18)]
        $0.tail = [Point3(0, 45, -29), Point3(0, 57, -40), Point3(0, 73, -38), Point3(0, 84, -28)]
        $0.earLeft = Ear(fold: 0.5, turn: 0); $0.earRight = Ear(fold: 0.5, turn: 0)
    }

    /// And then the other way, one hind leg after the other.
    static let lunge = stand.with {
        $0.rump = Bead(26, -17, 14.5, 15.5); $0.loin = Bead(28, -6, 15.5, 16.5); $0.back = Bead(31, 7, 16, 16.5); $0.chest = Bead(36, 19, 14.5, 16); $0.neck = Bead(45, 27, 10.5, 11)
        $0.head = Point3(0, 58, 34); $0.nod = -22; $0.lids = 0
        $0.paws = [Point3(8, 3.8, 19), Point3(-8, 3.8, 19), Point3(8.5, 3.8, -38), Point3(-8, 3.8, -14)]
    }

    /// In the air.
    static let leap = stand.with {
        $0.rump = Bead(30, -24, 13.5, 15); $0.loin = Bead(33, -10, 14.5, 15.5); $0.back = Bead(34, 6, 15, 15.5); $0.chest = Bead(34, 20, 14, 15); $0.neck = Bead(39, 30, 10.5, 11)
        $0.head = Point3(0, 47, 39); $0.nod = -4
        $0.paws = [Point3(7, 19, 44), Point3(-7, 16, 42), Point3(7, 13, -44), Point3(-7, 16, -46)]
        $0.tail = [Point3(0, 34, -36), Point3(0, 36, -52), Point3(0, 42, -66), Point3(0, 52, -76)]
        $0.earLeft = Ear(fold: 0.35, turn: 0); $0.earRight = Ear(fold: 0.35, turn: 0)
    }

    /// The same the other way round.
    var mirrored: CatPose {
        with {
            for b in $0.beads { $0[keyPath: b].x *= -1 }
            for i in 0..<4 { $0.tail[i].x *= -1 }
            $0.head.x *= -1; $0.turn *= -1; $0.tilt *= -1
            ($0.earLeft, $0.earRight) = ($0.earRight, $0.earLeft)
            let p = $0.paws
            $0.paws = [p[1], p[0], p[3], p[2]].map { Point3(-$0.x, $0.y, $0.z) }
        }
    }

    /// The front of one pose with the hind part of another, because a cat never moves all of itself at once.
    static func joined(front a: CatPose, hind b: CatPose) -> CatPose {
        a.with {
            $0.rump = b.rump; $0.loin = b.loin; $0.back = mix(a.back, b.back, 0.5); $0.round = b.round
            $0.backLeft = b.backLeft; $0.backRight = b.backRight
            $0.tail = b.tail
        }
    }
}
