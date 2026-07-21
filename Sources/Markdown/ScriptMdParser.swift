enum ScriptMdParser {
  static func parse(_ raw: String) -> ScriptDocument {
    var lines = raw.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")[...]

    let frontmatter = parseFrontmatter(&lines)
    let title = parseTitle(&lines)
    let blocks = parseBlocks(&lines)
    return ScriptDocument(frontmatter: frontmatter, title: title, blocks: blocks)
  }

  static func parseBody(_ raw: String) -> [Block] {
    var lines = raw.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")[...]
    return parseBlocks(&lines)
  }
}

private extension ScriptMdParser {
  static func parseFrontmatter(_ lines: inout ArraySlice<String>) -> [FrontmatterField] {
    guard lines.first == "---" else { return [] }

    var fields: [FrontmatterField] = []
    var rest = lines.dropFirst()
    while let line = rest.first, line != "---" {
      if let colon = line.firstIndex(of: ":") {
        let key = String(line[..<colon])
        var value = String(line[line.index(after: colon)...])
        if value.hasPrefix(" ") { value.removeFirst() }
        fields.append(FrontmatterField(key: key, value: value))
      }
      rest = rest.dropFirst()
    }

    guard rest.first == "---" else { return [] }
    lines = rest.dropFirst()
    return fields
  }

  static func parseTitle(_ lines: inout ArraySlice<String>) -> String? {
    let rest = lines.drop { $0.isEmpty }
    guard let first = rest.first, first.hasPrefix("# ") else { return nil }

    lines = rest.dropFirst()
    return String(first.dropFirst(2))
  }

  static func parseBlocks(_ lines: inout ArraySlice<String>) -> [Block] {
    var blocks: [Block] = []

    while let line = lines.first {
      lines = lines.dropFirst()

      if line.isEmpty {
        continue
      } else if line == "\\" {
        blocks.append(.paragraph(.empty))
      } else if line == "---" {
        blocks.append(.divider())
      } else if line.hasPrefix("## ") {
        blocks.append(.sessionTitle(String(line.dropFirst(3))))
      } else if let photo = parsePhotoLine(line) {
        blocks.append(photo)
      } else if let subTitle = parseSubTitleLine(line) {
        blocks.append(.subTitle(subTitle))
      } else {
        blocks.append(.paragraph(parseParagraph(startingWith: line, lines: &lines)))
      }
    }
    return blocks
  }

  static func parseParagraph(startingWith first: String, lines: inout ArraySlice<String>) -> RichText {
    var text = first
    while text.hasSuffix("\\"), let next = lines.first, !next.isEmpty {
      lines = lines.dropFirst()
      text = String(text.dropLast()) + "\n" + next
    }
    return InlineMarkCodec.parse(text)
  }

  static func parsePhotoLine(_ line: String) -> Block? {
    guard line.hasPrefix("!["), line.hasSuffix(")"), let mid = line.range(of: "](") else { return nil }

    let alt = String(line[line.index(line.startIndex, offsetBy: 2)..<mid.lowerBound])
    let rel = String(line[mid.upperBound..<line.index(before: line.endIndex)])
    guard !rel.isEmpty, !rel.contains(" ") else { return nil }
    return .photo(alt: alt, rel: rel)
  }

  static func parseSubTitleLine(_ line: String) -> String? {
    guard line.hasPrefix("**"), line.hasSuffix("**"), line.count > 4 else { return nil }

    let inner = String(line.dropFirst(2).dropLast(2))
    guard !inner.contains("**") else { return nil }
    return inner
  }
}
