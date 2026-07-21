import Foundation

enum PythonLocator {
  static func find() -> String? {
    [
      "/opt/homebrew/bin/python3",
      "/usr/local/bin/python3",
      "/usr/bin/python3",
    ].first { FileManager.default.isExecutableFile(atPath: $0) }
  }
}
