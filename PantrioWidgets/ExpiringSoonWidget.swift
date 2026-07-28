import PantrioCore
import SwiftUI
import WidgetKit

struct ExpiringSoonWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: PantrioWidgetEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      WidgetHeader(title: "Use Soon", symbol: "calendar.badge.exclamationmark")
      if entry.snapshot.expiringItems.isEmpty {
        WidgetEmptyState(message: "No saved dates in the next week")
      } else if isAccessoryRectangular {
        Text(accessorySummary)
          .font(.caption)
          .lineLimit(2)
      } else {
        ForEach(entry.snapshot.expiringItems.prefix(family == .systemSmall ? 2 : 4)) { item in
          HStack(spacing: 6) {
            Text(item.name)
              .lineLimit(1)
            Spacer(minLength: 4)
            if let date = item.savedDate {
              Text(date, format: .dateTime.month(.abbreviated).day())
                .foregroundStyle(.secondary)
            }
          }
          .font(.caption)
        }
      }
      Spacer(minLength: 0)
    }
    .containerBackground(.fill.tertiary, for: .widget)
    .widgetURL(URL(string: "\(PantrioIdentifiers.deepLinkScheme)://inventory"))
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilitySummary)
  }

  private var isAccessoryRectangular: Bool {
#if os(macOS)
    false
#else
    family == .accessoryRectangular
#endif
  }

  private var accessorySummary: String {
    let names = entry.snapshot.expiringItems.prefix(2).map(\.name).joined(separator: ", ")
    return "\(entry.snapshot.expiringItems.count) items: \(names)"
  }

  private var accessibilitySummary: String {
    guard !entry.snapshot.expiringItems.isEmpty else {
      return "No inventory has a saved date in the next week."
    }
    return
      "\(entry.snapshot.expiringItems.count) inventory items have saved dates in the next week. Saved dates are organizational estimates."
  }
}

struct ExpiringSoonWidget: Widget {
  let kind = "Pantrio.ExpiringSoon"

  private static var supportedFamilies: [WidgetFamily] {
#if os(macOS)
    [.systemSmall, .systemMedium]
#else
    [.systemSmall, .systemMedium, .accessoryRectangular]
#endif
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: PantrioWidgetProvider()) { entry in
      ExpiringSoonWidgetView(entry: entry)
    }
    .configurationDisplayName("Expiring Soon")
    .description("See food approaching its saved date.")
    .supportedFamilies(Self.supportedFamilies)
  }
}
