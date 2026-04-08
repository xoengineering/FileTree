import Foundation
import SwiftGitX

// MARK: - Source control status

public enum SourceControlStatus: String, Sendable, Comparable {
  case conflict
  case modified
  case added
  case deleted
  case renamed
  case untracked
  case typechange
  case submodule
  case ignored

  public static func < (lhs: Self, rhs: Self) -> Bool {
    lhs.priority < rhs.priority
  }

  var priority: Int {
    switch self {
    case .conflict: 0
    case .modified: 1
    case .added: 2
    case .deleted: 3
    case .renamed: 4
    case .untracked: 5
    case .typechange: 6
    case .submodule: 7
    case .ignored: 8
    }
  }

  var defaultBadgeLetter: String {
    switch self {
    case .added: "A"
    case .conflict: "C"
    case .deleted: "D"
    case .ignored: "I"
    case .modified: "M"
    case .renamed: "R"
    case .submodule: "S"
    case .typechange: "T"
    case .untracked: "?"
    }
  }
}

// MARK: - Provider protocol

public protocol SourceControlProvider: Sendable {
  func status(for rootURL: URL) async throws -> [URL: SourceControlStatus]
}

// MARK: - Source control mode

public enum SourceControlMode: Sendable {
  case auto
  case git
  case disabled
}

// MARK: - Git provider
//
// Uses SwiftGitX (libgit2 wrapper) to read git status directly from the .git directory.
// No Process/shell needed — works cross-platform (macOS + iPadOS).
// https://github.com/ibrahimcetin/SwiftGitX (pinned to 0.4.0)
//
// When adding a second provider (jj, svn, etc.):
// 1. Extract this file into a SourceControl/ directory
// 2. Keep protocol, shared types, detection, and rollup in SourceControl/SourceControlProvider.swift
// 3. One file per provider: SourceControl/GitProvider.swift, SourceControl/JujutsuProvider.swift, etc.
// 4. Add the new case to SourceControlMode and SourceControlDetection.detect(from:)
// https://github.com/ibrahimcetin/SwiftGitX (pinned to 0.4.0)

public struct GitSourceControlProvider: SourceControlProvider {
  public init() {}

  public func status(for rootURL: URL) async throws -> [URL: SourceControlStatus] {
    let repository = try Repository(at: rootURL, createIfNotExists: false)
    let entries = try repository.status()

    var result: [URL: SourceControlStatus] = [:]
    let workingDirectory = try repository.workingDirectory

    for entry in entries {
      let path =
        entry.workingTree?.newFile.path
        ?? entry.index?.newFile.path
      guard let path else { continue }

      let fileURL = workingDirectory.appending(path: path)
      if let status = mapStatus(entry.status) {
        result[fileURL] = status
      }
    }

    return result
  }

  // Maps SwiftGitX's per-entry status array to our single SourceControlStatus.
  // A file can have multiple statuses (e.g., staged + modified in worktree);
  // we pick the most important one by priority.
  private func mapStatus(_ statuses: [StatusEntry.Status]) -> SourceControlStatus? {
    var best: SourceControlStatus?
    for status in statuses {
      if let mapped = mapSingleStatus(status) {
        if let current = best {
          if mapped < current { best = mapped }
        } else {
          best = mapped
        }
      }
    }
    return best
  }

  private func mapSingleStatus(_ status: StatusEntry.Status) -> SourceControlStatus? {
    switch status {
    case .conflicted: return .conflict
    case .indexModified, .workingTreeModified: return .modified
    case .indexNew: return .added
    case .indexDeleted, .workingTreeDeleted: return .deleted
    case .indexRenamed, .workingTreeRenamed: return .renamed
    case .workingTreeNew: return .untracked
    case .indexTypeChange, .workingTreeTypeChange: return .typechange
    case .ignored: return .ignored
    case .current, .workingTreeUnreadable: return nil
    }
  }
}

// MARK: - Auto-detection

enum SourceControlDetection {
  static func detect(from rootURL: URL) -> SourceControlProvider? {
    var current = rootURL
    while current.path() != "/" {
      if FileManager.default.fileExists(atPath: current.appending(path: ".git").path()) {
        return GitSourceControlProvider()
      }
      current = current.deletingLastPathComponent()
    }
    return nil
  }
}

// MARK: - Folder rollup

@MainActor
enum FolderRollup {
  static func rollup(
    for node: FileTreeNode,
    statuses: [URL: SourceControlStatus]
  ) -> SourceControlStatus? {
    if let directStatus = statuses[node.url] { return directStatus }
    guard node.isFolder, let children = node.children else { return nil }

    var mostImportant: SourceControlStatus?
    for child in children {
      let childStatus = rollup(for: child, statuses: statuses)
      if let childStatus {
        if let current = mostImportant {
          if childStatus < current { mostImportant = childStatus }
        } else {
          mostImportant = childStatus
        }
      }
    }
    return mostImportant
  }
}
