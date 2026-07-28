import Foundation

public struct WidgetInventoryItem: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var name: String
  public var detail: String
  public var savedDate: Date?

  public init(id: UUID, name: String, detail: String, savedDate: Date? = nil) {
    self.id = id
    self.name = name
    self.detail = detail
    self.savedDate = savedDate
  }
}

public struct PantrioWidgetSnapshot: Hashable, Codable, Sendable {
  public var generatedAt: Date
  public var expiringItems: [WidgetInventoryItem]
  public var lowStockItems: [WidgetInventoryItem]
  public var activeShoppingCount: Int
  public var monthlySpending: Decimal
  public var currencyCode: String

  public init(
    generatedAt: Date,
    expiringItems: [WidgetInventoryItem],
    lowStockItems: [WidgetInventoryItem],
    activeShoppingCount: Int,
    monthlySpending: Decimal,
    currencyCode: String
  ) {
    self.generatedAt = generatedAt
    self.expiringItems = expiringItems
    self.lowStockItems = lowStockItems
    self.activeShoppingCount = max(0, activeShoppingCount)
    self.monthlySpending = DecimalSupport.rounded(monthlySpending, scale: 2)
    self.currencyCode = currencyCode
  }

  public static let placeholder = PantrioWidgetSnapshot(
    generatedAt: .now,
    expiringItems: [
      WidgetInventoryItem(id: UUID(), name: "Milk", detail: "Refrigerator", savedDate: .now),
      WidgetInventoryItem(id: UUID(), name: "Spinach", detail: "Refrigerator", savedDate: .now),
    ],
    lowStockItems: [
      WidgetInventoryItem(id: UUID(), name: "Rice", detail: "1 bag")
    ],
    activeShoppingCount: 4,
    monthlySpending: Decimal(string: "286.42") ?? .zero,
    currencyCode: "USD"
  )
}
