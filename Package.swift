// swift-tools-version: 6.3

import PackageDescription

let package = Package(
  name: "FileTree",
  platforms: [
    .macOS(.v26)
  ],
  products: [
    .library(
      name: "FileTree",
      targets: ["FileTree"]
    )
  ],
  dependencies: [
    // SwiftGitX: Swift wrapper for libgit2 — reads .git directly, no Process needed.
    // Cross-platform (macOS + iPadOS). Pinned to 0.4.0.
    // https://github.com/ibrahimcetin/SwiftGitX
    .package(url: "https://github.com/ibrahimcetin/SwiftGitX.git", exact: "0.4.0"),
  ],
  targets: [
    .target(
      name: "FileTree",
      dependencies: ["SwiftGitX"]
    ),
    .testTarget(
      name: "FileTreeTests",
      dependencies: ["FileTree"]
    ),
  ]
)
