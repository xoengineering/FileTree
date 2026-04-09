import Foundation
import Observation

@MainActor
@Observable
public final class FileTreeStore {
  public let rootNode: FileTreeNode
  public var selectedNode: FileTreeNode?
  public var interactionMode: InteractionMode = .normal
  public var filterQuery: String = ""
  public var filterHeuristic: FilterHeuristic = .fuzzy
  public var filterTarget: FilterTarget = .both
  public var openFiles: Set<URL> = []
  public var focusedFile: URL?
  public var modifiedFiles: Set<URL> = []
  public var sourceControlStatuses: [URL: SourceControlStatus] = [:]
  public var sourceControlMode: SourceControlMode = .auto
  public var undoManager: UndoManager?
  private var sourceControlProvider: (any SourceControlProvider)?
  private let fileSystemActor = FileSystemActor()
  private var watchers: [URL: FileSystemWatcher] = [:]
  private var expansionSnapshot: Set<URL>?

  public init(root url: URL) {
    self.rootNode = FileTreeNode(url: url, isFolder: true)
  }

  public func loadChildren(of node: FileTreeNode) async {
    guard node.isFolder else { return }

    do {
      let entries = try await fileSystemActor.contentsOfDirectory(at: node.url)
      let freshEntries =
        entries.filter { !FileTreeDefaults.isIgnored(name: $0.url.lastPathComponent) }

      // Diff against existing children to preserve node identity and SwiftUI state.
      let existingChildren = node.children ?? []
      print("[loadChildren] \(node.name)/ — \(existingChildren.count) existing, \(freshEntries.count) on disk")
      let existingByURL = Dictionary(
        uniqueKeysWithValues: existingChildren.map { ($0.url, $0) }
      )
      var merged: [FileTreeNode] = []
      var reused = 0
      var created = 0
      for entry in freshEntries {
        if let existing = existingByURL[entry.url] {
          merged.append(existing)
          reused += 1
        } else {
          merged.append(
            FileTreeNode(url: entry.url, isFolder: entry.isFolder, isSymlink: entry.isSymlink)
          )
          created += 1
        }
      }
      print("[loadChildren] \(node.name)/ — reused: \(reused), created: \(created)")

      node.children = sortedFoldersFirst(merged)
    } catch {
      node.children = []
    }
    node.childrenLoaded = true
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

  /// Breadth-first prefetch: loads every folder in a level before moving to the
  /// next. Budget is checked between levels, not mid-level — so every started
  /// level completes fully. This ensures siblings are always consistent.
  public func prefetch(from node: FileTreeNode, budget: Int) async {
    let start = ContinuousClock.now

    await loadChildren(of: node)
    startWatching(node)

    var totalLoaded = node.children?.count ?? 0
    var foldersLoaded = 0
    var currentLevel = node.children?.filter(\.isFolder) ?? []
    var level = 1

    print("[prefetch] Level \(level): \(totalLoaded) items, \(currentLevel.count) folders")

    while !currentLevel.isEmpty && totalLoaded < budget {
      level += 1
      var nextLevel: [FileTreeNode] = []
      var levelItems = 0

      for folder in currentLevel {
        await loadChildren(of: folder)
        foldersLoaded += 1

        let childCount = folder.children?.count ?? 0
        totalLoaded += childCount
        levelItems += childCount
        let childFolders = folder.children?.filter(\.isFolder) ?? []
        nextLevel.append(contentsOf: childFolders)
      }

      print(
        "[prefetch] Level \(level): \(levelItems) items"
          + " across \(currentLevel.count) folders"
          + " (running total: \(totalLoaded))"
      )
      currentLevel = nextLevel
    }

    let elapsed = ContinuousClock.now - start
    print(
      "[prefetch] Done in \(elapsed)."
        + " \(totalLoaded) items, \(foldersLoaded) folders loaded,"
        + " \(level) levels deep. Budget: \(budget)"
    )
    if !currentLevel.isEmpty {
      print(
        "[prefetch] Stopped early"
          + " — \(currentLevel.count) folders at level \(level + 1) not loaded"
      )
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

  // MARK: - File state

  public func isOpen(_ node: FileTreeNode) -> Bool {
    openFiles.contains(node.url)
  }

  public func isFocused(_ node: FileTreeNode) -> Bool {
    focusedFile == node.url
  }

  public func isModified(_ node: FileTreeNode) -> Bool {
    modifiedFiles.contains(node.url)
  }

  // MARK: - Source control

  public func sourceControlStatus(for node: FileTreeNode) -> SourceControlStatus? {
    guard sourceControlMode != .disabled else { return nil }
    return FolderRollup.rollup(for: node, statuses: sourceControlStatuses)
  }

  public func configureSourceControl(_ mode: SourceControlMode) {
    sourceControlMode = mode
    switch mode {
    case .auto:
      sourceControlProvider = SourceControlDetection.detect(from: rootNode.url)
    case .git:
      sourceControlProvider = GitSourceControlProvider()
    case .disabled:
      sourceControlProvider = nil
      sourceControlStatuses = [:]
    }
  }

  public func refreshSourceControl() async {
    guard let provider = sourceControlProvider else { return }
    do {
      sourceControlStatuses = try await provider.status(for: rootNode.url)
    } catch {
      sourceControlStatuses = [:]
    }
  }

  // MARK: - Filtering

  public var filteredNodes: [FileTreeNode] {
    guard !filterQuery.isEmpty else { return [] }
    var results: [FileTreeNode] = []
    collectMatchingNodes(from: rootNode, into: &results)
    return results
  }

  public func enterFilterMode() {
    interactionMode = .filter
    expansionSnapshot = captureExpansionState(from: rootNode)
  }

  public func exitFilterMode(openingFile: FileTreeNode? = nil) {
    if let snapshot = expansionSnapshot {
      restoreExpansionState(snapshot, on: rootNode)
    }
    if let file = openingFile {
      expandAncestors(of: file)
    }
    filterQuery = ""
    expansionSnapshot = nil
    interactionMode = .normal
  }

  private func collectMatchingNodes(from node: FileTreeNode, into results: inout [FileTreeNode]) {
    if let children = node.children {
      for child in children {
        let shouldMatch: Bool
        switch filterTarget {
        case .both:
          shouldMatch = true
        case .fileNames:
          shouldMatch = !child.isFolder
        case .folderNames:
          shouldMatch = child.isFolder
        }

        if shouldMatch && FilterMatch.matches(child.name, query: filterQuery, heuristic: filterHeuristic) {
          results.append(child)
        }

        if child.isFolder {
          collectMatchingNodes(from: child, into: &results)
        }
      }
    }
  }

  private func captureExpansionState(from node: FileTreeNode) -> Set<URL> {
    var expanded = Set<URL>()
    if node.isFolder && node.isExpanded {
      expanded.insert(node.url)
    }
    if let children = node.children {
      for child in children where child.isFolder {
        expanded.formUnion(captureExpansionState(from: child))
      }
    }
    return expanded
  }

  private func restoreExpansionState(_ state: Set<URL>, on node: FileTreeNode) {
    if node.isFolder {
      node.isExpanded = state.contains(node.url)
    }
    if let children = node.children {
      for child in children where child.isFolder {
        restoreExpansionState(state, on: child)
      }
    }
  }

  private func expandAncestors(of target: FileTreeNode) {
    let ancestors = findAncestors(of: target, from: rootNode)
    for ancestor in ancestors {
      ancestor.isExpanded = true
    }
  }

  private func findAncestors(of target: FileTreeNode, from node: FileTreeNode) -> [FileTreeNode] {
    guard let children = node.children else { return [] }
    for child in children {
      if child === target { return [node] }
      let deeper = findAncestors(of: target, from: child)
      if !deeper.isEmpty { return [node] + deeper }
    }
    return []
  }

  // MARK: - Mutations

  public func trashNode(_ node: FileTreeNode) async throws {
    try await fileSystemActor.trashItem(at: node.url)
    removeNodeFromParent(node)
    if selectedNode === node { selectedNode = nil }
  }

  public func renameNode(_ node: FileTreeNode, to newName: String) async throws {
    let oldName = node.name
    let newURL = node.url.deletingLastPathComponent().appending(path: newName)
    try await fileSystemActor.moveItem(from: node.url, to: newURL)
    node.updateAfterRename(url: newURL, name: newName)

    undoManager?.registerUndo(withTarget: self) { [weak self] _ in
      guard let self else { return }
      Task { @MainActor in
        try? await self.renameNode(node, to: oldName)
      }
    }
    undoManager?.setActionName("Rename")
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
    let originalParent = findParent(of: node, in: rootNode)
    let newURL = destination.url.appending(path: node.name)
    try await fileSystemActor.moveItem(from: node.url, to: newURL)
    removeNodeFromParent(node)
    node.updateAfterRename(url: newURL, name: node.name)
    insertNodeSorted(node, into: destination)

    if let originalParent {
      undoManager?.registerUndo(withTarget: self) { [weak self] _ in
        guard let self else { return }
        Task { @MainActor in
          try? await self.moveNode(node, into: originalParent)
        }
      }
      undoManager?.setActionName("Move")
    }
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

  public func parent(of node: FileTreeNode) -> FileTreeNode? {
    findParent(of: node, in: rootNode)
  }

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
    parent.children = sortedFoldersFirst(parent.children ?? [])
  }

  // localizedStandardCompare matches Finder's natural sort order
  // (case-insensitive, numeric ordering like "file2" < "file10", diacritics).
  private func sortedFoldersFirst(_ nodes: [FileTreeNode]) -> [FileTreeNode] {
    let alphabetical: (FileTreeNode, FileTreeNode) -> Bool = {
      $0.name.localizedStandardCompare($1.name) == .orderedAscending
    }
    let folders = nodes.filter(\.isFolder).sorted(by: alphabetical)
    let files = nodes.filter { !$0.isFolder }.sorted(by: alphabetical)
    return folders + files
  }
}
