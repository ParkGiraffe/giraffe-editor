import SwiftUI

struct MacroToastView: View {
  let runner: MacroRunner

  var body: some View {
    if runner.phase != .idle {
      VStack(alignment: .leading, spacing: 6) {
        Text(header)
          .font(.headline)

        ForEach(Array(runner.outputLines.suffix(4).enumerated()), id: \.offset) { _, line in
          Text(line)
            .font(.caption.monospaced())
            .lineLimit(1)
            .foregroundStyle(.secondary)
        }

        if showsHandoffHint {
          Text("Claude 세션에서 \"초안 \(runner.draftName) 이어서 올려줘\"라고 하면 이어받아 진단합니다")
            .font(.caption)
            .foregroundStyle(.secondary)
        }

        HStack {
          Spacer()
          if runner.phase == .running {
            Button("중단", role: .destructive) { runner.cancel() }
          } else {
            Button("닫기") { runner.dismiss() }
          }
        }
      }
      .padding(12)
      .frame(width: 400, alignment: .leading)
      .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
      .padding(16)
    }
  }
}

private extension MacroToastView {
  var header: String {
    switch runner.phase {
    case .idle:
      ""
    case .running:
      "네이버 업로드 중: 창과 키보드를 건드리지 마세요"
    case .finished(0):
      "업로드 완료: 발행 버튼은 직접 눌러 주세요"
    case .finished(1):
      "중단: Chrome 창이 포커스를 받지 못했습니다"
    case .finished(4):
      "중단: 제목 입력이 확인되지 않아 본문을 붙이지 않았습니다"
    case .finished(2):
      "일부 조각이 실패했습니다. 네이버 화면을 확인해 주세요"
    case .finished(let code):
      "업로드 종료 (코드 \(code))"
    case .failed(let message):
      message
    }
  }

  var showsHandoffHint: Bool {
    switch runner.phase {
    case .finished(let code):
      code != 0
    case .failed:
      true
    case .idle, .running:
      false
    }
  }
}
