import AppKit
import Observation
import UniformTypeIdentifiers

@MainActor
@Observable
final class EditorViewModel {
  private(set) var state: EditorState
  private(set) var draft: Draft
  private(set) var focusEpoch = 0
  private(set) var textSelection: (blockID: UUID, range: Range<Int>)?
  var slashMenuBlockID: UUID?
  var metaPanelShown = false
  var lastSaveError: String?

  let store: DraftStore
  let macro: MacroRunner
  private let autosave = AutosaveScheduler()
  private var undoStack: [EditorState] = []
  private var redoStack: [EditorState] = []
  private var lastTypingSnapshotAt: Date?

  init(draft: Draft, store: DraftStore, macro: MacroRunner) {
    self.draft = draft
    self.store = store
    self.macro = macro
    state = EditorState(blocks: draft.document.blocks)
  }
}

extension EditorViewModel {
  var blockSelectionID: UUID? {
    guard case .block(let id) = state.selection else { return nil }
    return id
  }

  var selectedBlockID: UUID? {
    switch state.selection {
    case .caret(let id, _): id
    case .block(let id): id
    case .blocks(_, let head): head
    case .all: nil
    }
  }

  var isAllSelected: Bool {
    state.selection == .all
  }

  var hasMultiBlockSelection: Bool {
    switch state.selection {
    case .all, .blocks: true
    case .caret, .block: false
    }
  }

  var isBlockLevelSelection: Bool {
    switch state.selection {
    case .caret: false
    case .all, .block, .blocks: true
    }
  }

  func isRowHighlighted(_ id: UUID) -> Bool {
    state.isSelected(id)
  }

  func isTextBlock(_ id: UUID) -> Bool {
    state.blocks.first { $0.id == id }?.content.isText == true
  }

  var caretOffset: Int {
    guard case .caret(_, let offset) = state.selection else { return 0 }
    return offset
  }

  var title: String {
    get { draft.document.title ?? draft.meta.title }
    set {
      draft.document.title = newValue
      draft.meta.title = newValue
      setFrontmatter("title", to: newValue)
      scheduleSave()
    }
  }

  var category: String {
    get { draft.meta.category }
    set {
      draft.meta.category = newValue
      setFrontmatter("category", to: newValue)
      scheduleSave()
    }
  }

  var hashtagsText: String {
    get { draft.meta.hashtags.joined(separator: " ") }
    set {
      draft.meta.hashtags = newValue.split(separator: " ").map(String.init)
      scheduleSave()
    }
  }
}

extension EditorViewModel {
  func backspaceAtStart(of id: UUID) {
    apply {
      $0.select(.caret(blockID: id, offset: 0))
      $0.backspace()
    }
  }

  func insertNewline(at id: UUID, offset: Int) {
    apply {
      $0.select(.caret(blockID: id, offset: offset))
      $0.insertNewline()
    }
  }

  func toggleSessionTitle(at id: UUID, offset: Int) {
    apply {
      $0.select(.caret(blockID: id, offset: offset))
      $0.toggleSessionTitle()
    }
  }

  func toggleSubTitle(at id: UUID, offset: Int) {
    apply {
      $0.select(.caret(blockID: id, offset: offset))
      $0.toggleSubTitle()
    }
  }

  func selectBlock(_ id: UUID) {
    apply { $0.select(.block(blockID: id)) }
  }

  func backspaceOnBlock(_ id: UUID) {
    apply {
      $0.select(.block(blockID: id))
      $0.backspace()
    }
  }

  func newlineAfterBlock(_ id: UUID) {
    apply {
      $0.select(.block(blockID: id))
      $0.insertNewline()
    }
  }

  func appendParagraphAtTail() {
    guard let last = state.blocks.last else { return }

    if case .paragraph(let text) = last.content, text.isEmpty {
      apply { $0.select(.caret(blockID: last.id, offset: 0)) }
      return
    }
    apply {
      if last.content.isText {
        $0.select(.caret(blockID: last.id, offset: last.content.textLength))
      } else {
        $0.select(.block(blockID: last.id))
      }
      $0.insertNewline()
    }
  }

  enum FocusDirection {
    case previous
    case next
  }

  func selectAllBlocks() {
    apply { $0.select(.all) }
  }

  func extendSelection(_ direction: SelectionDirection) {
    apply { $0.extendSelection(direction) }
  }

  func backspaceOnCurrentSelection() {
    guard isBlockLevelSelection else { return }
    apply { $0.backspace() }
  }

  func newlineOnCurrentSelection() {
    guard isBlockLevelSelection else { return }
    apply { $0.insertNewline() }
  }

  func collapseRangeSelection() {
    guard case .blocks(_, let head) = state.selection else {
      if isAllSelected { dismissBlockSelection() }
      return
    }
    apply { $0.select(.block(blockID: head)) }
  }

  func dismissBlockSelection() {
    let targetID: UUID?
    switch state.selection {
    case .all: targetID = state.blocks.first?.id
    case .blocks(let anchor, _): targetID = anchor
    case .block(let id): targetID = id
    case .caret: targetID = nil
    }
    guard let targetID, let target = state.blocks.first(where: { $0.id == targetID }) else { return }

    apply {
      if target.content.isText {
        $0.select(.caret(blockID: target.id, offset: 0))
      } else {
        $0.select(.block(blockID: target.id))
      }
    }
  }

  func selectedMarkdown() -> String {
    switch state.selection {
    case .all:
      return ScriptMdSerializer.serializeBody(state.blocks)
    case .blocks(let anchor, let head):
      guard let a = state.blocks.firstIndex(where: { $0.id == anchor }),
            let h = state.blocks.firstIndex(where: { $0.id == head })
      else { return "" }
      return ScriptMdSerializer.serializeBody(Array(state.blocks[min(a, h)...max(a, h)]))
    case .block(let id):
      guard let block = state.blocks.first(where: { $0.id == id }) else { return "" }
      return ScriptMdSerializer.serializeBody([block])
    case .caret:
      return ""
    }
  }

  @discardableResult
  func copySelectedBlocks() -> Bool {
    guard isBlockLevelSelection else { return false }
    let markdown = selectedMarkdown()
    guard !markdown.isEmpty else { return false }

    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(markdown, forType: .string)
    return true
  }

  @discardableResult
  func cutSelectedBlocks() -> Bool {
    guard copySelectedBlocks() else { return false }
    backspaceOnCurrentSelection()
    return true
  }

  @discardableResult
  func deleteForward(from id: UUID) -> Bool {
    guard let index = state.blocks.firstIndex(where: { $0.id == id }),
          index + 1 < state.blocks.count
    else { return false }

    let next = state.blocks[index + 1]
    apply {
      if next.content.isText {
        $0.select(.caret(blockID: next.id, offset: 0))
        $0.backspace()
      } else {
        $0.select(.block(blockID: next.id))
      }
    }
    return true
  }

  enum DocumentEdge {
    case start
    case end
  }

  func moveToDocumentEdge(_ edge: DocumentEdge) {
    guard let target = edge == .start ? state.blocks.first : state.blocks.last else { return }

    apply {
      if target.content.isText {
        let offset = edge == .start ? 0 : target.content.textLength
        $0.select(.caret(blockID: target.id, offset: offset))
      } else {
        $0.select(.block(blockID: target.id))
      }
    }
  }

  @discardableResult
  func moveSelection(from id: UUID, direction: FocusDirection) -> Bool {
    guard let index = state.blocks.firstIndex(where: { $0.id == id }) else { return false }

    let targetIndex = direction == .previous ? index - 1 : index + 1
    guard state.blocks.indices.contains(targetIndex) else { return false }
    let target = state.blocks[targetIndex]

    apply {
      if target.content.isText {
        let offset = direction == .previous ? target.content.textLength : 0
        $0.select(.caret(blockID: target.id, offset: offset))
      } else {
        $0.select(.block(blockID: target.id))
      }
    }
    return true
  }
}

extension EditorViewModel {
  func undo() {
    guard let snapshot = undoStack.popLast() else { return }
    redoStack.append(state)
    state = snapshot
    lastTypingSnapshotAt = nil
    focusEpoch += 1
    scheduleSave()
  }

  func redo() {
    guard let snapshot = redoStack.popLast() else { return }
    undoStack.append(state)
    state = snapshot
    lastTypingSnapshotAt = nil
    focusEpoch += 1
    scheduleSave()
  }
}

extension EditorViewModel {
  func syncText(of id: UUID, rich text: RichText) {
    let previous = state
    state.updateText(of: id, rich: text)
    if previous.blocks != state.blocks {
      pushUndo(previous, coalesceTyping: true)
    }
    scheduleSave()
  }

  func syncTitle(of id: UUID, text: String) {
    let previous = state
    state.updateText(of: id, plain: text)
    if previous.blocks != state.blocks {
      pushUndo(previous, coalesceTyping: true)
    }
    scheduleSave()
  }

  func textSelectionChanged(blockID: UUID, range: Range<Int>) {
    textSelection = (blockID, range)
    state.select(.caret(blockID: blockID, offset: range.lowerBound))
  }

  func toggleMark(_ keyPath: WritableKeyPath<InlineMarks, Bool>) {
    guard let selection = textSelection, !selection.range.isEmpty else { return }
    apply { $0.toggleMark(keyPath, of: selection.blockID, in: selection.range) }
  }

  func setColor(_ hex: String?) {
    guard let selection = textSelection, !selection.range.isEmpty else { return }
    apply { $0.setColor(hex, of: selection.blockID, in: selection.range) }
  }

  func promptLink() {
    guard let selection = textSelection, !selection.range.isEmpty else { return }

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
      apply { $0.setLink(field.stringValue, of: selection.blockID, in: selection.range) }
    } else if response == .alertSecondButtonReturn {
      apply { $0.setLink(nil, of: selection.blockID, in: selection.range) }
    }
  }
}

extension EditorViewModel {
  func openSlashMenu(for id: UUID) {
    slashMenuBlockID = id
  }

  func applySlash(_ item: SlashItem) {
    guard let id = slashMenuBlockID else { return }
    slashMenuBlockID = nil
    state.updateText(of: id, rich: .empty)

    switch item {
    case .sessionTitle:
      apply {
        $0.select(.caret(blockID: id, offset: 0))
        $0.toggleSessionTitle()
      }
    case .subTitle:
      apply {
        $0.select(.caret(blockID: id, offset: 0))
        $0.toggleSubTitle()
      }
    case .divider:
      apply {
        $0.select(.caret(blockID: id, offset: 0))
        $0.insertDivider()
      }
    case .photo:
      pickPhotos()
    }
  }
}

extension EditorViewModel {
  func pasteImageFromPasteboard() -> Bool {
    let pasteboard = NSPasteboard.general

    if let urls = pasteboard.readObjects(
      forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]
    ) as? [URL], let url = urls.first, Self.imageExtensions.contains(url.pathExtension.lowercased()) {
      insertPhoto(data: try? Data(contentsOf: url), fileExtension: url.pathExtension.lowercased())
      return true
    }
    if let png = pasteboard.data(forType: .png) {
      insertPhoto(data: png, fileExtension: "png")
      return true
    }
    if let tiff = pasteboard.data(forType: .tiff),
       let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
      insertPhoto(data: png, fileExtension: "png")
      return true
    }
    return false
  }

  func dropImages(_ urls: [URL]) {
    for url in urls where Self.imageExtensions.contains(url.pathExtension.lowercased()) {
      insertPhoto(data: try? Data(contentsOf: url), fileExtension: url.pathExtension.lowercased())
    }
  }

  func pickPhotos() {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = false
    panel.allowsMultipleSelection = true
    panel.allowedContentTypes = [.image]
    guard panel.runModal() == .OK else { return }
    dropImages(panel.urls)
  }

  private func insertPhoto(data: Data?, fileExtension: String) {
    guard let data,
          let rel = try? ImageStore(draftFolder: draft.folder).save(data, fileExtension: fileExtension)
    else { return }
    apply { $0.insertPhoto(alt: "", rel: rel) }
  }

  private static let imageExtensions: Set<String> = [
    "png", "jpg", "jpeg", "gif", "webp", "bmp", "heic", "tiff",
  ]
}

extension EditorViewModel {
  func saveNow() {
    draft.document.blocks = state.blocks
    do {
      try store.save(draft)
      lastSaveError = nil
    } catch {
      lastSaveError = error.localizedDescription
    }
  }

  func send() {
    saveNow()
    macro.run(draftFolder: draft.folder)
  }

  func revealInFinder() {
    NSWorkspace.shared.activateFileViewerSelecting([draft.folder])
  }
}

private extension EditorViewModel {
  func apply(_ mutate: (inout EditorState) -> Void) {
    let previous = state
    mutate(&state)
    if previous.blocks != state.blocks {
      pushUndo(previous)
    }
    focusEpoch += 1
    scheduleSave()
  }

  func pushUndo(_ snapshot: EditorState, coalesceTyping: Bool = false) {
    redoStack.removeAll()

    let now = Date()
    if coalesceTyping, let last = lastTypingSnapshotAt, now.timeIntervalSince(last) < 1.0 {
      lastTypingSnapshotAt = now
      return
    }
    lastTypingSnapshotAt = coalesceTyping ? now : nil

    undoStack.append(snapshot)
    if undoStack.count > 200 {
      undoStack.removeFirst()
    }
  }

  func scheduleSave() {
    autosave.schedule { [weak self] in self?.saveNow() }
  }

  func setFrontmatter(_ key: String, to value: String) {
    if let index = draft.document.frontmatter.firstIndex(where: { $0.key == key }) {
      draft.document.frontmatter[index].value = value
    } else {
      draft.document.frontmatter.append(FrontmatterField(key: key, value: value))
    }
  }
}
