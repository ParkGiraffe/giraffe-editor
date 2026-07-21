import Foundation

enum EditorSelection: Equatable, Sendable {
  case caret(blockID: UUID, offset: Int)
  case block(blockID: UUID)
  case blocks(anchorID: UUID, headID: UUID)
  case all
}
