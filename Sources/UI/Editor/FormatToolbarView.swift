import SwiftUI

struct FormatToolbarView: View {
  let vm: EditorViewModel

  var body: some View {
    HStack(spacing: 4) {
      Button("제목") { vm.textCommands?.toggleKind(.sessionTitle) }
        .help("섹션 제목 (cmd+1)")
      Button("소제목") { vm.textCommands?.toggleKind(.subTitle) }
        .help("소제목 (cmd+2)")

      Divider().frame(height: 16)

      markButton("bold", help: "굵게 (cmd+B)") { vm.textCommands?.toggleMark(\.bold) }
      markButton("italic", help: "기울임 (cmd+I)") { vm.textCommands?.toggleMark(\.italic) }
      markButton("underline", help: "밑줄 (cmd+U)") { vm.textCommands?.toggleMark(\.underline) }
      markButton("highlighter", help: "형광펜") { vm.textCommands?.toggleMark(\.highlight) }
      markButton("chevron.left.forwardslash.chevron.right", help: "인라인 코드") {
        vm.textCommands?.toggleMark(\.code)
      }

      Menu {
        Button("빨강") { vm.textCommands?.setColor("#e03131") }
        Button("파랑") { vm.textCommands?.setColor("#1971c2") }
        Button("주황") { vm.textCommands?.setColor("#e8590c") }
        Divider()
        Button("기본색") { vm.textCommands?.setColor(nil) }
      } label: {
        Image(systemName: "paintpalette")
      }
      .frame(width: 50)
      .help("글자색")

      markButton("link", help: "링크") { vm.textCommands?.promptLink() }

      Divider().frame(height: 16)

      markButton("minus", help: "구분선 (--- )") { vm.textCommands?.insertDivider() }
      markButton("photo", help: "사진 추가") { vm.textCommands?.pickPhotos() }
    }
    .buttonStyle(.borderless)
    .padding(.horizontal, 16)
    .padding(.vertical, 6)
  }
}

private extension FormatToolbarView {
  func markButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
    }
    .help(help)
  }
}
