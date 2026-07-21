import Foundation
import Observation

@MainActor
@Observable
final class CorpusStore {
  static let suggestedPath = "/Users/bag-yoseb/Desktop/Project/personal/giraffe-skills/.claude/blog-corpus"

  var url: URL? {
    didSet { UserDefaults.standard.set(url?.path, forKey: Self.key) }
  }

  init() {
    if let path = UserDefaults.standard.string(forKey: Self.key) {
      url = URL(fileURLWithPath: path)
    }
  }

  private static let key = "corpusPath"
}
