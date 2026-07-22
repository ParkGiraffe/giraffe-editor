enum ScriptMdSerializer {
  static func serialize(_ document: ScriptDocument) -> String {
    var sections: [String] = []

    if !document.frontmatter.isEmpty {
      let fields = document.frontmatter.map { "\($0.key): \($0.value)" }
      sections.append((["---"] + fields + ["---"]).joined(separator: "\n"))
    }
    if let title = document.title {
      sections.append("# \(title)")
    }
    let body = serializeBody(document.blocks)
    if !body.isEmpty {
      sections.append(body)
    }

    return sections.joined(separator: "\n\n") + "\n"
  }

  // 붙은 문단(엔터 한 번)은 백슬래시로 잇고, 빈 문단은 빈 줄로 벌린다.
  // 문단끼리는 빈 문단 수 == 빈 줄 수, 그 외 경계는 구분자 한 줄이 기본이라 +1.
  static func serializeBody(_ blocks: [Block]) -> String {
    var out = ""
    var pendingEmpties = 0
    var prevWasParagraph = false
    var isFirstContent = true

    for block in blocks {
      if case .paragraph(let text) = block.content, text.isEmpty {
        pendingEmpties += 1
        continue
      }

      let isParagraph = block.content.textKindIsParagraph
      if isFirstContent {
        if pendingEmpties > 0 {
          out += String(repeating: "\n", count: pendingEmpties + 1)
        }
      } else if prevWasParagraph, isParagraph, pendingEmpties == 0 {
        out += "\\\n"
      } else {
        let blankLines = (prevWasParagraph && isParagraph) ? pendingEmpties : pendingEmpties + 1
        out += String(repeating: "\n", count: blankLines + 1)
      }

      out += serializeBlock(block)
      pendingEmpties = 0
      prevWasParagraph = isParagraph
      isFirstContent = false
    }

    out += String(repeating: "\n", count: pendingEmpties)
    return out
  }
}

private extension ScriptMdSerializer {
  static func serializeBlock(_ block: Block) -> String {
    switch block.content {
    case .paragraph(let text):
      InlineMarkCodec.serialize(text).replacingOccurrences(of: "\n", with: "\\\n")
    case .sessionTitle(let text):
      "## \(text)"
    case .subTitle(let text):
      "**\(text)**"
    case .divider:
      "---"
    case .photo(let alt, let rel):
      "![\(alt)](\(rel))"
    }
  }
}

private extension BlockContent {
  var textKindIsParagraph: Bool {
    if case .paragraph = self { return true }
    return false
  }
}
