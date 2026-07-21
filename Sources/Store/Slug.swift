import Foundation

enum Slug {
  static func make(title: String, date: String) -> String {
    let base = title.lowercased()
      .map { $0.isLetter || $0.isNumber ? String($0) : "-" }
      .joined()
      .split(separator: "-")
      .joined(separator: "-")
    return "\(date)-\(base.isEmpty ? "draft" : base)"
  }

  static func unique(_ slug: String, in directory: URL) -> String {
    let manager = FileManager.default
    guard manager.fileExists(atPath: directory.appendingPathComponent(slug).path) else { return slug }

    for suffix in 2... {
      let candidate = "\(slug)-\(suffix)"
      if !manager.fileExists(atPath: directory.appendingPathComponent(candidate).path) {
        return candidate
      }
    }
    return slug
  }
}
