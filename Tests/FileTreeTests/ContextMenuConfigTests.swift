import Testing

@testable import FileTree

@Suite
struct ContextMenuConfigTests {
  @Test func allItemsEnabledByDefault() {
    let configuration = ContextMenuConfiguration()
    #expect(configuration.copyPath)
    #expect(configuration.copyRelativePath)
    #expect(configuration.newFile)
    #expect(configuration.newFolder)
    #expect(configuration.rename)
    #expect(configuration.revealInFinder)
    #expect(configuration.trash)
  }

  @Test func disablesSingleItem() {
    var configuration = ContextMenuConfiguration()
    configuration.rename = false
    #expect(!configuration.rename)
    #expect(configuration.trash)
  }

  @Test func fileTreeConfigurationIncludesContextMenu() {
    let configuration = FileTreeConfiguration()
    #expect(configuration.contextMenu.trash)
    #expect(configuration.contextMenu.rename)
  }
}
