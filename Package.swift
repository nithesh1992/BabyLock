// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BabyLock",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "BabyLock", targets: ["BabyLock"]),
        .executable(name: "RenderIcon", targets: ["RenderIcon"]),
        .library(name: "BabyLockCore", targets: ["BabyLockCore"]),
        .library(name: "BabyLockArt", targets: ["BabyLockArt"])
    ],
    targets: [
        .target(
            name: "BabyLockArt",
            path: "Sources/BabyLockArt"
        ),
        .target(
            name: "BabyLockCore",
            path: "Sources/BabyLockCore"
        ),
        .executableTarget(
            name: "BabyLock",
            dependencies: ["BabyLockCore", "BabyLockArt"],
            path: "Sources/BabyLock",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .executableTarget(
            name: "RenderIcon",
            dependencies: ["BabyLockArt"],
            path: "Tools/render-icon"
        ),
        .testTarget(
            name: "BabyLockCoreTests",
            dependencies: ["BabyLockCore"],
            path: "Tests/BabyLockCoreTests"
        )
    ]
)
