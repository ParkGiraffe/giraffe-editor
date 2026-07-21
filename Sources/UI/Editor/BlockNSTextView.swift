import AppKit

final class BlockNSTextView: NSTextView {
  var onKeyCommand: ((String) -> Bool)?
  var onPasteImage: (() -> Bool)?
  var onDidMoveToWindow: (() -> Void)?
  var onSelectAll: (() -> Bool)?

  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    onDidMoveToWindow?()
  }

  override func selectAll(_ sender: Any?) {
    if onSelectAll?() == true { return }
    super.selectAll(sender)
  }

  var onCopy: (() -> Bool)?

  override func copy(_ sender: Any?) {
    if onCopy?() == true { return }
    super.copy(sender)
  }

  var onCut: (() -> Bool)?

  override func cut(_ sender: Any?) {
    if onCut?() == true { return }
    super.cut(sender)
  }

  override var intrinsicContentSize: NSSize {
    guard let container = textContainer, let manager = layoutManager else { return .zero }
    manager.ensureLayout(for: container)
    let used = manager.usedRect(for: container)
    return NSSize(width: NSView.noIntrinsicMetric, height: ceil(used.height))
  }

  override func didChangeText() {
    super.didChangeText()
    invalidateIntrinsicContentSize()
  }

  override func setFrameSize(_ newSize: NSSize) {
    super.setFrameSize(newSize)
    invalidateIntrinsicContentSize()
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    guard window?.firstResponder == self else {
      return super.performKeyEquivalent(with: event)
    }

    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    if flags == .command || flags == [.command, .shift],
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
