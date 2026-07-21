import SwiftUI

enum SlashItem: CaseIterable, Identifiable {
  case sessionTitle
  case subTitle
  case divider
  case photo

  var id: Self { self }

  var label: String {
    switch self {
    case .sessionTitle: "섹션 제목"
    case .subTitle: "소제목"
    case .divider: "구분선"
    case .photo: "사진"
    }
  }

  var symbol: String {
    switch self {
    case .sessionTitle: "textformat.size.larger"
    case .subTitle: "textformat.size"
    case .divider: "minus"
    case .photo: "photo"
    }
  }
}

struct SlashMenuView: View {
  let vm: EditorViewModel

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      ForEach(SlashItem.allCases) { item in
        Button {
          vm.applySlash(item)
        } label: {
          Label(item.label, systemImage: item.symbol)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 5)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
      }
    }
    .padding(6)
    .frame(width: 180)
  }
}
