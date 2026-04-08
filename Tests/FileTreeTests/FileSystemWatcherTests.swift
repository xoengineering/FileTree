import Foundation
import Synchronization
import Testing

@testable import FileTree

@Suite
struct FileSystemWatcherTests {
  @Test func detectsFileCreation() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "WatcherTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

    let expectation = Expectation()
    let watcher = FileSystemWatcher(url: tempDir, debounceInterval: 0.05) {
      expectation.fulfill()
    }
    watcher.start()

    // Create a file in the watched directory
    let file = tempDir.appending(path: "new.txt")
    try "hello".write(to: file, atomically: true, encoding: .utf8)

    // Wait for the debounced callback
    try await Task.sleep(for: .milliseconds(200))
    #expect(expectation.isFulfilled)

    watcher.stop()
    try? FileManager.default.removeItem(at: tempDir)
  }

  @Test func coalescessRapidChanges() async throws {
    let tempDir = FileManager.default.temporaryDirectory.appending(path: "WatcherTest-\(UUID())")
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

    let counter = Counter()
    let watcher = FileSystemWatcher(url: tempDir, debounceInterval: 0.1) {
      counter.increment()
    }
    watcher.start()

    // Create multiple files rapidly
    for index in 0..<5 {
      let file = tempDir.appending(path: "file\(index).txt")
      try "hello".write(to: file, atomically: true, encoding: .utf8)
      try await Task.sleep(for: .milliseconds(10))
    }

    // Wait for debounce to settle
    try await Task.sleep(for: .milliseconds(300))

    // Should have coalesced to fewer calls than the number of files
    #expect(counter.value < 5)
    #expect(counter.value >= 1)

    watcher.stop()
    try? FileManager.default.removeItem(at: tempDir)
  }
}

// MARK: - Test helpers

private final class Expectation: Sendable {
  private let _fulfilled = Mutex(false)

  var isFulfilled: Bool {
    _fulfilled.withLock { $0 }
  }

  func fulfill() {
    _fulfilled.withLock { $0 = true }
  }
}

private final class Counter: Sendable {
  private let _value = Mutex(0)

  var value: Int {
    _value.withLock { $0 }
  }

  func increment() {
    _value.withLock { $0 += 1 }
  }
}
