import SwiftUI

/// A convention-over-configuration file tree sidebar for macOS apps.
public struct FileTree: View {
  @State private var store: FileTreeStore
  @State private var loaded = false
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

      if loaded {
        List {
          FileTreeDisclosureNode(
            node: store.rootNode,
            store: store,
            config: config,
            initiallyExpanded: true
          )
        }
        .focusable()
        .onKeyPress(.return) {
          guard store.renamingNode == nil else { return .ignored }
          guard let selected = store.selectedNode else { return .ignored }
          guard config.clickBehavior.enterKey == .rename else { return .ignored }
          store.renamingNode = selected
          return .handled
        }
      } else {
        ProgressView()
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
    .task {
      applyConfiguration()
      await store.prefetch(from: store.rootNode, budget: config.prefetchBudget)
      if store.sourceControlMode != .disabled {
        await store.refreshSourceControl()
      }
      loaded = true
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

// MARK: - Recursive disclosure node

struct FileTreeDisclosureNode: View {
  @Bindable var node: FileTreeNode
  let store: FileTreeStore
  let config: FileTreeConfiguration
  var initiallyExpanded: Bool = false

  init(
    node: FileTreeNode,
    store: FileTreeStore,
    config: FileTreeConfiguration,
    initiallyExpanded: Bool = false
  ) {
    self.node = node
    self.store = store
    self.config = config
    self.initiallyExpanded = initiallyExpanded
    if initiallyExpanded {
      node.isExpanded = true
    }
  }

  private var isRenaming: Binding<Bool> {
    Binding(
      get: { store.renamingNode === node },
      set: { newValue in
        store.renamingNode = newValue ? node : nil
      }
    )
  }

  var body: some View {
    if node.isFolder {
      DisclosureGroup(isExpanded: $node.isExpanded) {
        ForEach(node.children ?? []) { child in
          FileTreeDisclosureNode(node: child, store: store, config: config)
        }
      } label: {
        rowContent
      }
      .onChange(of: node.isExpanded) { _, expanded in
        if expanded {
          store.startWatching(node)
        } else {
          store.stopWatching(node)
        }
      }
    } else {
      rowContent
    }
  }

  private var rowContent: some View {
    FileTreeRow(
      node: node,
      isSelected: store.selectedNode === node,
      isFocused: store.isFocused(node),
      isOpen: store.isOpen(node),
      isModified: store.isModified(node),
      isRenaming: isRenaming,
      onRename: { newName in
        Task { try? await store.renameNode(node, to: newName) }
      }
    )
    .contentShape(Rectangle())
    .onAppear {
      // Load children for folders beyond the prefetch budget.
      if node.isFolder && !node.childrenLoaded {
        DispatchQueue.main.async {
          Task { await store.loadChildren(of: node) }
        }
      }
    }
    .onTapGesture(count: 2) {
      config.callbacks.onFileOpen?(node.url)
    }
    .onTapGesture(count: 1) {
      if store.selectedNode === node {
        if config.clickBehavior.selectedLabelClick == .rename {
          isRenaming.wrappedValue = true
        }
      } else {
        store.select(node)
        config.callbacks.onFileSelect?(node.url)
      }
    }
    .contextMenu {
      FileTreeContextMenu(
        node: node,
        store: store,
        menuConfiguration: config.contextMenu,
        onRenameRequest: { store.renamingNode = node }
      )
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
