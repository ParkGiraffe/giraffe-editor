struct RichText: Equatable, Sendable {
  private(set) var runs: [RichTextRun]

  init(runs: [RichTextRun]) {
    self.runs = Self.normalized(runs)
  }
}

extension RichText {
  static let empty = RichText(runs: [])

  init(plain: String) {
    self.init(runs: [RichTextRun(text: plain, marks: .none)])
  }

  var plainText: String { runs.map(\.text).joined() }
  var length: Int { runs.reduce(0) { $0 + $1.text.count } }
  var isEmpty: Bool { runs.isEmpty }

  func appending(_ other: RichText) -> RichText {
    RichText(runs: runs + other.runs)
  }

  func split(at offset: Int) -> (head: RichText, tail: RichText) {
    var head: [RichTextRun] = []
    var tail: [RichTextRun] = []
    var remaining = offset

    for run in runs {
      let count = run.text.count
      if remaining <= 0 {
        tail.append(run)
      } else if remaining >= count {
        head.append(run)
        remaining -= count
      } else {
        let cut = run.text.index(run.text.startIndex, offsetBy: remaining)
        head.append(RichTextRun(text: String(run.text[..<cut]), marks: run.marks))
        tail.append(RichTextRun(text: String(run.text[cut...]), marks: run.marks))
        remaining = 0
      }
    }
    return (RichText(runs: head), RichText(runs: tail))
  }

  func removingCharacter(at offset: Int) -> RichText {
    let (head, rest) = split(at: offset)
    let (_, tail) = rest.split(at: 1)
    return head.appending(tail)
  }

  func slice(_ range: Range<Int>) -> RichText {
    let (_, fromLower) = split(at: range.lowerBound)
    let (inner, _) = fromLower.split(at: range.count)
    return inner
  }

  func replacing(_ range: Range<Int>, with replacement: RichText) -> RichText {
    let (head, fromLower) = split(at: range.lowerBound)
    let (_, tail) = fromLower.split(at: range.count)
    return head.appending(replacement).appending(tail)
  }

  func togglingMark(_ keyPath: WritableKeyPath<InlineMarks, Bool>, in range: Range<Int>) -> RichText {
    let target = slice(range)
    let allOn = !target.runs.isEmpty && target.runs.allSatisfy { $0.marks[keyPath: keyPath] }
    return replacing(range, with: target.settingMarks { $0[keyPath: keyPath] = !allOn })
  }

  func settingColor(_ color: String?, in range: Range<Int>) -> RichText {
    replacing(range, with: slice(range).settingMarks { $0.color = color })
  }

  func settingLink(_ link: String?, in range: Range<Int>) -> RichText {
    replacing(range, with: slice(range).settingMarks { $0.link = link })
  }
}

private extension RichText {
  func settingMarks(_ apply: (inout InlineMarks) -> Void) -> RichText {
    RichText(runs: runs.map { run in
      var updated = run
      apply(&updated.marks)
      return updated
    })
  }
}

private extension RichText {
  static func normalized(_ runs: [RichTextRun]) -> [RichTextRun] {
    var result: [RichTextRun] = []
    for run in runs where !run.text.isEmpty {
      if var last = result.last, last.marks == run.marks {
        last.text += run.text
        result[result.count - 1] = last
      } else {
        result.append(run)
      }
    }
    return result
  }
}
