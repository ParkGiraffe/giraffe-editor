enum BlockContent: Equatable, Sendable {
  case paragraph(RichText)
  case sessionTitle(String)
  case subTitle(String)
  case divider
  case photo(alt: String, rel: String)
}

extension BlockContent {
  var isText: Bool {
    switch self {
    case .paragraph, .sessionTitle, .subTitle: true
    case .divider, .photo: false
    }
  }

  var plainText: String {
    switch self {
    case .paragraph(let text): text.plainText
    case .sessionTitle(let text), .subTitle(let text): text
    case .divider, .photo: ""
    }
  }

  var textLength: Int {
    switch self {
    case .paragraph(let text): text.length
    case .sessionTitle(let text), .subTitle(let text): text.count
    case .divider, .photo: 0
    }
  }
}
