import Foundation

struct EditorState: Equatable, Sendable {
  private(set) var blocks: [Block]
  private(set) var selection: EditorSelection

  init(blocks: [Block]) {
    let safe = blocks.isEmpty ? [Block.paragraph(.empty)] : blocks
    self.blocks = safe

    if let firstText = safe.first(where: { $0.content.isText }) {
      selection = .caret(blockID: firstText.id, offset: 0)
    } else {
      selection = .block(blockID: safe[0].id)
    }
  }
}

extension EditorState {
  mutating func select(_ new: EditorSelection) {
    guard isValid(selection: new) else { return }
    selection = new
  }

  mutating func backspace() {
    switch selection {
    case .all:
      clearAllBlocks()
    case .blocks(let anchor, let head):
      deleteRange(anchorID: anchor, headID: head)
    case .block(let id):
      deleteBlock(id)
    case .caret(let id, let offset):
      guard let index = index(of: id) else { return }
      if offset > 0 {
        deleteCharacter(in: index, before: offset)
      } else {
        backspaceAtBlockStart(index)
      }
    }
  }

  mutating func extendSelection(_ direction: SelectionDirection) {
    switch selection {
    case .all:
      return
    case .caret(let id, _):
      selection = .block(blockID: id)
    case .block(let id):
      guard let index = index(of: id) else { return }
      let target = direction == .up ? index - 1 : index + 1
      guard blocks.indices.contains(target) else { return }
      selection = .blocks(anchorID: id, headID: blocks[target].id)
    case .blocks(let anchor, let head):
      guard let headIndex = index(of: head) else { return }
      let target = direction == .up ? headIndex - 1 : headIndex + 1
      guard blocks.indices.contains(target) else { return }
      let newHead = blocks[target].id
      selection = newHead == anchor
        ? .block(blockID: anchor)
        : .blocks(anchorID: anchor, headID: newHead)
    }
  }

  func isSelected(_ id: UUID) -> Bool {
    switch selection {
    case .all:
      return true
    case .block(let selected):
      return selected == id
    case .blocks(let anchor, let head):
      guard let a = index(of: anchor), let h = index(of: head), let i = index(of: id)
      else { return false }
      return (min(a, h)...max(a, h)).contains(i)
    case .caret:
      return false
    }
  }

  mutating func insertNewline() {
    switch selection {
    case .all:
      clearAllBlocks()
    case .blocks(let anchor, let head):
      deleteRange(anchorID: anchor, headID: head)
    case .block(let id):
      guard let index = index(of: id) else { return }
      insertParagraph(.empty, after: index)
    case .caret(let id, let offset):
      guard let index = index(of: id) else { return }

      switch blocks[index].content {
      case .paragraph(let text):
        let (head, tail) = text.split(at: offset)
        blocks[index].content = .paragraph(head)
        insertParagraph(tail, after: index)
      case .sessionTitle(let text):
        let cut = text.index(text.startIndex, offsetBy: offset)
        blocks[index].content = .sessionTitle(String(text[..<cut]))
        insertParagraph(RichText(plain: String(text[cut...])), after: index)
      case .subTitle(let text):
        let cut = text.index(text.startIndex, offsetBy: offset)
        blocks[index].content = .subTitle(String(text[..<cut]))
        insertParagraph(RichText(plain: String(text[cut...])), after: index)
      case .divider, .photo:
        insertParagraph(.empty, after: index)
      }
    }
  }

  mutating func toggleSessionTitle() {
    convertCaretBlock { content in
      switch content {
      case .paragraph(let text): .sessionTitle(text.plainText)
      case .sessionTitle(let text): .paragraph(RichText(plain: text))
      case .subTitle(let text): .sessionTitle(text)
      case .divider, .photo: nil
      }
    }
  }

  mutating func toggleSubTitle() {
    convertCaretBlock { content in
      switch content {
      case .paragraph(let text): .subTitle(text.plainText)
      case .subTitle(let text): .paragraph(RichText(plain: text))
      case .sessionTitle(let text): .subTitle(text)
      case .divider, .photo: nil
      }
    }
  }

  mutating func insertDivider() {
    insertBlock(Block.divider())
  }

  mutating func insertPhoto(alt: String, rel: String) {
    insertBlock(Block.photo(alt: alt, rel: rel))
  }

  mutating func toggleMark(_ keyPath: WritableKeyPath<InlineMarks, Bool>, of id: UUID, in range: Range<Int>) {
    updateParagraph(of: id) { $0.togglingMark(keyPath, in: range) }
  }

  mutating func setColor(_ color: String?, of id: UUID, in range: Range<Int>) {
    updateParagraph(of: id) { $0.settingColor(color, in: range) }
  }

  mutating func setLink(_ link: String?, of id: UUID, in range: Range<Int>) {
    updateParagraph(of: id) { $0.settingLink(link, in: range) }
  }

  mutating func updateText(of id: UUID, rich text: RichText) {
    guard let index = index(of: id), case .paragraph = blocks[index].content else { return }
    blocks[index].content = .paragraph(text)
    clampCaret(in: index)
  }

  mutating func updateText(of id: UUID, plain text: String) {
    guard let index = index(of: id) else { return }

    switch blocks[index].content {
    case .sessionTitle: blocks[index].content = .sessionTitle(text)
    case .subTitle: blocks[index].content = .subTitle(text)
    case .paragraph, .divider, .photo: return
    }
    clampCaret(in: index)
  }

  var isValid: Bool {
    !blocks.isEmpty && isValid(selection: selection)
  }
}

private extension EditorState {
  func index(of id: UUID) -> Int? {
    blocks.firstIndex { $0.id == id }
  }

  func isValid(selection: EditorSelection) -> Bool {
    switch selection {
    case .all:
      return !blocks.isEmpty
    case .block(let id):
      return index(of: id) != nil
    case .blocks(let anchor, let head):
      return index(of: anchor) != nil && index(of: head) != nil
    case .caret(let id, let offset):
      guard let index = index(of: id), blocks[index].content.isText else { return false }
      return offset >= 0 && offset <= blocks[index].content.textLength
    }
  }

  mutating func clearAllBlocks() {
    let empty = Block.paragraph(.empty)
    blocks = [empty]
    selection = .caret(blockID: empty.id, offset: 0)
  }

  mutating func deleteCharacter(in index: Int, before offset: Int) {
    let block = blocks[index]

    switch block.content {
    case .paragraph(let text):
      blocks[index].content = .paragraph(text.removingCharacter(at: offset - 1))
    case .sessionTitle(var text):
      text.remove(at: text.index(text.startIndex, offsetBy: offset - 1))
      blocks[index].content = .sessionTitle(text)
    case .subTitle(var text):
      text.remove(at: text.index(text.startIndex, offsetBy: offset - 1))
      blocks[index].content = .subTitle(text)
    case .divider, .photo:
      return
    }
    selection = .caret(blockID: block.id, offset: offset - 1)
  }

  mutating func backspaceAtBlockStart(_ index: Int) {
    let block = blocks[index]

    switch block.content {
    case .sessionTitle(let text):
      blocks[index].content = .paragraph(RichText(plain: text))
      selection = .caret(blockID: block.id, offset: 0)

    case .subTitle(let text):
      blocks[index].content = .paragraph(RichText(plain: text))
      selection = .caret(blockID: block.id, offset: 0)

    case .paragraph(let text):
      guard index > 0 else { return }
      let prev = blocks[index - 1]

      switch prev.content {
      case .paragraph(let prevText):
        blocks[index - 1].content = .paragraph(prevText.appending(text))
        blocks.remove(at: index)
        selection = .caret(blockID: prev.id, offset: prevText.length)
      case .sessionTitle(let prevText):
        blocks[index - 1].content = .sessionTitle(prevText + text.plainText)
        blocks.remove(at: index)
        selection = .caret(blockID: prev.id, offset: prevText.count)
      case .subTitle(let prevText):
        blocks[index - 1].content = .subTitle(prevText + text.plainText)
        blocks.remove(at: index)
        selection = .caret(blockID: prev.id, offset: prevText.count)
      case .divider, .photo:
        selection = .block(blockID: prev.id)
      }

    case .divider, .photo:
      selection = .block(blockID: block.id)
    }
  }

  mutating func deleteBlock(_ id: UUID) {
    guard let index = index(of: id) else { return }
    blocks.remove(at: index)
    selectAfterRemoval(at: index)
  }

  mutating func deleteRange(anchorID: UUID, headID: UUID) {
    guard let anchor = index(of: anchorID), let head = index(of: headID) else { return }
    let lower = min(anchor, head)
    blocks.removeSubrange(lower...max(anchor, head))
    selectAfterRemoval(at: lower)
  }

  mutating func selectAfterRemoval(at index: Int) {
    guard !blocks.isEmpty else {
      let empty = Block.paragraph(.empty)
      blocks = [empty]
      selection = .caret(blockID: empty.id, offset: 0)
      return
    }

    if index < blocks.count {
      let next = blocks[index]
      selection = next.content.isText
        ? .caret(blockID: next.id, offset: 0)
        : .block(blockID: next.id)
    } else {
      let prev = blocks[index - 1]
      selection = prev.content.isText
        ? .caret(blockID: prev.id, offset: prev.content.textLength)
        : .block(blockID: prev.id)
    }
  }

  mutating func insertParagraph(_ text: RichText, after index: Int) {
    let block = Block.paragraph(text)
    blocks.insert(block, at: index + 1)
    selection = .caret(blockID: block.id, offset: 0)
  }

  mutating func insertBlock(_ block: Block) {
    let anchor: Int
    switch selection {
    case .all, .blocks:
      return
    case .caret(let id, _), .block(let id):
      guard let index = index(of: id) else { return }
      anchor = index
    }
    blocks.insert(block, at: anchor + 1)

    if anchor + 2 < blocks.count, blocks[anchor + 2].content.isText {
      selection = .caret(blockID: blocks[anchor + 2].id, offset: 0)
    } else {
      insertParagraph(.empty, after: anchor + 1)
    }
  }

  mutating func updateParagraph(of id: UUID, _ transform: (RichText) -> RichText) {
    guard let index = index(of: id), case .paragraph(let text) = blocks[index].content else { return }
    blocks[index].content = .paragraph(transform(text))
    clampCaret(in: index)
  }

  mutating func clampCaret(in index: Int) {
    guard case .caret(let id, let offset) = selection, id == blocks[index].id else { return }
    selection = .caret(blockID: id, offset: min(offset, blocks[index].content.textLength))
  }

  mutating func convertCaretBlock(_ convert: (BlockContent) -> BlockContent?) {
    guard case .caret(let id, let offset) = selection,
          let index = index(of: id),
          let converted = convert(blocks[index].content)
    else { return }

    blocks[index].content = converted
    selection = .caret(blockID: id, offset: min(offset, converted.textLength))
  }
}
