import PantrioCore
import SwiftData
import SwiftUI

struct HomeView: View {
  @Environment(AppModel.self) private var appModel
  @Query(sort: \InventoryBatch.lastModifiedAt, order: .reverse) private var allBatches:
    [InventoryBatch]
  @Query(sort: \Purchase.purchaseDate, order: .reverse) private var purchases: [Purchase]
  @Query(sort: \WasteRecord.date, order: .reverse) private var wasteRecords: [WasteRecord]
  @Query private var shoppingItems: [ShoppingListItem]
  @Query private var households: [Household]

  private var activeBatches: [InventoryBatch] { allBatches.filter(\.isActive) }
  private var snapshots: [InventoryBatchSnapshot] { activeBatches.map(\.snapshot) }
  private var expiration: ExpirationGrouping {
    ExpirationRules.group(
      snapshots,
      now: .now,
      useSoonDays: households.first?.defaultExpirationReminderDays ?? 3,
      calendar: .current
    )
  }
  private var lowStock: [InventoryBatch] {
    activeBatches.filter {
      $0.status == .low
        || InventoryRules.isLowStock(quantity: $0.quantity, threshold: $0.lowStockThreshold)
    }
  }
  private var currencyCode: String { households.first?.defaultCurrencyCode ?? "USD" }
  private var inventoryValue: Decimal {
    activeBatches.compactMap(\.estimatedValue).reduce(.zero, +)
  }
  private var monthInterval: DateInterval? { Calendar.current.dateInterval(of: .month, for: .now) }
  private var monthSpending: Decimal {
    guard let monthInterval else { return .zero }
    return SpendingAggregator.totalSpent(purchases: purchases.map(\.snapshot), in: monthInterval)
  }
  private var possibleWasteValue: Decimal {
    guard let monthInterval else { return .zero }
    return
      wasteRecords
      .filter {
        monthInterval.contains($0.date) && ($0.reason == .discarded || $0.reason == .spoiled)
      }
      .compactMap(\.estimatedValue)
      .reduce(.zero, +)
  }

  var body: some View {
    PantrioPage(spacing: 18) {
      dashboardHeader
      storageOverview
      statusStrip
      quickActions
      attentionSections
    }
    .navigationTitle("Home")
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Menu {
          Button("Add Item", systemImage: "plus") { appModel.present(.quickEntry) }
          Button("Scan Barcode", systemImage: "barcode.viewfinder") { appModel.present(.barcode) }
          Button("Scan a Space", systemImage: "camera.viewfinder") { appModel.present(.storageScan) }
          Button("Import Receipt", systemImage: "doc.viewfinder") { appModel.present(.receipt) }
          Button("Add Shopping Item", systemImage: "cart.badge.plus") {
            appModel.present(.shoppingItem)
          }
        } label: {
          Label("Quick Add", systemImage: "plus.circle")
        }
      }
    }
  }

  private var dashboardHeader: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Food Stock")
            .font(.largeTitle.weight(.bold))
          Text("Track what you have, what to buy, and what to use next.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        Spacer()
        Button {
          appModel.present(.quickEntry)
        } label: {
          Image(systemName: "plus")
            .font(.headline)
            .frame(width: 38, height: 38)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityLabel("Add item")
      }

      Button {
        appModel.open(.inventory)
      } label: {
        HStack(spacing: 10) {
          Image(systemName: "magnifyingglass")
            .foregroundStyle(.secondary)
          Text("Search pantry, fridge, freezer")
            .foregroundStyle(.secondary)
          Spacer()
        }
        .font(.subheadline)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(.background, in: .rect(cornerRadius: 12))
        .overlay {
          RoundedRectangle(cornerRadius: 12)
            .stroke(.separator.opacity(0.16), lineWidth: 1)
        }
      }
      .buttonStyle(.plain)
    }
  }

  private var storageOverview: some View {
    VStack(alignment: .leading, spacing: 10) {
      sectionTitle("Storage")
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
        storageCard(.pantry, tint: PantrioPalette.accent)
        storageCard(.refrigerator, tint: .cyan)
        storageCard(.freezer, tint: .indigo)
        storageCard(.counter, tint: PantrioPalette.warmHighlight)
      }
    }
  }

  private func storageCard(_ location: StorageLocation, tint: Color) -> some View {
    let items = activeBatches.filter { $0.storageLocation == location }
    let useSoonCount = items.filter { batch in
      expiration.today.contains { $0.id == batch.id } || expiration.useSoon.contains { $0.id == batch.id }
    }.count

    return Button {
      appModel.open(.inventory)
    } label: {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          PantrioIconTile(systemImage: location.symbolName, tint: tint, size: 40, iconScale: 0.46)
          Spacer()
          Text(items.count.formatted())
            .font(.title2.weight(.bold))
            .monospacedDigit()
        }
        VStack(alignment: .leading, spacing: 3) {
          Text(location.displayName)
            .font(.headline)
          Text(useSoonCount == 0 ? "All clear" : "\(useSoonCount.formatted()) use soon")
            .font(.caption)
            .foregroundStyle(useSoonCount == 0 ? Color.secondary : Color.orange)
        }
      }
      .frame(maxWidth: .infinity, minHeight: 122, alignment: .topLeading)
      .padding(14)
      .pantrioCard(cornerRadius: 16, tint: tint)
    }
    .buttonStyle(.plain)
  }

  private var statusStrip: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 10)], spacing: 10) {
      MetricCard(
        title: "Use Soon",
        value: (expiration.today.count + expiration.useSoon.count).formatted(),
        systemImage: "clock",
        detail: "Saved dates",
        tint: .orange
      )
      MetricCard(
        title: "Shopping",
        value: shoppingItems.filter { !$0.isCompleted }.count.formatted(),
        systemImage: "cart",
        detail: monthSpending.formattedCurrency(code: currencyCode),
        tint: PantrioPalette.accent
      )
      MetricCard(
        title: "Stock Value",
        value: inventoryValue.formattedCurrency(code: currencyCode),
        systemImage: "shippingbox",
        detail: "Estimated",
        tint: PantrioPalette.ocean
      )
      MetricCard(
        title: "Waste Risk",
        value: possibleWasteValue.formattedCurrency(code: currencyCode),
        systemImage: "leaf",
        detail: "This month",
        tint: .red
      )
    }
  }

  private var quickActions: some View {
    VStack(alignment: .leading, spacing: 10) {
      sectionTitle("Add")
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 10)], spacing: 10) {
        quickAction("Item", systemImage: "plus.circle", tint: PantrioPalette.accent) { appModel.present(.quickEntry) }
        quickAction("Barcode", systemImage: "barcode.viewfinder", tint: PantrioPalette.ocean) { appModel.present(.barcode) }
        quickAction("Receipt", systemImage: "doc.viewfinder", tint: .orange) { appModel.present(.receipt) }
        quickAction("Shelf", systemImage: "camera.viewfinder", tint: PantrioPalette.secondaryAccent) { appModel.present(.storageScan) }
      }
    }
  }

  private func quickAction(
    _ title: String,
    systemImage: String,
    tint: Color,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: 8) {
        Image(systemName: systemImage)
        Text(title)
          .font(.subheadline.weight(.semibold))
      }
      .frame(maxWidth: .infinity)
      .padding(.vertical, 10)
      .background(tint.opacity(0.12), in: .rect(cornerRadius: 12))
      .foregroundStyle(tint)
    }
    .buttonStyle(.plain)
  }

  @ViewBuilder
  private var attentionSections: some View {
    if expiration.pastSavedDate.isEmpty && expiration.today.isEmpty && expiration.useSoon.isEmpty
      && lowStock.isEmpty
    {
      SectionCard("Nothing Urgent", systemImage: "checkmark.circle", tint: PantrioPalette.accent) {
        Text("No active items are near their saved dates or below their low-stock thresholds.")
          .foregroundStyle(.secondary)
      }
    } else {
      if !expiration.pastSavedDate.isEmpty {
        inventorySummarySection(
          title: "Past Saved Date",
          systemImage: "calendar.badge.exclamationmark",
          tint: .red,
          snapshots: expiration.pastSavedDate,
          message:
            "Review these items when convenient. A passed date does not automatically mean food is spoiled."
        )
      }
      let useSoon = expiration.today + expiration.useSoon
      if !useSoon.isEmpty {
        inventorySummarySection(
          title: "Use Soon",
          systemImage: "clock",
          tint: .orange,
          snapshots: useSoon,
          message: "These items are approaching the dates you saved."
        )
      }
      if !lowStock.isEmpty {
        SectionCard("Low Stock", systemImage: "arrow.down.circle", tint: .orange) {
          ForEach(lowStock.prefix(5)) { batch in
            NavigationLink {
              InventoryDetailView(batch: batch)
            } label: {
              InventoryRow(batch: batch)
            }
            .buttonStyle(.plain)
          }
          Button("Open Shopping List") { appModel.open(.shopping) }
        }
      }
    }
  }

  private func inventorySummarySection(
    title: LocalizedStringKey,
    systemImage: String,
    tint: Color,
    snapshots: [InventoryBatchSnapshot],
    message: String
  ) -> some View {
    SectionCard(title, systemImage: systemImage, tint: tint) {
      Text(message)
        .font(.subheadline)
        .foregroundStyle(.secondary)
      ForEach(snapshots.prefix(5)) { snapshot in
        if let batch = allBatches.first(where: { $0.id == snapshot.id }) {
          NavigationLink {
            InventoryDetailView(batch: batch)
          } label: {
            InventoryRow(batch: batch)
          }
          .buttonStyle(.plain)
        }
      }
      Button("View Inventory") { appModel.open(.inventory) }
    }
  }

  private func sectionTitle(_ title: LocalizedStringKey) -> some View {
    Text(title)
      .font(.headline)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
}

#if DEBUG
  #Preview {
    NavigationStack { HomeView() }
      .pantrioPreviewEnvironment()
  }
#endif
