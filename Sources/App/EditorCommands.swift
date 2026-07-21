import SwiftUI

struct EditorCommands: Commands {
  @FocusedValue(\.editorVM) private var vm

  var body: some Commands {
    CommandGroup(replacing: .undoRedo) {
      Button("실행 취소") { vm?.undo() }
        .keyboardShortcut("z", modifiers: .command)
        .disabled(vm == nil)

      Button("다시 실행") { vm?.redo() }
        .keyboardShortcut("z", modifiers: [.command, .shift])
        .disabled(vm == nil)
    }
  }
}
