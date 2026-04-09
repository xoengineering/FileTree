import FileTree
import SwiftUI

@main
struct FileTreeDemoApp: App {
  @State private var rootURL: URL?

  var body: some Scene {
    WindowGroup {
      NavigationSplitView {
        if let rootURL {
          FileTree(root: rootURL)
            .frame(minWidth: 250)
        } else {
          ContentUnavailableView(
            "No Folder Selected",
            systemImage: "folder",
            description: Text("Open a folder to browse its file tree.")
          )
        }
      } detail: {
        ContentUnavailableView(
          "Select a File",
          systemImage: "doc",
          description: Text("Choose a file from the sidebar.")
        )
      }
      .frame(minWidth: 700, minHeight: 500)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Open Folder…") {
            let panel = NSOpenPanel()
            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.allowsMultipleSelection = false
            if panel.runModal() == .OK {
              rootURL = panel.url
            }
          }
        }
      }
    }
  }
}
