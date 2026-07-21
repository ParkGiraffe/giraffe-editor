import Foundation

@MainActor
final class AutosaveScheduler {
  private var task: Task<Void, Never>?
  private var pending: (@MainActor () -> Void)?

  func schedule(_ action: @escaping @MainActor () -> Void) {
    pending = action
    task?.cancel()
    task = Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(800))
      guard !Task.isCancelled else { return }
      self?.fire()
    }
  }

  func flush() {
    task?.cancel()
    fire()
  }

  private func fire() {
    let action = pending
    pending = nil
    action?()
  }
}
