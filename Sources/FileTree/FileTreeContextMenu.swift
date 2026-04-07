import SwiftUI

#if canImport(AppKit)
  import AppKit
#endif

struct FileTreeContextMenu: View {
  let node: FileTreeNode
  let store: FileTreeStore
  var onRenameRequest: () -> Void = {}

  var body: some View {
    if node.isFolder {
      Button("New File") {
        Task {
          try? await store.createFile(in: node, name: "Untitled")
        }
      }
      Button("New Folder") {
        Task {
          try? await store.createFolder(in: node, name: "New Folder")
        }
      }
      Divider()
    }

    Button("Rename") {
      onRenameRequest()
    }

    Button("Delete", role: .destructive) {
      Task {
        try? await store.deleteNode(node)
      }
    }

    Divider()

    #if canImport(AppKit)
      Button("Reveal in Finder") {
        NSWorkspace.shared.activateFileViewerSelecting([node.url])
      }

      Button("Copy Path") {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(node.url.path(), forType: .string)
      }
    #endif
  }
}
