import Testing
@testable import GiraffeEditor

@Suite("인라인 서식 코덱")
struct InlineMarkCodecTests {
  @Test("인라인 서식이 왕복된다", arguments: [
    "**굵게**",
    "*기울임*",
    "***굵은 기울임***",
    "<u>밑줄</u>",
    "<mark>형광</mark>",
    "`코드`",
    "<span style=\"color:#e03131;\">빨강</span>",
    "[링크](https://developer.android.com)",
    "보통 **굵게** 그리고 <mark>형광</mark> 끝",
  ])
  func roundTrips(markdown: String) {
    #expect(InlineMarkCodec.serialize(InlineMarkCodec.parse(markdown)) == markdown)
  }

  @Test("링크 안의 굵게는 두 서식을 함께 가진다")
  func linkKeepsInnerMarks() {
    let parsed = InlineMarkCodec.parse("[**공식문서**](https://a.b)")

    #expect(parsed.runs == [
      RichTextRun(text: "공식문서", marks: InlineMarks(bold: true, link: "https://a.b")),
    ])
  }

  @Test("코드 조각 안의 별표는 서식이 아니다")
  func codeKeepsLiteralText() {
    let parsed = InlineMarkCodec.parse("`a*b`")

    #expect(parsed.runs == [RichTextRun(text: "a*b", marks: InlineMarks(code: true))])
  }

  @Test("코드 자리표시자의 대괄호는 본문 그대로 남는다")
  func codePlaceholderStaysPlain() {
    let parsed = InlineMarkCodec.parse("[[CODE-1]]")

    #expect(parsed == RichText(plain: "[[CODE-1]]"))
    #expect(InlineMarkCodec.serialize(parsed) == "[[CODE-1]]")
  }

  @Test("색상 값은 세미콜론 없이 저장된다")
  func colorDropsTrailingSemicolon() {
    let parsed = InlineMarkCodec.parse("<span style=\"color:#1971c2;\">파랑</span>")

    #expect(parsed.runs == [RichTextRun(text: "파랑", marks: InlineMarks(color: "#1971c2"))])
  }
}
