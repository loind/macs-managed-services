// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ServiceManager",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "ServiceManager",
            targets: ["ServiceManager"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/jpsim/Yams.git", from: "5.0.0")
    ],
    targets: [
        .target(
            name: "ServiceManagerCore",
            dependencies: ["Yams"],
            path: "Sources/ServiceManagerCore"
        ),
        .executableTarget(
            name: "ServiceManager",
            dependencies: ["ServiceManagerCore"],
            path: "Sources/ServiceManager",
            exclude: ["ServiceManager.entitlements"],
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "ServiceManagerTests",
            dependencies: ["ServiceManagerCore"],
            path: "Tests/ServiceManagerTests"
        )
    ]
)
