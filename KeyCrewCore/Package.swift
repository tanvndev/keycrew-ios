// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KeyCrewCore",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "KeyCrewCore",
            targets: ["KeyCrewCore"]
        )
    ],
    targets: [
        .target(
            name: "KeyCrewCore",
            dependencies: [],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "KeyCrewCoreTests",
            dependencies: ["KeyCrewCore"]
        )
    ]
)
