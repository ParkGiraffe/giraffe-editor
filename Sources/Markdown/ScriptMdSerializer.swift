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
    sections.append(contentsOf: document.blocks.map(serializeBlock))

    return sections.joined(separator: "\n\n") + "\n"
  }

  static func serializeBody(_ blocks: [Block]) -> String {
    blocks.map(serializeBlock).joined(separator: "\n\n")
  }
}

private extension ScriptMdSerializer {
  static func serializeBlock(_ block: Block) -> String {
    switch block.content {
    case .paragraph(let text):
      text.isEmpty
        ? "\\"
        : InlineMarkCodec.serialize(text).replacingOccurrences(of: "\n", with: "\\\n")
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
