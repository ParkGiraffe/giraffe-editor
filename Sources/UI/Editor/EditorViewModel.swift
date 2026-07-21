import AppKit
import Observation

@MainActor
@Observable
final class EditorViewModel {
  private(set) var draft: Draft
  var metaPanelShown = false
  var lastSaveError: String?

  let store: DraftStore
  let macro: MacroRunner
  @ObservationIgnored weak var textCommands: (any EditorTextCommands)?
  private let autosave = AutosaveScheduler()

  init(draft: Draft, store: DraftStore, macro: MacroRunner) {
    self.draft = draft
    self.store = store
    self.macro = macro
  }
}

extension EditorViewModel {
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
  func syncBlocks(_ blocks: [Block]) {
    draft.document.blocks = blocks
    scheduleSave()
  }

  func dropImages(_ urls: [URL]) {
    textCommands?.insertPhotos(urls: urls)
  }

  func saveNow() {
    do {
      try store.save(draft)
      lastSaveError = nil
    } catch {
      lastSaveError = error.localizedDescription
    }
  }

  func send() {
    saveNow()
    macro.run(draftFolder: draft.folder, title: title)
  }

  func revealInFinder() {
    NSWorkspace.shared.activateFileViewerSelecting([draft.folder])
  }
}

private extension EditorViewModel {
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
