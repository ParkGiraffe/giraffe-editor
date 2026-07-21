import Foundation

enum PythonLocator {
  static func find() -> String? {
    let manager = FileManager.default
    let home = manager.homeDirectoryForCurrentUser.path
    var candidates: [String] = []

    let versionsFolder = "\(home)/.pyenv/versions"
    if let versions = try? manager.contentsOfDirectory(atPath: versionsFolder) {
      candidates += versions.sorted(by: >).map { "\(versionsFolder)/\($0)/bin/python3" }
    }
    candidates += [
      "/opt/homebrew/bin/python3",
      "/usr/local/bin/python3",
      "/usr/bin/python3",
    ]

    let executables = candidates.filter { manager.isExecutableFile(atPath: $0) }
    return executables.first(where: canImportAppKit) ?? executables.first
  }

  private static func canImportAppKit(_ python: String) -> Bool {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: python)
    process.arguments = ["-c", "import AppKit"]
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice

    guard (try? process.run()) != nil else { return false }
    process.waitUntilExit()
    return process.terminationStatus == 0
  }
}
