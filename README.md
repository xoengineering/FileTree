# FileTree

A convention-over-configuration SwiftUI component for adding a file/folder tree sidebar to macOS apps.

**Minimum requirements:** macOS 26.4, Swift 6.3

**Platform intent:** macOS is the primary target. iPadOS support is a future goal. No iPad-specific work is needed up front, but prefer cross-platform SwiftUI APIs over macOS-only ones when the cost is equal, to avoid making iPadOS adoption harder later.

## Usage

The simple case is one line:

```swift
import FileTree

NavigationSplitView {
    FileTree(root: projectURL)
} detail: {
    EditorView()
}
```

That gives you: a fully functional, live-updating, drag-and-drop file tree with sane defaults and zero configuration.

## Design Philosophy

Inspired by Rails' convention over configuration. The 80% use case (document-based Mac app with a sidebar) should require zero configuration. You only start customizing when you deviate from the defaults.

## Default Behaviors (Convention)

These all work out of the box with no configuration:

- **Single-click** selects a file or folder
- **Single-click label on already-selected item** enters inline rename mode
- **Double-click** opens a file in the host app / expands or collapses a folder
- **Enter key** toggles rename mode — enters rename when selected, confirms and saves when renaming
- **Escape key** exits rename mode, discards changes
- **Disclosure triangles** expand/collapse folders (independent of click behavior)
- **Right-click** context menu on files and folders: rename, delete, new file, new folder, reveal in Finder
- **Drag and drop** to move files/folders within the tree (real filesystem operations, with undo support via Cmd+Z)
- **Folders sorted first**, then alphabetical
- **Icons inferred from UTType** automatically
- **File watching** keeps tree in sync with disk changes
- **Lazy loading** with 1-2 levels prefetched ahead for responsiveness
- **Single selection** mode

### Default Hidden Patterns

These are hidden by default: `.git`, `.DS_Store`, `build/`, `.build/`, `.swiftpm/`

### Three-State Visibility

Files matching ignore patterns have three states:

| State | Behavior |
|-------|----------|
| **Hidden** (default) | Not shown |
| **Diminished** | Shown with reduced opacity |
| **Visible** | Shown normally |

### Click Behavior Templates

FileTree ships with two named click behavior templates and a fully custom escape hatch. The default is `.finder`.

Each row in the tree has three distinct hit zones: the **icon**, the **label** (filename text), and the **row frame** (full background area). In most templates, icon and row frame behave identically — the label is the special case because clicking it on an already-selected item can trigger inline rename.

```swift
FileTree(root: projectURL)
    .clickBehavior(.finder)   // default
```

#### `.finder` (default)

Matches native macOS app conventions used by Finder, Xcode, TextMate, Mail, Photos, Safari bookmarks, Final Cut Pro, and most AppKit-based Mac apps.

Single-click selects. Double-click opens. Clicking the label of an already-selected item enters inline rename mode. Enter key toggles rename (enters rename when selected, confirms and saves when renaming). Escape discards rename changes.

This is the right default for most Mac apps, especially document-based apps with tabbed editors.

#### `.editor`

Matches the pattern used by cross-platform code editors like Zed and VS Code, as well as some media apps like GarageBand, Logic Pro, and Music.

Single-click immediately opens the file in the host app — there's no separate "select then open" step. Single-clicking a folder expands or collapses it. Both single-click and double-click trigger callbacks (`onFileOpen`), so the host app can distinguish between them if needed (e.g., for preview-then-pin tab behavior). Inline rename via label click is disabled to avoid accidental renames when rapidly clicking through files. Rename is still available via Enter key and context menu.

This template prioritizes speed of navigation over explicit selection. It works well when browsing files is the primary interaction and batch selection isn't needed.

#### Behavior comparison

| Action | `.finder` (default) | `.editor` |
|--------|-------------------|-----------|
| Single-click file | Select | Open |
| Single-click folder | Select | Expand/collapse |
| Double-click file | Open | Open |
| Double-click folder | Expand/collapse | Expand/collapse |
| Click label (already selected) | Enter rename | No-op |
| Enter key (selected) | Enter rename | Enter rename |
| Enter key (renaming) | Confirm rename | Confirm rename |
| Escape (renaming) | Discard rename | Discard rename |

All templates share the same behavior for: disclosure triangles (always expand/collapse), right-click context menus, drag and drop, and Cmd+Z undo.

#### `.custom`

For full per-action control when none of the named templates fit:

```swift
FileTree(root: projectURL)
    .clickBehavior(
        .custom(
            fileSingleClick: .select,
            folderSingleClick: .select,
            fileDoubleClick: .open,
            folderDoubleClick: .expandCollapse,
            selectedLabelClick: .rename,
            enterKey: .rename
        )
    )
```

Each parameter accepts an action enum (`.select`, `.open`, `.expandCollapse`, `.rename`, `.noop`). This lets you mix and match behaviors from different templates or define entirely novel interaction patterns.

### Filter Field

FileTree includes a built-in filter field at the top of the tree. Enabled by default. As the user types, the tree narrows to show only matching items.

#### Interaction State Machine

The tree has three mutually exclusive interaction modes. Each redefines what Enter and Escape do:

| Mode | Enter | Escape |
|------|-------|--------|
| **Normal** | Enter rename mode | — |
| **Rename** | Confirm rename, exit to normal | Discard changes, exit to normal |
| **Filter** | Open selected result, exit to normal | Clear filter, exit to normal |

Clicking into the filter field enters filter mode. The tree filters live as the user types. Up/down arrow keys move selection through the filtered results. The topmost result is selected by default as results narrow.

#### Filter Options

- **Match target**: file names, folder names, or both. Default: both.
- **Match heuristic**: `.fuzzy` (default) or `.lexical` (strict left-to-right character matching, no skips).

```swift
FileTree(root: projectURL)
    .filter(.disabled)                          // hide the filter field entirely
    .filterMatch(target: .fileNames)             // only match file names
    .filterMatch(heuristic: .lexical)            // strict matching
```

#### Expansion State Restoration

When the user enters filter mode, FileTree snapshots the current expansion state of the tree (which folders are expanded, which are collapsed).

The filtered view shows matching results with enough path context to identify them (e.g., `config/routes.rb`).

When exiting filter mode (via Enter or Escape), the tree restores the pre-filter expansion state exactly — previously expanded folders stay expanded, previously collapsed folders stay collapsed.

**If a file was opened via Enter**, the tree additionally expands every ancestor folder of that file, even if those ancestors were collapsed before filtering. The opened file is selected and visible in its full hierarchy.

Example: in a Rails project with all top-level folders collapsed, the user filters for `route`, then presses Enter on `config/routes.rb`. The tree restores all other folders to their collapsed state, but `config/` is now expanded to reveal the selected `routes.rb`. If the file were deeper — say `app/models/user.rb` — then both `app/` and `models/` would be expanded to show `user.rb`.

The resulting expansion state is: `(snapshot before filter) + (ancestors of opened file)`.

This means `FileTreeStore` needs to hold an expansion state snapshot (captured on entering filter mode, discarded on exit). This is a lightweight operation — it's just a `Set<URL>` of expanded folder URLs.

### File State Indicators

The host app can tell FileTree about the state of files to get visual indicators in the tree. These are inbound bindings — the host app provides the data, FileTree renders the indicators.

```swift
FileTree(root: projectURL)
    .openFiles(openTabURLs)         // Set<URL> — files currently open in tabs
    .focusedFile(activeTabURL)       // URL? — the currently focused/active tab
    .modifiedFiles(unsavedURLs)      // Set<URL> — files with unsaved changes
```

**Default visual treatment** (all configurable via custom row content):

| State | Indicator |
|-------|-----------|
| Open in a tab | Dot or subtle highlight (distinguishes "open but not visible" from "not open") |
| Focused tab | Bold label or accent-colored highlight |
| Unsaved changes | Modified indicator (dot or bullet beside the filename, matching Xcode's convention) |

These compose — a file can be open, focused, and modified simultaneously. When no bindings are provided, no indicators are shown and the tree renders plain.

### Source Control Status

FileTree can optionally detect and display source control status for files and folders. Disabled by default — opt in with:

```swift
FileTree(root: projectURL)
    .sourceControl(.auto)     // auto-detect .git, .jj, .svn, etc.
    .sourceControl(.git)      // explicitly use git
    .sourceControl(.disabled) // default — no source control awareness
```

When enabled, FileTree runs the equivalent of `git status` (or the appropriate source control command) and annotates files and folders in the tree.

#### Statuses

| Status | Description |
|--------|-------------|
| Modified | File has uncommitted changes |
| Added/staged | File has been `git add`ed |
| Untracked | New file not yet tracked by source control |
| Deleted | File has been removed |
| Conflict | Merge conflict |
| Renamed | File has been renamed |
| Submodule | Repository contains another subrepository |
| Typechange | File changed from symlink to regular file or vice versa |
| Ignored | File matches source control ignore rules (follows the three-state visibility settings: hidden/diminished/visible) |

#### Visual Style

Source control status is displayed through four independent visual layers — **badges**, **badge colors**, **label colors**, and **icon overlays** — configured via a scoped `Style()` builder inside the `.sourceControl()` modifier. Each layer is optional. Use none, one, or any combination.

Badge colors and label colors are separate because you might want colored badges with normal filename text, or vice versa, or both. This avoids the ambiguity of a single "colors" setting.

When source control is enabled with no explicit style block, the default is Xcode-style letter badges only (no colors on anything, no icon overlays).

```swift
// Default — Xcode style (letter badges only)
FileTree(root: projectURL)
    .sourceControl(.auto)

// Equivalent to:
FileTree(root: projectURL)
    .sourceControl(.auto) {
        Style()
            .badges(.letters)
    }
```

`Style` is scoped inside the `.sourceControl()` block — it resolves to `FileTree.SourceControlConfiguration.Style` and won't collide with anything else. You'll never see bare `Style()` outside a `.sourceControl()` closure.

**Badges** — a text character or SF Symbol, right-aligned in the row (à la Xcode/CodeEdit):

```swift
.badges(.letters)    // A, M, D, U, C, R, S, T (default when source control enabled)
.badges(.dots)       // • for all statuses
.badges(nil)         // no badges

// Custom per-status — string values
.badges([
    .modified: "M",
    .added: "A",
    .untracked: "?",
    .deleted: "D",
    .conflict: "!",
    .renamed: "R",
    .submodule: "S",
    .typechange: "T",
])

// Custom per-status — SF Symbols
.badges([
    .added: Image(systemName: "plus.circle.fill"),
    .conflict: Image(systemName: "exclamationmark.triangle.fill"),
    // ...
])
```

**Badge colors** — tint the badge character/symbol/dot itself. Off by default (badges render in the default text color):

```swift
.badgeColors(.standard)   // warm for modified, green for untracked, red for conflict, etc.
.badgeColors(nil)          // default — no badge color, uses default text color

// Custom per-status
.badgeColors([
    .modified: .orange,
    .added: .blue,
    .untracked: .green,
    .conflict: .red,
])
```

**Label colors** — tint the filename text (à la Zed/VS Code). Off by default:

```swift
.labelColors(.standard)   // same palette as badgeColors, applied to the filename
.labelColors(nil)          // default — no label color changes

// Custom per-status
.labelColors([
    .modified: .orange,
    .added: .blue,
    .untracked: .green,
    .deleted: .red,
    .conflict: .red,
])
```

**Icon overlays** — small indicator on the corner of the file icon (à la TextMate). Off by default:

```swift
.iconOverlays([
    .added: Image(systemName: "plus.circle.fill"),
    .modified: Image(systemName: "pencil.circle.fill"),
    // ...
])
.iconOverlays(nil)   // default — no overlays
```

All four layers compose independently via chaining on `Style()`. Examples matching existing editors:

**Xcode style** (letter badges, no colors — the default):

```swift
FileTree(root: projectURL)
    .sourceControl(.auto)
```

**VS Code style** (letter badges + colored filenames):

```swift
FileTree(root: projectURL)
    .sourceControl(.auto) {
        Style()
            .badges(.letters)
            .labelColors(.standard)
    }
```

**Sublime style** (colored dots, no filename color):

```swift
FileTree(root: projectURL)
    .sourceControl(.auto) {
        Style()
            .badges(.dots)
            .badgeColors(.standard)
    }
```

**Zed style** (colored filenames only, no badges):

```swift
FileTree(root: projectURL)
    .sourceControl(.auto) {
        Style()
            .badges(nil)
            .labelColors(.standard)
    }
```

**TextMate style** (icon overlays only):

```swift
FileTree(root: projectURL)
    .sourceControl(.auto) {
        Style()
            .badges(nil)
            .iconOverlays([
                .modified: Image(systemName: "pencil.circle.fill"),
                .added: Image(systemName: "plus.circle.fill"),
                // ...
            ])
    }
```

**Kitchen sink** (all four layers):

```swift
FileTree(root: projectURL)
    .sourceControl(.auto) {
        Style()
            .badges(.letters)
            .badgeColors(.standard)
            .labelColors(.standard)
            .iconOverlays([.conflict: Image(systemName: "exclamationmark.triangle.fill")])
    }
```

#### Folder-Level Rollup

A folder shows a status indicator if any of its descendants have uncommitted changes. This matches how Xcode and other IDEs show a modification badge on a folder when something inside it has changed. The indicator reflects the "most important" child status (conflict > modified > untracked > clean).

#### Implementation Notes

- Source control status is refreshed on file system change events (piggybacks on the existing `FileSystemWatcher`)
- Status queries run on the `FileSystemActor` to avoid blocking the UI
- Results are cached and incrementally updated — not a full `git status` on every change
- The source control provider is a protocol (`SourceControlProvider`) so third-party tools can be supported by conforming to it
- `.auto` detection walks up from the root URL looking for `.git/`, `.jj/`, `.svn/`, etc.

## Configuration (Escape Hatches)

Override any default when you need to:

```swift
FileTree(root: projectURL)
    .clickBehavior(.editor)
    .sort(by: myComparator)
    .ignorePatterns([".env", "node_modules/"])
    .hiddenVisibility(.diminished)
    .selection(.multiple)
    .filter(.enabled)                            // default; .disabled to hide
    .filterMatch(target: .both, heuristic: .fuzzy) // defaults
    .openFiles(openTabURLs)                       // files open in tabs
    .focusedFile(activeTabURL)                    // currently active tab
    .modifiedFiles(unsavedURLs)                   // unsaved changes
    .sourceControl(.auto) {                                  // source control detection
        Style()
            .badges(.letters)                              // default when enabled
            .badgeColors(.standard)                        // opt-in badge tinting
            .labelColors(.standard)                        // opt-in filename tinting
    }
    .rowContent { item in
        // completely custom row view
    }
    .onFileSelect { url in }
    .onFileOpen { url in }
    .onFileDelete { url in }
    .onFileRename { url, newName in }
    .onFileMove { source, destination in }
    .contextMenu { item in
        // additional context menu items (appended to defaults)
    }
```

## Architecture

### Package Structure

```
FileTree/
├── Package.swift
├── Sources/
│   └── FileTree/
│       ├── FileTree.swift            // Public View API
│       ├── FileTreeNode.swift            // @Observable tree node model
│       ├── FileTreeStore.swift           // @Observable store, owns the tree
│       ├── FileSystemWatcher.swift       // DispatchSource-based file watching
│       ├── FileTreeDefaults.swift        // Default ignore patterns, sort, etc.
│       ├── FileTreeRow.swift             // Default row view (icon + label)
│       ├── FileTreeDragDrop.swift        // Drag and drop handling
│       ├── FileTreeContextMenu.swift     // Default context menu
│       ├── FileTreeFilter.swift          // Filter field, fuzzy/lexical matching
│       ├── SourceControlProvider.swift   // Source control protocol + git/jj/svn implementations
│       └── ViewModifiers/
│           └── FileTreeModifiers.swift   // All view modifiers (.clickBehavior, .filter, etc.)
└── Tests/
    └── FileTreeTests/
```

Zero external dependencies.

### Key Types

**`FileTreeNode`** — `@Observable`, `Identifiable`. Represents one file or folder. Holds URL, children (optional, lazy-loaded), expansion state, visibility state, file state (open/focused/modified), and source control status. Conforms to `Transferable` for drag and drop.

**`FileTreeStore`** — `@Observable`. Owns the root node, manages the tree lifecycle, handles filesystem watching, prefetching, and mutation operations (move, rename, delete with undo). Actor-isolated filesystem work to satisfy Swift 6.2 strict concurrency.

**`FileSystemWatcher`** — Wraps `DispatchSource.makeFileSystemObjectSource`. Watches expanded directories. Coalesces rapid changes (e.g. `git checkout`) to avoid thrashing the view hierarchy.

**`FileTree`** — The public `View`. Thin wrapper around `List(children:)` backed by the store. Applies view modifiers for configuration.

### Concurrency Strategy

`FileManager` is synchronous, Swift 6.2 strict concurrency is not optional. Plan:

- File enumeration and mutations run on a dedicated actor (`FileSystemActor`)
- `FileTreeStore` is `@MainActor` (it drives the UI)
- Store receives updates from the actor via async sequences
- Prefetching is cooperative — cancels in-flight work when a node collapses

### Drag and Drop

- Uses `Transferable` conformance on `FileTreeNode`
- Drop target validation: can't drop a folder into itself, can't drop into a file
- Actual move is via `FileManager.moveItem(at:to:)` on the file system actor
- Registers with `UndoManager` for Cmd+Z support
- Visual feedback: insertion indicator between items, highlight on valid folder targets

### File Watching

- Only watches currently-expanded directories (not the entire tree)
- Starts/stops watchers as nodes expand/collapse
- Coalesces events with a short debounce (~100ms) to handle bulk changes
- Falls back to polling if DispatchSource isn't available (edge case)

## Implementation Plan

### Phase 1 — Core tree rendering
- `FileTreeNode` model
- `FileTreeStore` with lazy enumeration
- `FileTree` rendering with `List(children:)`
- Basic icon inference from UTType
- Folders-first alphabetical sort

### Phase 2 — Interactivity
- Single-click to open (file) / select (folder)
- Right-click context menu (rename, delete, new file/folder, reveal in Finder)
- Selection state management
- Undo support for destructive operations

### Phase 3 — File watching
- `FileSystemWatcher` implementation
- Watch management tied to expansion state
- Event coalescing
- Prefetch 1-2 levels ahead on expand

### Phase 4 — Drag and drop
- `Transferable` conformance
- Drop validation
- Filesystem move operations
- Visual drop indicators
- UndoManager integration

### Phase 5 — Filter field
- Filter field UI with live-as-you-type filtering
- Fuzzy and lexical match heuristics
- Interaction state machine (normal/filter/rename mode switching)
- Expansion state snapshot and restoration
- Ancestor expansion on Enter-to-open

### Phase 6 — File state indicators
- Open/focused/modified bindings from host app
- Default visual treatment for each state
- Composing multiple states on a single row

### Phase 7 — Source control status
- `SourceControlProvider` protocol
- Git implementation (status parsing, incremental refresh)
- File-level status badges and colors
- Folder-level rollup (most important child status)
- Auto-detection of source control type from root URL
- Stretch: jj and svn implementations

### Phase 8 — Configuration API
- Click behavior templates (`.finder`, `.editor`, `.custom`)
- Filter options (match target, heuristic, disable)
- File state and source control view modifiers
- View modifiers for all escape hatches
- Custom row content
- Custom sort, ignore patterns
- Three-state visibility (hidden/diminished/visible)
- Multi-select mode

### Phase 9 — Edge cases and polish
- Symlink handling
- Permission errors (graceful degradation)
- Performance testing on large directories (node_modules, .git)
- Accessibility (VoiceOver, keyboard navigation)
- Animation tuning for expand/collapse/move

## Unspecced / TBD

These areas are acknowledged but not yet fully designed. They should be specced during or before the relevant implementation phase.

### Drag and Drop

- **Visual feedback during drag**: What does the drag preview look like? Just the filename, or icon + filename? What about multi-file drag (if multi-select is enabled)?
- **Drop indicators**: Insertion line between items for reordering within a folder? Highlight on a folder to indicate "drop inside"? What about dropping on a collapsed folder — does it auto-expand after a hover delay?
- **External drag out**: Dragging a file/folder out of the FileTree and into another app (Finder, Mail, etc.) should provide a file promise (`NSFilePromiseProvider`). What about dragging into the FileTree from an external app?
- **Drop validation edge cases**: Dropping a folder into one of its own descendants. Dropping onto a file (should it drop into the file's parent folder, or reject?). Dropping when the destination has a name conflict.
- **Undo granularity**: If multiple files are dragged and moved at once, is that one undo operation or many?

### Context Menu

- **Default items**: Rename, Delete, New File, New Folder, Reveal in Finder. Should "Duplicate" be a default?
- **File vs folder menus**: Should the context menu differ? Folders might get "New File Inside" and "New Folder Inside", files might get "Open With..." or "Copy Path".
- **Custom item composition**: Do custom items from `.contextMenu` append to the defaults, prepend, or replace? Is there a way to remove specific default items?
- **Delete behavior**: Move to Trash (recoverable) or permanent delete? Trash is almost certainly the right default. Should it require confirmation?

### Accessibility

- **Keyboard navigation**: Arrow keys for tree navigation (up/down to move between visible rows, left to collapse/go to parent, right to expand/go to first child). Tab to move between filter field and tree. How does this interact with the three interaction modes (normal/filter/rename)?
- **VoiceOver**: What does VoiceOver announce for each row? Filename, file type, source control status, open/modified state? In what order?
- **Focus management**: When a file is opened via Enter in filter mode, where does focus go — back to the tree, or to the document area? This may depend on the host app.
- **Reduced Motion**: Should expand/collapse animations respect `accessibilityReduceMotion`?

### FileTreeNode Public API

- **What properties are exposed to consumers?** The closures for `onFileSelect`, `onFileOpen`, `.rowContent`, `.contextMenu` all receive some representation of a node. Is it just a `URL`, or a richer type with properties like `isFolder`, `name`, `sourceControlStatus`, `isOpen`, `isModified`, `depth`?
- **Should consumers get a `FileTreeNode` or a simpler `FileTreeItem` protocol/struct?** Exposing the full `@Observable` node risks consumers mutating internal state. A read-only snapshot or protocol might be safer.

## Open Questions

- **Source control refresh strategy**: Full `git status` on every filesystem event vs. incremental parsing of changed paths. Needs benchmarking on large repos.
- **Folder rollup depth**: Should folder source control badges reflect all descendants or only immediate children? All descendants is more useful but more expensive.
- **`.standard` color palette**: The `.standard` preset maps statuses to SwiftUI's built-in semantic colors, which automatically adapt to light and dark mode with no custom asset catalogs needed. Proposed mapping: modified → `.orange`, added → `.green`, untracked → `.green`, deleted → `.red`, conflict → `.red`, renamed → `.blue`, submodule → `.secondary`, typechange → `.secondary`. Needs validation in practice — do these provide enough visual distinction from each other, especially added vs. untracked (both green)?

## Development Notes

- **Start with Phase 1 and don't skip ahead.** Get `List(children:)` rendering a real directory before touching interactivity. This will surface early whether SwiftUI's built-in tree performance is sufficient or whether `OutlineGroup` (or something else) is needed.
- **Test against a Rails app and a Node project with `node_modules/` from day one.** These are the two stress tests that expose performance problems immediately — deep nesting, thousands of files, and directories that should be hidden by default.
- **Include a demo app in the repo** — a minimal macOS app with `NavigationSplitView` + `FileTree` pointed at a configurable directory. Essential for manual testing throughout development. Keep it in an `Example/` directory alongside the package.
- **Pure SwiftUI, no AppKit.** Do not `import AppKit`. The entire point of this package is to provide a native SwiftUI file tree without falling back to `NSOutlineView`. If `List(children:)` proves insufficient, explore `OutlineGroup` and `DisclosureGroup` before reaching for AppKit.
- **Minimum deployment target:** macOS 26.4, Swift 6.3.

## TODO

- [ ] Remove `.finder`, `.editor`, and `.custom` named click behavior templates
- [ ] Lift individual click behavior options directly onto `.clickBehavior` modifier
- [ ] Update behavior comparison table to reflect single unified set of defaults (single-click opens, etc.)
- [ ] Clarify that the default models sidebar-style file trees (List/Detail pattern), not Finder icon-view
- [ ] Decide which options `.clickBehavior` exposes directly (rename-on-click being the main axis of variation)
- [ ] Make three-state visibility (visible/diminished/hidden) pattern-based and independent from git ignore
- [ ] Add `.diminishedPatterns(...)` as its own modifier alongside `.ignorePatterns(...)`
- [ ] Clarify that `.ignorePatterns` = hidden, `.diminishedPatterns` = visible but dimmed, and these are orthogonal to source control status
- [ ] Redesign filter results as flat list with relative path context (not nested tree) — needs hands-on validation
- [ ] Change "Delete" to "Trash" throughout (move to Trash, not permanent delete)
- [ ] Multi-level undo stack for rename and move operations
- [ ] Context menu enabled by default with all standard items; each item individually disableable by host app
