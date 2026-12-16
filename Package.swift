// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BuddiesAnimations",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "BuddiesAnimations", targets: ["BuddiesAnimations"])],
    targets: [
        .target(name: "BuddiesAnimations"),
        .testTarget(name: "BuddiesAnimationsTests", dependencies: ["BuddiesAnimations"])
    ]
)
