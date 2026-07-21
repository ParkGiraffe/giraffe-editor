import SwiftUI

struct RootView: View {
  @State private var corpus = CorpusStore()
  @State private var macro = MacroRunner()
  @State private var openDraft: Draft?

  var body: some View {
    if let url = corpus.url, FileManager.default.fileExists(atPath: url.path) {
      let store = DraftStore(corpus: url)

      if let draft = openDraft {
        EditorView(draft: draft, store: store, macro: macro) {
          openDraft = nil
        }
        .id(draft.folder)
      } else {
        DraftsListView(
          store: store,
          onOpen: { openDraft = $0 },
          onChangeCorpus: { corpus.url = nil }
        )
      }
    } else {
      SetupView(corpus: corpus)
    }
  }
}
