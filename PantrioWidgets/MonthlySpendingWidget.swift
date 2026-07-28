import PantrioCore
import SwiftUI
import WidgetKit

struct MonthlySpendingWidgetView: View {
  let entry: PantrioWidgetEntry

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      WidgetHeader(title: "This Month", symbol: "chart.bar")
      Text(entry.snapshot.monthlySpending.formatted(.currency(code: entry.snapshot.currencyCode)))
        .font(.system(.title2, design: .rounded, weight: .semibold))
        .minimumScaleFactor(0.7)
        .lineLimit(1)
        .privacySensitive()
      Text("Grocery spending")
        .font(.caption)
        .foregroundStyle(.secondary)
      Spacer(minLength: 0)
    }
    .containerBackground(.fill.tertiary, for: .widget)
    .widgetURL(URL(string: "\(PantrioIdentifiers.deepLinkScheme)://insights"))
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "Grocery spending this month is \(entry.snapshot.monthlySpending.formatted(.currency(code: entry.snapshot.currencyCode)))."
    )
  }
}

struct MonthlySpendingWidget: Widget {
  let kind = "Pantrio.MonthlySpending"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: PantrioWidgetProvider()) { entry in
      MonthlySpendingWidgetView(entry: entry)
    }
    .configurationDisplayName("Grocery Spending")
    .description(
      "See grocery spending for the current month. Monetary content is privacy-sensitive."
    )
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
