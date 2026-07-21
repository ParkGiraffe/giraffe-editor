import SwiftUI

struct FormatToolbarView: View {
  let vm: EditorViewModel

  var body: some View {
    HStack(spacing: 4) {
      Button("제목") { convertCaret { vm.toggleSessionTitle(at: $0, offset: $1) } }
        .help("섹션 제목 (cmd+1)")
      Button("소제목") { convertCaret { vm.toggleSubTitle(at: $0, offset: $1) } }
        .help("소제목 (cmd+2)")

      Divider().frame(height: 16)

      markButton("bold", help: "굵게 (cmd+B)") { vm.toggleMark(\.bold) }
      markButton("italic", help: "기울임 (cmd+I)") { vm.toggleMark(\.italic) }
      markButton("underline", help: "밑줄 (cmd+U)") { vm.toggleMark(\.underline) }
      markButton("highlighter", help: "형광펜") { vm.toggleMark(\.highlight) }
      markButton("chevron.left.forwardslash.chevron.right", help: "인라인 코드") { vm.toggleMark(\.code) }

      Menu {
        Button("빨강") { vm.setColor("#e03131") }
        Button("파랑") { vm.setColor("#1971c2") }
        Button("주황") { vm.setColor("#e8590c") }
        Divider()
        Button("기본색") { vm.setColor(nil) }
      } label: {
        Image(systemName: "paintpalette")
      }
      .frame(width: 50)
      .disabled(!hasTextSelection)
      .help("글자색")

      markButton("link", help: "링크") { vm.promptLink() }

      Divider().frame(height: 16)

      Button {
        vm.pickPhotos()
      } label: {
        Image(systemName: "photo")
      }
      .help("사진 추가")
    }
    .buttonStyle(.borderless)
    .padding(.horizontal, 16)
    .padding(.vertical, 6)
  }
}

private extension FormatToolbarView {
  var hasTextSelection: Bool {
    guard let selection = vm.textSelection else { return false }
    return !selection.range.isEmpty
  }

  func markButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
    }
    .disabled(!hasTextSelection)
    .help(help)
  }

  func convertCaret(_ action: (UUID, Int) -> Void) {
    guard case .caret(let id, let offset) = vm.state.selection else { return }
    action(id, offset)
  }
}
