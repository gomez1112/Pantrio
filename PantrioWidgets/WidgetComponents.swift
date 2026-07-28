import SwiftUI
import WidgetKit

struct WidgetHeader: View {
  let title: String
  let symbol: String

  var body: some View {
    HStack(spacing: 6) {
      Image(systemName: symbol)
        .accessibilityHidden(true)
      Text(title)
        .font(.headline)
      Spacer(minLength: 0)
    }
  }
}

struct WidgetEmptyState: View {
  let message: String

  var body: some View {
    Text(message)
      .font(.subheadline)
      .foregroundStyle(.secondary)
      .multilineTextAlignment(.leading)
  }
}
