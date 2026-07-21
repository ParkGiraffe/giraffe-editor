import AppKit

@MainActor
enum BlockTextStyle {
  static let bodyFont = NSFont.systemFont(ofSize: 15)
  static let sessionTitleFont = NSFont.boldSystemFont(ofSize: 24)
  static let subTitleFont = NSFont.boldSystemFont(ofSize: 19)
  static let codeFont = NSFont.monospacedSystemFont(ofSize: 13.5, weight: .regular)

  static let highlightBackground = NSColor(hex: "#fff593") ?? .yellow
  static let onHighlightText = NSColor(hex: "#212529") ?? .black
  static let codeBackground = NSColor(hex: "#f2f3f5") ?? .lightGray
  static let codeForeground = NSColor(hex: "#d6336c") ?? .systemPink

  static let bodyParagraphStyle: NSParagraphStyle = {
    let style = NSMutableParagraphStyle()
    style.paragraphSpacing = 4
    return style
  }()

  static let sessionTitleParagraphStyle: NSParagraphStyle = {
    let style = NSMutableParagraphStyle()
    style.paragraphSpacingBefore = 26
    style.paragraphSpacing = 8
    return style
  }()

  static let subTitleParagraphStyle: NSParagraphStyle = {
    let style = NSMutableParagraphStyle()
    style.paragraphSpacingBefore = 14
    style.paragraphSpacing = 4
    return style
  }()

  static func baseAttributes(for kind: BlockTextKind) -> [NSAttributedString.Key: Any] {
    switch kind {
    case .paragraph:
      [.font: bodyFont, .foregroundColor: NSColor.labelColor, .paragraphStyle: bodyParagraphStyle]
    case .sessionTitle:
      [
        .font: sessionTitleFont,
        .foregroundColor: onHighlightText,
        .backgroundColor: highlightBackground,
        .paragraphStyle: sessionTitleParagraphStyle,
      ]
    case .subTitle:
      [.font: subTitleFont, .foregroundColor: NSColor.labelColor, .paragraphStyle: subTitleParagraphStyle]
    }
  }
}
