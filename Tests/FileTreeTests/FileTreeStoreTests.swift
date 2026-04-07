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
}
