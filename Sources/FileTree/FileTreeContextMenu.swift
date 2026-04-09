import SwiftUI

// AppKit is needed for NSWorkspace (Reveal in Finder) and NSPasteboard (Copy Path).
// SwiftUI has no cross-platform equivalents for these system services.
// AppKit is already loaded in every macOS SwiftUI app — this import is zero-cost.
#if os(macOS)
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
        Button {
          Task { try? await store.createFolder(in: node, name: "New Folder") }
        } label: {
          Label("New Folder", systemImage: "folder.badge.plus")
        }
      }
      if menuConfiguration.newFile {
        Button {
          Task { try? await store.createFile(in: node, name: "Untitled") }
        } label: {
          Label("New File", systemImage: "doc.badge.plus")
        }
      }
      if menuConfiguration.newFolder || menuConfiguration.newFile {
        Divider()
      }
    }

    if menuConfiguration.rename {
      Button {
        onRenameRequest()
      } label: {
        Label("Rename", systemImage: "pencil")
      }
    }

    if menuConfiguration.trash {
      Button(role: .destructive) {
        Task { try? await store.trashNode(node) }
      } label: {
        Label("Move to Trash", systemImage: "trash")
      }
    }

    if menuConfiguration.rename || menuConfiguration.trash {
      Divider()
    }

    // macOS-only: Finder and file paths don't exist on iPadOS.
    #if os(macOS)
      if menuConfiguration.revealInFinder {
        Button {
          NSWorkspace.shared.activateFileViewerSelecting([node.url])
        } label: {
          Label("Show in Finder", systemImage: "finder")
        }
      }

      if menuConfiguration.copyPath {
        Button {
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(node.url.path(), forType: .string)
        } label: {
          Label("Copy Path", systemImage: "doc.on.clipboard")
        }
      }

      if menuConfiguration.copyRelativePath {
        Button {
          let relativePath = node.url.path().replacingOccurrences(
            of: store.rootNode.url.path() + "/",
            with: ""
          )
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(relativePath, forType: .string)
        } label: {
          Label("Copy Relative Path", systemImage: "doc.on.clipboard.fill")
        }
      }
    #endif
  }
}
