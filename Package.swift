// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Palette",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "Fuzzy", targets: ["Fuzzy"]),
        .library(name: "Palette", targets: ["Palette"]),
    ],
    targets: [
        .target(name: "Fuzzy"),
        .target(name: "Palette", dependencies: ["Fuzzy"]),
        .executableTarget(name: "PaletteDemo", dependencies: ["Palette"]),
        .testTarget(name: "FuzzyTests", dependencies: ["Fuzzy"]),
    ]
)
