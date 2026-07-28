import PantrioCore
import SwiftUI
import WidgetKit

struct ShoppingCountWidgetView: View {
  let entry: PantrioWidgetEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      WidgetHeader(title: "Shopping", symbol: "cart")
      Text(entry.snapshot.activeShoppingCount, format: .number)
        .font(.system(.largeTitle, design: .rounded, weight: .semibold))
        .contentTransition(.numericText())
      Text(entry.snapshot.activeShoppingCount == 1 ? "active item" : "active items")
        .font(.caption)
        .foregroundStyle(.secondary)
      Spacer(minLength: 0)
    }
    .containerBackground(.fill.tertiary, for: .widget)
    .widgetURL(URL(string: "\(PantrioIdentifiers.deepLinkScheme)://shopping"))
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(entry.snapshot.activeShoppingCount) active shopping list items.")
  }
}

struct ShoppingCountWidget: Widget {
  let kind = "Pantrio.ShoppingCount"

  private static var supportedFamilies: [WidgetFamily] {
#if os(macOS)
    [.systemSmall]
#else
    [.systemSmall, .accessoryCircular, .accessoryInline]
#endif
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: PantrioWidgetProvider()) { entry in
      ShoppingCountWidgetView(entry: entry)
    }
    .configurationDisplayName("Shopping List Count")
    .description("See how many items remain on your shopping list.")
    .supportedFamilies(Self.supportedFamilies)
  }
}
