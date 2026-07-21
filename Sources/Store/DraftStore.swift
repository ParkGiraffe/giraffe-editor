import Foundation

struct DraftStore {
  let corpus: URL

  var draftsFolder: URL {
    corpus.appendingPathComponent("drafts")
  }

  func list() -> [DraftSummary] {
    let manager = FileManager.default
    let folders = (try? manager.contentsOfDirectory(
      at: draftsFolder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
    )) ?? []

    return folders
      .filter { $0.hasDirectoryPath }
      .compactMap(summary)
      .sorted { $0.folder.lastPathComponent > $1.folder.lastPathComponent }
  }

  func load(_ folder: URL) throws -> Draft {
    let raw = try String(contentsOf: folder.appendingPathComponent("script.md"), encoding: .utf8)
    let document = ScriptMdParser.parse(raw)
    let meta = DraftMeta.read(from: folder.appendingPathComponent("meta.json"))
    return Draft(folder: folder, document: document, meta: meta)
  }

  func save(_ draft: Draft) throws {
    let markdown = ScriptMdSerializer.serialize(draft.document)
    try Data(markdown.utf8).write(to: draft.folder.appendingPathComponent("script.md"))

    var meta = draft.meta
    meta.setImagesSourceFolder(draft.imagesFolder.path)
    try meta.write(to: draft.folder.appendingPathComponent("meta.json"))
  }

  func create(title: String) throws -> Draft {
    let date = Self.dateFormatter.string(from: Date())
    let slug = Slug.unique(Slug.make(title: title, date: date), in: draftsFolder)
    let folder = draftsFolder.appendingPathComponent(slug)

    let manager = FileManager.default
    try manager.createDirectory(at: folder.appendingPathComponent("images"), withIntermediateDirectories: true)

    var meta = DraftMeta()
    meta.title = title
    meta.category = "미정"
    meta.hashtags = []

    let document = ScriptDocument(
      frontmatter: [
        FrontmatterField(key: "title", value: title),
        FrontmatterField(key: "category", value: "미정"),
        FrontmatterField(key: "date", value: date),
      ],
      title: title,
      blocks: []
    )

    let draft = Draft(folder: folder, document: document, meta: meta)
    try save(draft)
    return draft
  }

  func delete(_ folder: URL) throws {
    try FileManager.default.trashItem(at: folder, resultingItemURL: nil)
  }

  func deleteAll() throws {
    for summary in list() {
      try delete(summary.folder)
    }
  }
}

private extension DraftStore {
  static let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd"
    formatter.locale = Locale(identifier: "en_US_POSIX")
    return formatter
  }()

  func summary(of folder: URL) -> DraftSummary? {
    guard let raw = try? String(contentsOf: folder.appendingPathComponent("script.md"), encoding: .utf8)
    else { return nil }

    let document = ScriptMdParser.parse(raw)
    let fields = Dictionary(uniqueKeysWithValues: document.frontmatter.map { ($0.key, $0.value) })
    return DraftSummary(
      folder: folder,
      title: fields["title"] ?? document.title ?? folder.lastPathComponent,
      category: fields["category"] ?? "미정",
      date: fields["date"] ?? ""
    )
  }
}
