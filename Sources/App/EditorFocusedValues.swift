import SwiftUI

struct EditorVMFocusedKey: FocusedValueKey {
  typealias Value = EditorViewModel
}

extension FocusedValues {
  var editorVM: EditorViewModel? {
    get { self[EditorVMFocusedKey.self] }
    set { self[EditorVMFocusedKey.self] = newValue }
  }
}
