import AppKit

final class DocumentTextView: NSTextView {
  var onKeyCommand: ((String) -> Bool)?
  var onPasteImage: (() -> Bool)?

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    if flags == .command,
       let characters = event.charactersIgnoringModifiers,
       onKeyCommand?(characters) == true {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

  override func paste(_ sender: Any?) {
    if onPasteImage?() == true { return }
    pasteAsPlainText(sender)
  }
}
