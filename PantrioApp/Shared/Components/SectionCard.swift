import SwiftUI

struct SectionCard<Content: View>: View {
  let title: LocalizedStringKey
  var systemImage: String?
  var tint: Color = PantrioPalette.accent
  @ViewBuilder let content: Content

  init(
    _ title: LocalizedStringKey,
    systemImage: String? = nil,
    tint: Color = .green,
    @ViewBuilder content: () -> Content
  ) {
    self.title = title
    self.systemImage = systemImage
    self.tint = tint
    self.content = content()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 8) {
        if let systemImage {
          Image(systemName: systemImage)
            .foregroundStyle(tint)
            .accessibilityHidden(true)
        }
        Text(title)
          .font(.headline)
        Spacer(minLength: 0)
      }
      content
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(14)
    .pantrioCard(cornerRadius: 14)
  }
}
