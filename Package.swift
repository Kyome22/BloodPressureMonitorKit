// swift-tools-version: 6.2

import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
]

let package = Package(
    name: "BloodPressureMonitorKit",
    platforms: [
        .iOS(.v18),
    ],
    products: [
        .library(
            name: "BloodPressureMonitorKit",
            targets: ["BloodPressureMonitorKit"]
        ),
    ],
    targets: [
        .target(
            name: "BloodPressureMonitorKit",
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "BloodPressureMonitorKitTests",
            dependencies: ["BloodPressureMonitorKit"],
            swiftSettings: swiftSettings
        ),
    ]
)
