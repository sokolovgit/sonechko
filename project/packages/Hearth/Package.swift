// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Hearth",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "HearthCore", targets: ["HearthCore"]),
        .library(name: "HearthOuting", targets: ["HearthOuting"]),
        .library(name: "HearthInk", targets: ["HearthInk"]),
        .library(name: "HearthSound", targets: ["HearthSound"]),
        .library(name: "HearthDiary", targets: ["HearthDiary"]),
        .library(name: "HearthLab", targets: ["HearthLab"]),
        .library(name: "HearthStage", targets: ["HearthStage"]),
    ],
    targets: [
        .target(name: "HearthCore"),
        .target(name: "HearthOuting", dependencies: ["HearthCore"]),
        .target(name: "HearthInk"),
        .target(name: "HearthSound"),
        .target(name: "HearthDiary", dependencies: ["HearthCore"]),
        .target(name: "HearthLab", dependencies: ["HearthCore", "HearthDiary", "HearthOuting"]),
        .target(name: "HearthStage", dependencies: ["HearthCore", "HearthInk"], swiftSettings: [.defaultIsolation(MainActor.self)]),
        .testTarget(name: "HearthCoreTests", dependencies: ["HearthCore"]),
        .testTarget(name: "HearthDiaryTests", dependencies: ["HearthCore", "HearthDiary"]),
        .testTarget(name: "HearthOutingTests", dependencies: ["HearthCore", "HearthOuting"]),
    ]
)
