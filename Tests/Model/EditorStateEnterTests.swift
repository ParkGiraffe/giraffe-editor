import Testing
@testable import GiraffeEditor

@Suite("블록 편집: 엔터")
struct EditorStateEnterTests {
  @Test("문단 가운데에서 엔터는 문단을 나눈다")
  func splitsParagraph() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "안녕하세요"))])
    state.select(.caret(blockID: state.blocks[0].id, offset: 2))

    state.insertNewline()

    #expect(state.blocks.map(\.content) == [
      .paragraph(RichText(plain: "안녕")), .paragraph(RichText(plain: "하세요")),
    ])
    #expect(state.selection == .caret(blockID: state.blocks[1].id, offset: 0))
  }

  @Test("서식은 문단을 나눠도 유지된다")
  func keepsMarksAcrossSplit() {
    let text = RichText(runs: [
      RichTextRun(text: "굵게", marks: InlineMarks(bold: true)),
      RichTextRun(text: "보통", marks: .none),
    ])
    var state = EditorStateFixtures.state([.paragraph(text)])
    state.select(.caret(blockID: state.blocks[0].id, offset: 2))

    state.insertNewline()

    #expect(state.blocks.map(\.content) == [
      .paragraph(RichText(runs: [RichTextRun(text: "굵게", marks: InlineMarks(bold: true))])),
      .paragraph(RichText(plain: "보통")),
    ])
  }

  @Test("제목 끝에서 엔터는 아래에 새 문단을 만든다")
  func titleEndCreatesParagraphBelow() {
    var state = EditorStateFixtures.state([.sessionTitle("제목")])
    state.select(.caret(blockID: state.blocks[0].id, offset: 2))

    state.insertNewline()

    #expect(state.blocks.map(\.content) == [.sessionTitle("제목"), .paragraph(.empty)])
    #expect(state.selection == .caret(blockID: state.blocks[1].id, offset: 0))
  }

  @Test("제목 가운데에서 엔터는 뒤쪽을 문단으로 내린다")
  func titleMiddleSplitsIntoParagraph() {
    var state = EditorStateFixtures.state([.sessionTitle("제목들")])
    state.select(.caret(blockID: state.blocks[0].id, offset: 2))

    state.insertNewline()

    #expect(state.blocks.map(\.content) == [.sessionTitle("제목"), .paragraph(RichText(plain: "들"))])
  }

  @Test("선택된 구분선에서 엔터는 아래에 빈 문단을 만든다")
  func selectedDividerCreatesParagraphBelow() {
    var state = EditorStateFixtures.state([.divider])

    state.insertNewline()

    #expect(state.blocks.map(\.content) == [.divider, .paragraph(.empty)])
    #expect(state.selection == .caret(blockID: state.blocks[1].id, offset: 0))
  }
}
