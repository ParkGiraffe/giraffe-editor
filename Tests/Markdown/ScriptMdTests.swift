import Testing
@testable import GiraffeEditor

@Suite("script.md 파싱과 직렬화")
struct ScriptMdTests {
  @Test("실물 초안 형식이 그대로 왕복된다")
  func roundTripsRealDraft() {
    let document = ScriptMdParser.parse(SampleDrafts.bugDiary)

    #expect(ScriptMdSerializer.serialize(document) == SampleDrafts.bugDiary)
  }

  @Test("frontmatter 값은 원문 그대로 보존된다")
  func keepsFrontmatterVerbatim() {
    let document = ScriptMdParser.parse(SampleDrafts.bugDiary)

    #expect(document.frontmatter == [
      FrontmatterField(key: "title", value: "[버그일기] expo-video와 expo-audio의 안드로이드 미재생 문제"),
      FrontmatterField(key: "category", value: "미정"),
      FrontmatterField(key: "date", value: "2026-07-07"),
    ])
    #expect(document.title == "[버그일기] expo-video와 expo-audio의 안드로이드 미재생 문제")
  }

  @Test("본문이 블록 종류대로 읽힌다")
  func readsBlockKinds() {
    let document = ScriptMdParser.parse(SampleDrafts.bugDiary)

    #expect(document.blocks.count == 14)
    #expect(document.blocks[0].content == .subTitle("버그 발생일 : 2025년 10월 21일"))
    #expect(document.blocks[1].content == .divider)
    #expect(document.blocks[2].content == .sessionTitle("발생 경로"))
    #expect(document.blocks[4].content == .paragraph(.empty))
    #expect(document.blocks[5].content == .paragraph(RichText(plain: "[[CODE-1]]")))
    #expect(document.blocks[6].content == .photo(alt: "", rel: "images/01.png"))
    #expect(document.blocks[12].content == .subTitle("Media3 공식문서 링크 : https://developer.android.com/media/media3?hl=ko"))
  }

  @Test("백슬래시로 이어진 줄들은 딱 붙는 문단 블록들이 된다")
  func splitsBackslashGroupIntoAdjacentParagraphs() {
    let document = ScriptMdParser.parse(SampleDrafts.bugDiary)

    #expect(document.blocks[8].content.plainText.hasPrefix("안드로이드 Media3"))
    #expect(document.blocks[11].content.plainText == "onTracksSelected not implemented 예외가 난 것입니다.")
  }

  @Test("엔터 한 번으로 붙인 문단들은 백슬래시로 이어져 저장된다")
  func adjacentParagraphsJoinWithBackslash() {
    let blocks: [Block] = [
      .paragraph(RichText(plain: "위")),
      .paragraph(RichText(plain: "아래")),
    ]

    let markdown = ScriptMdSerializer.serializeBody(blocks)
    #expect(markdown == "위\\\n아래")

    let restored = ScriptMdParser.parseBody(markdown)
    #expect(restored.map(\.content) == blocks.map(\.content))
  }

  @Test("전체가 굵은 한 줄은 소제목으로 읽힌다")
  func wholeBoldLineIsSubTitle() {
    let document = ScriptMdParser.parse("**한 줄**\n")

    #expect(document.blocks.map(\.content) == [.subTitle("한 줄")])
  }

  @Test("샵 세 개 제목과 인용은 문단으로 보존된다")
  func unknownLinesStayParagraphs() {
    let raw = "### 소소제목\n\n> 인용\n"
    let document = ScriptMdParser.parse(raw)

    #expect(document.blocks.map(\.content) == [
      .paragraph(RichText(plain: "### 소소제목")),
      .paragraph(.empty),
      .paragraph(RichText(plain: "> 인용")),
    ])
    #expect(ScriptMdSerializer.serialize(document) == raw)
  }

  @Test("빈 문서는 빈 블록 목록이 된다")
  func emptyDocumentHasNoBlocks() {
    let document = ScriptMdParser.parse("")

    #expect(document.frontmatter.isEmpty)
    #expect(document.title == nil)
    #expect(document.blocks.isEmpty)
  }

  @Test("본문 전용 파싱은 구분선으로 시작해도 frontmatter로 먹지 않는다")
  func bodyParsingKeepsLeadingDivider() {
    let blocks = ScriptMdParser.parseBody("---\n\n본문\n\n---\n")

    #expect(blocks.map(\.content) == [
      .divider,
      .paragraph(RichText(plain: "본문")),
      .divider,
    ])
  }

  @Test("빈 문단 수만큼 빈 줄이 저장되고 되살아난다")
  func emptyParagraphsRoundTrip() {
    let blocks: [Block] = [
      .paragraph(RichText(plain: "위")),
      .paragraph(.empty),
      .paragraph(.empty),
      .paragraph(RichText(plain: "아래")),
    ]

    let markdown = ScriptMdSerializer.serializeBody(blocks)
    #expect(markdown == "위\n\n\n아래")

    let restored = ScriptMdParser.parseBody(markdown)
    #expect(restored.map(\.content) == blocks.map(\.content))
  }

  @Test("어제 형식의 백슬래시 빈 줄도 빈 문단으로 읽힌다")
  func legacyBackslashBlankStillParses() {
    let restored = ScriptMdParser.parseBody("위\n\n\\\n\n아래\n")

    #expect(restored.map(\.content) == [
      .paragraph(RichText(plain: "위")),
      .paragraph(.empty),
      .paragraph(.empty),
      .paragraph(.empty),
      .paragraph(RichText(plain: "아래")),
    ])
  }
}
