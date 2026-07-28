import Foundation
import PantrioCore
import SwiftData

@MainActor
enum InventoryMutationService {
  static func consume(
    _ batch: InventoryBatch,
    amount: Decimal,
    modelContext: ModelContext,
    date: Date = .now
  ) throws {
    try remove(
      batch, amount: amount, reason: .consumed, terminalStatus: .consumed,
      modelContext: modelContext, date: date)
  }

  static func discard(
    _ batch: InventoryBatch,
    amount: Decimal,
    reason: WasteReason = .discarded,
    modelContext: ModelContext,
    date: Date = .now
  ) throws {
    try remove(
      batch, amount: amount, reason: reason, terminalStatus: .discarded, modelContext: modelContext,
      date: date)
  }

  static func adjust(
    _ batch: InventoryBatch,
    to newQuantity: Decimal,
    modelContext: ModelContext,
    date: Date = .now
  ) throws {
    let delta = newQuantity - batch.quantity
    guard delta != .zero else { return }
    if delta < .zero {
      let removed = -delta
      let value = estimatedValue(for: removed, from: batch)
      let adjustment = try InventoryRules.remove(
        amount: removed,
        from: batch.quantity,
        lowStockThreshold: batch.lowStockThreshold,
        terminalStatus: .consumed
      )
      let record = WasteRecord(
        inventoryBatch: batch,
        itemNameSnapshot: batch.displayName,
        category: batch.category,
        storageLocation: batch.storageLocation,
        quantity: removed,
        unit: batch.unit,
        date: date,
        reason: .adjusted,
        estimatedValue: value,
        household: batch.household
      )
      modelContext.insert(record)
      batch.quantity = adjustment.newQuantity
      batch.status = adjustment.resultingStatus
      batch.touch(at: date)
    } else {
      let adjustment = try InventoryRules.adjustedQuantity(
        current: batch.quantity,
        by: delta,
        lowStockThreshold: batch.lowStockThreshold
      )
      batch.quantity = adjustment.newQuantity
      batch.originalQuantity += delta
      batch.status = adjustment.resultingStatus
      batch.touch(at: date)
    }
    try addAutomaticShoppingSuggestionIfNeeded(for: batch, modelContext: modelContext)
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }

  static func move(
    batches: [InventoryBatch],
    to location: StorageLocation,
    modelContext: ModelContext
  ) throws {
    for batch in batches {
      batch.storageLocation = location
    }
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }

  static func addToShoppingList(
    _ batch: InventoryBatch,
    modelContext: ModelContext,
    sortOrder: Int
  ) throws {
    let item = ShoppingListItem(
      name: batch.displayName,
      foodItem: batch.foodItem,
      requestedQuantity: max(batch.originalQuantity, 1),
      unit: batch.unit,
      category: batch.category,
      estimatedPrice: batch.totalPrice,
      sortOrder: sortOrder,
      household: batch.household
    )
    modelContext.insert(item)
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }

  private static func remove(
    _ batch: InventoryBatch,
    amount: Decimal,
    reason: WasteReason,
    terminalStatus: InventoryStatus,
    modelContext: ModelContext,
    date: Date
  ) throws {
    let value = estimatedValue(for: amount, from: batch)
    let adjustment = try InventoryRules.remove(
      amount: amount,
      from: batch.quantity,
      lowStockThreshold: batch.lowStockThreshold,
      terminalStatus: terminalStatus
    )
    let record = WasteRecord(
      inventoryBatch: batch,
      itemNameSnapshot: batch.displayName,
      category: batch.category,
      storageLocation: batch.storageLocation,
      quantity: amount,
      unit: batch.unit,
      date: date,
      reason: reason,
      estimatedValue: value,
      household: batch.household
    )
    modelContext.insert(record)
    batch.quantity = adjustment.newQuantity
    batch.status = adjustment.resultingStatus
    batch.touch(at: date)
    try addAutomaticShoppingSuggestionIfNeeded(for: batch, modelContext: modelContext)
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }

  private static func addAutomaticShoppingSuggestionIfNeeded(
    for batch: InventoryBatch,
    modelContext: ModelContext
  ) throws {
    guard let household = batch.household else { return }

    let items = try modelContext.fetch(FetchDescriptor<ShoppingListItem>())
    let activeItems = items.filter {
      !$0.isCompleted && $0.household?.id == household.id
    }
    let batchProductID = batch.foodItem?.id
    let batchName = batch.displayName.normalizedProductName
    let hasExistingItem = activeItems.contains { item in
      if let batchProductID, item.foodItem?.id == batchProductID { return true }
      return item.name.normalizedProductName == batchName
    }

    guard
      ShoppingSuggestionRules.shouldAutomaticallySuggest(
        quantity: batch.quantity,
        lowStockThreshold: batch.lowStockThreshold,
        isEnabled: household.automaticShoppingSuggestionsEnabled,
        hasExistingActiveItem: hasExistingItem
      )
    else { return }

    let nextSortOrder = (items.map(\.sortOrder).max() ?? -1) + 1
    let suggestion = ShoppingListItem(
      name: batch.displayName,
      foodItem: batch.foodItem,
      requestedQuantity: max(batch.originalQuantity, 1),
      unit: batch.unit,
      category: batch.category,
      estimatedPrice: batch.totalPrice,
      note: "Suggested after reaching the saved low-stock threshold.",
      sortOrder: nextSortOrder,
      household: household
    )
    modelContext.insert(suggestion)
  }

  private static func estimatedValue(for amount: Decimal, from batch: InventoryBatch) -> Decimal? {
    guard batch.quantity > .zero, let currentValue = batch.estimatedValue,
      let ratio = DecimalSupport.divided(amount, by: batch.quantity)
    else { return nil }
    return DecimalSupport.rounded(DecimalSupport.multiplied(currentValue, by: ratio))
  }
}
