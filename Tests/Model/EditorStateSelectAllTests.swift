import Testing
@testable import GiraffeEditor

@Suite("블록 편집: 전체 선택")
struct EditorStateSelectAllTests {
  @Test("전체 선택 후 백스페이스는 빈 문단 하나만 남긴다")
  func backspaceClearsDocument() {
    var state = EditorStateFixtures.state([
      .sessionTitle("제목"),
      .paragraph(RichText(plain: "본문")),
      .divider,
      .photo(alt: "", rel: "images/01.png"),
    ])

    state.select(.all)
    state.backspace()

    #expect(state.blocks.map(\.content) == [.paragraph(.empty)])
    #expect(state.selection == .caret(blockID: state.blocks[0].id, offset: 0))
  }

  @Test("전체 선택 후 엔터도 문서를 비운다")
  func newlineClearsDocument() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "본문")), .divider])

    state.select(.all)
    state.insertNewline()

    #expect(state.blocks.map(\.content) == [.paragraph(.empty)])
  }

  @Test("전체 선택 상태에서 제목 전환은 아무 일도 하지 않는다")
  func togglesIgnoredWhileAllSelected() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "본문"))])

    state.select(.all)
    let settled = state
    state.toggleSessionTitle()

    #expect(state == settled)
  }
}
