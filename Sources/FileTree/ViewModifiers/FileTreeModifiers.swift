import SwiftUI

// MARK: - Click behavior

public enum ClickAction: Sendable {
  case expandCollapse
  case noop
  case open
  case rename
  case select
}

public struct ClickBehavior: Sendable {
  public let fileSingleClick: ClickAction
  public let folderSingleClick: ClickAction
  public let fileDoubleClick: ClickAction
  public let folderDoubleClick: ClickAction
  public let selectedLabelClick: ClickAction
  public let enterKey: ClickAction

  public static let finder = ClickBehavior(
    fileSingleClick: .select,
    folderSingleClick: .select,
    fileDoubleClick: .open,
    folderDoubleClick: .expandCollapse,
    selectedLabelClick: .rename,
    enterKey: .rename
  )

  public static let editor = ClickBehavior(
    fileSingleClick: .open,
    folderSingleClick: .expandCollapse,
    fileDoubleClick: .open,
    folderDoubleClick: .expandCollapse,
    selectedLabelClick: .noop,
    enterKey: .rename
  )

  public static func custom(
    fileSingleClick: ClickAction = .select,
    folderSingleClick: ClickAction = .select,
    fileDoubleClick: ClickAction = .open,
    folderDoubleClick: ClickAction = .expandCollapse,
    selectedLabelClick: ClickAction = .rename,
    enterKey: ClickAction = .rename
  ) -> ClickBehavior {
    ClickBehavior(
      fileSingleClick: fileSingleClick,
      folderSingleClick: folderSingleClick,
      fileDoubleClick: fileDoubleClick,
      folderDoubleClick: folderDoubleClick,
      selectedLabelClick: selectedLabelClick,
      enterKey: enterKey
    )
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

// MARK: - Callbacks

public struct FileTreeCallbacks: Sendable {
  public var onFileSelect: (@Sendable (URL) -> Void)?
  public var onFileOpen: (@Sendable (URL) -> Void)?
  public var onFileDelete: (@Sendable (URL) -> Void)?
  public var onFileRename: (@Sendable (URL, String) -> Void)?
  public var onFileMove: (@Sendable (URL, URL) -> Void)?

  public init() {}
}

// MARK: - Configuration

public struct FileTreeConfiguration: Sendable {
  public var clickBehavior: ClickBehavior = .finder
  public var filter: FilterEnabled = .enabled
  public var filterTarget: FilterTarget = .both
  public var filterHeuristic: FilterHeuristic = .fuzzy
  public var hiddenVisibility: HiddenVisibility = .hidden
  public var ignorePatterns: Set<String> = FileTreeDefaults.ignorePatterns
  public var selection: SelectionMode = .single
  public var sourceControlMode: SourceControlMode = .disabled
  public var sourceControlStyle: SourceControlStyle = SourceControlStyle()
  public var callbacks: FileTreeCallbacks = FileTreeCallbacks()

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
  public func clickBehavior(_ behavior: ClickBehavior) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.clickBehavior = behavior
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

  public func onFileDelete(_ action: @escaping @Sendable (URL) -> Void) -> some View {
    transformEnvironment(\.fileTreeConfiguration) { config in
      config.callbacks.onFileDelete = action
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
