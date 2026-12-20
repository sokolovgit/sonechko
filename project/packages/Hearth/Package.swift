// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Hearth",
    platforms: [.iOS(.v26), .macOS(.v15)],
    products: [
        .library(name: "HearthCore", targets: ["HearthCore"]),
        .library(name: "HearthInk", targets: ["HearthInk"]),
        .library(name: "HearthSound", targets: ["HearthSound"]),
        .library(name: "HearthDiary", targets: ["HearthDiary"]),
        .library(name: "HearthLab", targets: ["HearthLab"]),
        .library(name: "HearthStage", targets: ["HearthStage"]),
        .library(name: "HearthFigure", targets: ["HearthFigure"]),
        .library(name: "HearthPuppet", targets: ["HearthPuppet"]),
    ],
    targets: [
        .target(name: "HearthCore"),
        .target(name: "HearthInk"),
        .target(name: "HearthSound"),
        .target(name: "HearthDiary", dependencies: ["HearthCore"]),
        .target(name: "HearthLab", dependencies: ["HearthCore", "HearthDiary"]),
        .target(name: "HearthStage", dependencies: ["HearthCore", "HearthInk", "HearthSound"], swiftSettings: [.defaultIsolation(MainActor.self)]),
        .target(name: "HearthFigure"),
        .target(name: "HearthPuppet", dependencies: ["HearthFigure", "HearthInk"]),
        .testTarget(name: "HearthCoreTests", dependencies: ["HearthCore"]),
        .testTarget(name: "HearthFigureTests", dependencies: ["HearthFigure"]),
        .testTarget(name: "HearthDiaryTests", dependencies: ["HearthCore", "HearthDiary"]),
    ]
)
