import SwiftUI

struct DraftsListView: View {
  let store: DraftStore
  let onOpen: (Draft) -> Void
  let onChangeCorpus: () -> Void

  @State private var summaries: [DraftSummary] = []
  @State private var search = ""
  @State private var category: String?
  @State private var askingNewTitle = false
  @State private var newTitle = ""
  @State private var confirmingDeleteAll = false
  @State private var confirmingDeleteAllFinal = false
  @State private var errorMessage: String?

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 12) {
        TextField("제목 검색", text: $search)
          .textFieldStyle(.roundedBorder)
          .frame(maxWidth: 240)

        Picker("카테고리", selection: $category) {
          Text("전체").tag(String?.none)
          ForEach(categories, id: \.self) { name in
            Text(name).tag(String?.some(name))
          }
        }
        .frame(maxWidth: 220)

        Spacer()

        Button("새 글") {
          newTitle = ""
          askingNewTitle = true
        }

        Menu {
          Button("Finder에서 corpus 열기") { revealCorpus() }
          Button("corpus 경로 변경") { onChangeCorpus() }
          Divider()
          Button("초안 전체 삭제", role: .destructive) { confirmingDeleteAll = true }
        } label: {
          Image(systemName: "ellipsis.circle")
        }
        .frame(width: 40)
      }
      .padding(12)

      if let errorMessage {
        Text(errorMessage)
          .foregroundStyle(.red)
          .padding(.bottom, 8)
      }

      Divider()

      List(filtered) { summary in
        Button {
          open(summary)
        } label: {
          VStack(alignment: .leading, spacing: 2) {
            Text(summary.title)
              .font(.body.weight(.medium))
            Text("\(summary.category)   \(summary.date)")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
          Button("삭제", role: .destructive) { delete(summary) }
        }
      }
    }
    .task { refresh() }
    .alert("새 글 제목", isPresented: $askingNewTitle) {
      TextField("제목", text: $newTitle)
      Button("만들기") { createNew() }
      Button("취소", role: .cancel) {}
    }
    .confirmationDialog(
      "초안을 전부 삭제할까요?", isPresented: $confirmingDeleteAll, titleVisibility: .visible
    ) {
      Button("계속", role: .destructive) { confirmingDeleteAllFinal = true }
      Button("취소", role: .cancel) {}
    }
    .confirmationDialog(
      "drafts 폴더 안의 초안만 휴지통으로 이동합니다. 학습 데이터는 보존됩니다.",
      isPresented: $confirmingDeleteAllFinal, titleVisibility: .visible
    ) {
      Button("전체 삭제", role: .destructive) { deleteAll() }
      Button("취소", role: .cancel) {}
    }
    .frame(minWidth: 640, minHeight: 420)
  }
}

private extension DraftsListView {
  var filtered: [DraftSummary] {
    summaries.filter { summary in
      let matchesSearch = search.isEmpty || summary.title.localizedCaseInsensitiveContains(search)
      let matchesCategory = category == nil || summary.category == category
      return matchesSearch && matchesCategory
    }
  }

  var categories: [String] {
    Array(Set(summaries.map(\.category))).sorted()
  }

  func refresh() {
    summaries = store.list()
  }

  func open(_ summary: DraftSummary) {
    do {
      onOpen(try store.load(summary.folder))
    } catch {
      errorMessage = "초안을 열 수 없습니다: \(error.localizedDescription)"
    }
  }

  func createNew() {
    let title = newTitle.isEmpty ? "제목 없는 글" : newTitle
    do {
      onOpen(try store.create(title: title))
    } catch {
      errorMessage = "초안을 만들 수 없습니다: \(error.localizedDescription)"
    }
  }

  func delete(_ summary: DraftSummary) {
    try? store.delete(summary.folder)
    refresh()
  }

  func deleteAll() {
    try? store.deleteAll()
    refresh()
  }

  func revealCorpus() {
    NSWorkspace.shared.activateFileViewerSelecting([store.corpus])
  }
}
