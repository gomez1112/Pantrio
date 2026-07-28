#if DEBUG
import SwiftUI

private struct PantryInterfaceVariationPreview: View {
  let variation: PantryInterfaceVariation

  var body: some View {
    NavigationStack {
      Group {
        switch variation {
        case .commandCenter:
          CommandCenterVariation()
        case .storageMap:
          StorageMapVariation()
        case .expirationTriage:
          ExpirationTriageVariation()
        case .shoppingPlanner:
          ShoppingPlannerVariation()
        case .receiptLedger:
          ReceiptLedgerVariation()
        case .scannerFlow:
          ScannerFlowVariation()
        case .spendingLens:
          SpendingLensVariation()
        case .familyHandoff:
          FamilyHandoffVariation()
        case .compactToday:
          CompactTodayVariation()
        case .analyticsStudio:
          AnalyticsStudioVariation()
        }
      }
      .navigationTitle(variation.title)
    }
  }
}

private enum PantryInterfaceVariation: String, CaseIterable, Identifiable {
  case commandCenter
  case storageMap
  case expirationTriage
  case shoppingPlanner
  case receiptLedger
  case scannerFlow
  case spendingLens
  case familyHandoff
  case compactToday
  case analyticsStudio

  var id: String { rawValue }

  var title: String {
    switch self {
    case .commandCenter: "Kitchen Command"
    case .storageMap: "Storage Map"
    case .expirationTriage: "Expiration Triage"
    case .shoppingPlanner: "Shopping Planner"
    case .receiptLedger: "Receipt Ledger"
    case .scannerFlow: "Scanner Flow"
    case .spendingLens: "Spending Lens"
    case .familyHandoff: "Family Handoff"
    case .compactToday: "Today Compact"
    case .analyticsStudio: "Analytics Studio"
    }
  }
}

private struct PantryPreviewMetric: Identifiable {
  let id = UUID()
  let title: String
  let value: String
  let detail: String
  let systemImage: String
  let tint: Color
}

private struct PantryPreviewItem: Identifiable {
  let id = UUID()
  let name: String
  let location: String
  let quantity: String
  let status: String
  let days: Int
  let systemImage: String
  let tint: Color
}

private struct ShoppingPreviewItem: Identifiable {
  let id = UUID()
  let name: String
  let aisle: String
  let estimate: String
  let isSuggested: Bool
}

private struct PurchasePreview: Identifiable {
  let id = UUID()
  let store: String
  let date: String
  let total: String
  let count: String
}

private enum PantryPreviewData {
  static let metrics = [
    PantryPreviewMetric(title: "Inventory", value: "128", detail: "Pantry, fridge, freezer", systemImage: "cabinet", tint: .teal),
    PantryPreviewMetric(title: "Use Soon", value: "9", detail: "Next 72 hours", systemImage: "clock.badge.exclamationmark", tint: .orange),
    PantryPreviewMetric(title: "Shopping", value: "17", detail: "$82 estimated", systemImage: "cart", tint: .blue),
    PantryPreviewMetric(title: "Month Spend", value: "$438", detail: "Down 12%", systemImage: "chart.line.downtrend.xyaxis", tint: .green)
  ]

  static let inventory = [
    PantryPreviewItem(name: "Greek Yogurt", location: "Refrigerator", quantity: "2 tubs", status: "Use today", days: 0, systemImage: "waterbottle", tint: .cyan),
    PantryPreviewItem(name: "Chicken Breast", location: "Freezer", quantity: "3 packs", status: "12 days", days: 12, systemImage: "fork.knife", tint: .indigo),
    PantryPreviewItem(name: "Baby Spinach", location: "Refrigerator", quantity: "1 bag", status: "2 days", days: 2, systemImage: "leaf", tint: .green),
    PantryPreviewItem(name: "Rice", location: "Pantry", quantity: "4 lb", status: "Low", days: 90, systemImage: "takeoutbag.and.cup.and.straw", tint: .brown),
    PantryPreviewItem(name: "Blueberries", location: "Refrigerator", quantity: "1 pint", status: "Tomorrow", days: 1, systemImage: "circle.grid.2x2", tint: .purple),
    PantryPreviewItem(name: "Tomato Soup", location: "Pantry", quantity: "6 cans", status: "45 days", days: 45, systemImage: "mug", tint: .red)
  ]

  static let shopping = [
    ShoppingPreviewItem(name: "Milk", aisle: "Dairy", estimate: "$4.99", isSuggested: true),
    ShoppingPreviewItem(name: "Bananas", aisle: "Produce", estimate: "$2.20", isSuggested: false),
    ShoppingPreviewItem(name: "Pasta", aisle: "Dry goods", estimate: "$3.49", isSuggested: true),
    ShoppingPreviewItem(name: "Dish soap", aisle: "Household", estimate: "$5.99", isSuggested: false),
    ShoppingPreviewItem(name: "Coffee", aisle: "Breakfast", estimate: "$12.99", isSuggested: true)
  ]

  static let purchases = [
    PurchasePreview(store: "Market Basket", date: "Today", total: "$64.18", count: "18 items"),
    PurchasePreview(store: "Trader Joe's", date: "Jul 24", total: "$42.70", count: "11 items"),
    PurchasePreview(store: "Costco", date: "Jul 19", total: "$138.44", count: "24 items")
  ]

  static let spending = [0.48, 0.72, 0.54, 0.83, 0.66, 0.38, 0.59, 0.44]
}

private struct CommandCenterVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        HeroBand(title: "Everything in the kitchen, one scan away", subtitle: "Inventory, expiration dates, receipts, and grocery planning roll into a single morning check-in.", systemImage: "square.grid.2x2")
        MetricGrid(metrics: PantryPreviewData.metrics)
        TwoColumnLayout {
          PreviewPanel("Needs Attention", systemImage: "exclamationmark.triangle") {
            ForEach(PantryPreviewData.inventory.prefix(3)) { item in
              InventoryPreviewRow(item: item)
            }
          }
        } trailing: {
          PreviewPanel("Fast Capture", systemImage: "barcode.viewfinder") {
            ActionStrip(actions: [("Barcode", "barcode.viewfinder"), ("Receipt", "doc.viewfinder"), ("Shelf", "camera.viewfinder")])
          }
        }
      }
      .previewPagePadding()
    }
    .background(.quaternary.opacity(0.12))
  }
}

private struct StorageMapVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HeaderRow(title: "Storage Map", subtitle: "Pantry, refrigerator, and freezer health by zone.", systemImage: "map")
        HStack(alignment: .top, spacing: 14) {
          StorageColumn(title: "Pantry", systemImage: "cabinet", items: Array(PantryPreviewData.inventory.filter { $0.location == "Pantry" }))
          StorageColumn(title: "Fridge", systemImage: "refrigerator", items: Array(PantryPreviewData.inventory.filter { $0.location == "Refrigerator" }))
          StorageColumn(title: "Freezer", systemImage: "snowflake", items: Array(PantryPreviewData.inventory.filter { $0.location == "Freezer" }))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .previewPagePadding()
    }
  }
}

private struct ExpirationTriageVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HeaderRow(title: "Expiration Triage", subtitle: "Review what to cook, freeze, donate, or replace.", systemImage: "calendar.badge.exclamationmark")
        HStack(alignment: .top, spacing: 14) {
          TriageLane(title: "Today", tint: .red, items: PantryPreviewData.inventory.filter { $0.days == 0 })
          TriageLane(title: "Next 2 Days", tint: .orange, items: PantryPreviewData.inventory.filter { (1...2).contains($0.days) })
          TriageLane(title: "Later", tint: .green, items: PantryPreviewData.inventory.filter { $0.days > 2 })
        }
        PreviewPanel("Suggested Meals", systemImage: "fork.knife.circle") {
          SuggestionPillGrid(values: ["Spinach omelet", "Yogurt bowl", "Chicken rice soup", "Blueberry muffins"])
        }
      }
      .previewPagePadding()
    }
    .background(.red.opacity(0.04))
  }
}

private struct ShoppingPlannerVariation: View {
  var body: some View {
    List {
      Section {
        HStack {
          VStack(alignment: .leading, spacing: 4) {
            Text("Estimated Checkout")
              .font(.headline)
            Text("17 active items with 5 pantry-backed suggestions")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
          Spacer()
          Text("$82")
            .font(.largeTitle.weight(.bold))
            .monospacedDigit()
        }
        .padding(.vertical, 6)
      }
      Section("Low-stock Suggestions") {
        ForEach(PantryPreviewData.shopping.filter(\.isSuggested)) { item in
          ShoppingPreviewRow(item: item)
        }
      }
      Section("Shopping List") {
        ForEach(PantryPreviewData.shopping) { item in
          ShoppingPreviewRow(item: item)
        }
      }
    }
  }
}

private struct ReceiptLedgerVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HeaderRow(title: "Receipt Ledger", subtitle: "Imported receipts become purchase history and update inventory counts.", systemImage: "receipt")
        PreviewPanel("Import Queue", systemImage: "doc.viewfinder") {
          ProgressRow(title: "Market Basket receipt", detail: "OCR complete, 18 lines matched", progress: 0.92, tint: .green)
          ProgressRow(title: "Costco receipt", detail: "Review 4 unmatched items", progress: 0.68, tint: .orange)
        }
        PreviewPanel("Recent Purchases", systemImage: "clock.arrow.circlepath") {
          ForEach(PantryPreviewData.purchases) { purchase in
            PurchasePreviewRow(purchase: purchase)
          }
        }
      }
      .previewPagePadding()
    }
  }
}

private struct ScannerFlowVariation: View {
  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        Rectangle()
          .fill(.black.gradient)
        RoundedRectangle(cornerRadius: 28)
          .stroke(.white.opacity(0.9), style: StrokeStyle(lineWidth: 3, dash: [14, 10]))
          .frame(width: 260, height: 160)
        VStack(spacing: 8) {
          Image(systemName: "barcode.viewfinder")
            .font(.system(size: 54, weight: .semibold))
          Text("Align barcode or shelf label")
            .font(.headline)
        }
        .foregroundStyle(.white)
      }
      .frame(height: 320)
      VStack(alignment: .leading, spacing: 16) {
        HeaderRow(title: "Scan Result", subtitle: "Honeycrisp apples matched to Produce, refrigerator drawer.", systemImage: "checkmark.seal")
        ActionStrip(actions: [("Add", "plus.circle"), ("Replace", "arrow.triangle.2.circlepath"), ("Shop", "cart.badge.plus")])
      }
      .previewPagePadding()
    }
  }
}

private struct SpendingLensVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HeaderRow(title: "Spending Lens", subtitle: "Understand what groceries cost and where waste is trending.", systemImage: "chart.bar.xaxis")
        HStack(alignment: .bottom, spacing: 10) {
          ForEach(Array(PantryPreviewData.spending.enumerated()), id: \.offset) { index, value in
            VStack(spacing: 8) {
              Capsule()
                .fill(index == 3 ? .orange : .blue)
                .frame(width: 26, height: 160 * value)
              Text("W\(index + 1)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
          }
        }
        .frame(maxWidth: .infinity, minHeight: 210)
        .padding()
        .background(.background, in: .rect(cornerRadius: 18))
        MetricGrid(metrics: [
          PantryPreviewMetric(title: "Weekly Avg", value: "$109", detail: "8-week mean", systemImage: "calendar", tint: .blue),
          PantryPreviewMetric(title: "Waste Risk", value: "$21", detail: "Likely avoidable", systemImage: "leaf", tint: .green),
          PantryPreviewMetric(title: "Bulk Savings", value: "$34", detail: "From freezer stock", systemImage: "snowflake", tint: .indigo)
        ])
      }
      .previewPagePadding()
    }
    .background(.blue.opacity(0.04))
  }
}

private struct FamilyHandoffVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HeaderRow(title: "Family Handoff", subtitle: "A shared board for what changed and what needs a decision.", systemImage: "person.2")
        PreviewPanel("Household Activity", systemImage: "bell") {
          TimelinePreviewRow(icon: "cart.fill", title: "Mia checked out 12 items", detail: "Added milk and eggs to refrigerator")
          TimelinePreviewRow(icon: "barcode", title: "Sam scanned pasta", detail: "Matched barcode, pantry quantity now 4")
          TimelinePreviewRow(icon: "trash", title: "Yogurt marked discarded", detail: "Possible waste updated by $5.49")
        }
        PreviewPanel("Assignments", systemImage: "checklist") {
          SuggestionPillGrid(values: ["Use spinach tonight", "Buy rice", "Review Costco receipt", "Freeze chicken"])
        }
      }
      .previewPagePadding()
    }
  }
}

private struct CompactTodayVariation: View {
  var body: some View {
    VStack(spacing: 0) {
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          HeaderRow(title: "Today", subtitle: "The smallest useful pantry view for a phone tab.", systemImage: "sun.max")
          ForEach(PantryPreviewData.metrics.prefix(3)) { metric in
            CompactMetricRow(metric: metric)
          }
          PreviewPanel("Next Best Actions", systemImage: "bolt") {
            ActionStrip(actions: [("Cook", "fork.knife"), ("Scan", "barcode.viewfinder"), ("Shop", "cart")])
          }
          ForEach(PantryPreviewData.inventory.prefix(4)) { item in
            InventoryPreviewRow(item: item)
              .padding()
              .background(.background, in: .rect(cornerRadius: 14))
          }
        }
        .previewPagePadding()
      }
    }
    .background(.quaternary.opacity(0.1))
  }
}

private struct AnalyticsStudioVariation: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        HeaderRow(title: "Analytics Studio", subtitle: "A denser desktop-style cockpit for inventory, spend, and imports.", systemImage: "chart.xyaxis.line")
        MetricGrid(metrics: PantryPreviewData.metrics)
        TwoColumnLayout {
          PreviewPanel("Category Mix", systemImage: "square.grid.3x3") {
            ProgressRow(title: "Produce", detail: "$126 this month", progress: 0.78, tint: .green)
            ProgressRow(title: "Dairy", detail: "$72 this month", progress: 0.44, tint: .cyan)
            ProgressRow(title: "Meat", detail: "$118 this month", progress: 0.68, tint: .red)
          }
        } trailing: {
          PreviewPanel("Automation", systemImage: "wand.and.sparkles") {
            ProgressRow(title: "Barcode matches", detail: "96% confidence", progress: 0.96, tint: .blue)
            ProgressRow(title: "Receipt line matching", detail: "31 of 35 lines", progress: 0.88, tint: .purple)
            ProgressRow(title: "Auto shopping suggestions", detail: "5 ready", progress: 0.62, tint: .orange)
          }
        }
      }
      .previewPagePadding()
    }
    .background(.gray.opacity(0.08))
  }
}

private struct HeroBand: View {
  let title: String
  let subtitle: String
  let systemImage: String

  var body: some View {
    HStack(spacing: 18) {
      Image(systemName: systemImage)
        .font(.system(size: 42, weight: .semibold))
        .foregroundStyle(.white)
        .frame(width: 78, height: 78)
        .background(.teal, in: .rect(cornerRadius: 18))
      VStack(alignment: .leading, spacing: 8) {
        Text(title)
          .font(.largeTitle.weight(.bold))
          .lineLimit(2)
          .minimumScaleFactor(0.8)
        Text(subtitle)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .padding(22)
    .background(.background, in: .rect(cornerRadius: 20))
    .overlay {
      RoundedRectangle(cornerRadius: 20)
        .stroke(.separator.opacity(0.2), lineWidth: 1)
    }
    .accessibilityElement(children: .combine)
  }
}

private struct HeaderRow: View {
  let title: String
  let subtitle: String
  let systemImage: String

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      Image(systemName: systemImage)
        .font(.title2.weight(.semibold))
        .foregroundStyle(.tint)
        .frame(width: 44, height: 44)
        .background(.tint.opacity(0.12), in: .rect(cornerRadius: 12))
      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.title.weight(.bold))
        Text(subtitle)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}

private struct MetricGrid: View {
  let metrics: [PantryPreviewMetric]

  var body: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 12)], spacing: 12) {
      ForEach(metrics) { metric in
        VStack(alignment: .leading, spacing: 10) {
          Label(metric.title, systemImage: metric.systemImage)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
          Text(metric.value)
            .font(.title2.weight(.bold))
            .monospacedDigit()
          Text(metric.detail)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .padding()
        .background(metric.tint.opacity(0.12), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
      }
    }
  }
}

private struct PreviewPanel<Content: View>: View {
  let title: String
  let systemImage: String
  @ViewBuilder let content: Content

  init(_ title: String, systemImage: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.systemImage = systemImage
    self.content = content()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Label(title, systemImage: systemImage)
        .font(.headline)
      content
    }
    .frame(maxWidth: .infinity, alignment: .topLeading)
    .padding()
    .background(.background, in: .rect(cornerRadius: 18))
    .overlay {
      RoundedRectangle(cornerRadius: 18)
        .stroke(.separator.opacity(0.22), lineWidth: 1)
    }
  }
}

private struct TwoColumnLayout<Leading: View, Trailing: View>: View {
  @ViewBuilder let leading: Leading
  @ViewBuilder let trailing: Trailing

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .top, spacing: 14) {
        leading
        trailing
      }
      VStack(spacing: 14) {
        leading
        trailing
      }
    }
  }
}

private struct StorageColumn: View {
  let title: String
  let systemImage: String
  let items: [PantryPreviewItem]

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Label(title, systemImage: systemImage)
        .font(.headline)
      ForEach(items) { item in
        InventoryPreviewRow(item: item)
      }
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, minHeight: 360, alignment: .topLeading)
    .padding()
    .background(.background, in: .rect(cornerRadius: 18))
    .overlay {
      RoundedRectangle(cornerRadius: 18)
        .stroke(.separator.opacity(0.22), lineWidth: 1)
    }
  }
}

private struct TriageLane: View {
  let title: String
  let tint: Color
  let items: [PantryPreviewItem]

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title)
        .font(.headline)
      ForEach(items) { item in
        InventoryPreviewRow(item: item)
          .padding(10)
          .background(tint.opacity(0.1), in: .rect(cornerRadius: 12))
      }
      if items.isEmpty {
        Text("No items")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, minHeight: 300, alignment: .topLeading)
    .padding()
    .background(.background, in: .rect(cornerRadius: 18))
  }
}

private struct InventoryPreviewRow: View {
  let item: PantryPreviewItem

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: item.systemImage)
        .font(.headline)
        .foregroundStyle(item.tint)
        .frame(width: 36, height: 36)
        .background(item.tint.opacity(0.14), in: .rect(cornerRadius: 10))
      VStack(alignment: .leading, spacing: 3) {
        Text(item.name)
          .font(.subheadline.weight(.semibold))
        Text("\(item.location) · \(item.quantity)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 8)
      Text(item.status)
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(item.tint.opacity(0.12), in: .capsule)
    }
    .accessibilityElement(children: .combine)
  }
}

private struct ShoppingPreviewRow: View {
  let item: ShoppingPreviewItem

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: item.isSuggested ? "sparkles" : "circle")
        .foregroundStyle(item.isSuggested ? .orange : .secondary)
        .frame(width: 28)
      VStack(alignment: .leading, spacing: 2) {
        Text(item.name)
          .font(.headline)
        Text(item.aisle)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Text(item.estimate)
        .font(.subheadline.weight(.semibold))
        .monospacedDigit()
    }
    .accessibilityElement(children: .combine)
  }
}

private struct PurchasePreviewRow: View {
  let purchase: PurchasePreview

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: "receipt")
        .font(.headline)
        .foregroundStyle(.blue)
        .frame(width: 38, height: 38)
        .background(.blue.opacity(0.12), in: .rect(cornerRadius: 10))
      VStack(alignment: .leading, spacing: 3) {
        Text(purchase.store)
          .font(.headline)
        Text("\(purchase.date) · \(purchase.count)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Text(purchase.total)
        .font(.headline)
        .monospacedDigit()
    }
    .accessibilityElement(children: .combine)
  }
}

private struct ProgressRow: View {
  let title: String
  let detail: String
  let progress: Double
  let tint: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        Text(title)
          .font(.subheadline.weight(.semibold))
        Spacer()
        Text(progress, format: .percent.precision(.fractionLength(0)))
          .font(.caption.weight(.semibold))
          .monospacedDigit()
      }
      Text(detail)
        .font(.caption)
        .foregroundStyle(.secondary)
      ProgressView(value: progress)
        .tint(tint)
    }
    .accessibilityElement(children: .combine)
  }
}

private struct TimelinePreviewRow: View {
  let icon: String
  let title: String
  let detail: String

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      Image(systemName: icon)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.white)
        .frame(width: 30, height: 30)
        .background(.blue, in: .circle)
      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .font(.subheadline.weight(.semibold))
        Text(detail)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .accessibilityElement(children: .combine)
  }
}

private struct CompactMetricRow: View {
  let metric: PantryPreviewMetric

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: metric.systemImage)
        .foregroundStyle(metric.tint)
        .frame(width: 40, height: 40)
        .background(metric.tint.opacity(0.12), in: .rect(cornerRadius: 10))
      VStack(alignment: .leading, spacing: 2) {
        Text(metric.title)
          .font(.subheadline)
          .foregroundStyle(.secondary)
        Text(metric.detail)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Text(metric.value)
        .font(.title3.weight(.bold))
        .monospacedDigit()
    }
    .padding()
    .background(.background, in: .rect(cornerRadius: 14))
    .accessibilityElement(children: .combine)
  }
}

private struct ActionStrip: View {
  let actions: [(title: String, systemImage: String)]

  var body: some View {
    HStack(spacing: 10) {
      ForEach(actions, id: \.title) { action in
        Button(action.title, systemImage: action.systemImage) {}
          .buttonStyle(.borderedProminent)
          .controlSize(.small)
      }
    }
  }
}

private struct SuggestionPillGrid: View {
  let values: [String]

  var body: some View {
    FlowLayout(spacing: 8) {
      ForEach(values, id: \.self) { value in
        Text(value)
          .font(.caption.weight(.medium))
          .padding(.horizontal, 10)
          .padding(.vertical, 6)
          .background(.quaternary.opacity(0.35), in: .capsule)
      }
    }
  }
}

private struct FlowLayout: Layout {
  var spacing: CGFloat

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
    let maxWidth = proposal.width ?? 320
    var x: CGFloat = 0
    var y: CGFloat = 0
    var rowHeight: CGFloat = 0

    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if x > 0 && x + size.width > maxWidth {
        x = 0
        y += rowHeight + spacing
        rowHeight = 0
      }
      x += size.width + spacing
      rowHeight = max(rowHeight, size.height)
    }

    return CGSize(width: maxWidth, height: y + rowHeight)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
    var x = bounds.minX
    var y = bounds.minY
    var rowHeight: CGFloat = 0

    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if x > bounds.minX && x + size.width > bounds.maxX {
        x = bounds.minX
        y += rowHeight + spacing
        rowHeight = 0
      }
      subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
      x += size.width + spacing
      rowHeight = max(rowHeight, size.height)
    }
  }
}

private extension View {
  func previewPagePadding() -> some View {
    frame(maxWidth: 1100)
      .frame(maxWidth: .infinity)
      .padding()
  }
}

#Preview("Kitchen Command") {
  PantryInterfaceVariationPreview(variation: .commandCenter)
}

#Preview("Storage Map") {
  PantryInterfaceVariationPreview(variation: .storageMap)
}

#Preview("Expiration Triage") {
  PantryInterfaceVariationPreview(variation: .expirationTriage)
}

#Preview("Shopping Planner") {
  PantryInterfaceVariationPreview(variation: .shoppingPlanner)
}

#Preview("Receipt Ledger") {
  PantryInterfaceVariationPreview(variation: .receiptLedger)
}

#Preview("Scanner Flow") {
  PantryInterfaceVariationPreview(variation: .scannerFlow)
}

#Preview("Spending Lens") {
  PantryInterfaceVariationPreview(variation: .spendingLens)
}

#Preview("Family Handoff") {
  PantryInterfaceVariationPreview(variation: .familyHandoff)
}

#Preview("Today Compact") {
  PantryInterfaceVariationPreview(variation: .compactToday)
}

#Preview("Analytics Studio") {
  PantryInterfaceVariationPreview(variation: .analyticsStudio)
}
#endif
