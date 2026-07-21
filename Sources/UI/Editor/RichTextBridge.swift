import AppKit

extension NSAttributedString.Key {
  static let giraffeMarks = NSAttributedString.Key("giraffeMarks")
}

@MainActor
enum RichTextBridge {
  static func attributedString(from text: RichText) -> NSAttributedString {
    let result = NSMutableAttributedString()
    for run in text.runs {
      result.append(NSAttributedString(string: run.text, attributes: attributes(for: run.marks)))
    }
    return result
  }

  static func attributedTitle(_ text: String, kind: BlockTextKind) -> NSAttributedString {
    NSAttributedString(string: text, attributes: BlockTextStyle.baseAttributes(for: kind))
  }

  static func richText(from attributed: NSAttributedString) -> RichText {
    var runs: [RichTextRun] = []
    attributed.enumerateAttribute(
      .giraffeMarks, in: NSRange(location: 0, length: attributed.length)
    ) { value, range, _ in
      let text = attributed.attributedSubstring(from: range).string
      runs.append(RichTextRun(text: text, marks: value as? InlineMarks ?? .none))
    }
    return RichText(runs: runs)
  }

  static func attributes(for marks: InlineMarks) -> [NSAttributedString.Key: Any] {
    var font = marks.code ? BlockTextStyle.codeFont : BlockTextStyle.bodyFont
    var traits: NSFontTraitMask = []
    if marks.bold { traits.insert(.boldFontMask) }
    if marks.italic { traits.insert(.italicFontMask) }
    if !traits.isEmpty { font = NSFontManager.shared.convert(font, toHaveTrait: traits) }

    var attributes: [NSAttributedString.Key: Any] = [
      .font: font,
      .foregroundColor: NSColor.labelColor,
      .paragraphStyle: BlockTextStyle.bodyParagraphStyle,
      .giraffeMarks: marks,
    ]
    if marks.code {
      attributes[.backgroundColor] = BlockTextStyle.codeBackground
      attributes[.foregroundColor] = BlockTextStyle.codeForeground
    }
    if marks.highlight {
      attributes[.backgroundColor] = BlockTextStyle.highlightBackground
      attributes[.foregroundColor] = BlockTextStyle.onHighlightText
    }
    if let hex = marks.color, let color = NSColor(hex: hex) {
      attributes[.foregroundColor] = color
    }
    if marks.underline {
      attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue
    }
    if let link = marks.link, let url = URL(string: link) {
      attributes[.link] = url
    }
    return attributes
  }
}
