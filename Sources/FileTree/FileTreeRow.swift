import SwiftUI

struct FileTreeRow: View {
  let node: FileTreeNode
  var isSelected: Bool = false
  var isFocused: Bool = false
  var isOpen: Bool = false
  var isModified: Bool = false

  var body: some View {
    HStack(spacing: 4) {
      Label(node.name, systemImage: node.systemImage)
        .fontWeight(isFocused ? .bold : .regular)
        .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))

      if isModified {
        Circle()
          .fill(.secondary)
          .frame(width: 6, height: 6)
      }

      Spacer()

      if isOpen && !isFocused {
        Circle()
          .fill(.tertiary)
          .frame(width: 5, height: 5)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilityLabel)
  }

  private var accessibilityLabel: String {
    var parts = [node.isFolder ? "Folder" : "File", node.name]
    if isModified { parts.append("modified") }
    if isFocused { parts.append("focused") }
    if isOpen { parts.append("open") }
    if node.isSymlink { parts.append("symbolic link") }
    return parts.joined(separator: ", ")
  }
}
