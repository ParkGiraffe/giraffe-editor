import Foundation

@MainActor
protocol EditorTextCommands: AnyObject {
  func toggleKind(_ kind: BlockTextKind)
  func toggleMark(_ keyPath: WritableKeyPath<InlineMarks, Bool>)
  func setColor(_ hex: String?)
  func promptLink()
  func insertDivider()
  func insertPhotos(urls: [URL])
  func pickPhotos()
}
