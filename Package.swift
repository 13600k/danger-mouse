// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DangerMouse",
    platforms: [.macOS(.v14)],
    targets: [
        // The app.
        .target(name: "DangerMouseCore"),
        .executableTarget(name: "DangerMouse", dependencies: ["DangerMouseCore"]),
        // Test window for comparing mouse smoothness. Never part of the app.
        .target(name: "MotionStats"),
        .executableTarget(name: "motion-probe", dependencies: ["MotionStats"]),
        .testTarget(name: "DangerMouseCoreTests", dependencies: ["DangerMouseCore"]),
        .testTarget(name: "MotionStatsTests", dependencies: ["MotionStats"]),
    ]
)
