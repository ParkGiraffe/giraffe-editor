import Testing
@testable import GiraffeEditor

@Suite("블록 편집: 백스페이스")
struct EditorStateBackspaceTests {
  @Test("섹션 제목 시작에서 백스페이스는 제목을 문단으로 되돌린다")
  func sessionTitleTurnsIntoParagraph() {
    var state = EditorStateFixtures.state([.sessionTitle("발생 경로")])

    state.backspace()

    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "발생 경로"))])
    #expect(state.selection == .caret(blockID: state.blocks[0].id, offset: 0))
  }

  @Test("노랑 섹션 제목은 백스페이스 연타로 완전히 지워진다")
  func sessionTitleFullyDeletes() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "본문")), .sessionTitle("제목")])
    state.select(.caret(blockID: state.blocks[1].id, offset: 2))

    for _ in 0..<4 { state.backspace() }

    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "본문"))])
  }

  @Test("구분선 앞에 커서가 오면 백스페이스는 구분선을 선택하고 한 번 더 누르면 지운다")
  func dividerSelectsThenDeletes() {
    var state = EditorStateFixtures.state([
      .paragraph(RichText(plain: "위")), .divider, .paragraph(RichText(plain: "아래")),
    ])
    let below = state.blocks[2]
    state.select(.caret(blockID: below.id, offset: 0))

    state.backspace()
    #expect(state.selection == .block(blockID: state.blocks[1].id))

    state.backspace()
    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "위")), .paragraph(RichText(plain: "아래"))])
    #expect(state.selection == .caret(blockID: below.id, offset: 0))
  }

  @Test("사진 블록 뒤 문단에서도 커서가 갇히지 않는다")
  func photoDoesNotTrapCaret() {
    var state = EditorStateFixtures.state([
      .photo(alt: "", rel: "images/01.png"), .paragraph(RichText(plain: "캡션")),
    ])
    state.select(.caret(blockID: state.blocks[1].id, offset: 0))

    state.backspace()
    #expect(state.selection == .block(blockID: state.blocks[0].id))

    state.backspace()
    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "캡션"))])

    let settled = state
    state.backspace()
    #expect(state == settled)
  }

  @Test("문단 병합은 커서를 병합한 자리에 둔다")
  func mergePlacesCaretAtJoin() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "안녕")), .paragraph(RichText(plain: "하세요"))])
    state.select(.caret(blockID: state.blocks[1].id, offset: 0))

    state.backspace()

    #expect(state.blocks.map(\.content) == [.paragraph(RichText(plain: "안녕하세요"))])
    #expect(state.selection == .caret(blockID: state.blocks[0].id, offset: 2))
  }

  @Test("제목 바로 아래 문단은 백스페이스로 제목에 합쳐진다")
  func paragraphMergesIntoTitle() {
    var state = EditorStateFixtures.state([.sessionTitle("제목"), .paragraph(RichText(plain: "본문"))])
    state.select(.caret(blockID: state.blocks[1].id, offset: 0))

    state.backspace()

    #expect(state.blocks.map(\.content) == [.sessionTitle("제목본문")])
    #expect(state.selection == .caret(blockID: state.blocks[0].id, offset: 2))
  }

  @Test("문서 첫 문단 시작에서 백스페이스는 아무 일도 하지 않는다")
  func documentStartIsNoOp() {
    var state = EditorStateFixtures.state([.paragraph(RichText(plain: "본문"))])
    state.select(.caret(blockID: state.blocks[0].id, offset: 0))

    let settled = state
    state.backspace()

    #expect(state == settled)
  }

  @Test("마지막 블록을 지우면 빈 문단 하나가 남는다")
  func lastBlockLeavesEmptyParagraph() {
    var state = EditorStateFixtures.state([.divider])

    state.backspace()

    #expect(state.blocks.map(\.content) == [.paragraph(.empty)])
    #expect(state.selection == .caret(blockID: state.blocks[0].id, offset: 0))
  }

  @Test("구분선과 사진이 섞인 문서도 끝에서 백스페이스 연타만으로 빈 문서가 된다")
  func anyDocumentDrainsFromEnd() {
    var state = EditorStateFixtures.state([
      .sessionTitle("제목"),
      .paragraph(RichText(plain: "ab")),
      .divider,
      .photo(alt: "", rel: "images/01.png"),
      .paragraph(RichText(plain: "c")),
    ])
    EditorStateFixtures.caretAtEnd(of: &state)

    var steps = 0
    while steps < 100 {
      let before = state
      state.backspace()
      #expect(state.isValid)
      if state == before { break }
      steps += 1
    }

    #expect(state.blocks.map(\.content) == [.paragraph(.empty)])
    #expect(steps < 100)
  }
}
