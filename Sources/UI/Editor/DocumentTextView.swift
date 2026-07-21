import AppKit

final class DocumentTextView: NSTextView {
  var onKeyCommand: ((String) -> Bool)?
  var onPasteImage: (() -> Bool)?
  var onPasteRich: (() -> Bool)?
  var onCopyRich: (() -> Bool)?
  var onCutRich: (() -> Bool)?
  var onDropImages: (([URL]) -> Bool)?

  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    if let urls = sender.draggingPasteboard.readObjects(
      forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]
    ) as? [URL], !urls.isEmpty {
      let point = convert(sender.draggingLocation, from: nil)
      setSelectedRange(NSRange(location: characterIndexForInsertion(at: point), length: 0))
      if onDropImages?(urls) == true {
        return true
      }
    }
    return super.performDragOperation(sender)
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    if flags == .command,
       let characters = event.charactersIgnoringModifiers,
       onKeyCommand?(characters) == true {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

  override func copy(_ sender: Any?) {
    if onCopyRich?() == true { return }
    super.copy(sender)
  }

  override func cut(_ sender: Any?) {
    if onCutRich?() == true { return }
    super.cut(sender)
  }

  override func paste(_ sender: Any?) {
    if onPasteImage?() == true { return }
    if onPasteRich?() == true { return }
    pasteAsPlainText(sender)
  }
}
