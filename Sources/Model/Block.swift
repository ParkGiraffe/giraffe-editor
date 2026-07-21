import Foundation

struct Block: Identifiable, Equatable, Sendable {
  let id: UUID
  var content: BlockContent
}

extension Block {
  static func paragraph(_ text: RichText) -> Block {
    Block(id: UUID(), content: .paragraph(text))
  }

  static func sessionTitle(_ text: String) -> Block {
    Block(id: UUID(), content: .sessionTitle(text))
  }

  static func subTitle(_ text: String) -> Block {
    Block(id: UUID(), content: .subTitle(text))
  }

  static func divider() -> Block {
    Block(id: UUID(), content: .divider)
  }

  static func photo(alt: String, rel: String) -> Block {
    Block(id: UUID(), content: .photo(alt: alt, rel: rel))
  }
}
