import AppKit

final class PhotoAttachment: NSTextAttachment {
  let rel: String
  let alt: String

  init(rel: String, alt: String, draftFolder: URL) {
    self.rel = rel
    self.alt = alt
    super.init(data: nil, ofType: nil)

    if let image = NSImage(contentsOf: draftFolder.appendingPathComponent(rel)) {
      self.image = image
      let maxWidth: CGFloat = 480
      let scale = image.size.width > maxWidth ? maxWidth / image.size.width : 1
      bounds = CGRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale)
    } else {
      image = NSImage(systemSymbolName: "photo", accessibilityDescription: rel)
      bounds = CGRect(x: 0, y: 0, width: 24, height: 24)
    }
  }

  required init?(coder: NSCoder) {
    return nil
  }
}
