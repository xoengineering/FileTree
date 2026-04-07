import Foundation
import Testing

@testable import FileTree

@Suite
struct SourceControlTests {
  // MARK: - Status priority

  @Test func conflictIsHighestPriority() {
    #expect(SourceControlStatus.conflict < SourceControlStatus.modified)
    #expect(SourceControlStatus.conflict < SourceControlStatus.untracked)
  }

  @Test func modifiedBeforeUntracked() {
    #expect(SourceControlStatus.modified < SourceControlStatus.untracked)
  }

  // MARK: - Badge letters

  @Test func defaultBadgeLetters() {
    #expect(SourceControlStatus.modified.defaultBadgeLetter == "M")
    #expect(SourceControlStatus.added.defaultBadgeLetter == "A")
    #expect(SourceControlStatus.deleted.defaultBadgeLetter == "D")
    #expect(SourceControlStatus.untracked.defaultBadgeLetter == "?")
    #expect(SourceControlStatus.conflict.defaultBadgeLetter == "C")
    #expect(SourceControlStatus.renamed.defaultBadgeLetter == "R")
  }

  // MARK: - Folder rollup

  @Test @MainActor func folderRollupShowsMostImportantChildStatus() {
    let folder = FileTreeNode(url: URL(filePath: "/tmp/src"), isFolder: true)
    let file1 = FileTreeNode(url: URL(filePath: "/tmp/src/a.swift"))
    let file2 = FileTreeNode(url: URL(filePath: "/tmp/src/b.swift"))
    folder.children = [file1, file2]

    let statuses: [URL: SourceControlStatus] = [
      file1.url: .untracked,
      file2.url: .modified,
    ]

    let result = FolderRollup.rollup(for: folder, statuses: statuses)
    #expect(result == .modified)
  }

  @Test @MainActor func folderRollupReturnsNilForCleanFolder() {
    let folder = FileTreeNode(url: URL(filePath: "/tmp/src"), isFolder: true)
    let file = FileTreeNode(url: URL(filePath: "/tmp/src/a.swift"))
    folder.children = [file]

    let statuses: [URL: SourceControlStatus] = [:]
    let result = FolderRollup.rollup(for: folder, statuses: statuses)
    #expect(result == nil)
  }

  @Test @MainActor func folderRollupIncludesNestedDescendants() {
    let root = FileTreeNode(url: URL(filePath: "/tmp/src"), isFolder: true)
    let sub = FileTreeNode(url: URL(filePath: "/tmp/src/sub"), isFolder: true)
    let file = FileTreeNode(url: URL(filePath: "/tmp/src/sub/deep.swift"))
    sub.children = [file]
    root.children = [sub]

    let statuses: [URL: SourceControlStatus] = [
      file.url: .conflict
    ]

    let result = FolderRollup.rollup(for: root, statuses: statuses)
    #expect(result == .conflict)
  }

  // MARK: - Auto-detection

  @Test func detectsGitRepo() {
    // Our own package root has a .git directory
    let packageRoot = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()

    let provider = SourceControlDetection.detect(from: packageRoot)
    #expect(provider != nil)
    #expect(provider is GitSourceControlProvider)
  }

  @Test func returnsNilForNonRepo() {
    let provider = SourceControlDetection.detect(from: URL(filePath: "/tmp"))
    #expect(provider == nil)
  }
}
