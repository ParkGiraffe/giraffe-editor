import Testing
@testable import GiraffeEditor

@Suite("블록 편집: 범위 선택")
struct EditorStateRangeSelectionTests {
  @Test("shift 아래는 커서 블록부터 줄 단위로 선택을 넓힌다")
  func extendsDownBlockByBlock() {
    var state = EditorStateFixtures.state([
      .paragraph(RichText(plain: "가")),
      .divider,
      .photo(alt: "", rel: "images/01.png"),
      .paragraph(RichText(plain: "나")),
    ])
    let ids = state.blocks.map(\.id)
    state.select(.caret(blockID: ids[0], offset: 1))

    state.extendSelection(.down)
    #expect(state.selection == .block(blockID: ids[0]))

    state.extendSelection(.down)
    #expect(state.selection == .blocks(anchorID: ids[0], headID: ids[1]))

    state.extendSelection(.down)
    #expect(state.selection == .blocks(anchorID: ids[0], headID: ids[2]))
  }

  @Test("반대 방향으로 줄이면 한 블록 선택으로 돌아온다")
  func shrinksBackToSingleBlock() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "가")), .divider])
    let ids = state.blocks.map(\.id)
    state.select(.blocks(anchorID: ids[0], headID: ids[1]))

    state.extendSelection(.up)

    #expect(state.selection == .block(blockID: ids[0]))
  }

  @Test("문서 끝에서는 선택이 더 늘어나지 않는다")
  func stopsAtDocumentEnd() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "가")), .divider])
    let ids = state.blocks.map(\.id)
    state.select(.blocks(anchorID: ids[0], headID: ids[1]))

    let settled = state
    state.extendSelection(.down)

    #expect(state == settled)
  }

  @Test("범위 선택 백스페이스는 범위만 지운다")
  func backspaceDeletesOnlyRange() {
    var state = EditorStateFixtures.state([
      .paragraph(RichText(plain: "가")),
      .divider,
      .photo(alt: "", rel: "images/01.png"),
      .paragraph(RichText(plain: "나")),
    ])
    let ids = state.blocks.map(\.id)
    state.select(.blocks(anchorID: ids[0], headID: ids[2]))

    state.backspace()

    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "나"))])
    #expect(state.selection == .caret(blockID: ids[3], offset: 0))
  }

  @Test("범위 선택에서 엔터도 범위를 지운다")
  func newlineDeletesRange() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "가")), .divider])
    let ids = state.blocks.map(\.id)
    state.select(.blocks(anchorID: ids[0], headID: ids[1]))

    state.insertNewline()

    #expect(state.blocks.map(\.content) == [.paragraph(.empty)])
  }
}
