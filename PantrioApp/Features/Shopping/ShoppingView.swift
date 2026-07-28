import PantrioCore
import SwiftData
import SwiftUI

private enum ShoppingGrouping: String, CaseIterable, Identifiable {
  case none
  case category
  case store

  var id: String { rawValue }
  var title: String {
    switch self {
    case .none: "Manual Order"
    case .category: "Category"
    case .store: "Store"
    }
  }
}

private struct FrequentPurchaseSuggestion: Identifiable {
  let id: String
  let name: String
  let foodItem: FoodItem?
  let quantity: Decimal
  let unit: InventoryUnit
  let category: FoodCategory
  let estimatedPrice: Decimal?
  let purchaseCount: Int
}

private struct FrequentPurchaseAccumulator {
  let latestLine: PurchaseLineItem
  var count: Int
}

struct ShoppingView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(AppModel.self) private var appModel
  @Query(sort: \ShoppingListItem.sortOrder) private var allItems: [ShoppingListItem]
  @Query private var batches: [InventoryBatch]
  @Query private var households: [Household]
  @Query(sort: \PurchaseLineItem.createdAt, order: .reverse)
  private var purchaseLines: [PurchaseLineItem]
  @State private var grouping: ShoppingGrouping = .category
  @State private var isCheckingOut = false
  @State private var errorMessage: String?

  private var activeItems: [ShoppingListItem] { allItems.filter { !$0.isCompleted } }
  private var completedItems: [ShoppingListItem] { allItems.filter(\.isCompleted) }
  private var currencyCode: String { households.first?.defaultCurrencyCode ?? "USD" }
  private var estimatedTotal: Decimal { activeItems.compactMap(\.estimatedPrice).reduce(.zero, +) }
  private var automaticSuggestionsEnabled: Bool {
    households.first?.automaticShoppingSuggestionsEnabled ?? false
  }

  private var existingShoppingFoodIDs: Set<UUID> {
    Set(allItems.compactMap { $0.foodItem?.id })
  }

  private var existingShoppingNames: Set<String> {
    Set(allItems.map { $0.name.normalizedProductName })
  }

  private var lowStockSuggestions: [InventoryBatch] {
    batches.filter { batch in
      guard batch.isActive,
        InventoryRules.isLowStock(
          quantity: batch.quantity,
          threshold: batch.lowStockThreshold
        )
      else { return false }

      if let foodID = batch.foodItem?.id, existingShoppingFoodIDs.contains(foodID) {
        return false
      }
      return !existingShoppingNames.contains(batch.displayName.normalizedProductName)
    }
    .sorted {
      if $0.quantity == $1.quantity {
        return $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
      }
      return $0.quantity < $1.quantity
    }
  }

  private var frequentPurchaseSuggestions: [FrequentPurchaseSuggestion] {
    var grouped: [String: FrequentPurchaseAccumulator] = [:]

    for line in purchaseLines {
      guard line.kind == .product || line.kind == .weightedProduct else { continue }
      let normalizedName = line.normalizedItemName.normalizedProductName
      guard !normalizedName.isEmpty else { continue }
      let key = line.foodItem.map { "food:\($0.id.uuidString)" } ?? "name:\(normalizedName)"
      if var existing = grouped[key] {
        existing.count += 1
        grouped[key] = existing
      } else {
        grouped[key] = FrequentPurchaseAccumulator(latestLine: line, count: 1)
      }
    }

    return grouped.compactMap { key, accumulator in
      guard accumulator.count >= 2 else { return nil }
      let line = accumulator.latestLine
      if let foodID = line.foodItem?.id, existingShoppingFoodIDs.contains(foodID) {
        return nil
      }
      let name = line.foodItem?.name ?? line.normalizedItemName
      guard !existingShoppingNames.contains(name.normalizedProductName) else { return nil }
      return FrequentPurchaseSuggestion(
        id: key,
        name: name,
        foodItem: line.foodItem,
        quantity: line.quantity > .zero ? line.quantity : 1,
        unit: line.unit,
        category: line.category,
        estimatedPrice: line.totalPrice > .zero ? line.totalPrice : nil,
        purchaseCount: accumulator.count
      )
    }
    .sorted {
      if $0.purchaseCount == $1.purchaseCount {
        return $0.name.localizedStandardCompare($1.name) == .orderedAscending
      }
      return $0.purchaseCount > $1.purchaseCount
    }
  }

  var body: some View {
    List {
      Section {
        VStack(alignment: .leading, spacing: 6) {
          Text("Shopping List")
            .font(.largeTitle.weight(.bold))
          Text("Suggestions from low stock and frequent purchases stay ready for checkout.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
      }
      .listRowBackground(Color.clear)

      if !lowStockSuggestions.isEmpty {
        lowStockSuggestionsSection
      }

      if !frequentPurchaseSuggestions.isEmpty {
        frequentPurchaseSuggestionsSection
      }

      if activeItems.isEmpty {
        Section {
          EmptyFeatureView(
            title: "Your List Is Clear",
            message: "Add an item or use a suggestion when it is helpful.",
            systemImage: "cart",
            actionTitle: "Add Item",
            action: { appModel.present(.shoppingItem) }
          )
          .frame(minHeight: 260)
        }
      } else {
        activeSections
      }

      if !completedItems.isEmpty {
        Section("Completed") {
          ForEach(completedItems) { item in shoppingRow(item) }
          Button("Convert Completed Items") { isCheckingOut = true }
            .buttonStyle(.borderedProminent)
        }
      }

      if !activeItems.isEmpty {
        Section {
          LabeledContent(
            "Estimated total",
            value: estimatedTotal.formattedCurrency(code: currencyCode)
          )
        } footer: {
          Text("The estimate includes only items with a saved price.")
        }
      }
    }
    .scrollContentBackground(.hidden)
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
    .navigationTitle("Shopping")
    .toolbar {
      ToolbarItemGroup(placement: .primaryAction) {
        Menu {
          Picker("Group by", selection: $grouping) {
            ForEach(ShoppingGrouping.allCases) { option in Text(option.title).tag(option) }
          }
        } label: {
          Label("Grouping", systemImage: "square.3.layers.3d")
        }
        NavigationLink {
          PurchaseListView()
        } label: {
          Label("Purchase History", systemImage: "clock.arrow.circlepath")
        }
        Button("Add Item", systemImage: "plus") { appModel.present(.shoppingItem) }
      }
    }
    .sheet(isPresented: $isCheckingOut) {
      NavigationStack { ShoppingCheckoutView(items: completedItems) }
    }
    .alert(
      "Shopping List Could Not Be Updated",
      isPresented: Binding(
        get: { errorMessage != nil },
        set: { if !$0 { errorMessage = nil } }
      )
    ) {
      Button("OK", role: .cancel) { errorMessage = nil }
    } message: {
      Text(errorMessage ?? "")
    }
  }

  @ViewBuilder
  private var activeSections: some View {
    switch grouping {
    case .none:
      Section("Items") {
        ForEach(activeItems) { item in shoppingRow(item) }
          .onMove { source, destination in
            do {
              try ShoppingService.reorder(
                items: activeItems,
                from: source,
                to: destination,
                modelContext: modelContext
              )
            } catch {
              errorMessage = error.localizedDescription
            }
          }
      }
    case .category:
      ForEach(FoodCategory.allCases) { category in
        let items = activeItems.filter { $0.category == category }
        if !items.isEmpty {
          Section {
            ForEach(items) { item in shoppingRow(item) }
          } header: {
            Label(category.displayName, systemImage: category.symbolName)
          }
        }
      }
    case .store:
      ForEach(storeGroupNames, id: \.self) { storeName in
        Section(storeName) {
          ForEach(activeItems.filter { effectiveStoreName(for: $0) == storeName }) { item in
            shoppingRow(item)
          }
        }
      }
    }
  }

  private var lowStockSuggestionsSection: some View {
    Section {
      ForEach(lowStockSuggestions.prefix(5)) { batch in
        HStack {
          FoodSymbolView(category: batch.category, size: 36)
          VStack(alignment: .leading) {
            Text(batch.displayName)
            Text("Low: \(batch.quantity.formattedQuantity()) \(batch.unit.displayName)")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          Spacer()
          Button("Add") { addLowStockSuggestion(batch) }
            .buttonStyle(.bordered)
        }
      }
    } header: {
      Text("Suggested from Low Stock")
    } footer: {
      if automaticSuggestionsEnabled {
        Text(
          "Automatic suggestions are enabled. Threshold-tracked items are added once when they become low, and duplicate active entries are avoided."
        )
      } else {
        Text(
          "These suggestions remain optional until automatic suggestions are enabled in Settings.")
      }
    }
  }

  private var frequentPurchaseSuggestionsSection: some View {
    Section {
      ForEach(frequentPurchaseSuggestions.prefix(5)) { suggestion in
        HStack {
          FoodSymbolView(category: suggestion.category, size: 36)
          VStack(alignment: .leading) {
            Text(suggestion.name)
            Text("Purchased \(suggestion.purchaseCount) times")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          Spacer()
          Button("Add") { addFrequentPurchaseSuggestion(suggestion) }
            .buttonStyle(.bordered)
        }
      }
    } header: {
      Text("Frequently Purchased")
    } footer: {
      Text("Suggestions are based only on purchase history stored in this household.")
    }
  }

  private func shoppingRow(_ item: ShoppingListItem) -> some View {
    HStack(spacing: 12) {
      Button {
        item.setCompleted(!item.isCompleted)
        saveContext()
      } label: {
        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
          .font(.title3)
      }
      .buttonStyle(.plain)
      .accessibilityLabel(
        item.isCompleted ? "Mark \(item.name) active" : "Mark \(item.name) completed"
      )

      VStack(alignment: .leading, spacing: 3) {
        Text(item.name)
          .strikethrough(item.isCompleted)
        HStack {
          QuantityText(quantity: item.requestedQuantity, unit: item.unit)
          if let store = item.targetStore?.name ?? item.targetStoreName {
            Text("• \(store)")
          }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
      }
      Spacer()
      if let price = item.estimatedPrice {
        Text(price.formattedCurrency(code: currencyCode))
          .monospacedDigit()
      }
    }
    .contextMenu {
      Button(item.isCompleted ? "Mark Active" : "Mark Completed") {
        item.setCompleted(!item.isCompleted)
        saveContext()
      }
      Button("Delete", systemImage: "trash", role: .destructive) {
        modelContext.delete(item)
        saveContext()
      }
    }
    .swipeActions {
      Button("Delete", systemImage: "trash", role: .destructive) {
        modelContext.delete(item)
        saveContext()
      }
    }
  }

  private var storeGroupNames: [String] {
    Set(activeItems.map(effectiveStoreName)).sorted()
  }

  private func effectiveStoreName(for item: ShoppingListItem) -> String {
    item.targetStore?.name ?? item.targetStoreName ?? "Any Store"
  }

  private func addLowStockSuggestion(_ batch: InventoryBatch) {
    guard let household = households.first else { return }
    do {
      try ShoppingService.addLowStockSuggestion(
        batch,
        household: household,
        sortOrder: allItems.count,
        modelContext: modelContext
      )
    } catch {
      errorMessage = error.localizedDescription
    }
  }

  private func addFrequentPurchaseSuggestion(_ suggestion: FrequentPurchaseSuggestion) {
    guard let household = households.first else { return }
    do {
      try ShoppingService.add(
        name: suggestion.name,
        foodItem: suggestion.foodItem,
        quantity: suggestion.quantity,
        unit: suggestion.unit,
        category: suggestion.category,
        estimatedPrice: suggestion.estimatedPrice,
        note: "Suggested from recent purchase history.",
        targetStore: nil,
        household: household,
        sortOrder: allItems.count,
        modelContext: modelContext
      )
    } catch {
      errorMessage = error.localizedDescription
    }
  }

  private func saveContext() {
    do {
      try modelContext.save()
      WidgetRefreshService.reloadAll()
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}

#if DEBUG
  #Preview {
    NavigationStack { ShoppingView() }
      .pantrioPreviewEnvironment()
  }
#endif
