import AppKit

extension NSAttributedString.Key {
  static let giraffeBlockKind = NSAttributedString.Key("giraffeBlockKind")
}

@MainActor
enum DocumentBridge {
  static let lineBreak = "\u{2028}"

  static func attributedDocument(from blocks: [Block], draftFolder: URL) -> NSAttributedString {
    let result = NSMutableAttributedString()
    for (index, block) in blocks.enumerated() {
      result.append(attributedParagraph(for: block, draftFolder: draftFolder))
      if index < blocks.count - 1 {
        result.append(NSAttributedString(string: "\n", attributes: trailingAttributes(for: block)))
      }
    }
    return result
  }

  static func blocks(from attributed: NSAttributedString) -> [Block] {
    guard attributed.length > 0 else { return [] }

    let string = attributed.string as NSString
    var blocks: [Block] = []
    var location = 0

    while location <= string.length {
      let remaining = NSRange(location: location, length: string.length - location)
      let newline = string.range(of: "\n", options: [], range: remaining)
      let paragraphRange = newline.location == NSNotFound
        ? remaining
        : NSRange(location: location, length: newline.location - location)

      blocks.append(block(from: attributed.attributedSubstring(from: paragraphRange)))
      if newline.location == NSNotFound { break }
      location = newline.location + 1
    }
    return blocks
  }

  static func kindAttributes(for kind: BlockTextKind) -> [NSAttributedString.Key: Any] {
    var attributes = kind == .paragraph
      ? RichTextBridge.attributes(for: .none)
      : BlockTextStyle.baseAttributes(for: kind)
    attributes[.giraffeBlockKind] = kind
    return attributes
  }

  static func bodyAttributes(marks: InlineMarks) -> [NSAttributedString.Key: Any] {
    var attributes = RichTextBridge.attributes(for: marks)
    attributes[.giraffeBlockKind] = BlockTextKind.paragraph
    return attributes
  }
}

private extension DocumentBridge {
  static func attributedParagraph(for block: Block, draftFolder: URL) -> NSAttributedString {
    switch block.content {
    case .paragraph(let text):
      let paragraph = NSMutableAttributedString()
      for run in text.runs {
        paragraph.append(NSAttributedString(
          string: run.text.replacingOccurrences(of: "\n", with: lineBreak),
          attributes: bodyAttributes(marks: run.marks)
        ))
      }
      return paragraph

    case .sessionTitle(let text):
      return NSAttributedString(string: text, attributes: kindAttributes(for: .sessionTitle))

    case .subTitle(let text):
      return NSAttributedString(string: text, attributes: kindAttributes(for: .subTitle))

    case .divider:
      return NSAttributedString(attachment: DividerAttachment())

    case .photo(let alt, let rel):
      return NSAttributedString(attachment: PhotoAttachment(rel: rel, alt: alt, draftFolder: draftFolder))
    }
  }

  static func trailingAttributes(for block: Block) -> [NSAttributedString.Key: Any] {
    switch block.content {
    case .sessionTitle: kindAttributes(for: .sessionTitle)
    case .subTitle: kindAttributes(for: .subTitle)
    case .paragraph, .divider, .photo: bodyAttributes(marks: .none)
    }
  }

  static func block(from paragraph: NSAttributedString) -> Block {
    if let attachment = firstAttachment(in: paragraph) {
      if let photo = attachment as? PhotoAttachment {
        return .photo(alt: photo.alt, rel: photo.rel)
      }
      if attachment is DividerAttachment {
        return .divider()
      }
    }

    let kind = paragraph.length > 0
      ? paragraph.attribute(.giraffeBlockKind, at: 0, effectiveRange: nil) as? BlockTextKind
      : nil

    switch kind {
    case .sessionTitle:
      return .sessionTitle(paragraph.string)
    case .subTitle:
      return .subTitle(paragraph.string)
    case .paragraph, nil:
      var runs: [RichTextRun] = []
      paragraph.enumerateAttribute(
        .giraffeMarks, in: NSRange(location: 0, length: paragraph.length)
      ) { value, range, _ in
        let text = paragraph.attributedSubstring(from: range).string
          .replacingOccurrences(of: lineBreak, with: "\n")
        runs.append(RichTextRun(text: text, marks: value as? InlineMarks ?? .none))
      }
      return .paragraph(RichText(runs: runs))
    }
  }

  static func firstAttachment(in paragraph: NSAttributedString) -> NSTextAttachment? {
    var found: NSTextAttachment?
    paragraph.enumerateAttribute(
      .attachment, in: NSRange(location: 0, length: paragraph.length)
    ) { value, _, stop in
      if let attachment = value as? NSTextAttachment {
        found = attachment
        stop.pointee = true
      }
    }
    return found
  }
}
