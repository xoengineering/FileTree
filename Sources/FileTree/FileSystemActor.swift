import Foundation

actor FileSystemActor {
  struct DirectoryEntry: Sendable {
    let url: URL
    let isFolder: Bool
    let isSymlink: Bool
  }

  func contentsOfDirectory(at url: URL) throws -> [DirectoryEntry] {
    let fileManager = FileManager.default
    let contents = try fileManager.contentsOfDirectory(
      at: url,
      includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
      options: []
    )

    return try contents.map { itemURL in
      let resourceValues = try itemURL.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
      let isFolder = resourceValues.isDirectory ?? false
      let isSymlink = resourceValues.isSymbolicLink ?? false
      return DirectoryEntry(url: itemURL, isFolder: isFolder, isSymlink: isSymlink)
    }
  }

  func trashItem(at url: URL) throws {
    try FileManager.default.trashItem(at: url, resultingItemURL: nil)
  }

  func moveItem(from source: URL, to destination: URL) throws {
    try FileManager.default.moveItem(at: source, to: destination)
  }

  func createFile(at url: URL) throws {
    let success = FileManager.default.createFile(atPath: url.path(), contents: nil)
    if !success {
      throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: url.path()])
    }
  }

  func createDirectory(at url: URL) throws {
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
  }
}
