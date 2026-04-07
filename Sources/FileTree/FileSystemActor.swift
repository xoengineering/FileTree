import Foundation

actor FileSystemActor {
  func contentsOfDirectory(at url: URL) throws -> [(url: URL, isFolder: Bool)] {
    let fileManager = FileManager.default
    let contents = try fileManager.contentsOfDirectory(
      at: url,
      includingPropertiesForKeys: [.isDirectoryKey],
      options: []
    )

    return try contents.map { itemURL in
      let resourceValues = try itemURL.resourceValues(forKeys: [.isDirectoryKey])
      let isFolder = resourceValues.isDirectory ?? false
      return (url: itemURL, isFolder: isFolder)
    }
  }

  func deleteItem(at url: URL) throws {
    try FileManager.default.trashItem(at: url, resultingItemURL: nil)
  }

  func moveItem(from source: URL, to destination: URL) throws {
    try FileManager.default.moveItem(at: source, to: destination)
  }

  func createFile(at url: URL) throws {
    FileManager.default.createFile(atPath: url.path(), contents: nil)
  }

  func createDirectory(at url: URL) throws {
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
  }
}
