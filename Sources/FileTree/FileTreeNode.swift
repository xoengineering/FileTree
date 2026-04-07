import Foundation
import Observation

@Observable
public final class FileTreeNode: Identifiable {
  public let id: URL
  public let url: URL
  public let name: String
  public let isFolder: Bool
  public var isExpanded: Bool = false
  public var children: [FileTreeNode]?

  public init(url: URL, isFolder: Bool = false) {
    self.id = url
    self.url = url
    self.name = url.lastPathComponent
    self.isFolder = isFolder
    self.children = isFolder ? [] : nil
  }
}
