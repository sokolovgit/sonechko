// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Hearth",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "HearthCore", targets: ["HearthCore"]),
        .library(name: "HearthInk", targets: ["HearthInk"]),
        .library(name: "HearthSound", targets: ["HearthSound"]),
        .library(name: "HearthLab", targets: ["HearthLab"]),
        .library(name: "HearthStage", targets: ["HearthStage"]),
    ],
    targets: [
        .target(name: "HearthCore"),
        .target(name: "HearthInk"),
        .target(name: "HearthSound"),
        .target(name: "HearthLab", dependencies: ["HearthCore"]),
        .target(name: "HearthStage", dependencies: ["HearthCore", "HearthInk"], swiftSettings: [.defaultIsolation(MainActor.self)]),
        .testTarget(name: "HearthCoreTests", dependencies: ["HearthCore"]),
    ]
)
