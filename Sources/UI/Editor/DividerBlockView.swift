import SwiftUI

struct DividerBlockView: View {
  let selected: Bool

  var body: some View {
    Rectangle()
      .fill(selected ? Color.accentColor : Color.secondary.opacity(0.35))
      .frame(height: 1.5)
      .padding(.vertical, 10)
  }
}
