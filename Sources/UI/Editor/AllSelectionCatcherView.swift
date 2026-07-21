import SwiftUI

struct AllSelectionCatcherView: View {
  let vm: EditorViewModel
  @FocusState private var catching: Bool

  var body: some View {
    Color.clear
      .frame(width: 0, height: 0)
      .focusable()
      .focused($catching)
      .onAppear { catching = true }
      .onDeleteCommand { vm.deleteAllBlocks() }
      .onCopyCommand {
        [NSItemProvider(object: vm.allMarkdown() as NSString)]
      }
      .onKeyPress(.escape) {
        vm.dismissAllSelection()
        return .handled
      }
  }
}
