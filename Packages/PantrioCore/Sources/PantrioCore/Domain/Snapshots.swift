import Foundation

public struct FoodItemSnapshot: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var name: String
  public var brand: String?
  public var barcode: String?
  public var category: FoodCategory
  public var defaultStorageLocation: StorageLocation
  public var defaultUnit: InventoryUnit
  public var defaultShelfLifeDays: Int?

  public init(
    id: UUID,
    name: String,
    brand: String? = nil,
    barcode: String? = nil,
    category: FoodCategory,
    defaultStorageLocation: StorageLocation,
    defaultUnit: InventoryUnit,
    defaultShelfLifeDays: Int? = nil
  ) {
    self.id = id
    self.name = name
    self.brand = brand
    self.barcode = barcode
    self.category = category
    self.defaultStorageLocation = defaultStorageLocation
    self.defaultUnit = defaultUnit
    self.defaultShelfLifeDays = defaultShelfLifeDays
  }
}

public struct InventoryBatchSnapshot: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var foodItemID: UUID?
  public var name: String
  public var brand: String?
  public var category: FoodCategory
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var storageLocation: StorageLocation
  public var purchaseDate: Date
  public var expirationDate: Date?
  public var expirationDateKind: ExpirationDateKind
  public var openedDate: Date?
  public var unitPrice: Decimal?
  public var totalPrice: Decimal?
  public var status: InventoryStatus
  public var lowStockThreshold: Decimal?
  public var createdAt: Date
  public var lastModifiedAt: Date

  public init(
    id: UUID,
    foodItemID: UUID? = nil,
    name: String,
    brand: String? = nil,
    category: FoodCategory,
    quantity: Decimal,
    unit: InventoryUnit,
    storageLocation: StorageLocation,
    purchaseDate: Date,
    expirationDate: Date? = nil,
    expirationDateKind: ExpirationDateKind = .userEstimate,
    openedDate: Date? = nil,
    unitPrice: Decimal? = nil,
    totalPrice: Decimal? = nil,
    status: InventoryStatus = .available,
    lowStockThreshold: Decimal? = nil,
    createdAt: Date,
    lastModifiedAt: Date
  ) {
    self.id = id
    self.foodItemID = foodItemID
    self.name = name
    self.brand = brand
    self.category = category
    self.quantity = quantity
    self.unit = unit
    self.storageLocation = storageLocation
    self.purchaseDate = purchaseDate
    self.expirationDate = expirationDate
    self.expirationDateKind = expirationDateKind
    self.openedDate = openedDate
    self.unitPrice = unitPrice
    self.totalPrice = totalPrice
    self.status = status
    self.lowStockThreshold = lowStockThreshold
    self.createdAt = createdAt
    self.lastModifiedAt = lastModifiedAt
  }

  public var estimatedValue: Decimal? {
    if let totalPrice { return totalPrice }
    guard let unitPrice else { return nil }
    return DecimalSupport.multiplied(unitPrice, by: quantity)
  }
}

public struct PurchaseLineSnapshot: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var purchaseID: UUID
  public var name: String
  public var category: FoodCategory
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var unitPrice: Decimal?
  public var totalPrice: Decimal

  public init(
    id: UUID,
    purchaseID: UUID,
    name: String,
    category: FoodCategory,
    quantity: Decimal,
    unit: InventoryUnit,
    unitPrice: Decimal? = nil,
    totalPrice: Decimal
  ) {
    self.id = id
    self.purchaseID = purchaseID
    self.name = name
    self.category = category
    self.quantity = quantity
    self.unit = unit
    self.unitPrice = unitPrice
    self.totalPrice = totalPrice
  }
}

public struct PurchaseSnapshot: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var storeName: String
  public var purchaseDate: Date
  public var subtotal: Decimal
  public var tax: Decimal
  public var discounts: Decimal
  public var total: Decimal
  public var currencyCode: String
  public var lineItems: [PurchaseLineSnapshot]

  public init(
    id: UUID,
    storeName: String,
    purchaseDate: Date,
    subtotal: Decimal,
    tax: Decimal,
    discounts: Decimal,
    total: Decimal,
    currencyCode: String,
    lineItems: [PurchaseLineSnapshot]
  ) {
    self.id = id
    self.storeName = storeName
    self.purchaseDate = purchaseDate
    self.subtotal = subtotal
    self.tax = tax
    self.discounts = discounts
    self.total = total
    self.currencyCode = currencyCode
    self.lineItems = lineItems
  }
}

public struct WasteRecordSnapshot: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var inventoryBatchID: UUID?
  public var itemName: String
  public var category: FoodCategory
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var date: Date
  public var reason: WasteReason
  public var estimatedValue: Decimal?

  public init(
    id: UUID,
    inventoryBatchID: UUID? = nil,
    itemName: String,
    category: FoodCategory,
    quantity: Decimal,
    unit: InventoryUnit,
    date: Date,
    reason: WasteReason,
    estimatedValue: Decimal? = nil
  ) {
    self.id = id
    self.inventoryBatchID = inventoryBatchID
    self.itemName = itemName
    self.category = category
    self.quantity = quantity
    self.unit = unit
    self.date = date
    self.reason = reason
    self.estimatedValue = estimatedValue
  }
}
