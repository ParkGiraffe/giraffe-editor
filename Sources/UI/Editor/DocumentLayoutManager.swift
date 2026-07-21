import AppKit

final class DocumentLayoutManager: NSLayoutManager {
  override func drawBackground(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
    super.drawBackground(forGlyphRange: glyphsToShow, at: origin)
    guard let storage = textStorage else { return }

    let charRange = characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
    let string = storage.string as NSString
    var location = charRange.location

    while location < NSMaxRange(charRange) {
      let paragraph = string.paragraphRange(for: NSRange(location: location, length: 0))
      if paragraph.length > 0,
         let kind = storage.attribute(.giraffeBlockKind, at: paragraph.location, effectiveRange: nil)
           as? BlockTextKind,
         kind == .sessionTitle {
        drawSessionTitleDivider(atCharacter: paragraph.location, origin: origin)
      }

      guard NSMaxRange(paragraph) > location else { break }
      location = NSMaxRange(paragraph)
    }
  }

  private func drawSessionTitleDivider(atCharacter character: Int, origin: NSPoint) {
    let glyphIndex = glyphIndexForCharacter(at: character)
    let fragment = lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil)

    NSColor.secondaryLabelColor.withAlphaComponent(0.35).setFill()
    NSRect(
      x: origin.x + fragment.minX,
      y: origin.y + fragment.minY + 10,
      width: fragment.width,
      height: 1.5
    ).fill()
  }
}
