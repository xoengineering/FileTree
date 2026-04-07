# Implementation Notes & Questions

Notes from overnight implementation across all 9 phases.

## Decisions Made

- **`FileTreeNode` is `@MainActor`**: Since it's `@Observable` and drives UI state, I made it `@MainActor` to satisfy Swift 6.3 strict concurrency. All node access happens on the main actor, filesystem work is isolated to `FileSystemActor`.

- **`List(children:)` over `OutlineGroup`**: Started with `List(children:)` as the README suggested. Works well. If performance issues arise with large trees, `OutlineGroup` or `DisclosureGroup` are the next options.

- **Prefetch depth of 2**: `loadTree(from:depth:)` loads 2 levels on appear. Deeper folders show no disclosure triangle until explicitly loaded via `toggleExpansion()`.

- **`localizedStandardCompare` for sort**: Matches Finder's natural sort order. Cross-platform compatible.

- **AppKit usage scoped with `#if canImport(AppKit)`**: Context menu's "Reveal in Finder" and "Copy Path" use `NSWorkspace`/`NSPasteboard`. These are gated behind `canImport(AppKit)` so iPadOS builds will compile — they just won't show those menu items.

- **`Transferable` via `ProxyRepresentation`**: Used `MainActor.assumeIsolated` in the transfer closure since `FileTreeNode` properties are main-actor isolated. This works because SwiftUI drag operations happen on the main thread.

- **Environment-based configuration**: All config flows through `EnvironmentValues.fileTreeConfiguration`. This means modifiers work on any parent view, not just directly on `FileTree`.

- **Git status via `Process`**: Shells out to `/usr/bin/git` with `--porcelain=v1`. This is the standard approach. Runs on the `FileSystemActor` to avoid blocking.

- **`SourceControlStyle` uses builder pattern**: `.badges()`, `.badgeColors()`, `.labelColors()` each return a new `SourceControlStyle`. This matches the README's scoped `Style()` builder design.

## Questions for You

- **Fixture `.git`/`.DS_Store`/`.build` files**: Created these as fixture files for testing ignore patterns. They're tracked via `.gitkeep`. Does that feel right?

- **`build/` in ignore patterns**: Matching on exact name, not checking if it's a directory. Should we only ignore `build` when it's a folder?

- **`trashItem` for delete**: Using `FileManager.trashItem` (moves to Trash) instead of `removeItem`. This is recoverable. Correct default?

- **SourceControlStyle not yet wired to row rendering**: The `SourceControlStyle` builder exists and the statuses are computed, but the actual badge/color rendering in `FileTreeRow` isn't wired up yet. The row shows file state indicators but not source control badges. Should be a small follow-up.

- **Custom row content**: The `.rowContent` modifier mentioned in the README isn't implemented yet — it requires a more involved generic approach on the `FileTree` view. Flagging for follow-up.

- **Multi-select**: `SelectionMode.multiple` exists in the config but isn't implemented in the store (still single-select). The plumbing is ready.

## Skipped / Blocked

- **Example app**: Needs an Xcode project with a macOS app target. Skipped — we'll set it up together.

- **Reduced motion**: Not yet respecting `accessibilityReduceMotion` for expand/collapse animations. SwiftUI's `List` handles its own animations, so this may need custom disclosure groups.

- **Performance testing on large directories**: No benchmarks yet. The lazy loading + ignore patterns should handle `node_modules` fine, but worth testing.

- **jj/svn source control providers**: Only git is implemented. The protocol is ready for extensions.
