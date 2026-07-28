import PantrioCore
import SwiftUI
import WidgetKit

struct LowStockWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: PantrioWidgetEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      WidgetHeader(title: "Low Stock", symbol: "arrow.down.circle")
      if entry.snapshot.lowStockItems.isEmpty {
        WidgetEmptyState(message: "No items are below their thresholds")
      } else if isAccessoryRectangular {
        Text(entry.snapshot.lowStockItems.prefix(2).map(\.name).joined(separator: ", "))
          .font(.caption)
          .lineLimit(2)
      } else {
        ForEach(entry.snapshot.lowStockItems.prefix(family == .systemSmall ? 2 : 4)) { item in
          HStack {
            Text(item.name).lineLimit(1)
            Spacer(minLength: 4)
            Text(item.detail).foregroundStyle(.secondary)
          }
          .font(.caption)
        }
      }
      Spacer(minLength: 0)
    }
    .containerBackground(.fill.tertiary, for: .widget)
    .widgetURL(URL(string: "\(PantrioIdentifiers.deepLinkScheme)://inventory"))
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(entry.snapshot.lowStockItems.count) low-stock inventory items.")
  }

  private var isAccessoryRectangular: Bool {
#if os(macOS)
    false
#else
    family == .accessoryRectangular
#endif
  }
}

struct LowStockWidget: Widget {
  let kind = "Pantrio.LowStock"

  private static var supportedFamilies: [WidgetFamily] {
#if os(macOS)
    [.systemSmall, .systemMedium]
#else
    [.systemSmall, .systemMedium, .accessoryRectangular]
#endif
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: PantrioWidgetProvider()) { entry in
      LowStockWidgetView(entry: entry)
    }
    .configurationDisplayName("Low Stock")
    .description("See items below the thresholds you chose.")
    .supportedFamilies(Self.supportedFamilies)
  }
}
