enum InlineMarkCodec {
  static func parse(_ text: String) -> RichText {
    RichText(runs: runs(in: Substring(text), marks: .none))
  }

  static func serialize(_ text: RichText) -> String {
    text.runs.map(serialize).joined()
  }
}

private extension InlineMarkCodec {
  static let colorOpenPrefix = "<span style=\"color:"

  static func runs(in text: Substring, marks: InlineMarks) -> [RichTextRun] {
    var result: [RichTextRun] = []
    var plain = ""
    var rest = text

    func flushPlain() {
      guard !plain.isEmpty else { return }
      result.append(RichTextRun(text: plain, marks: marks))
      plain = ""
    }

    while let first = rest.first {
      if let match = matchMark(rest, marks: marks) {
        flushPlain()
        result.append(contentsOf: match.runs)
        rest = match.rest
      } else {
        plain.append(first)
        rest = rest.dropFirst()
      }
    }
    flushPlain()
    return result
  }

  static func matchMark(_ text: Substring, marks: InlineMarks) -> (runs: [RichTextRun], rest: Substring)? {
    if text.hasPrefix("***"),
       let match = wrapped(text, open: "***", close: "***", marks: marks, applying: { $0.bold = true; $0.italic = true }) {
      return match
    }
    if text.hasPrefix("**"),
       let match = wrapped(text, open: "**", close: "**", marks: marks, applying: { $0.bold = true }) {
      return match
    }
    if text.hasPrefix("*"),
       let match = wrapped(text, open: "*", close: "*", marks: marks, applying: { $0.italic = true }) {
      return match
    }
    if text.hasPrefix("`"),
       let match = literal(text, open: "`", close: "`", marks: marks, applying: { $0.code = true }) {
      return match
    }
    if text.hasPrefix("<u>"),
       let match = wrapped(text, open: "<u>", close: "</u>", marks: marks, applying: { $0.underline = true }) {
      return match
    }
    if text.hasPrefix("<mark>"),
       let match = wrapped(text, open: "<mark>", close: "</mark>", marks: marks, applying: { $0.highlight = true }) {
      return match
    }
    if text.hasPrefix(colorOpenPrefix), let match = matchColorSpan(text, marks: marks) {
      return match
    }
    if text.hasPrefix("["), let match = matchLink(text, marks: marks) {
      return match
    }
    return nil
  }

  static func wrapped(
    _ text: Substring, open: String, close: String,
    marks: InlineMarks, applying: (inout InlineMarks) -> Void
  ) -> (runs: [RichTextRun], rest: Substring)? {
    let afterOpen = text.dropFirst(open.count)
    guard let closeRange = afterOpen.range(of: close), closeRange.lowerBound != afterOpen.startIndex
    else { return nil }

    var inner = marks
    applying(&inner)
    return (runs(in: afterOpen[..<closeRange.lowerBound], marks: inner), afterOpen[closeRange.upperBound...])
  }

  static func literal(
    _ text: Substring, open: String, close: String,
    marks: InlineMarks, applying: (inout InlineMarks) -> Void
  ) -> (runs: [RichTextRun], rest: Substring)? {
    let afterOpen = text.dropFirst(open.count)
    guard let closeRange = afterOpen.range(of: close), closeRange.lowerBound != afterOpen.startIndex
    else { return nil }

    var inner = marks
    applying(&inner)
    let run = RichTextRun(text: String(afterOpen[..<closeRange.lowerBound]), marks: inner)
    return ([run], afterOpen[closeRange.upperBound...])
  }

  static func matchColorSpan(_ text: Substring, marks: InlineMarks) -> (runs: [RichTextRun], rest: Substring)? {
    let afterPrefix = text.dropFirst(colorOpenPrefix.count)
    guard let openEnd = afterPrefix.range(of: "\">") else { return nil }

    var color = String(afterPrefix[..<openEnd.lowerBound])
    if color.hasSuffix(";") { color.removeLast() }

    let body = afterPrefix[openEnd.upperBound...]
    guard let closeRange = body.range(of: "</span>") else { return nil }

    var inner = marks
    inner.color = color
    return (runs(in: body[..<closeRange.lowerBound], marks: inner), body[closeRange.upperBound...])
  }

  static func matchLink(_ text: Substring, marks: InlineMarks) -> (runs: [RichTextRun], rest: Substring)? {
    let afterOpen = text.dropFirst()
    guard let mid = afterOpen.range(of: "]("), mid.lowerBound != afterOpen.startIndex else { return nil }

    let urlPart = afterOpen[mid.upperBound...]
    guard let close = urlPart.firstIndex(of: ")"), close != urlPart.startIndex else { return nil }

    var inner = marks
    inner.link = String(urlPart[..<close])
    return (runs(in: afterOpen[..<mid.lowerBound], marks: inner), urlPart[urlPart.index(after: close)...])
  }

  static func serialize(_ run: RichTextRun) -> String {
    var out = run.text
    let marks = run.marks

    if marks.code { out = "`\(out)`" }
    if marks.bold && marks.italic {
      out = "***\(out)***"
    } else if marks.bold {
      out = "**\(out)**"
    } else if marks.italic {
      out = "*\(out)*"
    }
    if marks.underline { out = "<u>\(out)</u>" }
    if marks.highlight { out = "<mark>\(out)</mark>" }
    if let color = marks.color { out = "<span style=\"color:\(color);\">\(out)</span>" }
    if let link = marks.link { out = "[\(out)](\(link))" }
    return out
  }
}
