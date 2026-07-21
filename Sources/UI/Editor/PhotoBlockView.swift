import SwiftUI

struct PhotoBlockView: View {
  let url: URL
  let selected: Bool

  var body: some View {
    Group {
      if let image = NSImage(contentsOf: url) {
        Image(nsImage: image)
          .resizable()
          .scaledToFit()
          .frame(maxWidth: 480, alignment: .leading)
      } else {
        Label("이미지를 찾을 수 없습니다: \(url.lastPathComponent)", systemImage: "photo")
          .foregroundStyle(.secondary)
          .padding(12)
      }
    }
    .clipShape(RoundedRectangle(cornerRadius: 6))
    .overlay(
      RoundedRectangle(cornerRadius: 6)
        .stroke(selected ? Color.accentColor : .clear, lineWidth: 2)
    )
  }
}
