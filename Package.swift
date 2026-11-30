// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WindowsLikeWindows",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "WindowGeometry"),
        .executableTarget(name: "WindowsLikeWindows", dependencies: ["WindowGeometry"]),
        .testTarget(name: "WindowGeometryTests", dependencies: ["WindowGeometry"]),
    ]
)
