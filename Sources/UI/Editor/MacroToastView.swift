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
      .frame(width: 380, alignment: .leading)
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
      "매크로 실행 중: 네이버 창을 그대로 두세요"
    case .finished(0):
      "매크로 완료: 발행 버튼은 직접 눌러 주세요"
    case .finished(let code):
      "매크로 종료 (코드 \(code))"
    case .failed(let message):
      message
    }
  }
}
