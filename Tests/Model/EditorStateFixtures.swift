import Foundation
@testable import GiraffeEditor

enum EditorStateFixtures {
  static func state(_ contents: [BlockContent]) -> EditorState {
    EditorState(blocks: contents.map { Block(id: UUID(), content: $0) })
  }

  static func caretAtEnd(of state: inout EditorState) {
    guard let last = state.blocks.last else { return }

    if last.content.isText {
      state.select(.caret(blockID: last.id, offset: last.content.textLength))
    } else {
      state.select(.block(blockID: last.id))
    }
  }
}
