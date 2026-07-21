import SwiftUI

struct SetupView: View {
  let corpus: CorpusStore

  var body: some View {
    VStack(spacing: 16) {
      Text("블로그 corpus 폴더를 선택해 주세요")
        .font(.title2.bold())
      Text("/blog 스킬이 쓰는 drafts 폴더가 들어 있는 곳입니다")
        .foregroundStyle(.secondary)

      HStack(spacing: 12) {
        Button("기본 경로 사용") {
          corpus.url = URL(fileURLWithPath: CorpusStore.suggestedPath)
        }
        .disabled(!FileManager.default.fileExists(atPath: CorpusStore.suggestedPath))

        Button("폴더 선택") { pick() }
      }

      Text(CorpusStore.suggestedPath)
        .font(.caption.monospaced())
        .foregroundStyle(.secondary)
    }
    .frame(minWidth: 560, minHeight: 320)
  }

  private func pick() {
    let panel = NSOpenPanel()
    panel.canChooseFiles = false
    panel.canChooseDirectories = true
    guard panel.runModal() == .OK, let url = panel.urls.first else { return }
    corpus.url = url
  }
}
