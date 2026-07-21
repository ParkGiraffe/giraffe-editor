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

  static func baseAttributes(for kind: BlockTextKind) -> [NSAttributedString.Key: Any] {
    switch kind {
    case .paragraph:
      [.font: bodyFont, .foregroundColor: NSColor.labelColor]
    case .sessionTitle:
      [.font: sessionTitleFont, .foregroundColor: onHighlightText, .backgroundColor: highlightBackground]
    case .subTitle:
      [.font: subTitleFont, .foregroundColor: NSColor.labelColor]
    }
  }
}
