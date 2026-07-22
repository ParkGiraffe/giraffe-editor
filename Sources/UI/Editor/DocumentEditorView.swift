import AppKit
import SwiftUI

struct DocumentEditorView: NSViewRepresentable {
  let vm: EditorViewModel

  func makeCoordinator() -> Coordinator {
    Coordinator(vm: vm)
  }

  func makeNSView(context: Context) -> NSScrollView {
    let storage = NSTextStorage()
    let layoutManager = DocumentLayoutManager()
    storage.addLayoutManager(layoutManager)
    let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
    container.widthTracksTextView = true
    layoutManager.addTextContainer(container)

    let textView = DocumentTextView(frame: .zero, textContainer: container)
    textView.isRichText = true
    textView.allowsUndo = true
    textView.isAutomaticQuoteSubstitutionEnabled = false
    textView.isAutomaticDashSubstitutionEnabled = false
    textView.isAutomaticTextReplacementEnabled = false
    textView.textContainerInset = NSSize(width: 24, height: 24)
    textView.isVerticallyResizable = true
    textView.isHorizontallyResizable = false
    textView.autoresizingMask = [.width]
    textView.textContainer?.widthTracksTextView = true
    textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
    textView.minSize = .zero
    textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
    textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
    textView.delegate = context.coordinator

    let scrollView = NSScrollView()
    scrollView.hasVerticalScroller = true
    scrollView.documentView = textView

    context.coordinator.textView = textView
    context.coordinator.loadInitialContent()
    vm.textCommands = context.coordinator
    return scrollView
  }

  func updateNSView(_ scrollView: NSScrollView, context: Context) {}
}

extension DocumentEditorView {
  @MainActor
  final class Coordinator: NSObject, NSTextViewDelegate, EditorTextCommands {
    let vm: EditorViewModel
    weak var textView: DocumentTextView?
    private var isTransforming = false

    init(vm: EditorViewModel) {
      self.vm = vm
    }

    func loadInitialContent() {
      guard let textView else { return }

      let document = DocumentBridge.attributedDocument(
        from: vm.draft.document.blocks, draftFolder: vm.draft.folder
      )
      textView.textStorage?.setAttributedString(document)
      textView.onKeyCommand = { [weak self] keyCode in
        self?.handleKeyCommand(keyCode) ?? false
      }
      textView.onPasteImage = { [weak self] in
        self?.pasteImageFromPasteboard() ?? false
      }
      textView.onCopyRich = { [weak self] in
        self?.copySelectionAsMarkdown() ?? false
      }
      textView.onCutRich = { [weak self] in
        self?.cutSelectionAsMarkdown() ?? false
      }
      textView.onPasteRich = { [weak self] in
        self?.pasteMarkdownIfAvailable() ?? false
      }
      textView.onDropImages = { [weak self] urls in
        self?.dropImages(urls) ?? false
      }
    }

    func dropImages(_ urls: [URL]) -> Bool {
      let images = urls.filter { Self.imageExtensions.contains($0.pathExtension.lowercased()) }
      guard !images.isEmpty else { return false }
      insertPhotos(urls: images)
      return true
    }

    func textDidChange(_ notification: Notification) {
      guard let textView else { return }

      if !isTransforming {
        applyMarkdownShortcut(in: textView)
      }
      normalizeTypingAttributes(of: textView)
      vm.syncBlocks(DocumentBridge.blocks(from: textView.attributedString()))
    }

    func textViewDidChangeSelection(_ notification: Notification) {
      guard let textView = notification.object as? DocumentTextView else { return }
      normalizeTypingAttributes(of: textView)
    }

    // 어떤 경로로든 typingAttributes가 앱 서식을 잃으면 본문 15pt로 되돌린다.
    private func normalizeTypingAttributes(of textView: DocumentTextView) {
      guard textView.typingAttributes[.giraffeBlockKind] == nil else { return }
      textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
      guard let view = textView as? DocumentTextView else { return false }

      switch selector {
      case #selector(NSResponder.insertNewline(_:)):
        return exitHeadingOnNewline(in: view)
      case #selector(NSResponder.deleteBackward(_:)):
        return demoteHeadingAtStart(in: view)
      default:
        return false
      }
    }
  }
}

extension DocumentEditorView.Coordinator {
  func toggleKind(_ target: BlockTextKind) {
    guard let textView, let storage = textView.textStorage else { return }

    let paragraph = paragraphTextRange(at: textView.selectedRange().location, in: textView)
    let current: BlockTextKind =
      if paragraph.length > 0 {
        storage.attribute(.giraffeBlockKind, at: paragraph.location, effectiveRange: nil)
          as? BlockTextKind ?? .paragraph
      } else {
        textView.typingAttributes[.giraffeBlockKind] as? BlockTextKind ?? .paragraph
      }
    let applied = current == target ? BlockTextKind.paragraph : target
    let attributes = DocumentBridge.kindAttributes(for: applied)

    if paragraph.length > 0 {
      guard textView.shouldChangeText(in: paragraph, replacementString: nil) else { return }
      applyAttributes(attributes, range: paragraph, in: storage)
      textView.didChangeText()
    }
    textView.typingAttributes = attributes
  }

  func toggleMark(_ keyPath: WritableKeyPath<InlineMarks, Bool>) {
    guard let textView, let storage = textView.textStorage else { return }
    let range = textView.selectedRange()

    if range.length == 0 {
      var marks = typingMarks(of: textView)
      marks[keyPath: keyPath].toggle()
      textView.typingAttributes = DocumentBridge.bodyAttributes(marks: marks)
      return
    }

    var allOn = true
    eachBodyRun(in: range, storage: storage) { marks, _ in
      if !marks[keyPath: keyPath] { allOn = false }
    }
    let newValue = !allOn

    updateSelection(range, in: textView) { $0[keyPath: keyPath] = newValue }
  }

  func setColor(_ hex: String?) {
    applyToSelectionOrTyping { $0.color = hex }
  }

  func promptLink() {
    guard let textView, textView.selectedRange().length > 0 else { return }

    let alert = NSAlert()
    alert.messageText = "링크 주소"
    alert.addButton(withTitle: "적용")
    alert.addButton(withTitle: "링크 지우기")
    alert.addButton(withTitle: "취소")
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24))
    field.placeholderString = "https://"
    alert.accessoryView = field

    let response = alert.runModal()
    if response == .alertFirstButtonReturn, !field.stringValue.isEmpty {
      let link = field.stringValue
      applyToSelectionOrTyping { $0.link = link }
    } else if response == .alertSecondButtonReturn {
      applyToSelectionOrTyping { $0.link = nil }
    }
  }

  func insertDivider() {
    insertAttachmentParagraph(DividerAttachment())
  }

  func insertPhotos(urls: [URL]) {
    for url in urls {
      let ext = url.pathExtension.lowercased()
      guard Self.imageExtensions.contains(ext),
            let data = try? Data(contentsOf: url),
            let rel = try? ImageStore(draftFolder: vm.draft.folder).save(data, fileExtension: ext)
      else { continue }
      insertAttachmentParagraph(PhotoAttachment(rel: rel, alt: "", draftFolder: vm.draft.folder))
    }
  }

  func pickPhotos() {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = false
    panel.allowsMultipleSelection = true
    panel.allowedContentTypes = [.image]
    guard panel.runModal() == .OK else { return }
    insertPhotos(urls: panel.urls)
  }
}

private extension DocumentEditorView.Coordinator {
  static let imageExtensions: Set<String> = [
    "png", "jpg", "jpeg", "gif", "webp", "bmp", "heic", "tiff",
  ]

  static let markdownType = NSPasteboard.PasteboardType("com.parkgiraffe.giraffe-editor.markdown")
  static let sourceFolderType = NSPasteboard.PasteboardType("com.parkgiraffe.giraffe-editor.source-folder")

  func copySelectionAsMarkdown() -> Bool {
    guard let textView, textView.selectedRange().length > 0 else { return false }

    let selection = textView.attributedString().attributedSubstring(from: textView.selectedRange())
    let markdown = ScriptMdSerializer.serializeBody(DocumentBridge.blocks(from: selection))
    let plain = selection.string.replacingOccurrences(of: DocumentBridge.lineBreak, with: "\n")

    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()
    pasteboard.declareTypes([Self.markdownType, Self.sourceFolderType, .string], owner: nil)
    pasteboard.setString(markdown, forType: Self.markdownType)
    pasteboard.setString(vm.draft.folder.path, forType: Self.sourceFolderType)
    pasteboard.setString(plain, forType: .string)
    return true
  }

  func cutSelectionAsMarkdown() -> Bool {
    guard let textView, copySelectionAsMarkdown() else { return false }

    let range = textView.selectedRange()
    guard textView.shouldChangeText(in: range, replacementString: "") else { return true }
    textView.textStorage?.replaceCharacters(in: range, with: "")
    textView.didChangeText()
    textView.setSelectedRange(NSRange(location: range.location, length: 0))
    textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
    return true
  }

  func pasteMarkdownIfAvailable() -> Bool {
    guard let textView,
          let markdown = NSPasteboard.general.string(forType: Self.markdownType)
    else { return false }

    let sourceFolder = NSPasteboard.general.string(forType: Self.sourceFolderType)
    let blocks = ScriptMdParser.parseBody(markdown).map { importPhotoIfMissing($0, from: sourceFolder) }
    let content = DocumentBridge.attributedDocument(from: blocks, draftFolder: vm.draft.folder)
    let range = textView.selectedRange()

    guard textView.shouldChangeText(in: range, replacementString: content.string) else { return true }
    textView.textStorage?.replaceCharacters(in: range, with: content)
    textView.didChangeText()
    textView.setSelectedRange(NSRange(location: range.location + content.length, length: 0))
    return true
  }

  // 물리 키코드로 판별한다. 문자 기반은 한글 입력기에서 cmd+B가 "ㅠ"로 와서 죽는다.
  func handleKeyCommand(_ keyCode: UInt16) -> Bool {
    switch keyCode {
    case 18:  // 1
      toggleKind(.sessionTitle)
      return true
    case 19:  // 2
      toggleKind(.subTitle)
      return true
    case 11:  // B
      toggleMark(\.bold)
      return true
    case 34:  // I
      toggleMark(\.italic)
      return true
    case 32:  // U
      toggleMark(\.underline)
      return true
    default:
      return false
    }
  }

  func paragraphTextRange(at location: Int, in textView: NSTextView) -> NSRange {
    let string = textView.string as NSString
    let clamped = min(location, string.length)
    let paragraph = string.paragraphRange(for: NSRange(location: clamped, length: 0))

    var length = paragraph.length
    if length > 0, string.character(at: paragraph.location + length - 1) == 0x0A {
      length -= 1
    }
    return NSRange(location: paragraph.location, length: length)
  }

  func applyMarkdownShortcut(in textView: DocumentTextView) {
    let paragraph = paragraphTextRange(at: textView.selectedRange().location, in: textView)
    let text = (textView.string as NSString).substring(with: paragraph)

    switch text {
    case "## ":
      emptyParagraph(paragraph, thenType: .sessionTitle, in: textView)
    case "### ":
      emptyParagraph(paragraph, thenType: .subTitle, in: textView)
    case "--- ":
      replaceParagraphWithDivider(paragraph, in: textView)
    default:
      break
    }
  }

  func emptyParagraph(_ paragraph: NSRange, thenType kind: BlockTextKind, in textView: DocumentTextView) {
    isTransforming = true
    defer { isTransforming = false }

    guard textView.shouldChangeText(in: paragraph, replacementString: "") else { return }
    textView.textStorage?.replaceCharacters(in: paragraph, with: "")
    textView.didChangeText()
    textView.typingAttributes = DocumentBridge.kindAttributes(for: kind)
  }

  func replaceParagraphWithDivider(_ paragraph: NSRange, in textView: DocumentTextView) {
    isTransforming = true
    defer { isTransforming = false }

    let content = NSMutableAttributedString(attachment: DividerAttachment())
    content.append(NSAttributedString(string: "\n", attributes: DocumentBridge.bodyAttributes(marks: .none)))

    guard textView.shouldChangeText(in: paragraph, replacementString: content.string) else { return }
    textView.textStorage?.replaceCharacters(in: paragraph, with: content)
    textView.didChangeText()
    textView.setSelectedRange(NSRange(location: paragraph.location + content.length, length: 0))
    textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
  }

  func exitHeadingOnNewline(in textView: DocumentTextView) -> Bool {
    let selected = textView.selectedRange()
    guard selected.length == 0, let storage = textView.textStorage else { return false }

    let paragraph = paragraphTextRange(at: selected.location, in: textView)
    guard paragraph.length > 0,
          selected.location == paragraph.location + paragraph.length,
          let kind = storage.attribute(.giraffeBlockKind, at: paragraph.location, effectiveRange: nil)
            as? BlockTextKind,
          kind != .paragraph
    else { return false }

    guard textView.shouldChangeText(in: selected, replacementString: "\n") else { return true }
    storage.replaceCharacters(
      in: selected,
      with: NSAttributedString(string: "\n", attributes: DocumentBridge.kindAttributes(for: kind))
    )
    textView.didChangeText()
    textView.setSelectedRange(NSRange(location: selected.location + 1, length: 0))
    textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
    return true
  }

  func demoteHeadingAtStart(in textView: DocumentTextView) -> Bool {
    let selected = textView.selectedRange()
    guard selected.length == 0, let storage = textView.textStorage else { return false }

    let paragraph = paragraphTextRange(at: selected.location, in: textView)
    guard selected.location == paragraph.location,
          paragraph.length > 0,
          let kind = storage.attribute(.giraffeBlockKind, at: paragraph.location, effectiveRange: nil)
            as? BlockTextKind,
          kind != .paragraph
    else { return false }

    guard textView.shouldChangeText(in: paragraph, replacementString: nil) else { return true }
    applyAttributes(DocumentBridge.bodyAttributes(marks: .none), range: paragraph, in: storage)
    textView.didChangeText()
    textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
    return true
  }

  func typingMarks(of textView: NSTextView) -> InlineMarks {
    textView.typingAttributes[.giraffeMarks] as? InlineMarks ?? .none
  }

  func applyToSelectionOrTyping(_ mutate: (inout InlineMarks) -> Void) {
    guard let textView else { return }
    let range = textView.selectedRange()

    if range.length == 0 {
      var marks = typingMarks(of: textView)
      mutate(&marks)
      textView.typingAttributes = DocumentBridge.bodyAttributes(marks: marks)
      return
    }
    updateSelection(range, in: textView, mutate)
  }

  func updateSelection(
    _ range: NSRange, in textView: DocumentTextView, _ mutate: (inout InlineMarks) -> Void
  ) {
    guard let storage = textView.textStorage else { return }
    guard textView.shouldChangeText(in: range, replacementString: nil) else { return }

    var updates: [(NSRange, InlineMarks)] = []
    eachBodyRun(in: range, storage: storage) { marks, sub in
      var updated = marks
      mutate(&updated)
      updates.append((sub, updated))
    }

    storage.beginEditing()
    for (sub, marks) in updates {
      storage.setAttributes(DocumentBridge.bodyAttributes(marks: marks), range: sub)
    }
    storage.endEditing()
    textView.didChangeText()
  }

  func eachBodyRun(in range: NSRange, storage: NSTextStorage, _ visit: (InlineMarks, NSRange) -> Void) {
    storage.enumerateAttributes(in: range, options: []) { attributes, sub, _ in
      guard attributes[.attachment] == nil,
            (attributes[.giraffeBlockKind] as? BlockTextKind ?? .paragraph) == .paragraph
      else { return }
      visit(attributes[.giraffeMarks] as? InlineMarks ?? .none, sub)
    }
  }

  func applyAttributes(_ attributes: [NSAttributedString.Key: Any], range: NSRange, in storage: NSTextStorage) {
    storage.enumerateAttribute(.attachment, in: range, options: []) { value, sub, _ in
      guard value == nil else { return }
      storage.setAttributes(attributes, range: sub)
    }
  }

  func insertAttachmentParagraph(_ attachment: NSTextAttachment) {
    guard let textView, let storage = textView.textStorage else { return }

    let string = textView.string as NSString
    let caret = min(textView.selectedRange().location, string.length)
    let paragraph = string.paragraphRange(for: NSRange(location: caret, length: 0))
    let insertAt = NSRange(location: NSMaxRange(paragraph), length: 0)

    let content = NSMutableAttributedString()
    let endsWithNewline = paragraph.length > 0
      && string.character(at: NSMaxRange(paragraph) - 1) == 0x0A
    if paragraph.length > 0, !endsWithNewline {
      content.append(NSAttributedString(string: "\n", attributes: DocumentBridge.bodyAttributes(marks: .none)))
    }
    content.append(NSAttributedString(attachment: attachment))
    content.append(NSAttributedString(string: "\n", attributes: DocumentBridge.bodyAttributes(marks: .none)))

    guard textView.shouldChangeText(in: insertAt, replacementString: content.string) else { return }
    storage.replaceCharacters(in: insertAt, with: content)
    textView.didChangeText()
    textView.setSelectedRange(NSRange(location: insertAt.location + content.length, length: 0))
    textView.typingAttributes = DocumentBridge.bodyAttributes(marks: .none)
  }

  func pasteImageFromPasteboard() -> Bool {
    let pasteboard = NSPasteboard.general

    if let urls = pasteboard.readObjects(
      forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]
    ) as? [URL], let url = urls.first, Self.imageExtensions.contains(url.pathExtension.lowercased()) {
      insertPhotos(urls: urls)
      return true
    }
    if let png = pasteboard.data(forType: .png) {
      insertPhotoData(png)
      return true
    }
    if let tiff = pasteboard.data(forType: .tiff),
       let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
      insertPhotoData(png)
      return true
    }
    if let images = pasteboard.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
       let image = images.first,
       let tiff = image.tiffRepresentation,
       let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
      insertPhotoData(png)
      return true
    }
    return false
  }

  func insertPhotoData(_ data: Data) {
    guard let rel = try? ImageStore(draftFolder: vm.draft.folder).save(data, fileExtension: "png")
    else { return }
    insertAttachmentParagraph(PhotoAttachment(rel: rel, alt: "", draftFolder: vm.draft.folder))
  }

  func importPhotoIfMissing(_ block: Block, from sourceFolder: String?) -> Block {
    guard case .photo(let alt, let rel) = block.content,
          !FileManager.default.fileExists(atPath: vm.draft.folder.appendingPathComponent(rel).path),
          let sourceFolder
    else { return block }

    let sourceURL = URL(fileURLWithPath: sourceFolder).appendingPathComponent(rel)
    guard let data = try? Data(contentsOf: sourceURL),
          let imported = try? ImageStore(draftFolder: vm.draft.folder)
            .save(data, fileExtension: sourceURL.pathExtension.lowercased())
    else { return block }

    return Block(id: block.id, content: .photo(alt: alt, rel: imported))
  }
}
