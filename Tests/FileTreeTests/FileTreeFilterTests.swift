import Foundation
import Testing

@testable import FileTree

@Suite
struct FileTreeFilterTests {
  // MARK: - Fuzzy matching

  @Test func fuzzyMatchesSubsequence() {
    #expect(FilterMatch.matches("FileTreeNode", query: "ftn", heuristic: .fuzzy))
  }

  @Test func fuzzyMatchesExact() {
    #expect(FilterMatch.matches("README.md", query: "readme", heuristic: .fuzzy))
  }

  @Test func fuzzyRejectsNonSubsequence() {
    #expect(!FilterMatch.matches("abc", query: "abd", heuristic: .fuzzy))
  }

  @Test func fuzzyEmptyQueryMatchesEverything() {
    #expect(FilterMatch.matches("anything", query: "", heuristic: .fuzzy))
  }

  @Test func fuzzyIsCaseInsensitive() {
    #expect(FilterMatch.matches("FileTree", query: "filetree", heuristic: .fuzzy))
  }

  // MARK: - Lexical matching

  @Test func lexicalMatchesContains() {
    #expect(FilterMatch.matches("FileTreeNode", query: "tree", heuristic: .lexical))
  }

  @Test func lexicalRejectsNonContiguous() {
    #expect(!FilterMatch.matches("FileTreeNode", query: "ftn", heuristic: .lexical))
  }

  @Test func lexicalIsCaseInsensitive() {
    #expect(FilterMatch.matches("README.md", query: "readme", heuristic: .lexical))
  }

  @Test func lexicalEmptyQueryMatchesEverything() {
    #expect(FilterMatch.matches("anything", query: "", heuristic: .lexical))
  }

  // MARK: - Store filtering integration

  private static let fixtureRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures/SampleProject")

  @Test @MainActor func filtersTreeByQuery() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadTree(from: store.rootNode, depth: 3)

    store.filterQuery = "helper"
    let results = store.filteredNodes.map(\.name)
    #expect(results.contains("helpers.swift"))
  }

  @Test @MainActor func emptyQueryReturnsNoResults() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadTree(from: store.rootNode, depth: 2)

    store.filterQuery = ""
    #expect(store.filteredNodes.isEmpty)
  }

  @Test @MainActor func snapshotsAndRestoresExpansionState() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadTree(from: store.rootNode, depth: 2)

    let src = store.rootNode.children?.first { $0.name == "src" }!
    src?.isExpanded = true

    store.enterFilterMode()
    // Expansion snapshot should be captured
    src?.isExpanded = false

    store.exitFilterMode()
    // Should restore src to expanded
    #expect(src?.isExpanded == true)

    store.stopAllWatchers()
  }
}
