# Implementation Notes & Questions

Notes from overnight Phase 1 implementation. Decisions I made, questions for review.

## Decisions Made

- **`FileTreeNode` is `@MainActor`**: Since it's `@Observable` and drives UI state, I made it `@MainActor` to satisfy Swift 6.3 strict concurrency. This means all node access happens on the main actor, and filesystem work is isolated to `FileSystemActor`.

- **`List(children:)` over `OutlineGroup`**: Started with `List(children:)` as the README suggested. It works well for Phase 1. If we hit performance issues with large trees, `OutlineGroup` or `DisclosureGroup` are the next options to try.

- **Prefetch depth of 2**: `loadTree(from:depth:)` loads 2 levels on appear. Deeper folders show no disclosure triangle until explicitly loaded. This is a known limitation for Phase 1 — Phase 3 (file watching + on-expand loading) will address it.

- **`localizedStandardCompare` for sort**: Matches Finder's natural sort order (case-insensitive, number-aware). This is the right default for macOS and should work fine on iPadOS too.

- **Icon mapping is computed, not stored**: `systemImage` is a computed property on `FileTreeNode` — no caching. Fine for now since it's just string matching on UTType.

## Questions for You

- **Fixture `.git`/`.DS_Store`/`.build` files**: I created these as fixture files for testing ignore patterns. They're checked in via `.gitkeep` files. Does that feel right, or would you prefer a different approach?

- **`build/` in ignore patterns**: The README lists `build/` as a default ignore. I'm matching on exact name (`build`), not checking if it's a directory. Should we only ignore `build` when it's a folder?

## Skipped / Blocked

- **Example app**: README says to include a minimal macOS app in `Example/`. This needs an Xcode project — skipping for now, we'll set it up together.

- **Phase 2+ features**: Selection, click behaviors, context menus, file watching, drag & drop — all queued per the README's phased plan. Phase 1 (core rendering) is complete.
