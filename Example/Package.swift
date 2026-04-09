// swift-tools-version: 6.3

import PackageDescription

let package = Package(
  name: "FileTreeDemo",
  platforms: [
    .macOS(.v26)
  ],
  dependencies: [
    .package(path: ".."),
  ],
  targets: [
    .executableTarget(
      name: "FileTreeDemo",
      dependencies: [
        .product(name: "FileTree", package: "FileTree"),
      ]
    ),
  ]
)
