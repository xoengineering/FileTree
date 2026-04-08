import Foundation

enum FileTreeDefaults {
  static let ignorePatterns: Set<String> = [
    ".build",
    ".DS_Store",
    ".git",
    ".swiftpm",
    "build",
  ]

  static func isIgnored(name: String) -> Bool {
    ignorePatterns.contains(name)
  }

  static func isDiminished(name: String, patterns: Set<String>) -> Bool {
    patterns.contains(name)
  }
}
