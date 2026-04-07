# Changelog

## [Unreleased]

### Phase 1 — Core tree rendering

- `FileTreeNode` — `@Observable`, `@MainActor`, `Identifiable` model with URL, name, isFolder, isExpanded, children.
- `FileTreeStore` — `@Observable` store with lazy directory enumeration via `FileSystemActor`.
- `FileTree` — SwiftUI view using `List(children:)` with 2-level prefetch on appear.
- `FileTreeRow` — default row view with `Label` (icon + filename).
- Default sort: folders first, then alphabetical via `localizedStandardCompare`.
- Default ignore patterns: `.git`, `.DS_Store`, `.build`, `.swiftpm`, `build`.
- Icon inference from `UTType` (Swift, source code, text, image, PDF, JSON, generic).
