import SwiftUI

struct FileTreeRow: View {
  let node: FileTreeNode
  var isSelected: Bool = false

  var body: some View {
    Label(node.name, systemImage: node.systemImage)
      .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
  }
}
