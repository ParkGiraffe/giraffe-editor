import SwiftUI

struct MetaPanelView: View {
  @Bindable var vm: EditorViewModel

  var body: some View {
    Form {
      Section("메타") {
        TextField("카테고리", text: $vm.category)
        TextField("해시태그 (공백 구분)", text: $vm.hashtagsText, axis: .vertical)
      }

      if !vm.draft.meta.titleCandidates.isEmpty {
        Section("제목 후보") {
          ForEach(vm.draft.meta.titleCandidates, id: \.self) { candidate in
            Button(candidate) { vm.title = candidate }
              .buttonStyle(.plain)
              .foregroundStyle(.tint)
          }
        }
      }

      Section("초안") {
        LabeledContent("폴더", value: vm.draft.folder.lastPathComponent)
        if let visibility = vm.draft.meta.visibility {
          LabeledContent("공개 설정", value: visibility)
        }
        Button("Finder에서 열기") { vm.revealInFinder() }
      }

      if let error = vm.lastSaveError {
        Section {
          Text("저장 실패: \(error)")
            .foregroundStyle(.red)
        }
      }
    }
    .formStyle(.grouped)
  }
}
