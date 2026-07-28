#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class InventoryBatch {
    public var id: UUID = UUID()
    public var itemNameSnapshot: String = ""
    public var brandSnapshot: String?
    public var categoryRawValue: String = FoodCategory.other.rawValue
    public var quantity: Decimal = Decimal(1)
    public var originalQuantity: Decimal = Decimal(1)
    public var unitRawValue: String = InventoryUnit.item.rawValue
    public var storageLocationRawValue: String = StorageLocation.pantry.rawValue
    public var purchaseDate: Date = Date()
    public var expirationDate: Date?
    public var expirationDateKindRawValue: String = ExpirationDateKind.userEstimate.rawValue
    public var openedDate: Date?
    public var unitPrice: Decimal?
    public var totalPrice: Decimal?
    public var statusRawValue: String = InventoryStatus.available.rawValue
    public var lowStockThreshold: Decimal?
    public var notes: String?
    public var createdAt: Date = Date()
    public var lastModifiedAt: Date = Date()

    public var household: Household?
    public var foodItem: FoodItem?
    public var purchase: Purchase?
    public var sourceLineItem: PurchaseLineItem?

    @Relationship(deleteRule: .nullify, inverse: \WasteRecord.inventoryBatch)
    public var events: [WasteRecord] = []

    public init(
      id: UUID = UUID(),
      foodItem: FoodItem? = nil,
      itemNameSnapshot: String,
      brandSnapshot: String? = nil,
      category: FoodCategory = .other,
      quantity: Decimal = 1,
      unit: InventoryUnit = .item,
      storageLocation: StorageLocation = .pantry,
      purchaseDate: Date = .now,
      expirationDate: Date? = nil,
      expirationDateKind: ExpirationDateKind = .userEstimate,
      openedDate: Date? = nil,
      unitPrice: Decimal? = nil,
      totalPrice: Decimal? = nil,
      status: InventoryStatus = .available,
      lowStockThreshold: Decimal? = nil,
      notes: String? = nil,
      createdAt: Date = .now,
      lastModifiedAt: Date = .now,
      household: Household? = nil,
      purchase: Purchase? = nil,
      sourceLineItem: PurchaseLineItem? = nil
    ) {
      self.id = id
      self.foodItem = foodItem
      self.itemNameSnapshot = itemNameSnapshot
      self.brandSnapshot = brandSnapshot?.nilIfBlank
      self.categoryRawValue = category.rawValue
      self.quantity = max(.zero, quantity)
      self.originalQuantity = max(.zero, quantity)
      self.unitRawValue = unit.rawValue
      self.storageLocationRawValue = storageLocation.rawValue
      self.purchaseDate = purchaseDate
      self.expirationDate = expirationDate
      self.expirationDateKindRawValue = expirationDateKind.rawValue
      self.openedDate = openedDate
      self.unitPrice = unitPrice
      self.totalPrice = totalPrice
      self.statusRawValue = status.rawValue
      self.lowStockThreshold = lowStockThreshold
      self.notes = notes?.nilIfBlank
      self.createdAt = createdAt
      self.lastModifiedAt = lastModifiedAt
      self.household = household
      self.purchase = purchase
      self.sourceLineItem = sourceLineItem
    }

    public var displayName: String { foodItem?.name ?? itemNameSnapshot }
    public var displayBrand: String? { foodItem?.brand ?? brandSnapshot }

    public var category: FoodCategory {
      get { FoodCategory(rawValue: categoryRawValue) ?? .other }
      set {
        categoryRawValue = newValue.rawValue
        touch()
      }
    }

    public var unit: InventoryUnit {
      get { InventoryUnit(rawValue: unitRawValue) ?? .item }
      set {
        unitRawValue = newValue.rawValue
        touch()
      }
    }

    public var storageLocation: StorageLocation {
      get { StorageLocation(rawValue: storageLocationRawValue) ?? .pantry }
      set {
        storageLocationRawValue = newValue.rawValue
        touch()
      }
    }

    public var expirationDateKind: ExpirationDateKind {
      get { ExpirationDateKind(rawValue: expirationDateKindRawValue) ?? .userEstimate }
      set {
        expirationDateKindRawValue = newValue.rawValue
        touch()
      }
    }

    public var status: InventoryStatus {
      get { InventoryStatus(rawValue: statusRawValue) ?? .available }
      set {
        statusRawValue = newValue.rawValue
        touch()
      }
    }

    public var isActive: Bool { status == .available || status == .low }

    public var estimatedValue: Decimal? {
      if let totalPrice {
        return InventoryRules.estimatedRemainingValue(
          originalQuantity: originalQuantity,
          remainingQuantity: quantity,
          totalPrice: totalPrice
        )
      }
      guard let unitPrice else { return nil }
      return DecimalSupport.rounded(DecimalSupport.multiplied(unitPrice, by: quantity))
    }

    @discardableResult
    public func adjust(by delta: Decimal, at date: Date = .now) throws -> InventoryAdjustment {
      guard isActive else { throw InventoryMutationError.inactiveBatch }
      let adjustment = try InventoryRules.adjustedQuantity(
        current: quantity,
        by: delta,
        lowStockThreshold: lowStockThreshold
      )
      quantity = adjustment.newQuantity
      status = adjustment.resultingStatus
      touch(at: date)
      return adjustment
    }

    @discardableResult
    public func replaceQuantity(
      with observedQuantity: Decimal,
      at date: Date = .now
    ) throws -> InventoryAdjustment {
      guard isActive else { throw InventoryMutationError.inactiveBatch }
      let adjustment = try InventoryRules.observedQuantity(
        current: quantity,
        observed: observedQuantity,
        lowStockThreshold: lowStockThreshold
      )
      quantity = adjustment.newQuantity
      originalQuantity = max(originalQuantity, adjustment.newQuantity)
      status = adjustment.resultingStatus
      touch(at: date)
      return adjustment
    }

    public func touch(at date: Date = .now) {
      lastModifiedAt = date
    }
  }
#endif
