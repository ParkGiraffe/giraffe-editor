import SwiftUI

struct BlockListView: View {
  let vm: EditorViewModel
  @FocusState private var focusedBlock: UUID?

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 8) {
          ForEach(vm.state.blocks) { block in
            BlockRowView(block: block, vm: vm, focus: $focusedBlock)
              .id(block.id)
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
      .background {
        if vm.hasMultiBlockSelection {
          MultiSelectionCatcherView(vm: vm)
        }
      }
      .onChange(of: vm.blockSelectionID) { _, id in
        guard let id, !vm.isTextBlock(id) else { return }
        focusedBlock = id
      }
      .onChange(of: vm.focusEpoch) { _, _ in
        guard let target = vm.selectedBlockID else { return }
        proxy.scrollTo(target, anchor: .center)
      }
    }
  }
}
