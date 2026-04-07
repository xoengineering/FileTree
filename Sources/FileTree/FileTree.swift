import SwiftUI

/// A convention-over-configuration file tree sidebar for macOS apps.
public struct FileTree: View {
  @State private var store: FileTreeStore

  public init(root: URL) {
    self._store = State(initialValue: FileTreeStore(root: root))
  }

  public var body: some View {
    List(store.rootNode.children ?? [], children: \.children) { node in
      FileTreeRow(node: node)
    }
    .task {
      await store.loadTree(from: store.rootNode, depth: 2)
    }
  }
}
