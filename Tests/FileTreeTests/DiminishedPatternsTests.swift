import Foundation
import Testing

@testable import FileTree

@Suite
@MainActor
struct DiminishedPatternsTests {
  @Test func configurationHasEmptyDiminishedPatternsByDefault() {
    let configuration = FileTreeConfiguration()
    #expect(configuration.diminishedPatterns.isEmpty)
  }

  @Test func diminishedPatternsAreIndependentFromIgnorePatterns() {
    var configuration = FileTreeConfiguration()
    configuration.diminishedPatterns = [".keep"]
    configuration.ignorePatterns = [".git"]
    #expect(configuration.diminishedPatterns.contains(".keep"))
    #expect(!configuration.ignorePatterns.contains(".keep"))
  }

  @Test func isDiminishedMatchesPatterns() {
    let patterns: Set<String> = [".keep", ".gitkeep"]
    #expect(FileTreeDefaults.isDiminished(name: ".keep", patterns: patterns))
    #expect(FileTreeDefaults.isDiminished(name: ".gitkeep", patterns: patterns))
    #expect(!FileTreeDefaults.isDiminished(name: "README.md", patterns: patterns))
  }
}
