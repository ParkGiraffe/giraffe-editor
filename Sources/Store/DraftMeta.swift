import Foundation

struct DraftMeta {
  private var raw: [String: Any]

  init(raw: [String: Any] = [:]) {
    self.raw = raw
  }
}

extension DraftMeta {
  static func read(from url: URL) -> DraftMeta {
    guard let data = try? Data(contentsOf: url),
          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return DraftMeta() }
    return DraftMeta(raw: object)
  }

  func write(to url: URL) throws {
    let data = try JSONSerialization.data(
      withJSONObject: raw,
      options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    )
    try data.write(to: url)
  }

  var title: String {
    get { raw["title"] as? String ?? "" }
    set { raw["title"] = newValue }
  }

  var category: String {
    get { raw["category"] as? String ?? "미정" }
    set { raw["category"] = newValue }
  }

  var hashtags: [String] {
    get { raw["hashtags"] as? [String] ?? [] }
    set { raw["hashtags"] = newValue }
  }

  var titleCandidates: [String] {
    raw["title_candidates"] as? [String] ?? []
  }

  var visibility: String? {
    raw["visibility"] as? String
  }

  mutating func setImagesSourceFolder(_ path: String) {
    var images = raw["images"] as? [String: Any] ?? [:]
    images["source_folder"] = path
    raw["images"] = images
  }
}
