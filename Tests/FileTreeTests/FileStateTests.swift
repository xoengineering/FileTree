import Foundation
import Testing

@testable import FileTree

@Suite
@MainActor
struct FileStateTests {
  private static let fixtureRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures/SampleProject")

  @Test func tracksOpenFiles() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let readme = store.rootNode.children?.first { $0.name == "README.md" }!
    #expect(!store.isOpen(readme!))

    store.openFiles.insert(readme!.url)
    #expect(store.isOpen(readme!))
  }

  @Test func tracksFocusedFile() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let readme = store.rootNode.children?.first { $0.name == "README.md" }!
    #expect(!store.isFocused(readme!))

    store.focusedFile = readme!.url
    #expect(store.isFocused(readme!))
  }

  @Test func tracksModifiedFiles() async throws {
    let store = FileTreeStore(root: Self.fixtureRoot)
    await store.loadChildren(of: store.rootNode)

    let readme = store.rootNode.children?.first { $0.name == "README.md" }!
    #expect(!store.isModified(readme!))

    store.modifiedFiles.insert(readme!.url)
    #expect(store.isModified(readme!))
  }
}
