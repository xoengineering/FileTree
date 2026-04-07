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
}
