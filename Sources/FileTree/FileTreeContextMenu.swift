import SwiftUI

#if canImport(AppKit)
  import AppKit
#endif

struct FileTreeContextMenu: View {
  let node: FileTreeNode
  let store: FileTreeStore
  let menuConfiguration: ContextMenuConfiguration
  var onRenameRequest: () -> Void = {}

  init(
    node: FileTreeNode,
    store: FileTreeStore,
    menuConfiguration: ContextMenuConfiguration = ContextMenuConfiguration(),
    onRenameRequest: @escaping () -> Void = {}
  ) {
    self.node = node
    self.store = store
    self.menuConfiguration = menuConfiguration
    self.onRenameRequest = onRenameRequest
  }

  var body: some View {
    if node.isFolder {
      if menuConfiguration.newFolder {
        Button("New Folder") {
          Task {
            try? await store.createFolder(in: node, name: "New Folder")
          }
        }
      }
      if menuConfiguration.newFile {
        Button("New File") {
          Task {
            try? await store.createFile(in: node, name: "Untitled")
          }
        }
      }
      if menuConfiguration.newFolder || menuConfiguration.newFile {
        Divider()
      }
    }

    if menuConfiguration.rename {
      Button("Rename") {
        onRenameRequest()
      }
    }

    if menuConfiguration.trash {
      Button("Trash", role: .destructive) {
        Task {
          try? await store.trashNode(node)
        }
      }
    }

    if menuConfiguration.rename || menuConfiguration.trash {
      Divider()
    }

    #if canImport(AppKit)
      if menuConfiguration.revealInFinder {
        Button("Reveal in Finder") {
          NSWorkspace.shared.activateFileViewerSelecting([node.url])
        }
      }

      if menuConfiguration.copyPath {
        Button("Copy Path") {
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(node.url.path(), forType: .string)
        }
      }

      if menuConfiguration.copyRelativePath {
        Button("Copy Relative Path") {
          let relativePath = node.url.path().replacingOccurrences(
            of: store.rootNode.url.path() + "/",
            with: ""
          )
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(relativePath, forType: .string)
        }
      }
    #endif
  }
}
