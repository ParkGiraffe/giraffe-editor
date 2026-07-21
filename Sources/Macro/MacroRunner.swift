import ApplicationServices
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class MacroRunner {
  enum Phase: Equatable {
    case idle
    case running
    case finished(Int32)
    case failed(String)
  }

  static let defaultScriptPath =
    "/Users/bag-yoseb/Desktop/Project/personal/tistory-to-naver-blog/upload_draft.py"

  private(set) var phase: Phase = .idle
  private(set) var outputLines: [String] = []
  private(set) var draftName = ""
  private var process: Process?

  var scriptPath: String {
    UserDefaults.standard.string(forKey: "macroScriptPath") ?? Self.defaultScriptPath
  }

  func run(draftFolder: URL, title: String) {
    guard phase != .running else { return }
    guard ensureAccessibilityPermission() else {
      phase = .failed("손쉬운 사용 권한이 필요합니다. 시스템 설정에서 GiraffeEditor를 켠 뒤 앱을 재실행해 주세요")
      return
    }
    guard let python = PythonLocator.find() else {
      phase = .failed("python3를 찾을 수 없습니다")
      return
    }
    guard FileManager.default.fileExists(atPath: scriptPath) else {
      phase = .failed("업로드 스크립트가 없습니다: \(scriptPath)")
      return
    }

    draftName = draftFolder.lastPathComponent
    outputLines = []
    let process = Process()
    process.executableURL = URL(fileURLWithPath: python)
    process.arguments = [scriptPath, draftFolder.path, "--title", title]

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
      let data = handle.availableData
      guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
      Task { @MainActor in self?.append(text) }
    }
    process.terminationHandler = { [weak self] finished in
      let status = finished.terminationStatus
      Task { @MainActor in
        pipe.fileHandleForReading.readabilityHandler = nil
        self?.process = nil
        self?.phase = .finished(status)
      }
    }

    do {
      try process.run()
      self.process = process
      phase = .running
    } catch {
      phase = .failed(error.localizedDescription)
    }
  }

  func cancel() {
    process?.interrupt()
  }

  func dismiss() {
    guard phase != .running else { return }
    phase = .idle
  }

  private func ensureAccessibilityPermission() -> Bool {
    guard !AXIsProcessTrusted() else { return true }

    let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
    _ = AXIsProcessTrustedWithOptions(options)
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
      NSWorkspace.shared.open(url)
    }
    return false
  }

  private func append(_ text: String) {
    let lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
    outputLines.append(contentsOf: lines)
    if outputLines.count > 200 {
      outputLines.removeFirst(outputLines.count - 200)
    }
  }
}
