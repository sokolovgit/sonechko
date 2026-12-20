// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SonechkoWorld",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "SonechkoContent", targets: ["SonechkoContent"]),
        .library(name: "SonechkoArt", targets: ["SonechkoArt"]),
        .library(name: "SonechkoScore", targets: ["SonechkoScore"]),
        .library(name: "SonechkoSave", targets: ["SonechkoSave"]),
    ],
    dependencies: [.package(path: "../Hearth")],
    targets: [
        .target(name: "SonechkoContent", dependencies: [.product(name: "HearthCore", package: "Hearth"), .product(name: "HearthOuting", package: "Hearth")]),
        .target(name: "SonechkoArt", dependencies: [.product(name: "HearthInk", package: "Hearth")]),
        .target(name: "SonechkoScore", dependencies: [.product(name: "HearthSound", package: "Hearth")]),
        .target(name: "SonechkoSave", dependencies: ["SonechkoArt", "SonechkoContent", .product(name: "HearthCore", package: "Hearth"), .product(name: "HearthOuting", package: "Hearth")]),
        .executableTarget(name: "studio", dependencies: [
            "SonechkoContent", "SonechkoArt", "SonechkoScore", "SonechkoSave",
            .product(name: "HearthCore", package: "Hearth"), .product(name: "HearthInk", package: "Hearth"),
            .product(name: "HearthDiary", package: "Hearth"), .product(name: "HearthLab", package: "Hearth"), .product(name: "HearthOuting", package: "Hearth"), .product(name: "HearthSound", package: "Hearth"),
        ]),
        .testTarget(name: "SonechkoContentTests", dependencies: [
            "SonechkoArt", "SonechkoContent",
            .product(name: "HearthCore", package: "Hearth"), .product(name: "HearthDiary", package: "Hearth"), .product(name: "HearthLab", package: "Hearth"), .product(name: "HearthOuting", package: "Hearth"),
        ]),
        .testTarget(name: "SonechkoSaveTests", dependencies: ["SonechkoContent", "SonechkoSave", .product(name: "HearthCore", package: "Hearth"), .product(name: "HearthOuting", package: "Hearth")], resources: [.copy("Saves")]),
    ]
)
