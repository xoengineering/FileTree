import Foundation
import Observation
import UniformTypeIdentifiers

@MainActor
@Observable
public final class FileTreeNode: Identifiable, Sendable {
  public let id: URL
  public let url: URL
  public let name: String
  public let isFolder: Bool
  public var isExpanded: Bool = false
  public var children: [FileTreeNode]?

  public var systemImage: String {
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

  public init(url: URL, isFolder: Bool = false) {
    self.id = url
    self.url = url
    self.name = url.lastPathComponent
    self.isFolder = isFolder
    self.children = isFolder ? [] : nil
  }
}
