import Foundation
import SwiftUI

// MARK: - Match heuristics

public enum FilterHeuristic: Sendable {
  case fuzzy
  case lexical
}

public enum FilterTarget: Sendable {
  case both
  case fileNames
  case folderNames
}

enum FilterMatch {
  static func matches(_ name: String, query: String, heuristic: FilterHeuristic) -> Bool {
    guard !query.isEmpty else { return true }

    let loweredName = name.lowercased()
    let loweredQuery = query.lowercased()

    switch heuristic {
    case .fuzzy:
      return fuzzyMatch(loweredName, query: loweredQuery)
    case .lexical:
      return lexicalMatch(loweredName, query: loweredQuery)
    }
  }

  private static func fuzzyMatch(_ name: String, query: String) -> Bool {
    var nameIndex = name.startIndex
    var queryIndex = query.startIndex

    while nameIndex < name.endIndex && queryIndex < query.endIndex {
      if name[nameIndex] == query[queryIndex] {
        queryIndex = query.index(after: queryIndex)
      }
      nameIndex = name.index(after: nameIndex)
    }

    return queryIndex == query.endIndex
  }

  private static func lexicalMatch(_ name: String, query: String) -> Bool {
    name.contains(query)
  }
}

// MARK: - Interaction mode

public enum InteractionMode: Sendable {
  case normal
  case rename
  case filter
}

// MARK: - Filter field view

struct FileTreeFilterField: View {
  @Binding var query: String
  @FocusState private var isFocused: Bool
  var onSubmit: () -> Void = {}
  var onCancel: () -> Void = {}

  var body: some View {
    TextField("Filter", text: $query)
      .textFieldStyle(.roundedBorder)
      .focused($isFocused)
      .focusable(false)
      .onSubmit {
        onSubmit()
        isFocused = false
      }
      .onKeyPress(.escape) {
        onCancel()
        isFocused = false
        return .handled
      }
      .onTapGesture {
        isFocused = true
      }
      .padding(.horizontal, 8)
      .padding(.vertical, 4)
  }
}
