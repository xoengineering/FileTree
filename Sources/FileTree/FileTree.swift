import SwiftUI

/// A convention-over-configuration file tree sidebar for macOS apps.
public struct FileTree: View {
  @State private var store: FileTreeStore
  @Environment(\.undoManager) private var undoManager
  var config = FileTreeConfiguration()

  public init(root: URL) {
    self._store = State(initialValue: FileTreeStore(root: root))
  }

  public var body: some View {
    VStack(spacing: 0) {
      if config.filter == .enabled {
        FileTreeFilterField(
          query: $store.filterQuery,
          onSubmit: {
            if let selected = store.selectedNode {
              config.callbacks.onFileOpen?(selected.url)
            }
            store.exitFilterMode()
          },
          onCancel: {
            store.exitFilterMode()
          }
        )
      }

      // List(children:) over OutlineGroup — works well, revisit if performance
      // issues arise with large trees (OutlineGroup or DisclosureGroup as fallbacks).
      List(store.rootNode.children ?? [], children: \.children) { node in
        FileTreeRow(
          node: node,
          isSelected: store.selectedNode === node,
          isFocused: store.isFocused(node),
          isOpen: store.isOpen(node),
          isModified: store.isModified(node)
        )
        .contentShape(Rectangle())
        .onAppear {
          // When List(children:) reveals a folder, load its children if not yet fetched.
          // This handles folders beyond the prefetch budget.
          // Dispatched to the next run loop iteration to avoid mutating the
          // NSTableView data source during a layout pass.
          if node.isFolder && node.children?.isEmpty == true {
            DispatchQueue.main.async {
              Task { await store.loadChildren(of: node) }
            }
          }
        }
        .onTapGesture {
          store.select(node)
          config.callbacks.onFileSelect?(node.url)
        }
        .contextMenu {
          FileTreeContextMenu(
            node: node,
            store: store,
            menuConfiguration: config.contextMenu
          )
        }
      }
    }
    .task {
      applyConfiguration()
      await store.prefetch(from: store.rootNode, budget: config.prefetchBudget)
      if store.sourceControlMode != .disabled {
        await store.refreshSourceControl()
      }
    }
  }

  private func applyConfiguration() {
    store.undoManager = undoManager
    store.filterHeuristic = config.filterHeuristic
    store.filterTarget = config.filterTarget
    if config.sourceControlMode != store.sourceControlMode {
      store.configureSourceControl(config.sourceControlMode)
    }
  }
}

// MARK: - Convenience modifiers for file state bindings

extension FileTree {
  public func openFiles(_ urls: Set<URL>) -> some View {
    onAppear { store.openFiles = urls }
      .onChange(of: urls) { _, newValue in store.openFiles = newValue }
  }

  public func focusedFile(_ url: URL?) -> some View {
    onAppear { store.focusedFile = url }
      .onChange(of: url) { _, newValue in store.focusedFile = newValue }
  }

  public func modifiedFiles(_ urls: Set<URL>) -> some View {
    onAppear { store.modifiedFiles = urls }
      .onChange(of: urls) { _, newValue in store.modifiedFiles = newValue }
  }
}
