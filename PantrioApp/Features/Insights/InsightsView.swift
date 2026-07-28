import Charts
import PantrioCore
import SwiftData
import SwiftUI

struct InsightsView: View {
  @Environment(AppModel.self) private var appModel
  @Environment(StoreManager.self) private var storeManager
  @Query(sort: \Purchase.purchaseDate) private var purchases: [Purchase]
  @Query(sort: \WasteRecord.date) private var wasteRecords: [WasteRecord]
  @Query private var batches: [InventoryBatch]
  @Query private var households: [Household]
  @State private var model = InsightsViewModel()

  private var purchaseSnapshots: [PurchaseSnapshot] { purchases.map(\.snapshot) }
  private var wasteSnapshots: [WasteRecordSnapshot] { wasteRecords.map(\.snapshot) }
  private var batchSnapshots: [InventoryBatchSnapshot] { batches.map(\.snapshot) }
  private var currencyCode: String { households.first?.defaultCurrencyCode ?? "USD" }
  private var spendingPoints: [SpendingPoint] {
    SpendingAggregator.timeline(
      purchases: purchaseSnapshots, interval: model.spendingInterval, calendar: .current)
  }
  private var categoryValues: [NamedAmount] {
    SpendingAggregator.byCategory(purchases: purchaseSnapshots)
  }
  private var storeValues: [NamedAmount] {
    SpendingAggregator.byStore(purchases: purchaseSnapshots)
  }
  private var wastePoints: [SpendingPoint] {
    SpendingAggregator.wasteValueTimeline(
      records: wasteSnapshots, interval: .month, calendar: .current)
  }
  private var averageDays: Decimal? {
    SpendingAggregator.averageDaysToConsumption(
      batches: batchSnapshots, events: wasteSnapshots, calendar: .current)
  }
  private var frequentItems: [ItemFrequency] {
    SpendingAggregator.mostFrequentlyPurchased(purchases: purchaseSnapshots, limit: 8)
  }
  private var outcomeValues: [NamedAmount] {
    let purchased = purchaseSnapshots.reduce(.zero) { $0 + $1.total }
    let consumed = wasteSnapshots.filter { $0.reason == .consumed }.compactMap(\.estimatedValue)
      .reduce(.zero, +)
    let discarded = wasteSnapshots.filter { $0.reason == .discarded || $0.reason == .spoiled }
      .compactMap(\.estimatedValue).reduce(.zero, +)
    return [
      NamedAmount(name: "Purchased", amount: purchased),
      NamedAmount(name: "Consumed", amount: consumed),
      NamedAmount(name: "Discarded", amount: discarded),
    ]
  }

  var body: some View {
    PantrioPage(spacing: 22) {
      VStack(alignment: .leading, spacing: 6) {
        Text("Budget")
          .font(.largeTitle.weight(.bold))
        Text("Track grocery spending, waste value, and purchase habits.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      summaryMetrics
      SectionCard("Grocery Spending", systemImage: "chart.bar", tint: PantrioPalette.ocean) {
        Picker("Interval", selection: $model.spendingInterval) {
          Text("Weekly").tag(SpendingInterval.week)
          Text("Monthly").tag(SpendingInterval.month)
        }
        .pickerStyle(.segmented)
        SpendingTrendChart(
          points: spendingPoints,
          currencyCode: currencyCode,
          selectedDate: $model.selectedSpendingDate
        )
      }

      if storeManager.tier == .pro {
        advancedInsights
      } else {
        SectionCard("More with Pantrio Pro", systemImage: "sparkles", tint: PantrioPalette.secondaryAccent) {
          Text(
            "Unlock category and store breakdowns, waste trends, purchase history, and exportable insights after Pantrio has shown useful value."
          )
          .foregroundStyle(.secondary)
          Button("View Pantrio Pro") { appModel.present(.paywall) }
            .buttonStyle(.borderedProminent)
        }
      }
    }
    .navigationTitle("Insights")
  }

  private var summaryMetrics: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 14)], spacing: 14) {
      MetricCard(
        title: "All-Time Grocery Spending",
        value: purchases.reduce(.zero) { $0 + $1.total }.formattedCurrency(code: currencyCode),
        systemImage: "cart"
      )
      MetricCard(
        title: "Possible Waste Value",
        value:
          wasteRecords
          .filter { $0.reason == .discarded || $0.reason == .spoiled }
          .compactMap(\.estimatedValue)
          .reduce(.zero, +)
          .formattedCurrency(code: currencyCode),
        systemImage: "leaf"
      )
      MetricCard(
        title: "Average Time to Use",
        value: averageDays.map { "\($0.formattedQuantity(maximumFractionDigits: 1)) days" }
          ?? "Not enough data",
        systemImage: "clock"
      )
      MetricCard(
        title: "Estimated Savings",
        value: estimatedSavings.formattedCurrency(code: currencyCode),
        systemImage: "arrow.down.right.circle",
        detail: "Difference between recent possible waste and the earlier monthly average"
      )
    }
  }

  @ViewBuilder
  private var advancedInsights: some View {
    SectionCard("Spending by Category", systemImage: "square.grid.3x3") {
      NamedAmountBarChart(
        title: "Spending by food category", values: categoryValues, currencyCode: currencyCode)
    }
    SectionCard("Spending by Store", systemImage: "storefront") {
      NamedAmountBarChart(
        title: "Spending by store", values: storeValues, currencyCode: currencyCode)
    }
    SectionCard("Possible Waste Over Time", systemImage: "leaf") {
      WasteTrendChart(
        points: wastePoints, currencyCode: currencyCode, selectedDate: $model.selectedWasteDate)
    }
    SectionCard("Purchased, Consumed, and Discarded", systemImage: "chart.bar.xaxis") {
      NamedAmountBarChart(
        title: "Purchased, consumed, and discarded values", values: outcomeValues,
        currencyCode: currencyCode)
      Text(
        "Consumed value is available only when a batch had enough price information to estimate it."
      )
      .font(.caption)
      .foregroundStyle(.secondary)
    }
    SectionCard("Most Frequently Purchased", systemImage: "repeat") {
      if frequentItems.isEmpty {
        Text("Purchase frequency appears after purchase history is recorded.")
          .foregroundStyle(.secondary)
      } else {
        ForEach(frequentItems) { item in
          LabeledContent(item.name) {
            Text("\(item.count.formatted()) purchases")
          }
        }
      }
    }
    SectionCard("Items Commonly Wasted", systemImage: "exclamationmark.arrow.triangle.2.circlepath")
    {
      if commonlyWasted.isEmpty {
        Text("No recurring waste pattern has been recorded.")
          .foregroundStyle(.secondary)
      } else {
        ForEach(commonlyWasted, id: \.name) { item in
          LabeledContent(item.name) {
            Text("\(item.count.formatted()) times")
          }
        }
      }
    }
  }

  private var commonlyWasted: [(name: String, count: Int)] {
    let waste = wasteRecords.filter { $0.reason == .discarded || $0.reason == .spoiled }
    return Dictionary(grouping: waste, by: { $0.itemNameSnapshot.normalizedProductName })
      .map { _, records in (records.first?.itemNameSnapshot ?? "Unknown", records.count) }
      .filter { $0.1 >= 2 }
      .sorted { $0.1 > $1.1 }
      .prefix(8)
      .map { $0 }
  }

  private var estimatedSavings: Decimal {
    guard wastePoints.count >= 2 else { return .zero }
    let prior = wastePoints.dropLast().map(\.amount)
    guard let average = DecimalSupport.divided(prior.reduce(.zero, +), by: Decimal(prior.count)),
      let current = wastePoints.last?.amount
    else { return .zero }
    return max(.zero, DecimalSupport.rounded(average - current))
  }
}

#if DEBUG
  #Preview {
    NavigationStack { InsightsView() }
      .pantrioPreviewEnvironment()
  }
#endif
