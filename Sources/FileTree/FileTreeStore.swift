import Foundation
import Observation

@MainActor
@Observable
public final class FileTreeStore {
  public let rootNode: FileTreeNode
  public var selectedNode: FileTreeNode?
  private let fileSystemActor = FileSystemActor()

  public init(root url: URL) {
    self.rootNode = FileTreeNode(url: url, isFolder: true)
  }

  public func loadChildren(of node: FileTreeNode) async {
    guard node.isFolder else { return }

    do {
      let entries = try await fileSystemActor.contentsOfDirectory(at: node.url)
      let children =
        entries
        .filter { !FileTreeDefaults.isIgnored(name: $0.url.lastPathComponent) }
        .map { FileTreeNode(url: $0.url, isFolder: $0.isFolder) }
        .sorted { a, b in
          if a.isFolder != b.isFolder { return a.isFolder }
          return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
      node.children = children
    } catch {
      node.children = []
    }
  }

  public func loadTree(from node: FileTreeNode, depth: Int) async {
    guard depth > 0 else { return }
    await loadChildren(of: node)

    guard let children = node.children else { return }
    for child in children where child.isFolder {
      await loadTree(from: child, depth: depth - 1)
    }
  }

  // MARK: - Selection

  public func select(_ node: FileTreeNode) {
    selectedNode = node
  }

  public func deselect() {
    selectedNode = nil
  }

  // MARK: - Mutations

  public func deleteNode(_ node: FileTreeNode) async throws {
    try await fileSystemActor.deleteItem(at: node.url)
    removeNodeFromParent(node)
    if selectedNode === node { selectedNode = nil }
  }

  public func renameNode(_ node: FileTreeNode, to newName: String) async throws {
    let newURL = node.url.deletingLastPathComponent().appending(path: newName)
    try await fileSystemActor.moveItem(from: node.url, to: newURL)
    node.updateAfterRename(url: newURL, name: newName)
  }

  public func createFile(in parent: FileTreeNode, name: String) async throws {
    guard parent.isFolder else { return }
    let fileURL = parent.url.appending(path: name)
    try await fileSystemActor.createFile(at: fileURL)
    let newNode = FileTreeNode(url: fileURL, isFolder: false)
    insertNodeSorted(newNode, into: parent)
  }

  public func createFolder(in parent: FileTreeNode, name: String) async throws {
    guard parent.isFolder else { return }
    let folderURL = parent.url.appending(path: name)
    try await fileSystemActor.createDirectory(at: folderURL)
    let newNode = FileTreeNode(url: folderURL, isFolder: true)
    insertNodeSorted(newNode, into: parent)
  }

  // MARK: - Private

  private func findParent(of node: FileTreeNode, in parent: FileTreeNode) -> FileTreeNode? {
    guard let children = parent.children else { return nil }
    if children.contains(where: { $0 === node }) { return parent }
    for child in children where child.isFolder {
      if let found = findParent(of: node, in: child) { return found }
    }
    return nil
  }

  private func removeNodeFromParent(_ node: FileTreeNode) {
    guard let parent = findParent(of: node, in: rootNode) else { return }
    parent.children?.removeAll { $0 === node }
  }

  private func insertNodeSorted(_ node: FileTreeNode, into parent: FileTreeNode) {
    if parent.children == nil { parent.children = [] }
    parent.children?.append(node)
    parent.children?.sort { a, b in
      if a.isFolder != b.isFolder { return a.isFolder }
      return a.name.localizedStandardCompare(b.name) == .orderedAscending
    }
  }
}
