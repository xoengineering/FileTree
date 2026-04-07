import Foundation
import Testing

@testable import FileTree

@Suite
@MainActor
struct FileTreeNodeTests {
  @Test func initializesFromFileURL() {
    let url = URL(filePath: "/tmp/test.swift")
    let node = FileTreeNode(url: url)

    #expect(node.url == url)
    #expect(node.name == "test.swift")
    #expect(node.isFolder == false)
    #expect(node.children == nil)
  }

  @Test func initializesFromFolderURL() {
    let url = URL(filePath: "/tmp/src", directoryHint: .isDirectory)
    let node = FileTreeNode(url: url, isFolder: true)

    #expect(node.url == url)
    #expect(node.name == "src")
    #expect(node.isFolder == true)
    #expect(node.children != nil)
    #expect(node.children?.isEmpty == true)
  }

  @Test func isIdentifiableByURL() {
    let url = URL(filePath: "/tmp/test.swift")
    let node = FileTreeNode(url: url)

    #expect(node.id == url)
  }

  @Test func folderStartsCollapsed() {
    let node = FileTreeNode(url: URL(filePath: "/tmp/src", directoryHint: .isDirectory), isFolder: true)

    #expect(node.isExpanded == false)
  }

  @Test func folderHasFolderIcon() {
    let node = FileTreeNode(url: URL(filePath: "/tmp/src", directoryHint: .isDirectory), isFolder: true)

    #expect(node.systemImage == "folder")
  }

  @Test func swiftFileHasSwiftIcon() {
    let node = FileTreeNode(url: URL(filePath: "/tmp/test.swift"))

    #expect(node.systemImage == "swift")
  }

  @Test func markdownFileHasDocIcon() {
    let node = FileTreeNode(url: URL(filePath: "/tmp/README.md"))

    #expect(node.systemImage == "doc.text")
  }

  @Test func unknownFileHasGenericDocIcon() {
    let node = FileTreeNode(url: URL(filePath: "/tmp/mystery"))

    #expect(node.systemImage == "doc")
  }
}
