// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CopyDeck",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "CopyDeck", targets: ["CopyDeck"])
    ],
    targets: [
        .executableTarget(
            name: "CopyDeck",
            path: "Sources/CopyDeck",
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "CopyDeckTests",
            dependencies: ["CopyDeck"],
            path: "Tests/CopyDeckTests"
        )
    ]
)
