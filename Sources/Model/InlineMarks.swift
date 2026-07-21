struct InlineMarks: Equatable, Sendable {
  var bold = false
  var italic = false
  var underline = false
  var highlight = false
  var code = false
  var color: String?
  var link: String?
}

extension InlineMarks {
  static let none = InlineMarks()
}
