import Foundation
import Testing

@testable import FileTree

@Suite
@MainActor
struct FileTreeStoreTests {
  private static let fixtureRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()  // FileTreeTests/
    .deletingLastPathComponent()  // Tests/
    .appending(path: "Fixtures/SampleProject")

  @Test func loadsRootChildren() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let names = store.rootNode.children?.map(\.name).sorted() ?? []
    #expect(names.contains("README.md"))
    #expect(names.contains("docs"))
    #expect(names.contains("src"))
  }

  @Test func identifiesFoldersAndFiles() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let children = store.rootNode.children ?? []
    let src = children.first { $0.name == "src" }
    let readme = children.first { $0.name == "README.md" }

    #expect(src?.isFolder == true)
    #expect(readme?.isFolder == false)
  }

  @Test func lazilyLoadsNestedChildren() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let src = store.rootNode.children?.first { $0.name == "src" }
    #expect(src?.children?.isEmpty == true)

    await store.loadChildren(of: src!)

    let srcChildNames = src?.children?.map(\.name).sorted() ?? []
    #expect(srcChildNames.contains("main.swift"))
    #expect(srcChildNames.contains("utils"))
  }

  @Test func sortsFoldersFirstThenAlphabetical() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let names = store.rootNode.children?.map(\.name) ?? []

    // Folders should come before files
    let folders = store.rootNode.children?.filter(\.isFolder).map(\.name) ?? []
    let files = store.rootNode.children?.filter { !$0.isFolder }.map(\.name) ?? []

    // All folders appear before all files
    let lastFolderIndex = names.lastIndex(where: { folders.contains($0) }) ?? -1
    let firstFileIndex = names.firstIndex(where: { files.contains($0) }) ?? names.count
    #expect(lastFolderIndex < firstFileIndex)

    // Folders are alphabetical among themselves
    #expect(folders == folders.sorted())

    // Files are alphabetical among themselves
    #expect(files == files.sorted())
  }

  @Test func hidesDefaultIgnorePatterns() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let names = store.rootNode.children?.map(\.name) ?? []
    #expect(!names.contains(".git"))
    #expect(!names.contains(".DS_Store"))
    #expect(!names.contains(".build"))
    #expect(!names.contains(".swiftpm"))
  }

  @Test func loadsTreeToSpecifiedDepth() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadTree(from: store.rootNode, depth: 2)

    // Depth 1: root children loaded
    let src = store.rootNode.children?.first { $0.name == "src" }
    #expect(src != nil)

    // Depth 2: src's children loaded
    let utils = src?.children?.first { $0.name == "utils" }
    #expect(utils != nil)
    #expect(utils?.isFolder == true)

    // Depth 3: not loaded (utils/helpers.swift not yet enumerated)
    #expect(utils?.children?.isEmpty == true)
  }

  @Test func selectionStartsNil() {
    let store = FileTreeStore(root: Self.fixtureRoot)

    #expect(store.selectedNode == nil)
  }

  @Test func selectsNode() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let readme = store.rootNode.children?.first { $0.name == "README.md" }
    store.select(readme!)

    #expect(store.selectedNode === readme)
  }

  @Test func deselectsClearsSelection() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let readme = store.rootNode.children?.first { $0.name == "README.md" }
    store.select(readme!)
    store.deselect()

    #expect(store.selectedNode == nil)
  }

  @Test func deletesFile() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let file = tempDir.appending(path: "deleteme.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.count == 1)

    let node = store.rootNode.children!.first!
    try await store.deleteNode(node)

    #expect(!FileManager.default.fileExists(atPath: file.path()))
    #expect(store.rootNode.children?.isEmpty == true)

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func renamesFile() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let file = tempDir.appending(path: "old.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    let node = store.rootNode.children!.first!
    try await store.renameNode(node, to: "new.txt")

    let renamedPath = tempDir.appending(path: "new.txt").path()
    #expect(FileManager.default.fileExists(atPath: renamedPath))
    #expect(node.name == "new.txt")

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func createsNewFile() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.isEmpty == true)

    try await store.createFile(in: store.rootNode, name: "new.swift")

    let filePath = tempDir.appending(path: "new.swift").path()
    #expect(FileManager.default.fileExists(atPath: filePath))
    #expect(store.rootNode.children?.count == 1)
    #expect(store.rootNode.children?.first?.name == "new.swift")

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func createsNewFolder() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    try await store.createFolder(in: store.rootNode, name: "NewFolder")

    let folderPath = tempDir.appending(path: "NewFolder").path()
    var isDir: ObjCBool = false
    #expect(FileManager.default.fileExists(atPath: folderPath, isDirectory: &isDir))
    #expect(isDir.boolValue)
    #expect(store.rootNode.children?.count == 1)
    #expect(store.rootNode.children?.first?.isFolder == true)

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func detectsExternalFileCreation() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

    let store = FileTreeStore(root: tempDir)
    await store.loadTree(from: store.rootNode, depth: 1)
    #expect(store.rootNode.children?.isEmpty == true)

    // Create a file externally (not through the store)
    let file = tempDir.appending(path: "external.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    // Wait for watcher debounce + refresh
    try await Task.sleep(for: .milliseconds(300))

    #expect(store.rootNode.children?.count == 1)
    #expect(store.rootNode.children?.first?.name == "external.txt")

    store.stopAllWatchers()
    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func togglesExpansion() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let src = store.rootNode.children?.first { $0.name == "src" }!
    #expect(src?.isExpanded == false)

    await store.toggleExpansion(of: src!)
    #expect(src?.isExpanded == true)
    #expect(src?.children?.isEmpty == false)

    await store.toggleExpansion(of: src!)
    #expect(src?.isExpanded == false)

    store.stopAllWatchers()
  }
}
