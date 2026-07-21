import Foundation

struct DraftSummary: Identifiable {
  let folder: URL
  let title: String
  let category: String
  let date: String

  var id: URL { folder }
}
