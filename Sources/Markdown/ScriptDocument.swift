struct ScriptDocument: Equatable, Sendable {
  var frontmatter: [FrontmatterField]
  var title: String?
  var blocks: [Block]
}
