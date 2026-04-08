import SwiftUI

// MARK: - Click behavior

public enum ClickAction: Sendable, Equatable {
  case expandCollapse
  case noop
  case open
  case rename
  case select
}

public struct ClickBehavior: Sendable, Equatable {
  public var fileSingleClick: ClickAction
  public var folderSingleClick: ClickAction
  public var fileDoubleClick: ClickAction
  public var folderDoubleClick: ClickAction
  public var selectedLabelClick: ClickAction
  public var enterKey: ClickAction

  public init(
    fileSingleClick: ClickAction = .open,
    folderSingleClick: ClickAction = .select,
    fileDoubleClick: ClickAction = .open,
    folderDoubleClick: ClickAction = .expandCollapse,
    selectedLabelClick: ClickAction = .rename,
    enterKey: ClickAction = .rename
  ) {
    self.fileSingleClick = fileSingleClick
    self.folderSingleClick = folderSingleClick
    self.fileDoubleClick = fileDoubleClick
    self.folderDoubleClick = folderDoubleClick
    self.selectedLabelClick = selectedLabelClick
    self.enterKey = enterKey
  }
}

// MARK: - Selection mode

public enum SelectionMode: Sendable {
  case single
  case multiple
}

// MARK: - Hidden visibility

public enum HiddenVisibility: Sendable {
  case diminished
  case hidden
  case visible
}

// MARK: - Filter enabled

public enum FilterEnabled: Sendable {
  case disabled
  case enabled
}

// MARK: - Source control style
// Builder pattern: .badges(), .badgeColors(), .labelColors() each return a new
// SourceControlStyle for use inside the .sourceControl() modifier's style closure.

public struct SourceControlStyle: Sendable {
  public enum BadgeStyle: Sendable {
    case dots
    case letters
    case custom([SourceControlStatus: String])
    case none
  }

  public enum ColorPreset: Sendable {
    case none
    case standard
    case custom([SourceControlStatus: Color])
  }

  public var badges: BadgeStyle = .letters
  public var badgeColors: ColorPreset = .none
  public var labelColors: ColorPreset = .none

  public init() {}

  public func badges(_ style: BadgeStyle?) -> SourceControlStyle {
    var copy = self
    copy.badges = style ?? .none
    return copy
  }

  public func badgeColors(_ preset: ColorPreset?) -> SourceControlStyle {
    var copy = self
    copy.badgeColors = preset ?? .none
    return copy
  }

  public func labelColors(_ preset: ColorPreset?) -> SourceControlStyle {
    var copy = self
    copy.labelColors = preset ?? .none
    return copy
  }
}

// MARK: - Context menu configuration

public struct ContextMenuConfiguration: Sendable {
  public var copyPath: Bool = true
  public var copyRelativePath: Bool = true
  public var newFile: Bool = true
  public var newFolder: Bool = true
  public var rename: Bool = true
  public var revealInFinder: Bool = true
  public var trash: Bool = true

  public init() {}
}

// MARK: - Callbacks

public struct FileTreeCallbacks: Sendable {
  public var onFileSelect: (@Sendable (URL) -> Void)?
  public var onFileOpen: (@Sendable (URL) -> Void)?
  public var onFileTrash: (@Sendable (URL) -> Void)?
  public var onFileRename: (@Sendable (URL, String) -> Void)?
  public var onFileMove: (@Sendable (URL, URL) -> Void)?

  public init() {}
}

// MARK: - Configuration

public struct FileTreeConfiguration: Sendable {
  public var clickBehavior: ClickBehavior = ClickBehavior()
  public var diminishedPatterns: Set<String> = []
  public var filter: FilterEnabled = .enabled
  public var filterTarget: FilterTarget = .both
  public var filterHeuristic: FilterHeuristic = .fuzzy
  public var hiddenVisibility: HiddenVisibility = .hidden
  public var ignorePatterns: Set<String> = FileTreeDefaults.ignorePatterns
  public var prefetchBudget: Int = 500
  public var selection: SelectionMode = .single
  public var sourceControlMode: SourceControlMode = .auto
  public var sourceControlStyle: SourceControlStyle = SourceControlStyle()
  public var callbacks: FileTreeCallbacks = FileTreeCallbacks()
  public var contextMenu: ContextMenuConfiguration = ContextMenuConfiguration()

  public init() {}
}

// MARK: - Modifiers (scoped to FileTree, not View)

extension FileTree {
  public func clickBehavior(
    fileSingleClick: ClickAction? = nil,
    folderSingleClick: ClickAction? = nil,
    fileDoubleClick: ClickAction? = nil,
    folderDoubleClick: ClickAction? = nil,
    selectedLabelClick: ClickAction? = nil,
    enterKey: ClickAction? = nil
  ) -> FileTree {
    var copy = self
    if let fileSingleClick { copy.config.clickBehavior.fileSingleClick = fileSingleClick }
    if let folderSingleClick { copy.config.clickBehavior.folderSingleClick = folderSingleClick }
    if let fileDoubleClick { copy.config.clickBehavior.fileDoubleClick = fileDoubleClick }
    if let folderDoubleClick { copy.config.clickBehavior.folderDoubleClick = folderDoubleClick }
    if let selectedLabelClick { copy.config.clickBehavior.selectedLabelClick = selectedLabelClick }
    if let enterKey { copy.config.clickBehavior.enterKey = enterKey }
    return copy
  }

  public func contextMenu(_ configure: (inout ContextMenuConfiguration) -> Void) -> FileTree {
    var copy = self
    configure(&copy.config.contextMenu)
    return copy
  }

  public func diminishedPatterns(_ patterns: Set<String>) -> FileTree {
    var copy = self
    copy.config.diminishedPatterns = patterns
    return copy
  }

  public func filter(_ enabled: FilterEnabled) -> FileTree {
    var copy = self
    copy.config.filter = enabled
    return copy
  }

  public func filterMatch(
    target: FilterTarget? = nil,
    heuristic: FilterHeuristic? = nil
  ) -> FileTree {
    var copy = self
    if let target { copy.config.filterTarget = target }
    if let heuristic { copy.config.filterHeuristic = heuristic }
    return copy
  }

  public func hiddenVisibility(_ visibility: HiddenVisibility) -> FileTree {
    var copy = self
    copy.config.hiddenVisibility = visibility
    return copy
  }

  public func ignorePatterns(_ patterns: Set<String>) -> FileTree {
    var copy = self
    copy.config.ignorePatterns = patterns
    return copy
  }

  public func prefetchBudget(_ count: Int) -> FileTree {
    var copy = self
    copy.config.prefetchBudget = count
    return copy
  }

  public func selection(_ mode: SelectionMode) -> FileTree {
    var copy = self
    copy.config.selection = mode
    return copy
  }

  public func sourceControl(
    _ mode: SourceControlMode,
    style: (() -> SourceControlStyle)? = nil
  ) -> FileTree {
    var copy = self
    copy.config.sourceControlMode = mode
    if let style { copy.config.sourceControlStyle = style() }
    return copy
  }

  public func onFileSelect(_ action: @escaping @Sendable (URL) -> Void) -> FileTree {
    var copy = self
    copy.config.callbacks.onFileSelect = action
    return copy
  }

  public func onFileOpen(_ action: @escaping @Sendable (URL) -> Void) -> FileTree {
    var copy = self
    copy.config.callbacks.onFileOpen = action
    return copy
  }

  public func onFileTrash(_ action: @escaping @Sendable (URL) -> Void) -> FileTree {
    var copy = self
    copy.config.callbacks.onFileTrash = action
    return copy
  }

  public func onFileRename(_ action: @escaping @Sendable (URL, String) -> Void) -> FileTree {
    var copy = self
    copy.config.callbacks.onFileRename = action
    return copy
  }

  public func onFileMove(_ action: @escaping @Sendable (URL, URL) -> Void) -> FileTree {
    var copy = self
    copy.config.callbacks.onFileMove = action
    return copy
  }
}
