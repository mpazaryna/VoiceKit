// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VoiceKit",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "VoiceKit",
            targets: ["VoiceKit"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/WhisperKit", from: "0.15.0")
    ],
    targets: [
        .target(
            name: "VoiceKit",
            dependencies: ["WhisperKit"]
        ),
        .testTarget(
            name: "VoiceKitTests",
            dependencies: ["VoiceKit"]
        ),
    ]
)
