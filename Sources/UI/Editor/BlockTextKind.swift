enum BlockTextKind: Equatable {
  case paragraph
  case sessionTitle
  case subTitle
}

extension BlockContent {
  var textKind: BlockTextKind? {
    switch self {
    case .paragraph: .paragraph
    case .sessionTitle: .sessionTitle
    case .subTitle: .subTitle
    case .divider, .photo: nil
    }
  }
}
