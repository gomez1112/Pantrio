import SwiftUI

enum PantrioPalette {
  static let accent = Color(red: 0.43, green: 0.22, blue: 0.48)
  static let secondaryAccent = Color(red: 0.84, green: 0.35, blue: 0.28)
  static let warmHighlight = Color(red: 0.95, green: 0.68, blue: 0.31)
  static let leaf = Color(red: 0.25, green: 0.55, blue: 0.36)
  static let ocean = Color(red: 0.19, green: 0.50, blue: 0.63)

  static var pageBackground: Color {
    #if os(iOS)
      Color(uiColor: .systemGroupedBackground)
    #elseif os(macOS)
      Color(nsColor: .windowBackgroundColor)
    #else
      Color(.background)
    #endif
  }
}

struct PantrioHeroHeader: View {
  let title: LocalizedStringKey
  let subtitle: LocalizedStringKey
  let systemImage: String
  var tint: Color = PantrioPalette.accent

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .center, spacing: 12) {
        PantrioIconTile(systemImage: systemImage, tint: tint, size: 44, iconScale: 0.48)
        Text(title)
          .font(.largeTitle.weight(.bold))
          .lineLimit(2)
          .minimumScaleFactor(0.82)
        Spacer(minLength: 0)
      }
      Text(subtitle)
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }
}

struct PantrioSectionHeader: View {
  let title: LocalizedStringKey
  let subtitle: LocalizedStringKey
  let systemImage: String
  var tint: Color = PantrioPalette.accent

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      PantrioIconTile(systemImage: systemImage, tint: tint, size: 36, iconScale: 0.48)
      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .font(.title2.weight(.bold))
        Text(subtitle)
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}

struct PantrioIconTile: View {
  let systemImage: String
  var tint: Color = PantrioPalette.accent
  var size: CGFloat = 42
  var iconScale: CGFloat = 0.48

  var body: some View {
    Image(systemName: systemImage)
      .font(.system(size: size * iconScale, weight: .semibold))
      .foregroundStyle(tint)
      .frame(width: size, height: size)
      .background(tint.opacity(0.12), in: .rect(cornerRadius: size * 0.22))
      .accessibilityHidden(true)
  }
}

struct PantrioPage<Content: View>: View {
  var maxWidth: CGFloat = 1100
  var spacing: CGFloat = 20
  @ViewBuilder let content: Content

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: spacing) {
        content
      }
      .frame(maxWidth: maxWidth)
      .frame(maxWidth: .infinity)
      .padding(.horizontal)
      .padding(.top, 10)
      .padding(.bottom, 18)
    }
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
  }
}

struct PantrioCardModifier: ViewModifier {
  var cornerRadius: CGFloat = 14
  var tint: Color?

  func body(content: Content) -> some View {
    content
      .background((tint?.opacity(0.055) ?? Color.clear), in: .rect(cornerRadius: cornerRadius))
      .background(.background, in: .rect(cornerRadius: cornerRadius))
      .overlay {
        RoundedRectangle(cornerRadius: cornerRadius)
          .stroke((tint ?? Color.secondary).opacity(0.14), lineWidth: 1)
      }
  }
}

extension View {
  func pantrioCard(cornerRadius: CGFloat = 14, tint: Color? = nil) -> some View {
    modifier(PantrioCardModifier(cornerRadius: cornerRadius, tint: tint))
  }

  func pantrioPageBackground() -> some View {
    background(PantrioPalette.pageBackground)
  }

  func pantrioScrollBottomClearance() -> some View {
    #if os(iOS)
      contentMargins(.bottom, 128, for: .scrollContent)
    #else
      self
    #endif
  }
}
