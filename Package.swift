// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Baton",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "BatonCore"),
        .executableTarget(name: "Baton", dependencies: ["BatonCore"]),
        .testTarget(
            name: "BatonCoreTests",
            dependencies: ["BatonCore"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
