import Foundation
import PantrioCore
import SwiftData

@MainActor
enum PantrioBackupService {
  static func makeBackup(
    household: Household,
    foodItems: [FoodItem],
    inventoryBatches: [InventoryBatch],
    shoppingItems: [ShoppingListItem],
    stores: [Store],
    purchases: [Purchase],
    wasteRecords: [WasteRecord]
  ) -> PantrioBackup {
    PantrioBackup(
      household: BackupHousehold(
        id: household.id,
        name: household.name,
        createdAt: household.createdAt,
        defaultCurrencyCode: household.defaultCurrencyCode,
        defaultExpirationReminderDays: household.defaultExpirationReminderDays,
        defaultStorageLocation: household.defaultStorageLocation,
        automaticShoppingSuggestionsEnabled: household.automaticShoppingSuggestionsEnabled,
        receiptRetentionPreference: household.receiptRetentionPreference,
        memberDisplayNames: household.memberDisplayNames
      ),
      foodItems: foodItems.map {
        BackupFoodItem(
          snapshot: $0.snapshot,
          notes: $0.notes,
          createdAt: $0.createdAt,
          lastModifiedAt: $0.lastModifiedAt
        )
      },
      inventoryBatches: inventoryBatches.map {
        BackupInventoryBatch(
          snapshot: $0.snapshot,
          originalQuantity: $0.originalQuantity,
          purchaseID: $0.purchase?.id,
          sourceLineItemID: $0.sourceLineItem?.id,
          notes: $0.notes
        )
      },
      shoppingItems: shoppingItems.map {
        BackupShoppingItem(
          id: $0.id,
          name: $0.name,
          foodItemID: $0.foodItem?.id,
          requestedQuantity: $0.requestedQuantity,
          unit: $0.unit,
          category: $0.category,
          isCompleted: $0.isCompleted,
          targetStoreName: $0.targetStore?.name ?? $0.targetStoreName,
          estimatedPrice: $0.estimatedPrice,
          note: $0.note,
          createdAt: $0.createdAt,
          completedAt: $0.completedAt,
          sortOrder: $0.sortOrder
        )
      },
      stores: stores.map {
        BackupStore(
          id: $0.id,
          name: $0.name,
          address: $0.address,
          notes: $0.notes,
          createdAt: $0.createdAt,
          lastModifiedAt: $0.lastModifiedAt
        )
      },
      purchases: purchases.map { purchase in
        BackupPurchase(
          id: purchase.id,
          storeID: purchase.store?.id,
          storeName: purchase.store?.name ?? purchase.storeName,
          purchaseDate: purchase.purchaseDate,
          subtotal: purchase.subtotal,
          tax: purchase.tax,
          discounts: purchase.discounts,
          total: purchase.total,
          currencyCode: purchase.currencyCode,
          recognizedReceiptText: purchase.recognizedReceiptText,
          importMethod: purchase.importMethod,
          createdAt: purchase.createdAt,
          lastModifiedAt: purchase.lastModifiedAt,
          lines: purchase.lineItems.map {
            BackupPurchaseLine(
              id: $0.id,
              rawReceiptDescription: $0.rawReceiptDescription,
              normalizedItemName: $0.normalizedItemName,
              foodItemID: $0.foodItem?.id,
              quantity: $0.quantity,
              unit: $0.unit,
              unitPrice: $0.unitPrice,
              totalPrice: $0.totalPrice,
              category: $0.category,
              confidence: $0.confidence,
              confidenceScore: $0.confidenceScore,
              wasReviewed: $0.wasReviewed,
              shouldAddToInventory: $0.shouldAddToInventory,
              kind: $0.kind,
              createdAt: $0.createdAt
            )
          }
        )
      },
      wasteRecords: wasteRecords.map {
        BackupWasteRecord(
          id: $0.id,
          inventoryBatchID: $0.inventoryBatch?.id,
          itemName: $0.itemNameSnapshot,
          category: $0.category,
          storageLocation: $0.storageLocation,
          quantity: $0.quantity,
          unit: $0.unit,
          date: $0.date,
          reason: $0.reason,
          estimatedValue: $0.estimatedValue,
          note: $0.note,
          createdAt: $0.createdAt
        )
      }
    )
  }
}

struct BackupImportSummary: Sendable {
  var products = 0
  var batches = 0
  var shoppingItems = 0
  var purchases = 0
  var wasteRecords = 0

  var description: String {
    "Imported \(products) products, \(batches) inventory batches, \(shoppingItems) shopping items, \(purchases) purchases, and \(wasteRecords) history records."
  }
}

@MainActor
enum PantrioBackupImporter {
  static func merge(
    _ backup: PantrioBackup,
    into household: Household,
    existingFoodItems: [FoodItem],
    existingBatches: [InventoryBatch],
    existingShoppingItems: [ShoppingListItem],
    existingStores: [Store],
    existingPurchases: [Purchase],
    existingLineItems: [PurchaseLineItem],
    existingWasteRecords: [WasteRecord],
    modelContext: ModelContext
  ) throws -> BackupImportSummary {
    guard backup.schemaVersion <= PantrioBackup.currentSchemaVersion else {
      throw BackupImportError.unsupportedVersion(backup.schemaVersion)
    }

    household.name = backup.household.name
    household.defaultCurrencyCode = backup.household.defaultCurrencyCode
    household.defaultExpirationReminderDays = backup.household.defaultExpirationReminderDays
    household.defaultStorageLocation = backup.household.defaultStorageLocation
    household.automaticShoppingSuggestionsEnabled =
      backup.household.automaticShoppingSuggestionsEnabled
    household.receiptRetentionPreference = backup.household.receiptRetentionPreference
    household.memberDisplayNames = backup.household.memberDisplayNames

    var summary = BackupImportSummary()
    var foodMap = Dictionary(uniqueKeysWithValues: existingFoodItems.map { ($0.id, $0) })
    for record in backup.foodItems where foodMap[record.snapshot.id] == nil {
      let snapshot = record.snapshot
      let item = FoodItem(
        id: snapshot.id,
        name: snapshot.name,
        brand: snapshot.brand,
        barcode: snapshot.barcode,
        category: snapshot.category,
        defaultStorageLocation: snapshot.defaultStorageLocation,
        defaultUnit: snapshot.defaultUnit,
        defaultShelfLifeDays: snapshot.defaultShelfLifeDays,
        notes: record.notes,
        createdAt: record.createdAt,
        lastModifiedAt: record.lastModifiedAt,
        household: household
      )
      modelContext.insert(item)
      foodMap[item.id] = item
      summary.products += 1
    }

    var storeMap = Dictionary(uniqueKeysWithValues: existingStores.map { ($0.id, $0) })
    for record in backup.stores where storeMap[record.id] == nil {
      let store = Store(
        id: record.id,
        name: record.name,
        address: record.address,
        notes: record.notes,
        createdAt: record.createdAt,
        lastModifiedAt: record.lastModifiedAt,
        household: household
      )
      modelContext.insert(store)
      storeMap[store.id] = store
    }

    var purchaseMap = Dictionary(uniqueKeysWithValues: existingPurchases.map { ($0.id, $0) })
    var lineMap = Dictionary(uniqueKeysWithValues: existingLineItems.map { ($0.id, $0) })
    for record in backup.purchases where purchaseMap[record.id] == nil {
      let purchase = Purchase(
        id: record.id,
        storeName: record.storeName,
        purchaseDate: record.purchaseDate,
        subtotal: record.subtotal,
        tax: record.tax,
        discounts: record.discounts,
        total: record.total,
        currencyCode: record.currencyCode,
        recognizedReceiptText: record.recognizedReceiptText,
        retainsOriginalReceipt: false,
        importMethod: record.importMethod,
        createdAt: record.createdAt,
        lastModifiedAt: record.lastModifiedAt,
        household: household,
        store: record.storeID.flatMap { storeMap[$0] }
      )
      modelContext.insert(purchase)
      purchaseMap[purchase.id] = purchase
      summary.purchases += 1

      for lineRecord in record.lines {
        guard lineMap[lineRecord.id] == nil else { continue }
        let line = PurchaseLineItem(
          id: lineRecord.id,
          rawReceiptDescription: lineRecord.rawReceiptDescription,
          normalizedItemName: lineRecord.normalizedItemName,
          foodItem: lineRecord.foodItemID.flatMap { foodMap[$0] },
          quantity: lineRecord.quantity,
          unit: lineRecord.unit,
          unitPrice: lineRecord.unitPrice,
          totalPrice: lineRecord.totalPrice,
          category: lineRecord.category,
          confidence: lineRecord.confidence,
          confidenceScore: lineRecord.confidenceScore,
          wasReviewed: lineRecord.wasReviewed,
          shouldAddToInventory: lineRecord.shouldAddToInventory,
          kind: lineRecord.kind,
          createdAt: lineRecord.createdAt,
          purchase: purchase
        )
        modelContext.insert(line)
        lineMap[line.id] = line
      }
    }

    var batchMap = Dictionary(uniqueKeysWithValues: existingBatches.map { ($0.id, $0) })
    for record in backup.inventoryBatches where batchMap[record.snapshot.id] == nil {
      let snapshot = record.snapshot
      let batch = InventoryBatch(
        id: snapshot.id,
        foodItem: snapshot.foodItemID.flatMap { foodMap[$0] },
        itemNameSnapshot: snapshot.name,
        brandSnapshot: snapshot.brand,
        category: snapshot.category,
        quantity: snapshot.quantity,
        unit: snapshot.unit,
        storageLocation: snapshot.storageLocation,
        purchaseDate: snapshot.purchaseDate,
        expirationDate: snapshot.expirationDate,
        expirationDateKind: snapshot.expirationDateKind,
        openedDate: snapshot.openedDate,
        unitPrice: snapshot.unitPrice,
        totalPrice: snapshot.totalPrice,
        status: snapshot.status,
        lowStockThreshold: snapshot.lowStockThreshold,
        notes: record.notes,
        createdAt: snapshot.createdAt,
        lastModifiedAt: snapshot.lastModifiedAt,
        household: household,
        purchase: record.purchaseID.flatMap { purchaseMap[$0] },
        sourceLineItem: record.sourceLineItemID.flatMap { lineMap[$0] }
      )
      batch.originalQuantity = max(record.originalQuantity, snapshot.quantity)
      if let line = batch.sourceLineItem { line.createdInventoryBatch = batch }
      modelContext.insert(batch)
      batchMap[batch.id] = batch
      summary.batches += 1
    }

    let shoppingIDs = Set(existingShoppingItems.map(\.id))
    for record in backup.shoppingItems where !shoppingIDs.contains(record.id) {
      let targetStore = storeMap.values.first {
        $0.name.compare(
          record.targetStoreName ?? "", options: [.caseInsensitive, .diacriticInsensitive])
          == .orderedSame
      }
      let item = ShoppingListItem(
        id: record.id,
        name: record.name,
        foodItem: record.foodItemID.flatMap { foodMap[$0] },
        requestedQuantity: record.requestedQuantity,
        unit: record.unit,
        category: record.category,
        isCompleted: record.isCompleted,
        targetStoreName: record.targetStoreName,
        estimatedPrice: record.estimatedPrice,
        note: record.note,
        createdAt: record.createdAt,
        completedAt: record.completedAt,
        sortOrder: record.sortOrder,
        household: household,
        targetStore: targetStore
      )
      modelContext.insert(item)
      summary.shoppingItems += 1
    }

    let wasteIDs = Set(existingWasteRecords.map(\.id))
    for record in backup.wasteRecords where !wasteIDs.contains(record.id) {
      let waste = WasteRecord(
        id: record.id,
        inventoryBatch: record.inventoryBatchID.flatMap { batchMap[$0] },
        itemNameSnapshot: record.itemName,
        category: record.category,
        storageLocation: record.storageLocation,
        quantity: record.quantity,
        unit: record.unit,
        date: record.date,
        reason: record.reason,
        estimatedValue: record.estimatedValue,
        note: record.note,
        createdAt: record.createdAt,
        household: household
      )
      modelContext.insert(waste)
      summary.wasteRecords += 1
    }

    try modelContext.save()
    WidgetRefreshService.reloadAll()
    return summary
  }
}

enum BackupImportError: LocalizedError {
  case unsupportedVersion(Int)

  var errorDescription: String? {
    switch self {
    case .unsupportedVersion(let version):
      "This backup uses schema version \(version), which is newer than this copy of Pantrio supports."
    }
  }
}
