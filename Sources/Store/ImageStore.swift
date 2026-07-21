import CryptoKit
import Foundation

struct ImageStore {
  let draftFolder: URL

  func save(_ data: Data, fileExtension: String) throws -> String {
    let imagesFolder = draftFolder.appendingPathComponent("images")
    let manager = FileManager.default
    try manager.createDirectory(at: imagesFolder, withIntermediateDirectories: true)

    let existing = (try? manager.contentsOfDirectory(atPath: imagesFolder.path))?
      .filter { !$0.hasPrefix(".") } ?? []
    let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined().prefix(8)

    let name = "\(existing.count + 1)-\(digest).\(fileExtension)"
    try data.write(to: imagesFolder.appendingPathComponent(name))
    return "images/\(name)"
  }
}
