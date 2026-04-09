import Foundation
import Observation
import UniformTypeIdentifiers

// @MainActor because it's @Observable and drives UI state.
// Filesystem work is isolated to FileSystemActor instead.
@MainActor
@Observable
public final class FileTreeNode: @MainActor Identifiable {
  public private(set) var id: URL
  public private(set) var url: URL
  public private(set) var name: String
  public let isFolder: Bool
  public let isSymlink: Bool
  public var isExpanded: Bool = false
  public var children: [FileTreeNode]?
  public var childrenLoaded: Bool = false

  public var systemImage: String {
    if isSymlink { return isFolder ? "folder.badge.plus" : "link" }
    if isFolder { return "folder" }

    let ext = url.pathExtension
    guard !ext.isEmpty, let utType = UTType(filenameExtension: ext) else {
      return "doc"
    }

    if utType.conforms(to: .swiftSource) { return "swift" }
    if utType.conforms(to: .sourceCode) { return "doc.text" }
    if utType.conforms(to: .text) { return "doc.text" }
    if utType.conforms(to: .image) { return "photo" }
    if utType.conforms(to: .pdf) { return "doc.richtext" }
    if utType.conforms(to: .json) { return "doc.text" }

    return "doc"
  }

  public init(url: URL, isFolder: Bool = false, isSymlink: Bool = false) {
    self.id = url
    self.url = url
    self.name = url.lastPathComponent
    self.isFolder = isFolder
    self.isSymlink = isSymlink
    self.children = isFolder ? [] : nil
  }

  func updateAfterRename(url: URL, name: String) {
    self.id = url
    self.url = url
    self.name = name
  }
}
