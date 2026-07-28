// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "PantrioCore",
    platforms: [.macOS(.v15), .iOS(.v18)],
    products: [
        .library(name: "PantrioCore", targets: ["PantrioCore"])
    ],
    targets: [
        .target(
            name: "PantrioCore",
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .testTarget(
            name: "PantrioCoreTests",
            dependencies: ["PantrioCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .enableUpcomingFeature("ExistentialAny")
            ]
        )
    ]
)

