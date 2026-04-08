# Changelog

## [Unreleased]

### Phase 1 — Core tree rendering
- `FileTreeNode` — `@Observable`, `@MainActor`, `Identifiable` model with URL, name, isFolder, isExpanded, children.
- `FileTreeStore` — `@Observable` store with lazy directory enumeration via `FileSystemActor`.
- `FileTree` — SwiftUI view using `List(children:)` with budget-based breadth-first prefetch on appear (default 500 items).
- `FileTreeRow` — default row view with `Label` (icon + filename).
- Default sort: folders first, then alphabetical via `localizedStandardCompare`.
- Default ignore patterns: `.git`, `.DS_Store`, `.build`, `.swiftpm`, `build`.
- Icon inference from `UTType` (Swift, source code, text, image, PDF, JSON, generic).

### Phase 2 — Interactivity
- Selection state (`selectedNode`) with `select()`/`deselect()`.
- File mutations: `trashNode()`, `renameNode()`, `createFile()`, `createFolder()`.
- Multi-level undo for rename and move operations via `UndoManager` (wired from SwiftUI environment).
- Right-click context menu: new folder, new file, rename, trash, reveal in Finder, copy path, copy relative path.
- `ContextMenuConfiguration` — each default menu item individually disableable by host app.

### Phase 3 — File watching
- `FileSystemWatcher` using `DispatchSource.makeFileSystemObjectSource` with 100ms debounce.
- Store integration: auto-watches loaded directories, refreshes on external filesystem changes.
- `toggleExpansion()` starts/stops watchers as folders expand/collapse.

### Phase 4 — Drag and drop
- `Transferable` conformance on `FileTreeNode`.
- `DropValidation` — prevents dropping folder into itself or descendant.
- `moveNode()` — filesystem move with tree update.

### Phase 5 — Filter field
- `FileTreeFilterField` with live-as-you-type filtering.
- `FilterMatch` — fuzzy (subsequence) and lexical (contiguous) matching.
- `InteractionMode` state machine: normal, rename, filter.
- Expansion state snapshot/restore on enter/exit filter mode.
- Ancestor expansion when opening a file from filter results.

### Phase 6 — File state indicators
- `openFiles`, `focusedFile`, `modifiedFiles` bindings on the store.
- Visual treatment: bold for focused, dot for modified, subtle dot for open-but-not-focused.

### Phase 7 — Source control status
- `SourceControlProvider` protocol with `GitSourceControlProvider` implementation (via SwiftGitX/libgit2).
- `SourceControlStatus` enum with priority ordering for folder rollup.
- `FolderRollup` — recursive rollup showing most important descendant status.
- Auto-detection: walks up from root looking for `.git/`, `.jj/`, `.svn/`.
- `refreshSourceControl()` on the store.

### Phase 8 — Configuration API
- Configuration via `FileTreeConfiguration`, with modifiers scoped to `FileTree` (not `View`).
- View modifiers: `.clickBehavior()`, `.diminishedPatterns()`, `.filter()`, `.filterMatch()`, `.hiddenVisibility()`, `.ignorePatterns()`, `.selection()`, `.sourceControl()`.
- Callback modifiers: `.onFileSelect()`, `.onFileOpen()`, `.onFileTrash()`, `.onFileRename()`, `.onFileMove()`.
- `ClickBehavior` with per-action defaults and `ClickAction` enum; no named templates.
- `.clickBehavior()` view modifier accepts individual action overrides.
- `SourceControlStyle` builder: `.badges()`, `.badgeColors()`, `.labelColors()`.
- File state convenience modifiers: `.openFiles()`, `.focusedFile()`, `.modifiedFiles()`.

### Phase 9 — Edge cases and polish
- Symlink detection on `FileTreeNode` (`isSymlink` property, distinct icons).
- Accessibility labels on `FileTreeRow` (file type, name, state).
- Graceful error handling in `loadChildren` (catches and returns empty on failure).
