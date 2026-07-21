import Testing
@testable import GiraffeEditor

@Suite("블록 편집: 블록 전환")
struct EditorStateToggleTests {
  @Test("cmd+1은 문단을 섹션 제목으로 바꾸고 한 번 더 누르면 되돌린다")
  func togglesSessionTitle() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "제목"))])

    state.toggleSessionTitle()
    #expect(state.blocks.map(\.content) == [.sessionTitle("제목")])

    state.toggleSessionTitle()
    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "제목"))])
  }

  @Test("cmd+2는 문단을 소제목으로 바꾸고 한 번 더 누르면 되돌린다")
  func togglesSubTitle() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "소제목"))])

    state.toggleSubTitle()
    #expect(state.blocks.map(\.content) == [.subTitle("소제목")])

    state.toggleSubTitle()
    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "소제목"))])
  }

  @Test("서식 있는 문단을 제목으로 바꾸면 텍스트만 남는다")
  func flattensMarksIntoTitle() {
    let text = RichText(runs: [
      RichTextRun(text: "굵은", marks: InlineMarks(bold: true)),
      RichTextRun(text: " 제목", marks: .none),
    ])
    var state = EditorStateFixtures.state([.paragraph(text)])

    state.toggleSessionTitle()

    #expect(state.blocks.map(\.content) == [.sessionTitle("굵은 제목")])
  }

  @Test("소제목에서 cmd+1은 섹션 제목으로 바꾼다")
  func subTitleBecomesSessionTitle() {
    var state = EditorStateFixtures.state([.subTitle("소제목")])

    state.toggleSessionTitle()

    #expect(state.blocks.map(\.content) == [.sessionTitle("소제목")])
  }

  @Test("구분선 선택 상태에서 제목 전환은 아무 일도 하지 않는다")
  func dividerSelectionIgnoresToggle() {
    var state = EditorStateFixtures.state([.divider])

    let settled = state
    state.toggleSessionTitle()

    #expect(state == settled)
  }
}
