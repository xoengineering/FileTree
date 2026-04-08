import Foundation
import Testing

@testable import FileTree

@Suite
@MainActor
struct UndoTests {
  @Test func undoRenameRestoresOriginalName() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let file = tempDir.appending(path: "original.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let undoManager = UndoManager()
    let store = FileTreeStore(root: tempDir)
    store.undoManager = undoManager
    await store.loadChildren(of: store.rootNode)

    let node = store.rootNode.children!.first!
    try await store.renameNode(node, to: "renamed.txt")

    #expect(node.name == "renamed.txt")
    #expect(FileManager.default.fileExists(atPath: tempDir.appending(path: "renamed.txt").path()))

    undoManager.undo()
    // Give the async undo a moment to complete
    try await Task.sleep(for: .milliseconds(50))

    #expect(node.name == "original.txt")
    #expect(FileManager.default.fileExists(atPath: tempDir.appending(path: "original.txt").path()))

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func undoMoveRestoresOriginalParent() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    let folder = tempDir.appending(path: "subfolder")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = tempDir.appending(path: "moveme.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let undoManager = UndoManager()
    let store = FileTreeStore(root: tempDir)
    store.undoManager = undoManager
    await store.loadTree(from: store.rootNode, depth: 2)

    let fileNode = store.rootNode.children!.first { !$0.isFolder }!
    let folderNode = store.rootNode.children!.first { $0.isFolder }!
    try await store.moveNode(fileNode, into: folderNode)

    #expect(folderNode.children?.contains { $0.name == "moveme.txt" } == true)
    #expect(store.rootNode.children?.contains { $0.name == "moveme.txt" } == false)

    undoManager.undo()
    try await Task.sleep(for: .milliseconds(50))

    #expect(store.rootNode.children?.contains { $0.name == "moveme.txt" } == true)
    #expect(folderNode.children?.contains { $0.name == "moveme.txt" } == false)

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func renameRegistersUndoAction() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let file = tempDir.appending(path: "original.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let undoManager = UndoManager()
    let store = FileTreeStore(root: tempDir)
    store.undoManager = undoManager
    await store.loadChildren(of: store.rootNode)

    #expect(!undoManager.canUndo)

    let node = store.rootNode.children!.first!
    try await store.renameNode(node, to: "renamed.txt")

    #expect(undoManager.canUndo)
    #expect(undoManager.undoActionName == "Rename")

    try? FileManager.default.removeItem(at: tempDir)
  }
}
