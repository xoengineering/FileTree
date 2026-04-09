import SwiftUI

struct FileTreeRow: View {
  let node: FileTreeNode
  var isSelected: Bool = false
  var isFocused: Bool = false
  var isOpen: Bool = false
  var isModified: Bool = false
  @Binding var isRenaming: Bool
  var onRename: (String) -> Void = { _ in }
  @State private var editingName: String = ""
  @FocusState private var renameFieldFocused: Bool

  var body: some View {
    HStack(spacing: 4) {
      Label {
        if isRenaming {
          TextField("Name", text: $editingName)
            .textFieldStyle(.plain)
            .focused($renameFieldFocused)
            .onSubmit {
              let trimmed = editingName.trimmingCharacters(in: .whitespaces)
              if !trimmed.isEmpty && trimmed != node.name {
                onRename(trimmed)
              }
              isRenaming = false
            }
            .onKeyPress(.escape) {
              isRenaming = false
              return .handled
            }
            .onAppear {
              editingName = node.name
              renameFieldFocused = true
            }
        } else {
          Text(node.name)
            .fontWeight(isFocused ? .bold : .regular)
            .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        }
      } icon: {
        Image(systemName: node.systemImage)
      }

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
