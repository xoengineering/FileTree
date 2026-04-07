import Foundation
import Observation

@MainActor
@Observable
public final class FileTreeStore {
  public let rootNode: FileTreeNode
  public var selectedNode: FileTreeNode?
  private let fileSystemActor = FileSystemActor()
  private var watchers: [URL: FileSystemWatcher] = [:]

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
    startWatching(node)

    guard let children = node.children else { return }
    for child in children where child.isFolder {
      await loadTree(from: child, depth: depth - 1)
    }
  }

  public func toggleExpansion(of node: FileTreeNode) async {
    guard node.isFolder else { return }
    node.isExpanded.toggle()

    if node.isExpanded {
      if node.children?.isEmpty == true {
        await loadChildren(of: node)
      }
      startWatching(node)
    } else {
      stopWatching(node)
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

  public func moveNode(_ node: FileTreeNode, into destination: FileTreeNode) async throws {
    guard DropValidation.canDrop(node.url, onto: destination) else { return }
    let newURL = destination.url.appending(path: node.name)
    try await fileSystemActor.moveItem(from: node.url, to: newURL)
    removeNodeFromParent(node)
    node.updateAfterRename(url: newURL, name: node.name)
    insertNodeSorted(node, into: destination)
  }

  // MARK: - Watching

  public func startWatching(_ node: FileTreeNode) {
    guard node.isFolder else { return }
    guard watchers[node.url] == nil else { return }

    let url = node.url
    let watcher = FileSystemWatcher(url: url) { [weak self] in
      Task { @MainActor [weak self] in
        guard let self else { return }
        await self.refreshNode(at: url)
      }
    }
    watchers[url] = watcher
    watcher.start()
  }

  public func stopWatching(_ node: FileTreeNode) {
    guard let watcher = watchers.removeValue(forKey: node.url) else { return }
    watcher.stop()
  }

  func stopAllWatchers() {
    for watcher in watchers.values { watcher.stop() }
    watchers.removeAll()
  }

  private func refreshNode(at url: URL) async {
    guard let node = findNode(at: url, in: rootNode) else { return }
    await loadChildren(of: node)
    // Re-watch children that are expanded
    if let children = node.children {
      for child in children where child.isFolder && child.isExpanded {
        startWatching(child)
      }
    }
  }

  private func findNode(at url: URL, in node: FileTreeNode) -> FileTreeNode? {
    if node.url == url { return node }
    guard let children = node.children else { return nil }
    for child in children {
      if let found = findNode(at: url, in: child) { return found }
    }
    return nil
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
