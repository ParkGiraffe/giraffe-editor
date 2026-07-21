import SwiftUI

struct BlockRowView: View {
  let block: Block
  let vm: EditorViewModel
  var focus: FocusState<UUID?>.Binding

  var body: some View {
    content
      .background(
        RoundedRectangle(cornerRadius: 4)
          .fill(vm.isRowHighlighted(block.id) ? Color.accentColor.opacity(0.15) : Color.clear)
      )
  }

  @ViewBuilder
  private var content: some View {
    switch block.content {
    case .paragraph:
      textBlock
        .popover(isPresented: slashShown, arrowEdge: .bottom) {
          SlashMenuView(vm: vm)
        }

    case .sessionTitle:
      VStack(alignment: .leading, spacing: 12) {
        Rectangle()
          .fill(Color.secondary.opacity(0.35))
          .frame(height: 1.5)
        textBlock
      }
      .padding(.top, 8)

    case .subTitle:
      textBlock

    case .divider:
      selectable(DividerBlockView(selected: vm.blockSelectionID == block.id))

    case .photo(_, let rel):
      selectable(PhotoBlockView(url: vm.draft.imageURL(rel: rel), selected: vm.blockSelectionID == block.id))
    }
  }
}

private extension BlockRowView {
  var textBlock: some View {
    TextBlockView(block: block, vm: vm)
      .frame(maxWidth: .infinity, alignment: .leading)
  }

  var slashShown: Binding<Bool> {
    Binding(
      get: { vm.slashMenuBlockID == block.id },
      set: { shown in
        if !shown { vm.slashMenuBlockID = nil }
      }
    )
  }

  func selectable(_ view: some View) -> some View {
    view
      .contentShape(Rectangle())
      .onTapGesture { vm.selectBlock(block.id) }
      .focusable()
      .focused(focus, equals: block.id)
      .onDeleteCommand {
        if vm.hasMultiBlockSelection {
          vm.backspaceOnCurrentSelection()
        } else {
          vm.backspaceOnBlock(block.id)
        }
      }
      .onMoveCommand { direction in
        switch direction {
        case .up, .left:
          vm.moveSelection(from: block.id, direction: .previous)
        case .down, .right:
          vm.moveSelection(from: block.id, direction: .next)
        @unknown default:
          break
        }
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
      .onKeyPress(.return) {
        if vm.hasMultiBlockSelection {
          vm.newlineOnCurrentSelection()
        } else {
          vm.newlineAfterBlock(block.id)
        }
        return .handled
      }
      .onKeyPress { press in
        guard press.modifiers.contains(.command) else { return .ignored }
        switch press.key {
        case .upArrow:
          vm.moveToDocumentEdge(.start)
          return .handled
        case .downArrow:
          vm.moveToDocumentEdge(.end)
          return .handled
        default:
          break
        }
        if press.characters.lowercased() == "a" {
          vm.selectAllBlocks()
          return .handled
        }
        return .ignored
      }
  }
}
