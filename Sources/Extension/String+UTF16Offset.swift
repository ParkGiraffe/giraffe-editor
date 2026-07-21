extension String {
  func charOffset(fromUTF16 location: Int) -> Int {
    let clamped = min(max(location, 0), utf16.count)
    let utf16Index = utf16.index(utf16.startIndex, offsetBy: clamped)
    let index = utf16Index.samePosition(in: self) ?? endIndex
    return distance(from: startIndex, to: index)
  }

  func utf16Offset(ofChar offset: Int) -> Int {
    let clamped = min(max(offset, 0), count)
    let charIndex = index(startIndex, offsetBy: clamped)
    return utf16.distance(from: utf16.startIndex, to: charIndex)
  }
}
