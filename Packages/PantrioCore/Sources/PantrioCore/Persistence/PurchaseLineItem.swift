#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class PurchaseLineItem {
    public var id: UUID = UUID()
    public var rawReceiptDescription: String = ""
    public var normalizedItemName: String = ""
    public var quantity: Decimal = Decimal(1)
    public var unitRawValue: String = InventoryUnit.item.rawValue
    public var unitPrice: Decimal?
    public var totalPrice: Decimal = Decimal.zero
    public var categoryRawValue: String = FoodCategory.other.rawValue
    public var confidenceRawValue: String = ConfidenceLevel.high.rawValue
    public var confidenceScore: Double = 1
    public var wasReviewed: Bool = true
    public var shouldAddToInventory: Bool = true
    public var kindRawValue: String = ReceiptLineKind.product.rawValue
    public var createdAt: Date = Date()

    public var purchase: Purchase?
    public var foodItem: FoodItem?

    @Relationship(deleteRule: .nullify, inverse: \InventoryBatch.sourceLineItem)
    public var createdInventoryBatch: InventoryBatch?

    public init(
      id: UUID = UUID(),
      rawReceiptDescription: String,
      normalizedItemName: String,
      foodItem: FoodItem? = nil,
      quantity: Decimal = 1,
      unit: InventoryUnit = .item,
      unitPrice: Decimal? = nil,
      totalPrice: Decimal,
      category: FoodCategory = .other,
      confidence: ConfidenceLevel = .high,
      confidenceScore: Double = 1,
      wasReviewed: Bool = true,
      shouldAddToInventory: Bool = true,
      kind: ReceiptLineKind = .product,
      createdAt: Date = .now,
      purchase: Purchase? = nil
    ) {
      self.id = id
      self.rawReceiptDescription = rawReceiptDescription
      self.normalizedItemName = normalizedItemName.trimmingCharacters(in: .whitespacesAndNewlines)
      self.foodItem = foodItem
      self.quantity = max(.zero, quantity)
      self.unitRawValue = unit.rawValue
      self.unitPrice = unitPrice
      self.totalPrice = totalPrice
      self.categoryRawValue = category.rawValue
      self.confidenceRawValue = confidence.rawValue
      self.confidenceScore = min(max(confidenceScore, 0), 1)
      self.wasReviewed = wasReviewed
      self.shouldAddToInventory = shouldAddToInventory
      self.kindRawValue = kind.rawValue
      self.createdAt = createdAt
      self.purchase = purchase
    }

    public var unit: InventoryUnit {
      get { InventoryUnit(rawValue: unitRawValue) ?? .item }
      set { unitRawValue = newValue.rawValue }
    }

    public var category: FoodCategory {
      get { FoodCategory(rawValue: categoryRawValue) ?? .other }
      set { categoryRawValue = newValue.rawValue }
    }

    public var confidence: ConfidenceLevel {
      get { ConfidenceLevel(rawValue: confidenceRawValue) ?? .low }
      set { confidenceRawValue = newValue.rawValue }
    }

    public var kind: ReceiptLineKind {
      get { ReceiptLineKind(rawValue: kindRawValue) ?? .unknown }
      set { kindRawValue = newValue.rawValue }
    }
  }
#endif
