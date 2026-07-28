import Foundation
import PantrioCore
import SwiftData

struct ReceiptSaveResult {
  let purchase: Purchase
  let createdBatches: [InventoryBatch]
}

@MainActor
enum ReceiptPurchaseWriter {
  static func save(
    state: ReceiptReviewState,
    household: Household,
    knownItems: [FoodItem],
    stores: [Store],
    ledgers: [UsageLedger],
    modelContext: ModelContext
  ) throws -> ReceiptSaveResult {
    let trimmedStoreName = state.storeName.trimmingCharacters(in: .whitespacesAndNewlines)
    try InputValidation.validatePurchase(
      itemCount: state.includedLines.count,
      subtotal: state.subtotal,
      tax: state.tax,
      discounts: state.discounts
    )
    guard state.total >= .zero else { throw InputValidationError.totalCannotBeNegative }
    guard !trimmedStoreName.isEmpty else { throw InputValidationError.nameRequired }
    for line in state.includedLines where line.canAddToInventory {
      try InputValidation.validateShoppingItem(
        name: line.name,
        quantity: line.quantity,
        estimatedPrice: line.totalPrice
      )
    }
    let store = findOrCreateStore(
      named: trimmedStoreName,
      household: household,
      stores: stores,
      modelContext: modelContext
    )
    let purchase = Purchase(
      storeName: trimmedStoreName,
      purchaseDate: state.purchaseDate,
      subtotal: state.subtotal,
      tax: state.tax,
      discounts: state.discounts,
      total: state.total,
      currencyCode: state.currencyCode,
      receiptData: state.retainsOriginalReceipt ? state.artifact.originalData : nil,
      receiptFileName: state.retainsOriginalReceipt ? state.artifact.originalFileName : nil,
      receiptUTTypeIdentifier: state.retainsOriginalReceipt
        ? state.artifact.originalUTTypeIdentifier : nil,
      recognizedReceiptText: state.recognizedText,
      retainsOriginalReceipt: state.retainsOriginalReceipt,
      importMethod: .receipt,
      household: household,
      store: store
    )
    modelContext.insert(purchase)

    var workingItems = knownItems
    var batches: [InventoryBatch] = []

    for reviewed in state.includedLines {
      let foodItem =
        reviewed.canAddToInventory
        ? findOrCreateFoodItem(
          for: reviewed,
          household: household,
          knownItems: &workingItems,
          modelContext: modelContext
        )
        : nil

      let line = PurchaseLineItem(
        rawReceiptDescription: reviewed.rawText,
        normalizedItemName: reviewed.name,
        foodItem: foodItem,
        quantity: reviewed.quantity,
        unit: reviewed.unit,
        unitPrice: reviewed.unitPrice,
        totalPrice: reviewed.totalPrice,
        category: reviewed.category,
        confidence: reviewed.confidenceLevel,
        confidenceScore: reviewed.confidenceScore,
        wasReviewed: true,
        shouldAddToInventory: reviewed.addToInventory,
        kind: reviewed.kind,
        purchase: purchase
      )
      modelContext.insert(line)

      guard reviewed.addToInventory, let foodItem else { continue }
      let positiveTotal = reviewed.totalPrice > .zero ? reviewed.totalPrice : nil
      let batch = InventoryBatch(
        foodItem: foodItem,
        itemNameSnapshot: foodItem.name,
        brandSnapshot: foodItem.brand,
        category: reviewed.category,
        quantity: reviewed.quantity,
        unit: reviewed.unit,
        storageLocation: reviewed.storageLocation,
        purchaseDate: state.purchaseDate,
        expirationDate: reviewed.hasExpirationDate ? reviewed.expirationDate : nil,
        expirationDateKind: reviewed.expirationDateKind,
        unitPrice: reviewed.unitPrice,
        totalPrice: positiveTotal,
        household: household,
        purchase: purchase,
        sourceLineItem: line
      )
      line.createdInventoryBatch = batch
      modelContext.insert(batch)
      batches.append(batch)
    }

    incrementReceiptUsage(
      household: household,
      ledgers: ledgers,
      date: state.purchaseDate,
      modelContext: modelContext
    )
    try modelContext.save()
    WidgetRefreshService.reloadAll()
    return ReceiptSaveResult(purchase: purchase, createdBatches: batches)
  }

  private static func findOrCreateFoodItem(
    for line: ReceiptReviewLine,
    household: Household,
    knownItems: inout [FoodItem],
    modelContext: ModelContext
  ) -> FoodItem {
    let identity = ProductIdentity(name: line.name, brand: nil, barcode: nil)
    if let match = DuplicateProductDetector.bestMatch(
      for: identity,
      among: knownItems.map(\.snapshot)
    ), let existing = knownItems.first(where: { $0.id == match.itemID }) {
      return existing
    }

    let item = FoodItem(
      name: line.name,
      category: line.category,
      defaultStorageLocation: line.storageLocation,
      defaultUnit: line.unit,
      household: household
    )
    modelContext.insert(item)
    knownItems.append(item)
    return item
  }

  private static func findOrCreateStore(
    named name: String,
    household: Household,
    stores: [Store],
    modelContext: ModelContext
  ) -> Store? {
    guard !name.isEmpty else { return nil }
    if let existing = stores.first(where: {
      $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }) {
      return existing
    }
    let store = Store(name: name, household: household)
    modelContext.insert(store)
    return store
  }

  private static func incrementReceiptUsage(
    household: Household,
    ledgers: [UsageLedger],
    date: Date,
    modelContext: ModelContext
  ) {
    let key = UsageLedger.monthKey(for: date)
    if let ledger = ledgers.first(where: { $0.monthKey == key }) {
      ledger.confirmedReceiptImports += 1
      ledger.lastModifiedAt = .now
    } else {
      let ledger = UsageLedger(
        monthKey: key,
        confirmedReceiptImports: 1,
        household: household
      )
      modelContext.insert(ledger)
    }
  }
}
