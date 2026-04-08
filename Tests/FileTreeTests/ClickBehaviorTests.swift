import Testing

@testable import FileTree

@Suite
struct ClickBehaviorTests {
  @Test func defaultSingleClickOpensFile() {
    let behavior = ClickBehavior()
    #expect(behavior.fileSingleClick == .open)
  }

  @Test func defaultSingleClickSelectsFolder() {
    let behavior = ClickBehavior()
    #expect(behavior.folderSingleClick == .select)
  }

  @Test func defaultDoubleClickOpensFile() {
    let behavior = ClickBehavior()
    #expect(behavior.fileDoubleClick == .open)
  }

  @Test func defaultDoubleClickExpandsFolder() {
    let behavior = ClickBehavior()
    #expect(behavior.folderDoubleClick == .expandCollapse)
  }

  @Test func defaultSelectedLabelClickRenames() {
    let behavior = ClickBehavior()
    #expect(behavior.selectedLabelClick == .rename)
  }

  @Test func defaultEnterKeyRenames() {
    let behavior = ClickBehavior()
    #expect(behavior.enterKey == .rename)
  }

  @Test func overridesSingleOption() {
    let behavior = ClickBehavior(selectedLabelClick: .noop)
    #expect(behavior.fileSingleClick == .open)
    #expect(behavior.selectedLabelClick == .noop)
  }

  @Test func configurationUsesDefaultClickBehavior() {
    let configuration = FileTreeConfiguration()
    #expect(configuration.clickBehavior.fileSingleClick == .open)
    #expect(configuration.clickBehavior.selectedLabelClick == .rename)
  }
}
