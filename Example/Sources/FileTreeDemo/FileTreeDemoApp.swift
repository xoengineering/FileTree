import AppKit
import FileTree
import SwiftUI

@main
struct FileTreeDemoApp: App {
  // TODO: remove hardcoded path after iteration is done
  @State private var rootURL: URL? = {
    let url = URL(filePath: #filePath)
      .deletingLastPathComponent()  // FileTreeDemo/
      .deletingLastPathComponent()  // Sources/
      .deletingLastPathComponent()  // Example/
      .appending(path: "SampleRailsApp")
    print("[demo] Root URL: \(url.path())")
    print("[demo] Exists: \(FileManager.default.fileExists(atPath: url.path()))")
    return url
  }()

  // Swift package executables don't get a Dock icon or menu bar by default.
  // This forces the app to behave like a regular macOS app.
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate()
  }

  var body: some Scene {
    WindowGroup {
      NavigationSplitView {
        if let rootURL {
          FileTree(root: rootURL)
            .onFileSelect { url in print("Selected: \(url.lastPathComponent)") }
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
