import Foundation
import Observation

@MainActor
@Observable
public final class FileTreeStore {
  public let rootNode: FileTreeNode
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
}
