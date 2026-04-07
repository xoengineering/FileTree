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
}
