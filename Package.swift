// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Aura",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AuraCore"),
        .executableTarget(name: "Aura", dependencies: ["AuraCore"]),
        .testTarget(name: "AuraCoreTests", dependencies: ["AuraCore"]),
    ]
)
