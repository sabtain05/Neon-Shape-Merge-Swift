// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NeonShapeMerge",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "NeonShapeMerge",
            targets: ["NeonShapeMerge"]
        )
    ],
    targets: [
        .target(
            name: "NeonShapeMerge",
            path: "Sources/NeonShapeMerge"
        ),
        .executableTarget(
            name: "NeonShapeMergeApp",
            dependencies: ["NeonShapeMerge"],
            path: "Sources/NeonShapeMergeApp"
        ),
        .testTarget(
            name: "NeonShapeMergeTests",
            dependencies: ["NeonShapeMerge"],
            path: "Tests/NeonShapeMergeTests"
        )
    ]
)

// Pure Swift iOS package
