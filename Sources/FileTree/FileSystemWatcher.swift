import Foundation
import Synchronization

final class FileSystemWatcher: Sendable {
  private let url: URL
  private let queue: DispatchQueue
  private let onChange: @Sendable () -> Void
  private let debounceInterval: TimeInterval

  private struct MutableState: @unchecked Sendable {
    var source: DispatchSourceFileSystemObject?
    var debounceWorkItem: DispatchWorkItem?
  }

  private let state = Mutex(MutableState())

  init(url: URL, debounceInterval: TimeInterval = 0.1, onChange: @escaping @Sendable () -> Void) {
    self.url = url
    self.queue = DispatchQueue(label: "FileSystemWatcher.\(url.lastPathComponent)")
    self.onChange = onChange
    self.debounceInterval = debounceInterval
  }

  func start() {
    let fileDescriptor = open(url.path(), O_EVTONLY)
    guard fileDescriptor >= 0 else { return }

    let source = DispatchSource.makeFileSystemObjectSource(
      fileDescriptor: fileDescriptor,
      eventMask: .write,
      queue: queue
    )

    source.setEventHandler { [weak self] in
      self?.handleEvent()
    }

    source.setCancelHandler {
      close(fileDescriptor)
    }

    state.withLock { state in
      state.source = source
    }

    source.resume()
  }

  func stop() {
    state.withLock { state in
      state.debounceWorkItem?.cancel()
      state.debounceWorkItem = nil
      state.source?.cancel()
      state.source = nil
    }
  }

  private func handleEvent() {
    state.withLock { state in
      state.debounceWorkItem?.cancel()
      let workItem = DispatchWorkItem { [onChange] in
        onChange()
      }
      state.debounceWorkItem = workItem
      queue.asyncAfter(deadline: .now() + debounceInterval, execute: workItem)
    }
  }

  deinit {
    stop()
  }
}
