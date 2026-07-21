import AppKit

final class DividerAttachmentCell: NSTextAttachmentCell {
  override func cellFrame(
    for textContainer: NSTextContainer,
    proposedLineFragment lineFrag: NSRect,
    glyphPosition position: NSPoint,
    characterIndex charIndex: Int
  ) -> NSRect {
    NSRect(x: 0, y: 0, width: max(lineFrag.width - 8, 40), height: 22)
  }

  override func draw(withFrame cellFrame: NSRect, in controlView: NSView?) {
    NSColor.secondaryLabelColor.withAlphaComponent(0.4).setFill()
    NSRect(x: cellFrame.minX, y: cellFrame.midY - 0.75, width: cellFrame.width, height: 1.5).fill()
  }
}
