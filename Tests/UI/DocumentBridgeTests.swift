import Foundation
import Testing
@testable import GiraffeEditor

@MainActor
@Suite("문서 브리지")
struct DocumentBridgeTests {
  private let folder = URL(fileURLWithPath: "/tmp/giraffe-editor-nonexistent-draft")

  @Test("블록이 속성 문자열로 갔다가 그대로 돌아온다")
  func roundTripsBlocks() {
    let blocks: [Block] = [
      .sessionTitle("발생 경로"),
      .paragraph(RichText(runs: [
        RichTextRun(text: "굵게", marks: InlineMarks(bold: true)),
        RichTextRun(text: " 그리고 보통", marks: .none),
      ])),
      .divider(),
      .photo(alt: "", rel: "images/01.png"),
      .subTitle("소제목"),
      .paragraph(RichText(plain: "끝 문단")),
    ]

    let attributed = DocumentBridge.attributedDocument(from: blocks, draftFolder: folder)
    let restored = DocumentBridge.blocks(from: attributed)

    #expect(restored.map(\.content) == blocks.map(\.content))
  }

  @Test("문단 안 줄바꿈은 라인 구분자로 보존된다")
  func keepsSoftLineBreaks() {
    let blocks: [Block] = [.paragraph(RichText(plain: "윗줄\n아랫줄"))]

    let attributed = DocumentBridge.attributedDocument(from: blocks, draftFolder: folder)
    #expect(attributed.string.contains(DocumentBridge.lineBreak))
    #expect(!attributed.string.contains("\n"))

    let restored = DocumentBridge.blocks(from: attributed)
    #expect(restored.map(\.content) == blocks.map(\.content))
  }

  @Test("빈 문서는 빈 블록 목록으로 돌아온다")
  func emptyDocumentRoundTrips() {
    let attributed = DocumentBridge.attributedDocument(from: [], draftFolder: folder)

    #expect(attributed.length == 0)
    #expect(DocumentBridge.blocks(from: attributed).isEmpty)
  }

  @Test("빈 문단이 섞여 있어도 블록 수가 유지된다")
  func keepsEmptyParagraphs() {
    let blocks: [Block] = [
      .paragraph(RichText(plain: "위")),
      .paragraph(.empty),
      .paragraph(RichText(plain: "아래")),
    ]

    let attributed = DocumentBridge.attributedDocument(from: blocks, draftFolder: folder)
    let restored = DocumentBridge.blocks(from: attributed)

    #expect(restored.map(\.content) == blocks.map(\.content))
  }
}
