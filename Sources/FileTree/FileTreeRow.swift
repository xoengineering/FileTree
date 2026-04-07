import SwiftUI

struct FileTreeRow: View {
  let node: FileTreeNode

  var body: some View {
    Label(node.name, systemImage: node.systemImage)
  }
}
