import CoreTransferable
import Foundation
import SwiftUI

// MainActor.assumeIsolated is safe here because SwiftUI drag operations
// run on the main thread, and FileTreeNode properties are isolated to the main actor.
extension FileTreeNode: Transferable {
  nonisolated public static var transferRepresentation: some TransferRepresentation {
    ProxyRepresentation { (node: FileTreeNode) in
      MainActor.assumeIsolated { node.url.absoluteString }
    } importing: { urlString in
      MainActor.assumeIsolated {
        FileTreeNode(url: URL(string: urlString)!)
      }
    }
  }
}

@MainActor
enum DropValidation {
  static func canDrop(_ sourceURL: URL, onto target: FileTreeNode) -> Bool {
    guard target.isFolder else { return false }
    guard sourceURL != target.url else { return false }

    // Can't drop a parent into its own descendant
    let targetPath = target.url.path()
    let sourcePath = sourceURL.path()
    if targetPath.hasPrefix(sourcePath + "/") { return false }

    return true
  }
}
