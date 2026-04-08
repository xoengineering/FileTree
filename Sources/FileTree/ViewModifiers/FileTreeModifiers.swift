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
  public var selection: SelectionMode = .single
  public var sourceControlMode: SourceControlMode = .disabled
  public var sourceControlStyle: SourceControlStyle = SourceControlStyle()
  public var callbacks: FileTreeCallbacks = FileTreeCallbacks()
  public var contextMenu: ContextMenuConfiguration = ContextMenuConfiguration()

  public init() {}
}

// MARK: - Environment key

private struct FileTreeConfigurationKey: EnvironmentKey {
  static let defaultValue = FileTreeConfiguration()
}

extension EnvironmentValues {
  var fileTreeConfiguration: FileTreeConfiguration {
    get { self[FileTreeConfigurationKey.self] }
    set { self[FileTreeConfigurationKey.self] = newValue }
  }
}

// MARK: - View modifiers

extension View {
  public func clickBehavior(
    fileSingleClick: ClickAction? = nil,
    folderSingleClick: ClickAction? = nil,
    fileDoubleClick: ClickAction? = nil,
    folderDoubleClick: ClickAction? = nil,
    selectedLabelClick: ClickAction? = nil,
    enterKey: ClickAction? = nil
  ) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      if let fileSingleClick { config.clickBehavior.fileSingleClick = fileSingleClick }
      if let folderSingleClick { config.clickBehavior.folderSingleClick = folderSingleClick }
      if let fileDoubleClick { config.clickBehavior.fileDoubleClick = fileDoubleClick }
      if let folderDoubleClick { config.clickBehavior.folderDoubleClick = folderDoubleClick }
      if let selectedLabelClick { config.clickBehavior.selectedLabelClick = selectedLabelClick }
      if let enterKey { config.clickBehavior.enterKey = enterKey }
    }
  }

  public func contextMenu(_ configure: @escaping (inout ContextMenuConfiguration) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      configure(&config.contextMenu)
    }
  }

  public func diminishedPatterns(_ patterns: Set<String>) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.diminishedPatterns = patterns
    }
  }

  public func filter(_ enabled: FilterEnabled) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.filter = enabled
    }
  }

  public func filterMatch(
    target: FilterTarget? = nil,
    heuristic: FilterHeuristic? = nil
  ) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      if let target { config.filterTarget = target }
      if let heuristic { config.filterHeuristic = heuristic }
    }
  }

  public func hiddenVisibility(_ visibility: HiddenVisibility) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.hiddenVisibility = visibility
    }
  }

  public func ignorePatterns(_ patterns: Set<String>) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.ignorePatterns = patterns
    }
  }

  public func selection(_ mode: SelectionMode) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.selection = mode
    }
  }

  public func sourceControl(
    _ mode: SourceControlMode,
    style: (() -> SourceControlStyle)? = nil
  ) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.sourceControlMode = mode
      if let style { config.sourceControlStyle = style() }
    }
  }

  public func onFileSelect(_ action: @escaping @Sendable (URL) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.callbacks.onFileSelect = action
    }
  }

  public func onFileOpen(_ action: @escaping @Sendable (URL) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.callbacks.onFileOpen = action
    }
  }

  public func onFileTrash(_ action: @escaping @Sendable (URL) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.callbacks.onFileTrash = action
    }
  }

  public func onFileRename(_ action: @escaping @Sendable (URL, String) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.callbacks.onFileRename = action
    }
  }

  public func onFileMove(_ action: @escaping @Sendable (URL, URL) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.callbacks.onFileMove = action
    }
  }
}
