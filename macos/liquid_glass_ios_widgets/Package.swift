// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "liquid_glass_ios_widgets",
    platforms: [
        .macOS("12.0")
    ],
    products: [
        .library(name: "liquid-glass-ios-widgets", targets: ["liquid_glass_ios_widgets"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "liquid_glass_ios_widgets",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
