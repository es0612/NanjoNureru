// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PaintCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [.library(name: "PaintCore", targets: ["PaintCore"])],
    targets: [
        .target(name: "PaintCore", swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "PaintCoreTests", dependencies: ["PaintCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
