// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PopMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "PopMac", targets: ["PopMac"])
    ],
    targets: [
        .executableTarget(
            name: "PopMac",
            path: "Sources/PopMac",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("IOKit"),
                .linkedFramework("Security"),
                .linkedFramework("CryptoKit"),
                .linkedFramework("Vision"),
                .linkedFramework("ImageIO"),
                .linkedFramework("CoreImage")
            ]
        ),
        .testTarget(
            name: "PopMacTests",
            dependencies: ["PopMac"],
            path: "Tests/PopMacTests"
        )
    ]
)
