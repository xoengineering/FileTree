import Foundation
import Testing

@testable import FileTree

@Suite
@MainActor
struct FileTreeDragDropTests {
  @Test func canDropFileIntoFolder() {
    let folder = FileTreeNode(url: URL(filePath: "/tmp/dest"), isFolder: true)
    let fileURL = URL(filePath: "/tmp/file.txt")

    #expect(DropValidation.canDrop(fileURL, onto: folder))
  }

  @Test func cannotDropOntoFile() {
    let file = FileTreeNode(url: URL(filePath: "/tmp/dest.txt"))
    let sourceURL = URL(filePath: "/tmp/other.txt")

    #expect(!DropValidation.canDrop(sourceURL, onto: file))
  }

  @Test func cannotDropFolderIntoItself() {
    let folder = FileTreeNode(url: URL(filePath: "/tmp/folder"), isFolder: true)

    #expect(!DropValidation.canDrop(folder.url, onto: folder))
  }

  @Test func cannotDropParentIntoDescendant() {
    let parent = FileTreeNode(url: URL(filePath: "/tmp/parent"), isFolder: true)
    let child = FileTreeNode(url: URL(filePath: "/tmp/parent/child"), isFolder: true)

    #expect(!DropValidation.canDrop(parent.url, onto: child))
  }

  @Test func movesFileIntoFolder() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "DragDropTest-\(UUID())")
    let srcDir = tempDir.appending(path: "src")
    let destDir = tempDir.appending(path: "dest")
    try FileManager.default.createDirectory(at: srcDir, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: destDir, withIntermediateDirectories: true)
    let file = srcDir.appending(path: "moveme.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadTree(from: store.rootNode, depth: 2)

    let src = store.rootNode.children?.first { $0.name == "src" }!
    let dest = store.rootNode.children?.first { $0.name == "dest" }!
    let fileNode = src?.children?.first { $0.name == "moveme.txt" }!

    try await store.moveNode(fileNode!, into: dest!)

    let movedPath = destDir.appending(path: "moveme.txt").path()
    #expect(FileManager.default.fileExists(atPath: movedPath))
    #expect(!FileManager.default.fileExists(atPath: file.path()))
    #expect(src?.children?.isEmpty == true)
    #expect(dest?.children?.count == 1)

    store.stopAllWatchers()
    try? FileManager.default.removeItem(at: tempDir)
  }
}
