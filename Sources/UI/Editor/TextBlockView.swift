import AppKit
import SwiftUI

struct TextBlockView: NSViewRepresentable {
  let block: Block
  let vm: EditorViewModel

  func makeCoordinator() -> Coordinator {
    Coordinator(vm: vm, blockID: block.id)
  }

  func makeNSView(context: Context) -> BlockNSTextView {
    let view = BlockNSTextView()
    _ = view.layoutManager

    view.delegate = context.coordinator
    view.isRichText = true
    view.allowsUndo = false
    view.drawsBackground = false
    view.textContainerInset = .zero
    view.textContainer?.lineFragmentPadding = 0
    view.textContainer?.widthTracksTextView = true
    view.isHorizontallyResizable = false
    view.isAutomaticQuoteSubstitutionEnabled = false
    view.isAutomaticDashSubstitutionEnabled = false
    view.isAutomaticTextReplacementEnabled = false
    view.setContentHuggingPriority(.defaultHigh, for: .vertical)
    view.setContentCompressionResistancePriority(.required, for: .vertical)

    view.onKeyCommand = { [weak coordinator = context.coordinator] characters in
      coordinator?.handleKeyCommand(characters) ?? false
    }
    view.onPasteImage = { [weak vm] in
      vm?.pasteImageFromPasteboard() ?? false
    }
    view.onDidMoveToWindow = { [weak coordinator = context.coordinator, weak view] in
      guard let view else { return }
      coordinator?.applyPendingFocus(to: view)
    }
    view.onSelectAll = { [weak coordinator = context.coordinator] in
      coordinator?.handleSelectAll() ?? false
    }
    view.onCopy = { [weak vm] in
      vm?.copySelectedBlocks() ?? false
    }
    view.onCut = { [weak vm] in
      vm?.cutSelectedBlocks() ?? false
    }
    return view
  }

  func updateNSView(_ view: BlockNSTextView, context: Context) {
    let coordinator = context.coordinator
    guard let kind = block.content.textKind else { return }
    let kindChanged = coordinator.kind != kind
    coordinator.kind = kind

    switch block.content {
    case .paragraph(let text):
      let viewText = RichTextBridge.richText(from: view.attributedString())
      if kindChanged || viewText != text {
        replaceContent(of: view, with: RichTextBridge.attributedString(from: text), coordinator: coordinator)
        view.typingAttributes = RichTextBridge.attributes(for: .none)
      }
    case .sessionTitle(let text), .subTitle(let text):
      if kindChanged || view.string != text {
        replaceContent(of: view, with: RichTextBridge.attributedTitle(text, kind: kind), coordinator: coordinator)
        view.typingAttributes = BlockTextStyle.baseAttributes(for: kind)
      }
    case .divider, .photo:
      return
    }

    syncFocus(to: view, coordinator: coordinator)
  }
}

private extension TextBlockView {
  func replaceContent(
    of view: BlockNSTextView, with attributed: NSAttributedString, coordinator: Coordinator
  ) {
    coordinator.isProgrammaticUpdate = true
    defer { coordinator.isProgrammaticUpdate = false }

    let selected = view.selectedRange()
    view.textStorage?.setAttributedString(attributed)

    let limit = (view.string as NSString).length
    let location = min(selected.location, limit)
    view.setSelectedRange(NSRange(location: location, length: min(selected.length, limit - location)))
    view.invalidateIntrinsicContentSize()
  }

  func syncFocus(to view: BlockNSTextView, coordinator: Coordinator) {
    guard case .caret(let id, let offset) = vm.state.selection, id == block.id,
          coordinator.lastFocusEpoch != vm.focusEpoch
    else { return }

    let range: NSRange
    if let selection = vm.textSelection, selection.blockID == block.id, !selection.range.isEmpty {
      let lower = view.string.utf16Offset(ofChar: selection.range.lowerBound)
      let upper = view.string.utf16Offset(ofChar: selection.range.upperBound)
      range = NSRange(location: lower, length: upper - lower)
    } else {
      range = NSRange(location: view.string.utf16Offset(ofChar: offset), length: 0)
    }

    coordinator.pendingFocus = (epoch: vm.focusEpoch, range: range)
    DispatchQueue.main.async {
      coordinator.applyPendingFocus(to: view)
    }
  }
}

extension TextBlockView {
  @MainActor
  final class Coordinator: NSObject, NSTextViewDelegate {
    let vm: EditorViewModel
    let blockID: UUID
    var kind: BlockTextKind?
    var lastFocusEpoch = -1
    var pendingFocus: (epoch: Int, range: NSRange)?
    var isProgrammaticUpdate = false

    init(vm: EditorViewModel, blockID: UUID) {
      self.vm = vm
      self.blockID = blockID
    }

    func applyPendingFocus(to view: BlockNSTextView) {
      guard let pending = pendingFocus, lastFocusEpoch != pending.epoch else { return }
      guard let window = view.window else { return }

      lastFocusEpoch = pending.epoch
      pendingFocus = nil
      window.makeFirstResponder(view)

      let limit = (view.string as NSString).length
      let location = min(pending.range.location, limit)
      view.setSelectedRange(
        NSRange(location: location, length: min(pending.range.length, limit - location))
      )
    }

    func textDidChange(_ notification: Notification) {
      guard !isProgrammaticUpdate, let view = notification.object as? BlockNSTextView else { return }

      if kind == .paragraph {
        let rich = RichTextBridge.richText(from: view.attributedString())
        if rich.plainText == "/" {
          vm.openSlashMenu(for: blockID)
        }
        vm.syncText(of: blockID, rich: rich)
      } else {
        vm.syncTitle(of: blockID, text: view.string)
      }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
      guard !isProgrammaticUpdate,
            let view = notification.object as? BlockNSTextView,
            view.window?.firstResponder == view
      else { return }

      let selected = view.selectedRange()
      let text = view.string
      let lower = text.charOffset(fromUTF16: selected.location)
      let upper = text.charOffset(fromUTF16: selected.location + selected.length)
      vm.textSelectionChanged(blockID: blockID, range: lower..<upper)
    }

    func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
      let selected = textView.selectedRange()

      switch selector {
      case #selector(NSResponder.deleteBackward(_:)):
        if vm.isBlockLevelSelection {
          vm.backspaceOnCurrentSelection()
          return true
        }
        guard selected.location == 0, selected.length == 0 else { return false }
        vm.backspaceAtStart(of: blockID)
        return true

      case #selector(NSResponder.insertNewline(_:)):
        if vm.isBlockLevelSelection {
          vm.newlineOnCurrentSelection()
          return true
        }
        let offset = textView.string.charOffset(fromUTF16: selected.location)
        vm.insertNewline(at: blockID, offset: offset)
        return true

      case #selector(NSResponder.deleteForward(_:)):
        if vm.isBlockLevelSelection {
          vm.backspaceOnCurrentSelection()
          return true
        }
        guard selected.length == 0,
              selected.location == (textView.string as NSString).length
        else { return false }
        return vm.deleteForward(from: blockID)

      case #selector(NSResponder.moveUpAndModifySelection(_:)):
        vm.extendSelection(.up)
        return true

      case #selector(NSResponder.moveDownAndModifySelection(_:)):
        vm.extendSelection(.down)
        return true

      case #selector(NSResponder.cancelOperation(_:)):
        guard vm.isBlockLevelSelection else { return false }
        vm.dismissBlockSelection()
        return true

      case #selector(NSResponder.moveUp(_:)):
        guard selected.location == 0 else { return false }
        return vm.moveSelection(from: blockID, direction: .previous)

      case #selector(NSResponder.moveDown(_:)):
        guard selected.location == (textView.string as NSString).length else { return false }
        return vm.moveSelection(from: blockID, direction: .next)

      case #selector(NSResponder.moveToBeginningOfDocument(_:)):
        vm.moveToDocumentEdge(.start)
        return true

      case #selector(NSResponder.moveToEndOfDocument(_:)):
        vm.moveToDocumentEdge(.end)
        return true

      default:
        return false
      }
    }

    func handleKeyCommand(_ characters: String) -> Bool {
      let offset = vm.caretOffset

      switch characters {
      case "1":
        vm.toggleSessionTitle(at: blockID, offset: offset)
        return true
      case "2":
        vm.toggleSubTitle(at: blockID, offset: offset)
        return true
      case "b":
        vm.toggleMark(\.bold)
        return true
      case "i":
        vm.toggleMark(\.italic)
        return true
      case "u":
        vm.toggleMark(\.underline)
        return true
      case "z":
        vm.undo()
        return true
      case "Z":
        vm.redo()
        return true
      default:
        return false
      }
    }

    func handleSelectAll() -> Bool {
      vm.selectAllBlocks()
      return true
    }
  }
}
