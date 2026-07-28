import SwiftUI

struct MetricCard: View {
  let title: LocalizedStringKey
  let value: String
  let systemImage: String
  var detail: String?
  var tint: Color = PantrioPalette.accent

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      PantrioIconTile(systemImage: systemImage, tint: tint, size: 38, iconScale: 0.44)
      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.caption.weight(.medium))
          .foregroundStyle(.secondary)
          .lineLimit(2)
        Text(value)
          .font(.title3.weight(.semibold))
          .contentTransition(.numericText())
          .lineLimit(1)
          .minimumScaleFactor(0.78)
        if let detail {
          Text(detail)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(2)
        }
      }
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, minHeight: 82, alignment: .topLeading)
    .padding(12)
    .pantrioCard(cornerRadius: 14, tint: tint)
    .accessibilityElement(children: .combine)
  }
}
