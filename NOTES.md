# Implementation Notes & Questions

## Decisions Made

- **`FileTreeNode` is `@MainActor`**: Since it's `@Observable` and drives UI state, I made it `@MainActor` to satisfy Swift 6.3 strict concurrency. All node access happens on the main actor, filesystem work is isolated to `FileSystemActor`.

- **`List(children:)` over `OutlineGroup`**: Started with `List(children:)` as the README suggested. Works well. If performance issues arise with large trees, `OutlineGroup` or `DisclosureGroup` are the next options.

- **Budget-based breadth-first prefetch**: `prefetch(from:budget:)` loads level by level until total item count exceeds the budget (default 500). Small projects get fully prefetched regardless of depth; large projects stop early and lazy-load on expand.

- **`localizedStandardCompare` for sort**: Matches Finder's natural sort order. Cross-platform compatible.

- **AppKit usage scoped with `#if os(macOS)`**: Context menu's "Reveal in Finder", "Copy Path", and "Copy Relative Path" use `NSWorkspace`/`NSPasteboard`. These are macOS-only concepts (no file paths or Finder on iPadOS), gated with `#if os(macOS)` so they simply don't exist on other platforms.

- **`Transferable` via `ProxyRepresentation`**: Used `MainActor.assumeIsolated` in the transfer closure since `FileTreeNode` properties are main-actor isolated. This works because SwiftUI drag operations happen on the main thread.

- **Configuration scoped to FileTree**: All modifiers (`.clickBehavior()`, `.filter()`, etc.) are extensions on `FileTree`, not `View`. This prevents leaking into the host app's namespace and ensures configuration only applies to `FileTree` instances.

- **Git status via SwiftGitX (libgit2)**: Uses [SwiftGitX](https://github.com/ibrahimcetin/SwiftGitX) v0.4.0 to read `.git` directly — no `Process` or shell needed. Cross-platform (macOS + iPadOS). Pinned to exact version; watch for new releases.

- **`SourceControlStyle` uses builder pattern**: `.badges()`, `.badgeColors()`, `.labelColors()` each return a new `SourceControlStyle`. This matches the README's scoped `Style()` builder design.

## Not Yet Implemented

- **SourceControlStyle not yet wired to row rendering**: The `SourceControlStyle` builder exists and the statuses are computed, but the actual badge/color rendering in `FileTreeRow` isn't wired up yet. The row shows file state indicators but not source control badges.

- **Custom row content**: The `.rowContent` modifier mentioned in the README isn't implemented yet — it requires a more involved generic approach on the `FileTree` view.

- **Multi-select**: `SelectionMode.multiple` exists in the config but isn't implemented in the store (still single-select). The plumbing is ready.

- **Filter results as flat list**: Redesign filter results as a flat list with relative path context (not nested tree) — needs hands-on validation with the demo app.

## Open Questions

- **Source control refresh strategy**: Full `git status` on every filesystem event vs. incremental parsing of changed paths. Needs benchmarking on large repos.
- **`.standard` color palette**: Proposed mapping: modified → `.orange`, added → `.green`, untracked → `.green`, deleted → `.red`, conflict → `.red`, renamed → `.blue`, submodule → `.secondary`, typechange → `.secondary`. Needs validation — do these provide enough visual distinction, especially added vs. untracked (both green)?

## Development Notes

- **Test against a Rails app and a Node project with `node_modules/`** — deep nesting, thousands of files, and directories that should be hidden by default.
- **Include a demo app in the repo** — a minimal macOS app with `NavigationSplitView` + `FileTree` pointed at a configurable directory. Keep it in an `Example/` directory alongside the package.
- **Pure SwiftUI, no AppKit.** Do not `import AppKit`. If `List(children:)` proves insufficient, explore `OutlineGroup` and `DisclosureGroup` before reaching for AppKit.
- **Minimum deployment target:** macOS 26.4, Swift 6.3.

## Skipped / Blocked

- **Example app**: Needs a minimal macOS app target. Can be built with `swift run` (no Xcode project required).

- **Reduced motion**: Not yet respecting `accessibilityReduceMotion` for expand/collapse animations. SwiftUI's `List` handles its own animations, so this may need custom disclosure groups.

- **Performance testing on large directories**: No benchmarks yet. The lazy loading + ignore patterns should handle `node_modules` fine, but worth testing.

- **jj/svn source control providers**: Only git is implemented. The protocol is ready for extensions.

## Unspecced / TBD

### Drag and Drop

- **Visual feedback during drag**: What does the drag preview look like? Just the filename, or icon + filename? What about multi-file drag (if multi-select is enabled)?
- **Drop indicators**: Insertion line between items for reordering within a folder? Highlight on a folder to indicate "drop inside"? What about dropping on a collapsed folder — does it auto-expand after a hover delay?
- **External drag out**: Dragging a file/folder out of the FileTree and into another app (Finder, Mail, etc.) should provide a file promise (`NSFilePromiseProvider`). Second-order feature — internal move is the priority.
- **Drop validation edge cases**: Dropping a folder into one of its own descendants. Dropping onto a file (should it drop into the file's parent folder, or reject?). Dropping when the destination has a name conflict.
- **Undo granularity**: If multiple files are dragged and moved at once, is that one undo operation or many?

### Context Menu

- Should "Duplicate" be a default item?
- **File vs folder menus**: Should the context menu differ? Folders might get "New File Inside" and "New Folder Inside", files might get "Open With...".
- **Custom item composition**: Do custom items from `.contextMenu` append to the defaults, prepend, or replace?

### Accessibility

- **Keyboard navigation**: Arrow keys for tree navigation (up/down to move between visible rows, left to collapse/go to parent, right to expand/go to first child). Tab to move between filter field and tree. How does this interact with the three interaction modes (normal/filter/rename)?
- **VoiceOver**: What does VoiceOver announce for each row? Filename, file type, source control status, open/modified state? In what order?
- **Focus management**: When a file is opened via Enter in filter mode, where does focus go — back to the tree, or to the document area? This may depend on the host app.
- **Reduced Motion**: Should expand/collapse animations respect `accessibilityReduceMotion`?

### FileTreeNode Public API

- **What properties are exposed to consumers?** The closures for `onFileSelect`, `onFileOpen`, `.rowContent`, `.contextMenu` all receive some representation of a node. Is it just a `URL`, or a richer type with properties like `isFolder`, `name`, `sourceControlStatus`, `isOpen`, `isModified`, `depth`?
- **Should consumers get a `FileTreeNode` or a simpler `FileTreeItem` protocol/struct?** Exposing the full `@Observable` node risks consumers mutating internal state. A read-only snapshot or protocol might be safer.
