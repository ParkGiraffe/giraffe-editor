import SwiftUI

struct BlockListView: View {
  let vm: EditorViewModel
  @FocusState private var focusedBlock: UUID?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 8) {
        ForEach(vm.state.blocks) { block in
          BlockRowView(block: block, vm: vm, focus: $focusedBlock)
        }

        Color.clear
          .frame(height: 140)
          .frame(maxWidth: .infinity)
          .contentShape(Rectangle())
          .onTapGesture { vm.appendParagraphAtTail() }
      }
      .padding(24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .onChange(of: vm.blockSelectionID) { _, id in
      if let id { focusedBlock = id }
    }
  }
}
