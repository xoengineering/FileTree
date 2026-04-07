import SwiftUI

/// A convention-over-configuration file tree sidebar for macOS apps.
public struct FileTree: View {
    private let root: URL

    public init(root: URL) {
        self.root = root
    }

    public var body: some View {
        Text("FileTree: \(root.lastPathComponent)")
    }
}
