#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @ModelActor
  public actor PantrioDataStore {
    public func foodItems(matching searchText: String? = nil, limit: Int = 50) throws
      -> [FoodItemSnapshot]
    {
      let descriptor = FetchDescriptor<FoodItem>(sortBy: [
        SortDescriptor(\FoodItem.lastModifiedAt, order: .reverse)
      ])
      let items = try modelContext.fetch(descriptor)
      let query = searchText?.normalizedProductName ?? ""
      return
        items
        .filter {
          query.isEmpty || $0.normalizedName.contains(query)
            || ($0.normalizedBrand?.contains(query) == true)
        }
        .prefix(max(0, limit))
        .map(\.snapshot)
    }

    public func foodItems(for identifiers: [UUID]) throws -> [FoodItemSnapshot] {
      let ids = Set(identifiers)
      return try modelContext.fetch(FetchDescriptor<FoodItem>())
        .filter { ids.contains($0.id) }
        .map(\.snapshot)
    }

    public func activeBatches(matching searchText: String? = nil, limit: Int = 80) throws
      -> [InventoryBatchSnapshot]
    {
      let descriptor = FetchDescriptor<InventoryBatch>(sortBy: [
        SortDescriptor(\InventoryBatch.lastModifiedAt, order: .reverse)
      ])
      let query = searchText?.normalizedProductName ?? ""
      return try modelContext.fetch(descriptor)
        .filter { batch in
          batch.isActive
            && (query.isEmpty
              || batch.displayName.normalizedProductName.contains(query)
              || (batch.displayBrand?.normalizedProductName.contains(query) == true))
        }
        .prefix(max(0, limit))
        .map(\.snapshot)
    }

    public func activeBatches(for identifiers: [UUID]) throws -> [InventoryBatchSnapshot] {
      let ids = Set(identifiers)
      return try modelContext.fetch(FetchDescriptor<InventoryBatch>())
        .filter { ids.contains($0.id) && $0.isActive }
        .map(\.snapshot)
    }

    public func contents(of location: StorageLocation) throws -> [InventoryBatchSnapshot] {
      try modelContext.fetch(FetchDescriptor<InventoryBatch>())
        .filter { $0.isActive && $0.storageLocation == location }
        .sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        .map(\.snapshot)
    }

    public func batchesExpiring(
      withinDays days: Int, now: Date = .now, calendar: Calendar = .current
    ) throws -> [InventoryBatchSnapshot] {
      try modelContext.fetch(FetchDescriptor<InventoryBatch>())
        .filter {
          $0.isActive
            && ExpirationRules.isExpiring(
              $0.expirationDate,
              withinDays: max(0, days),
              now: now,
              calendar: calendar
            )
        }
        .sorted { ($0.expirationDate ?? .distantFuture) < ($1.expirationDate ?? .distantFuture) }
        .map(\.snapshot)
    }

    @discardableResult
    public func addInventory(
      name: String,
      quantity: Decimal = 1,
      unit: InventoryUnit = .item,
      location: StorageLocation,
      totalPrice: Decimal? = nil,
      purchaseDate: Date = .now
    ) throws -> InventoryBatchSnapshot {
      let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !cleanName.isEmpty else { throw PantrioDataStoreError.missingName }
      let household = try ensureHousehold()
      let knownItems = try modelContext.fetch(FetchDescriptor<FoodItem>())
      let normalized = cleanName.normalizedProductName
      let foodItem =
        knownItems.first { $0.normalizedName == normalized }
        ?? {
          let item = FoodItem(
            name: cleanName,
            category: .other,
            defaultStorageLocation: location,
            defaultUnit: unit,
            household: household
          )
          modelContext.insert(item)
          return item
        }()

      var purchase: Purchase?
      if let totalPrice {
        let value = DecimalSupport.rounded(totalPrice.magnitudeValue, scale: 2)
        let created = Purchase(
          storeName: "Quick Entry",
          purchaseDate: purchaseDate,
          subtotal: value,
          total: value,
          currencyCode: household.defaultCurrencyCode,
          importMethod: .manual,
          household: household
        )
        modelContext.insert(created)
        let line = PurchaseLineItem(
          rawReceiptDescription: cleanName,
          normalizedItemName: cleanName,
          foodItem: foodItem,
          quantity: quantity,
          unit: unit,
          unitPrice: PurchaseRules.unitPrice(total: value, quantity: quantity),
          totalPrice: value,
          category: foodItem.category,
          purchase: created
        )
        modelContext.insert(line)
        purchase = created
      }

      let batch = InventoryBatch(
        foodItem: foodItem,
        itemNameSnapshot: foodItem.name,
        brandSnapshot: foodItem.brand,
        category: foodItem.category,
        quantity: quantity,
        unit: unit,
        storageLocation: location,
        purchaseDate: purchaseDate,
        unitPrice: totalPrice.flatMap { PurchaseRules.unitPrice(total: $0, quantity: quantity) },
        totalPrice: totalPrice,
        household: household,
        purchase: purchase
      )
      modelContext.insert(batch)
      try modelContext.save()
      return batch.snapshot
    }

    @discardableResult
    public func addShoppingItem(
      name: String,
      quantity: Decimal = 1,
      unit: InventoryUnit = .item
    ) throws -> UUID {
      let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !cleanName.isEmpty else { throw PantrioDataStoreError.missingName }
      let household = try ensureHousehold()
      let items = try modelContext.fetch(FetchDescriptor<ShoppingListItem>())
      let nextOrder = (items.map(\.sortOrder).max() ?? -1) + 1
      let known = try modelContext.fetch(FetchDescriptor<FoodItem>())
        .first { $0.normalizedName == cleanName.normalizedProductName }
      let item = ShoppingListItem(
        name: cleanName,
        foodItem: known,
        requestedQuantity: quantity,
        unit: unit,
        category: known?.category ?? .other,
        sortOrder: nextOrder,
        household: household
      )
      modelContext.insert(item)
      try modelContext.save()
      return item.id
    }

    public func widgetSnapshot(
      now: Date = .now,
      calendar: Calendar = .current,
      expiringWithinDays: Int = 7,
      itemLimit: Int = 4
    ) throws -> PantrioWidgetSnapshot {
      let households = try modelContext.fetch(FetchDescriptor<Household>())
      let currencyCode = households.first?.defaultCurrencyCode ?? "USD"
      let batches = try modelContext.fetch(FetchDescriptor<InventoryBatch>())
        .filter(\.isActive)

      let expiring =
        batches
        .filter {
          ExpirationRules.isExpiring(
            $0.expirationDate,
            withinDays: max(0, expiringWithinDays),
            now: now,
            calendar: calendar
          )
        }
        .sorted { ($0.expirationDate ?? .distantFuture) < ($1.expirationDate ?? .distantFuture) }
        .prefix(max(0, itemLimit))
        .map {
          WidgetInventoryItem(
            id: $0.id,
            name: $0.displayName,
            detail: $0.storageLocation.displayName,
            savedDate: $0.expirationDate
          )
        }

      let lowStock =
        batches
        .filter {
          InventoryRules.isLowStock(quantity: $0.quantity, threshold: $0.lowStockThreshold)
        }
        .sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        .prefix(max(0, itemLimit))
        .map {
          WidgetInventoryItem(
            id: $0.id,
            name: $0.displayName,
            detail:
              "\($0.quantity.formatted(.number.precision(.fractionLength(0...2)))) \($0.unit.displayName)"
          )
        }

      let shoppingCount = try modelContext.fetch(FetchDescriptor<ShoppingListItem>())
        .filter { !$0.isCompleted }
        .count

      let monthInterval = calendar.dateInterval(of: .month, for: now)
      let monthlySpending = try modelContext.fetch(FetchDescriptor<Purchase>())
        .filter { purchase in
          guard let monthInterval else { return false }
          return monthInterval.contains(purchase.purchaseDate)
        }
        .reduce(.zero) { $0 + $1.total }

      return PantrioWidgetSnapshot(
        generatedAt: now,
        expiringItems: Array(expiring),
        lowStockItems: Array(lowStock),
        activeShoppingCount: shoppingCount,
        monthlySpending: monthlySpending,
        currencyCode: currencyCode
      )
    }

    public func finishBatch(id: UUID, reason: WasteReason, at date: Date = .now) throws {
      guard
        let batch = try modelContext.fetch(FetchDescriptor<InventoryBatch>()).first(where: {
          $0.id == id
        })
      else {
        throw PantrioDataStoreError.batchNotFound
      }
      guard batch.isActive else { throw PantrioDataStoreError.batchNotActive }
      let removedQuantity = batch.quantity
      let value = batch.estimatedValue
      batch.quantity = .zero
      batch.status = reason == .consumed ? .consumed : .discarded
      batch.touch(at: date)
      let event = WasteRecord(
        inventoryBatch: batch,
        itemNameSnapshot: batch.displayName,
        category: batch.category,
        storageLocation: batch.storageLocation,
        quantity: removedQuantity,
        unit: batch.unit,
        date: date,
        reason: reason,
        estimatedValue: value,
        household: batch.household
      )
      modelContext.insert(event)
      try modelContext.save()
    }

    private func ensureHousehold() throws -> Household {
      if let existing = try modelContext.fetch(FetchDescriptor<Household>()).first {
        return existing
      }
      let household = Household()
      modelContext.insert(household)
      try modelContext.save()
      return household
    }
  }

  public enum PantrioDataStoreError: LocalizedError, Sendable {
    case missingName
    case batchNotFound
    case batchNotActive

    public var errorDescription: String? {
      switch self {
      case .missingName: "Enter an item name."
      case .batchNotFound: "That inventory item could not be found."
      case .batchNotActive: "That inventory batch is no longer active."
      }
    }
  }
#endif
