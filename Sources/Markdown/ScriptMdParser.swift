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

  // 빈 줄 해석: 문단과 문단 사이의 빈 줄 K개는 빈 문단 K개(작성자가 벌린 간격).
  // 제목/구분선/사진 경계나 문서 시작·끝의 빈 줄은 첫 한 줄이 구분자라 K-1개.
  // 이 규칙으로 기존 /blog 초안이 바이트 단위로 왕복된다.
  static func parseBlocks(_ lines: inout ArraySlice<String>) -> [Block] {
    var blocks: [Block] = []
    var blankRun = 0
    var prevWasParagraph = false

    func emitEmpties(nextIsParagraph: Bool) {
      guard blankRun > 0 else { return }
      let count = (prevWasParagraph && nextIsParagraph) ? blankRun : blankRun - 1
      for _ in 0..<max(count, 0) {
        blocks.append(.paragraph(.empty))
      }
      blankRun = 0
    }

    while let line = lines.first {
      lines = lines.dropFirst()

      if line.isEmpty || line == "\\" {
        blankRun += 1
      } else if line == "---" {
        emitEmpties(nextIsParagraph: false)
        blocks.append(.divider())
        prevWasParagraph = false
      } else if line.hasPrefix("## ") {
        emitEmpties(nextIsParagraph: false)
        blocks.append(.sessionTitle(String(line.dropFirst(3))))
        prevWasParagraph = false
      } else if let photo = parsePhotoLine(line) {
        emitEmpties(nextIsParagraph: false)
        blocks.append(photo)
        prevWasParagraph = false
      } else if let subTitle = parseSubTitleLine(line) {
        emitEmpties(nextIsParagraph: false)
        blocks.append(.subTitle(subTitle))
        prevWasParagraph = false
      } else {
        emitEmpties(nextIsParagraph: true)
        for text in paragraphGroupLines(startingWith: line, lines: &lines) {
          blocks.append(.paragraph(InlineMarkCodec.parse(text)))
        }
        prevWasParagraph = true
      }
    }

    emitEmpties(nextIsParagraph: false)
    return blocks
  }

  // 줄 끝 백슬래시 = 다음 줄과 딱 붙는 이어짐. 각 줄이 별도 문단 블록이 된다.
  static func paragraphGroupLines(startingWith first: String, lines: inout ArraySlice<String>) -> [String] {
    var group: [String] = []
    var current = first

    while current.hasSuffix("\\"), let next = lines.first, !next.isEmpty, next != "\\" {
      group.append(String(current.dropLast()))
      lines = lines.dropFirst()
      current = next
    }
    group.append(current)
    return group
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
