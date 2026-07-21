import Testing
@testable import GiraffeEditor

@Suite("서식 적용")
struct RichTextMarkTests {
  @Test("선택 범위에 굵게를 걸면 그 범위만 굵어진다")
  func boldsOnlySelectedRange() {
    let text = RichText(plain: "안녕하세요")

    let bolded = text.togglingMark(\.bold, in: 1..<3)

    #expect(bolded.runs == [
      RichTextRun(text: "안", marks: .none),
      RichTextRun(text: "녕하", marks: InlineMarks(bold: true)),
      RichTextRun(text: "세요", marks: .none),
    ])
  }

  @Test("이미 전부 굵은 범위에 다시 걸면 굵기가 풀린다")
  func togglesOffWhenUniform() {
    let text = RichText(plain: "안녕하세요").togglingMark(\.bold, in: 0..<5)

    let toggled = text.togglingMark(\.bold, in: 0..<5)

    #expect(toggled == RichText(plain: "안녕하세요"))
  }

  @Test("일부만 굵은 범위에 걸면 전체가 굵어진다")
  func mixedRangeBecomesUniform() {
    let text = RichText(plain: "안녕하세요").togglingMark(\.bold, in: 0..<2)

    let toggled = text.togglingMark(\.bold, in: 0..<5)

    #expect(toggled.runs == [RichTextRun(text: "안녕하세요", marks: InlineMarks(bold: true))])
  }

  @Test("색은 범위에 지정하고 nil로 지운다")
  func setsAndClearsColor() {
    let text = RichText(plain: "빨강파랑")

    let colored = text.settingColor("#e03131", in: 0..<2)
    #expect(colored.runs.first == RichTextRun(text: "빨강", marks: InlineMarks(color: "#e03131")))

    let cleared = colored.settingColor(nil, in: 0..<2)
    #expect(cleared == text)
  }

  @Test("모델의 서식 토글은 문단 블록에만 적용된다")
  func stateTogglesOnlyParagraphs() {
    var state = EditorStateFixtures.state([.sessionTitle("제목"), .paragraph(RichText(plain: "본문"))])

    state.toggleMark(\.bold, of: state.blocks[0].id, in: 0..<2)
    #expect(state.blocks[0].content == .sessionTitle("제목"))

    state.toggleMark(\.bold, of: state.blocks[1].id, in: 0..<2)
    #expect(state.blocks[1].content == .paragraph(
      RichText(runs: [RichTextRun(text: "본문", marks: InlineMarks(bold: true))])
    ))
  }

  @Test("타이핑 동기화는 커서를 새 텍스트 길이 안으로 되돌린다")
  func typingSyncClampsCaret() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "가나다라"))])
    state.select(.caret(blockID: state.blocks[0].id, offset: 4))

    state.updateText(of: state.blocks[0].id, rich: RichText(plain: "가나"))

    #expect(state.selection == .caret(blockID: state.blocks[0].id, offset: 2))
  }
}
