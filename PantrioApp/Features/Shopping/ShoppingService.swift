import Foundation
import PantrioCore
import SwiftData

@MainActor
enum ShoppingService {
  static func add(
    name: String,
    foodItem: FoodItem? = nil,
    quantity: Decimal,
    unit: InventoryUnit,
    category: FoodCategory,
    estimatedPrice: Decimal?,
    note: String?,
    targetStore: Store?,
    household: Household,
    sortOrder: Int,
    modelContext: ModelContext
  ) throws {
    try InputValidation.validateShoppingItem(
      name: name,
      quantity: quantity,
      estimatedPrice: estimatedPrice
    )
    let item = ShoppingListItem(
      name: name,
      foodItem: foodItem,
      requestedQuantity: quantity,
      unit: unit,
      category: category,
      targetStoreName: targetStore?.name,
      estimatedPrice: estimatedPrice,
      note: note,
      sortOrder: sortOrder,
      household: household,
      targetStore: targetStore
    )
    modelContext.insert(item)
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }

  static func reorder(
    items: [ShoppingListItem],
    from source: IndexSet,
    to destination: Int,
    modelContext: ModelContext
  ) throws {
    var reordered = items
    reordered.move(fromOffsets: source, toOffset: destination)
    for (index, item) in reordered.enumerated() {
      item.sortOrder = index
    }
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }

  static func addLowStockSuggestion(
    _ batch: InventoryBatch,
    household: Household,
    sortOrder: Int,
    modelContext: ModelContext
  ) throws {
    try add(
      name: batch.displayName,
      foodItem: batch.foodItem,
      quantity: max(batch.originalQuantity, 1),
      unit: batch.unit,
      category: batch.category,
      estimatedPrice: batch.totalPrice,
      note: nil,
      targetStore: nil,
      household: household,
      sortOrder: sortOrder,
      modelContext: modelContext
    )
  }

  static func createPurchase(
    from items: [ShoppingListItem],
    storeName: String,
    purchaseDate: Date,
    tax: Decimal,
    discounts: Decimal,
    addToInventory: Bool,
    defaultStorageLocation: StorageLocation,
    household: Household,
    knownStores: [Store],
    modelContext: ModelContext
  ) throws -> Purchase {
    for item in items {
      try InputValidation.validateShoppingItem(
        name: item.name,
        quantity: item.requestedQuantity,
        estimatedPrice: item.estimatedPrice
      )
    }

    let subtotal = items.compactMap(\.estimatedPrice).reduce(.zero, +)
    try InputValidation.validatePurchase(
      itemCount: items.count,
      subtotal: subtotal,
      tax: tax,
      discounts: discounts
    )

    let store = findOrCreateStore(
      named: storeName,
      household: household,
      knownStores: knownStores,
      modelContext: modelContext
    )
    let total = PurchaseRules.calculatedTotal(subtotal: subtotal, tax: tax, discounts: discounts)
    let purchase = Purchase(
      storeName: store?.name ?? storeName,
      purchaseDate: purchaseDate,
      subtotal: subtotal,
      tax: tax,
      discounts: discounts,
      total: total,
      currencyCode: household.defaultCurrencyCode,
      importMethod: .manual,
      household: household,
      store: store
    )
    modelContext.insert(purchase)

    for item in items {
      let lineTotal = item.estimatedPrice ?? .zero
      let line = PurchaseLineItem(
        rawReceiptDescription: item.name,
        normalizedItemName: item.name,
        foodItem: item.foodItem,
        quantity: item.requestedQuantity,
        unit: item.unit,
        unitPrice: PurchaseRules.unitPrice(total: lineTotal, quantity: item.requestedQuantity),
        totalPrice: lineTotal,
        category: item.category,
        purchase: purchase
      )
      modelContext.insert(line)

      if addToInventory {
        let product =
          item.foodItem
          ?? FoodItem(
            name: item.name,
            category: item.category,
            defaultStorageLocation: defaultStorageLocation,
            defaultUnit: item.unit,
            household: household
          )
        if item.foodItem == nil { modelContext.insert(product) }
        let batch = InventoryBatch(
          foodItem: product,
          itemNameSnapshot: product.name,
          brandSnapshot: product.brand,
          category: item.category,
          quantity: item.requestedQuantity,
          unit: item.unit,
          storageLocation: product.defaultStorageLocation,
          purchaseDate: purchaseDate,
          expirationDate: product.defaultShelfLifeDays.flatMap {
            Calendar.current.date(byAdding: .day, value: $0, to: purchaseDate)
          },
          expirationDateKind: .userEstimate,
          unitPrice: line.unitPrice,
          totalPrice: lineTotal == .zero ? nil : lineTotal,
          household: household,
          purchase: purchase,
          sourceLineItem: line
        )
        line.createdInventoryBatch = batch
        modelContext.insert(batch)
      }
      modelContext.delete(item)
    }
    try modelContext.save()
    WidgetRefreshService.reloadAll()
    return purchase
  }

  private static func findOrCreateStore(
    named rawName: String,
    household: Household,
    knownStores: [Store],
    modelContext: ModelContext
  ) -> Store? {
    guard let name = rawName.nilIfBlank else { return nil }
    if let existing = knownStores.first(where: {
      $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
    }) {
      return existing
    }
    let store = Store(name: name, household: household)
    modelContext.insert(store)
    return store
  }
}
