#if canImport(SwiftData)
  import Foundation

  extension FoodItem {
    public var snapshot: FoodItemSnapshot {
      FoodItemSnapshot(
        id: id,
        name: name,
        brand: brand,
        barcode: barcode,
        category: category,
        defaultStorageLocation: defaultStorageLocation,
        defaultUnit: defaultUnit,
        defaultShelfLifeDays: defaultShelfLifeDays
      )
    }
  }

  extension InventoryBatch {
    public var snapshot: InventoryBatchSnapshot {
      InventoryBatchSnapshot(
        id: id,
        foodItemID: foodItem?.id,
        name: displayName,
        brand: displayBrand,
        category: category,
        quantity: quantity,
        unit: unit,
        storageLocation: storageLocation,
        purchaseDate: purchaseDate,
        expirationDate: expirationDate,
        expirationDateKind: expirationDateKind,
        openedDate: openedDate,
        unitPrice: unitPrice,
        totalPrice: totalPrice,
        status: status,
        lowStockThreshold: lowStockThreshold,
        createdAt: createdAt,
        lastModifiedAt: lastModifiedAt
      )
    }
  }

  extension PurchaseLineItem {
    public func snapshot(purchaseID: UUID) -> PurchaseLineSnapshot {
      PurchaseLineSnapshot(
        id: id,
        purchaseID: purchaseID,
        name: normalizedItemName,
        category: category,
        quantity: quantity,
        unit: unit,
        unitPrice: unitPrice,
        totalPrice: totalPrice
      )
    }
  }

  extension Purchase {
    public var snapshot: PurchaseSnapshot {
      PurchaseSnapshot(
        id: id,
        storeName: store?.name ?? storeName,
        purchaseDate: purchaseDate,
        subtotal: subtotal,
        tax: tax,
        discounts: discounts,
        total: total,
        currencyCode: currencyCode,
        lineItems: lineItems.map { $0.snapshot(purchaseID: id) }
      )
    }
  }

  extension WasteRecord {
    public var snapshot: WasteRecordSnapshot {
      WasteRecordSnapshot(
        id: id,
        inventoryBatchID: inventoryBatch?.id,
        itemName: itemNameSnapshot,
        category: category,
        quantity: quantity,
        unit: unit,
        date: date,
        reason: reason,
        estimatedValue: estimatedValue
      )
    }
  }
#endif
