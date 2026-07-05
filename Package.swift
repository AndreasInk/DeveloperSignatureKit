// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "DeveloperSignatureKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .tvOS(.v17),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "DeveloperSignatureKit",
            targets: ["DeveloperSignatureKit"]
        )
    ],
    targets: [
        .target(
            name: "DeveloperSignatureKit",
            resources: [
                .process("Resources/Media.xcassets")
            ]
        ),
        .testTarget(
            name: "DeveloperSignatureKitTests",
            dependencies: ["DeveloperSignatureKit"]
        )
    ]
)
