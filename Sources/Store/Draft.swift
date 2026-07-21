import Foundation

struct Draft {
  let folder: URL
  var document: ScriptDocument
  var meta: DraftMeta
}

extension Draft {
  var imagesFolder: URL {
    folder.appendingPathComponent("images")
  }

  func imageURL(rel: String) -> URL {
    folder.appendingPathComponent(rel)
  }
}
