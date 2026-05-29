// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "Meeter",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Meeter", targets: ["Meeter"]),
        .executable(name: "MeeterCoreTests", targets: ["MeeterCoreTests"]),
        .library(name: "MeeterCore", targets: ["MeeterCore"])
    ],
    targets: [
        .target(
            name: "MeeterCore",
            path: "Sources/MeeterCore"
        ),
        .executableTarget(
            name: "Meeter",
            dependencies: ["MeeterCore"],
            path: "Sources/Meeter"
        ),
        .executableTarget(
            name: "MeeterCoreTests",
            dependencies: ["MeeterCore"],
            path: "Tests/MeeterCoreTests"
        )
    ]
)
