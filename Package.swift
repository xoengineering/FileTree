// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "FileTree",
    platforms: [
        .macOS(.v26),
    ],
    products: [
        .library(
            name: "FileTree",
            targets: ["FileTree"]
        ),
    ],
    targets: [
        .target(
            name: "FileTree"
        ),
        .testTarget(
            name: "FileTreeTests",
            dependencies: ["FileTree"]
        ),
    ]
)
