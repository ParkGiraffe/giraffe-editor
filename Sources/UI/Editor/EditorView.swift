import SwiftUI

struct EditorView: View {
  @State private var vm: EditorViewModel
  private let onClose: () -> Void

  init(draft: Draft, store: DraftStore, macro: MacroRunner, onClose: @escaping () -> Void) {
    _vm = State(initialValue: EditorViewModel(draft: draft, store: store, macro: macro))
    self.onClose = onClose
  }

  var body: some View {
    @Bindable var vm = vm

    VStack(spacing: 0) {
      HStack(spacing: 12) {
        Button {
          vm.saveNow()
          onClose()
        } label: {
          Image(systemName: "chevron.left")
        }

        TextField("제목", text: $vm.title)
          .textFieldStyle(.plain)
          .font(.title2.bold())

        Spacer()

        Button {
          vm.send()
        } label: {
          Label("보내기", systemImage: "paperplane")
        }
        .disabled(vm.macro.phase == .running)

        Button {
          vm.metaPanelShown.toggle()
        } label: {
          Image(systemName: "sidebar.trailing")
        }
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 10)

      FormatToolbarView(vm: vm)
      Divider()
      BlockListView(vm: vm)
    }
    .inspector(isPresented: $vm.metaPanelShown) {
      MetaPanelView(vm: vm)
        .inspectorColumnWidth(min: 240, ideal: 280)
    }
    .overlay(alignment: .bottomTrailing) {
      MacroToastView(runner: vm.macro)
    }
    .dropDestination(for: URL.self) { urls, _ in
      vm.dropImages(urls)
      return true
    }
    .focusedSceneValue(\.editorVM, vm)
    .frame(minWidth: 720, minHeight: 480)
  }
}
