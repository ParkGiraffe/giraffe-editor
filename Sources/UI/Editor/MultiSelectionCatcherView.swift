import SwiftUI

struct MultiSelectionCatcherView: View {
  let vm: EditorViewModel
  @FocusState private var catching: Bool

  var body: some View {
    Color.clear
      .frame(width: 1, height: 1)
      .focusable()
      .focused($catching)
      .onAppear { catching = true }
      .onDeleteCommand { vm.backspaceOnCurrentSelection() }
      .onCopyCommand {
        [NSItemProvider(object: vm.selectedMarkdown() as NSString)]
      }
      .onCutCommand {
        let markdown = vm.selectedMarkdown()
        vm.backspaceOnCurrentSelection()
        return [NSItemProvider(object: markdown as NSString)]
      }
      .onKeyPress(.escape) {
        vm.dismissBlockSelection()
        return .handled
      }
      .onKeyPress { press in
        guard press.modifiers.contains(.shift) else { return .ignored }
        switch press.key {
        case .upArrow:
          vm.extendSelection(.up)
          return .handled
        case .downArrow:
          vm.extendSelection(.down)
          return .handled
        default:
          return .ignored
        }
      }
      .onMoveCommand { _ in vm.collapseRangeSelection() }
  }
}
