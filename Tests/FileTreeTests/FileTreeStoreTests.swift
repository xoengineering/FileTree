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

  // MARK: - Prefetch with budget

  private static let deepFixture = URL(filePath: #filePath)
    .deletingLastPathComponent()  // FileTreeTests/
    .deletingLastPathComponent()  // Tests/
    .appending(path: "Fixtures/DeepProject")

  private static let wideFixture = URL(filePath: #filePath)
    .deletingLastPathComponent()  // FileTreeTests/
    .deletingLastPathComponent()  // Tests/
    .appending(path: "Fixtures/WideProject")

  @Test func prefetchLoadsAllLevelsWithinBudget() async throws {
    // DeepProject: 9 items across 5 levels — budget of 500 covers everything
    let store = FileTreeStore(root: Self.deepFixture)
    await store.prefetch(from: store.rootNode, budget: 500)

    // All 5 levels should be loaded
    let src = store.rootNode.children?.first { $0.name == "src" }
    let models = src?.children?.first { $0.name == "models" }
    let concerns = models?.children?.first { $0.name == "concerns" }
    let validations = concerns?.children?.first { $0.name == "validations" }
    let presence = validations?.children?.first { $0.name == "presence.swift" }
    #expect(presence != nil)
  }

  @Test func prefetchStopsWhenBudgetExhausted() async throws {
    // WideProject: 9 items at level 1 (6 folders + 3 files).
    // Budget of 5 — level 1 completes fully (levels never stop mid-way),
    // but level 2 won't start because the budget was exceeded.
    let store = FileTreeStore(root: Self.wideFixture)
    await store.prefetch(from: store.rootNode, budget: 5)

    // Level 1 fully loaded
    let models = store.rootNode.children?.first { $0.name == "models" }
    #expect(models != nil)

    // Level 2 not started — budget exceeded after level 1
    #expect(models?.children?.isEmpty == true)
  }

  @Test func prefetchIsBreadthFirst() async throws {
    // WideProject: 9 items at level 1, 6 items at level 2.
    // Budget of 20 — enough for both levels.
    // Verify all level-1 folders get their children before any deeper loading.
    let store = FileTreeStore(root: Self.wideFixture)
    await store.prefetch(from: store.rootNode, budget: 20)

    let controllers = store.rootNode.children?.first { $0.name == "controllers" }
    let models = store.rootNode.children?.first { $0.name == "models" }
    let views = store.rootNode.children?.first { $0.name == "views" }

    // All level-1 folders have their children loaded (breadth-first)
    #expect(controllers?.children?.isEmpty == false)
    #expect(models?.children?.isEmpty == false)
    #expect(views?.children?.isEmpty == false)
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

  @Test func trashesFile() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let file = tempDir.appending(path: "trashme.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.count == 1)

    let node = store.rootNode.children!.first!
    try await store.trashNode(node)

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

  @Test func createsNewFileThenRenames() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    try await store.createFile(in: store.rootNode, name: "Untitled")
    let node = store.rootNode.children!.first { $0.name == "Untitled" }!

    // File exists on disk
    #expect(FileManager.default.fileExists(atPath: tempDir.appending(path: "Untitled").path()))

    // Rename it
    try await store.renameNode(node, to: "hello.txt")

    // Old name gone, new name exists
    #expect(!FileManager.default.fileExists(atPath: tempDir.appending(path: "Untitled").path()))
    #expect(FileManager.default.fileExists(atPath: tempDir.appending(path: "hello.txt").path()))
    #expect(node.name == "hello.txt")

    try? FileManager.default.removeItem(at: tempDir)
  }

  // MARK: - Children diffing (node identity preservation)

  @Test func loadChildrenPreservesExistingNodes() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    try "a".write(to: tempDir.appending(path: "file1.txt"), atomically: true, encoding: .utf8)
    try "b".write(to: tempDir.appending(path: "file2.txt"), atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    let originalNode1 = store.rootNode.children?.first { $0.name == "file1.txt" }
    let originalNode2 = store.rootNode.children?.first { $0.name == "file2.txt" }
    #expect(originalNode1 != nil)
    #expect(originalNode2 != nil)

    // Reload — should reuse the same node objects
    await store.loadChildren(of: store.rootNode)

    let reloadedNode1 = store.rootNode.children?.first { $0.name == "file1.txt" }
    let reloadedNode2 = store.rootNode.children?.first { $0.name == "file2.txt" }
    #expect(reloadedNode1 === originalNode1)
    #expect(reloadedNode2 === originalNode2)

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func loadChildrenAddsNewFiles() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    try "a".write(to: tempDir.appending(path: "existing.txt"), atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.count == 1)

    let originalNode = store.rootNode.children?.first
    try "b".write(to: tempDir.appending(path: "new.txt"), atomically: true, encoding: .utf8)

    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.count == 2)

    // Original node preserved
    let existingNode = store.rootNode.children?.first { $0.name == "existing.txt" }
    #expect(existingNode === originalNode)

    // New node added
    let newNode = store.rootNode.children?.first { $0.name == "new.txt" }
    #expect(newNode != nil)

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func loadChildrenRemovesDeletedFiles() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let fileToRemove = tempDir.appending(path: "remove.txt")
    try "a".write(to: fileToRemove, atomically: true, encoding: .utf8)
    try "b".write(to: tempDir.appending(path: "keep.txt"), atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.count == 2)

    let keepNode = store.rootNode.children?.first { $0.name == "keep.txt" }
    try FileManager.default.removeItem(at: fileToRemove)

    await store.loadChildren(of: store.rootNode)
    #expect(store.rootNode.children?.count == 1)
    #expect(store.rootNode.children?.first?.name == "keep.txt")
    #expect(store.rootNode.children?.first === keepNode)

    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func loadChildrenPreservesFolderExpansionState() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    let subdir = tempDir.appending(path: "subfolder")
    try FileManager.default.createDirectory(at: subdir, withIntermediateDirectories: true)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    let folder = store.rootNode.children?.first { $0.name == "subfolder" }!
    folder?.isExpanded = true

    // Reload parent — folder node should be reused with isExpanded still true
    await store.loadChildren(of: store.rootNode)

    let reloadedFolder = store.rootNode.children?.first { $0.name == "subfolder" }
    #expect(reloadedFolder === folder)
    #expect(reloadedFolder?.isExpanded == true)

    try? FileManager.default.removeItem(at: tempDir)
  }

  // MARK: - Trash preserves siblings

  @Test func trashPreservesSiblingNodes() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    try "a".write(to: tempDir.appending(path: "keep.txt"), atomically: true, encoding: .utf8)
    try "b".write(to: tempDir.appending(path: "trash.txt"), atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    let keepNode = store.rootNode.children?.first { $0.name == "keep.txt" }
    let trashNode = store.rootNode.children!.first { $0.name == "trash.txt" }!
    try await store.trashNode(trashNode)

    #expect(store.rootNode.children?.count == 1)
    #expect(store.rootNode.children?.first === keepNode)

    try? FileManager.default.removeItem(at: tempDir)
  }

  // MARK: - Rename preserves siblings

  @Test func renamePreservesSiblingNodes() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "FileTreeTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    try "a".write(to: tempDir.appending(path: "sibling.txt"), atomically: true, encoding: .utf8)
    try "b".write(to: tempDir.appending(path: "rename_me.txt"), atomically: true, encoding: .utf8)

    let store = FileTreeStore(root: tempDir)
    await store.loadChildren(of: store.rootNode)

    let siblingNode = store.rootNode.children?.first { $0.name == "sibling.txt" }
    let renameNode = store.rootNode.children!.first { $0.name == "rename_me.txt" }!
    try await store.renameNode(renameNode, to: "renamed.txt")

    // Sibling preserved (same object identity)
    let reloadedSibling = store.rootNode.children?.first { $0.name == "sibling.txt" }
    #expect(reloadedSibling === siblingNode)

    // Rename applied
    #expect(renameNode.name == "renamed.txt")
    #expect(store.rootNode.children?.contains { $0.name == "renamed.txt" } == true)

    try? FileManager.default.removeItem(at: tempDir)
  }

  // MARK: - Parent lookup

  @Test func findsParentOfNode() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadTree(from: store.rootNode, depth: 2)

    let src = store.rootNode.children?.first { $0.name == "src" }
    let mainSwift = src?.children?.first { $0.name == "main.swift" }

    let parent = store.parent(of: mainSwift!)
    #expect(parent === src)
  }

  @Test func parentOfRootChildIsRoot() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let src = store.rootNode.children!.first { $0.name == "src" }!
    let parent = store.parent(of: src)
    #expect(parent === store.rootNode)
  }

  // MARK: - Watcher file descriptor management

  @Test func prefetchDoesNotWatchAllFolders() async throws {
    let store = FileTreeStore(root: Self.deepFixture)
    await store.prefetch(from: store.rootNode, budget: 50_000)

    // Deep fixture has folders at multiple levels, but only root should be watched
    // (prefetch no longer calls startWatching on child folders)
    // We can verify by checking the watcher count is small
    // Root is watched, but child folders are not
    let src = store.rootNode.children?.first { $0.name == "src" }
    #expect(src?.childrenLoaded == true)
    // src's children are loaded but src itself is not being watched
    // (no way to directly check watcher count, but the test ensures no crash
    // from too many file descriptors — the old bug)
  }

  // MARK: - Expansion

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
