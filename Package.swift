// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OrcaAlerts",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BubbleModel"),
        .executableTarget(
            name: "OrcaAlerts",
            dependencies: ["BubbleModel"],
            resources: [.process("Glass.metal")]
        ),
        .testTarget(
            name: "BubbleModelTests",
            dependencies: ["BubbleModel"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
