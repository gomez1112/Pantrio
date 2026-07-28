#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class WasteRecord {
    public var id: UUID = UUID()
    public var itemNameSnapshot: String = ""
    public var categoryRawValue: String = FoodCategory.other.rawValue
    public var storageLocationRawValue: String = StorageLocation.other.rawValue
    public var quantity: Decimal = Decimal.zero
    public var unitRawValue: String = InventoryUnit.item.rawValue
    public var date: Date = Date()
    public var reasonRawValue: String = WasteReason.adjusted.rawValue
    public var estimatedValue: Decimal?
    public var note: String?
    public var createdAt: Date = Date()

    public var household: Household?
    public var inventoryBatch: InventoryBatch?

    public init(
      id: UUID = UUID(),
      inventoryBatch: InventoryBatch? = nil,
      itemNameSnapshot: String,
      category: FoodCategory,
      storageLocation: StorageLocation,
      quantity: Decimal,
      unit: InventoryUnit,
      date: Date = .now,
      reason: WasteReason,
      estimatedValue: Decimal? = nil,
      note: String? = nil,
      createdAt: Date = .now,
      household: Household? = nil
    ) {
      self.id = id
      self.inventoryBatch = inventoryBatch
      self.itemNameSnapshot = itemNameSnapshot
      self.categoryRawValue = category.rawValue
      self.storageLocationRawValue = storageLocation.rawValue
      self.quantity = quantity.magnitudeValue
      self.unitRawValue = unit.rawValue
      self.date = date
      self.reasonRawValue = reason.rawValue
      self.estimatedValue = estimatedValue
      self.note = note?.nilIfBlank
      self.createdAt = createdAt
      self.household = household
    }

    public var category: FoodCategory {
      get { FoodCategory(rawValue: categoryRawValue) ?? .other }
      set { categoryRawValue = newValue.rawValue }
    }

    public var storageLocation: StorageLocation {
      get { StorageLocation(rawValue: storageLocationRawValue) ?? .other }
      set { storageLocationRawValue = newValue.rawValue }
    }

    public var unit: InventoryUnit {
      get { InventoryUnit(rawValue: unitRawValue) ?? .item }
      set { unitRawValue = newValue.rawValue }
    }

    public var reason: WasteReason {
      get { WasteReason(rawValue: reasonRawValue) ?? .adjusted }
      set { reasonRawValue = newValue.rawValue }
    }
  }
#endif
