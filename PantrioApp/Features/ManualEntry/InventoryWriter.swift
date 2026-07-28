import Foundation
import PantrioCore
import SwiftData

struct SavedInventoryResult {
  let foodItem: FoodItem
  let batch: InventoryBatch
}

@MainActor
enum InventoryWriter {
  static func save(
    draft: ManualEntryDraft,
    household: Household,
    knownItems: [FoodItem],
    stores: [Store],
    modelContext: ModelContext,
    importMethod: PurchaseImportMethod = .manual
  ) throws -> SavedInventoryResult {
    try InputValidation.validateInventoryEntry(
      name: draft.trimmedName,
      quantity: draft.quantity,
      price: draft.hasPrice ? draft.totalPrice : nil,
      lowStockThreshold: draft.hasLowStockThreshold ? draft.lowStockThreshold : nil
    )

    let identity = ProductIdentity(
      name: draft.trimmedName,
      brand: draft.brand.nilIfBlank,
      barcode: draft.barcode.nilIfBlank
    )
    let snapshots = knownItems.map(\.snapshot)
    let existingID = DuplicateProductDetector.bestMatch(for: identity, among: snapshots)?.itemID
    let foodItem: FoodItem

    if let existingID, let existing = knownItems.first(where: { $0.id == existingID }) {
      foodItem = existing
      if foodItem.barcode == nil, let barcode = draft.barcode.nilIfBlank {
        foodItem.updateIdentity(name: foodItem.name, brand: foodItem.brand, barcode: barcode)
      }
    } else {
      foodItem = FoodItem(
        name: draft.trimmedName,
        brand: draft.brand.nilIfBlank,
        barcode: draft.barcode.nilIfBlank,
        category: draft.category,
        defaultStorageLocation: draft.storageLocation,
        defaultUnit: draft.unit,
        defaultShelfLifeDays: defaultShelfLife(from: draft),
        imageData: draft.photoData,
        household: household
      )
      modelContext.insert(foodItem)
    }

    foodItem.category = draft.category
    foodItem.defaultStorageLocation = draft.storageLocation
    foodItem.defaultUnit = draft.unit
    if let photoData = draft.photoData { foodItem.imageData = photoData }

    let store = findOrCreateStore(
      named: draft.storeName,
      household: household,
      stores: stores,
      modelContext: modelContext
    )

    let purchase: Purchase?
    if draft.hasPrice || store != nil {
      let total = draft.hasPrice ? draft.totalPrice : .zero
      let newPurchase = Purchase(
        storeName: store?.name ?? draft.storeName,
        purchaseDate: draft.purchaseDate,
        subtotal: total,
        total: total,
        currencyCode: household.defaultCurrencyCode,
        importMethod: importMethod,
        household: household,
        store: store
      )
      modelContext.insert(newPurchase)
      purchase = newPurchase
    } else {
      purchase = nil
    }

    let batch = InventoryBatch(
      foodItem: foodItem,
      itemNameSnapshot: foodItem.name,
      brandSnapshot: foodItem.brand,
      category: draft.category,
      quantity: draft.quantity,
      unit: draft.unit,
      storageLocation: draft.storageLocation,
      purchaseDate: draft.purchaseDate,
      expirationDate: draft.hasExpirationDate ? draft.expirationDate : nil,
      expirationDateKind: draft.expirationDateKind,
      unitPrice: draft.hasPrice
        ? PurchaseRules.unitPrice(total: draft.totalPrice, quantity: draft.quantity) : nil,
      totalPrice: draft.hasPrice ? draft.totalPrice : nil,
      lowStockThreshold: draft.hasLowStockThreshold ? draft.lowStockThreshold : nil,
      notes: draft.notes.nilIfBlank,
      household: household,
      purchase: purchase
    )
    modelContext.insert(batch)

    if let purchase {
      let line = PurchaseLineItem(
        rawReceiptDescription: foodItem.name,
        normalizedItemName: foodItem.name,
        foodItem: foodItem,
        quantity: draft.quantity,
        unit: draft.unit,
        unitPrice: batch.unitPrice,
        totalPrice: draft.hasPrice ? draft.totalPrice : .zero,
        category: draft.category,
        purchase: purchase
      )
      line.createdInventoryBatch = batch
      modelContext.insert(line)
    }

    try modelContext.save()
    WidgetRefreshService.reloadAll()
    return SavedInventoryResult(foodItem: foodItem, batch: batch)
  }

  static func duplicate(
    _ source: InventoryBatch,
    modelContext: ModelContext,
    at date: Date = .now
  ) throws -> InventoryBatch {
    let duplicate = InventoryBatch(
      foodItem: source.foodItem,
      itemNameSnapshot: source.displayName,
      brandSnapshot: source.displayBrand,
      category: source.category,
      quantity: source.originalQuantity,
      unit: source.unit,
      storageLocation: source.storageLocation,
      purchaseDate: date,
      expirationDate: source.expirationDate.flatMap { originalDate in
        let days =
          Calendar.current.dateComponents([.day], from: source.purchaseDate, to: originalDate).day
          ?? 0
        return Calendar.current.date(byAdding: .day, value: days, to: date)
      },
      expirationDateKind: source.expirationDateKind,
      unitPrice: source.unitPrice,
      totalPrice: source.totalPrice,
      lowStockThreshold: source.lowStockThreshold,
      notes: source.notes,
      household: source.household
    )
    modelContext.insert(duplicate)
    try modelContext.save()
    WidgetRefreshService.reloadAll()
    return duplicate
  }

  private static func defaultShelfLife(from draft: ManualEntryDraft) -> Int? {
    guard draft.hasExpirationDate else { return nil }
    return Calendar.current.dateComponents(
      [.day], from: draft.purchaseDate, to: draft.expirationDate
    ).day
  }

  private static func findOrCreateStore(
    named rawName: String,
    household: Household,
    stores: [Store],
    modelContext: ModelContext
  ) -> Store? {
    guard let name = rawName.nilIfBlank else { return nil }
    if let existing = stores.first(where: {
      $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
    }) {
      return existing
    }
    let store = Store(name: name, household: household)
    modelContext.insert(store)
    return store
  }
}
