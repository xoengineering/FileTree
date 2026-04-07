import Foundation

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

public struct GitSourceControlProvider: SourceControlProvider {
  public init() {}

  public func status(for rootURL: URL) async throws -> [URL: SourceControlStatus] {
    let process = Process()
    process.executableURL = URL(filePath: "/usr/bin/git")
    process.arguments = ["-C", rootURL.path(), "status", "--porcelain=v1", "-uall"]
    process.currentDirectoryURL = rootURL

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = Pipe()

    try process.run()
    process.waitUntilExit()

    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    guard let output = String(data: data, encoding: .utf8) else { return [:] }

    var result: [URL: SourceControlStatus] = [:]

    for line in output.split(separator: "\n", omittingEmptySubsequences: true) {
      guard line.count >= 4 else { continue }
      let indexStatus = line[line.startIndex]
      let workTreeStatus = line[line.index(after: line.startIndex)]
      let path = String(line.dropFirst(3))

      let fileURL = rootURL.appending(path: path)
      let status = parseStatus(index: indexStatus, workTree: workTreeStatus)
      if let status { result[fileURL] = status }
    }

    return result
  }

  private func parseStatus(index: Character, workTree: Character) -> SourceControlStatus? {
    if index == "U" || workTree == "U" { return .conflict }
    if index == "D" && workTree == "D" { return .conflict }
    if index == "A" && workTree == "A" { return .conflict }
    if index == "?" && workTree == "?" { return .untracked }
    if index == "!" && workTree == "!" { return .ignored }
    if index == "R" || workTree == "R" { return .renamed }
    if index == "T" || workTree == "T" { return .typechange }

    if workTree == "M" || workTree == "D" { return workTree == "D" ? .deleted : .modified }
    if index == "M" { return .modified }
    if index == "A" { return .added }
    if index == "D" { return .deleted }

    return nil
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
