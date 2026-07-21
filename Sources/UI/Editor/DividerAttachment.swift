import AppKit

final class DividerAttachment: NSTextAttachment {
  init() {
    super.init(data: nil, ofType: nil)
    attachmentCell = DividerAttachmentCell()
  }

  required init?(coder: NSCoder) {
    return nil
  }
}
