#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class ShoppingListItem {
    public var id: UUID = UUID()
    public var name: String = ""
    public var requestedQuantity: Decimal = Decimal(1)
    public var unitRawValue: String = InventoryUnit.item.rawValue
    public var categoryRawValue: String = FoodCategory.other.rawValue
    public var isCompleted: Bool = false
    public var targetStoreName: String?
    public var estimatedPrice: Decimal?
    public var note: String?
    public var createdAt: Date = Date()
    public var completedAt: Date?
    public var sortOrder: Int = 0

    public var household: Household?
    public var foodItem: FoodItem?
    public var targetStore: Store?

    public init(
      id: UUID = UUID(),
      name: String,
      foodItem: FoodItem? = nil,
      requestedQuantity: Decimal = 1,
      unit: InventoryUnit = .item,
      category: FoodCategory = .other,
      isCompleted: Bool = false,
      targetStoreName: String? = nil,
      estimatedPrice: Decimal? = nil,
      note: String? = nil,
      createdAt: Date = .now,
      completedAt: Date? = nil,
      sortOrder: Int = 0,
      household: Household? = nil,
      targetStore: Store? = nil
    ) {
      self.id = id
      self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
      self.foodItem = foodItem
      self.requestedQuantity = max(.zero, requestedQuantity)
      self.unitRawValue = unit.rawValue
      self.categoryRawValue = category.rawValue
      self.isCompleted = isCompleted
      self.targetStoreName = targetStoreName?.nilIfBlank
      self.estimatedPrice = estimatedPrice
      self.note = note?.nilIfBlank
      self.createdAt = createdAt
      self.completedAt = completedAt
      self.sortOrder = sortOrder
      self.household = household
      self.targetStore = targetStore
    }

    public var unit: InventoryUnit {
      get { InventoryUnit(rawValue: unitRawValue) ?? .item }
      set { unitRawValue = newValue.rawValue }
    }

    public var category: FoodCategory {
      get { FoodCategory(rawValue: categoryRawValue) ?? .other }
      set { categoryRawValue = newValue.rawValue }
    }

    public func setCompleted(_ completed: Bool, at date: Date = .now) {
      isCompleted = completed
      completedAt = completed ? date : nil
    }
  }
#endif
