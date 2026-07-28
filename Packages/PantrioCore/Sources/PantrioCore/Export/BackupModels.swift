import Foundation

public struct BackupHousehold: Codable, Hashable, Sendable {
  public var id: UUID
  public var name: String
  public var createdAt: Date
  public var defaultCurrencyCode: String
  public var defaultExpirationReminderDays: Int
  public var defaultStorageLocation: StorageLocation
  public var automaticShoppingSuggestionsEnabled: Bool
  public var receiptRetentionPreference: ReceiptRetentionPreference
  public var memberDisplayNames: [String]

  public init(
    id: UUID,
    name: String,
    createdAt: Date,
    defaultCurrencyCode: String,
    defaultExpirationReminderDays: Int,
    defaultStorageLocation: StorageLocation,
    automaticShoppingSuggestionsEnabled: Bool,
    receiptRetentionPreference: ReceiptRetentionPreference,
    memberDisplayNames: [String]
  ) {
    self.id = id
    self.name = name
    self.createdAt = createdAt
    self.defaultCurrencyCode = defaultCurrencyCode
    self.defaultExpirationReminderDays = defaultExpirationReminderDays
    self.defaultStorageLocation = defaultStorageLocation
    self.automaticShoppingSuggestionsEnabled = automaticShoppingSuggestionsEnabled
    self.receiptRetentionPreference = receiptRetentionPreference
    self.memberDisplayNames = memberDisplayNames
  }
}

public struct BackupFoodItem: Codable, Hashable, Sendable {
  public var snapshot: FoodItemSnapshot
  public var notes: String?
  public var createdAt: Date
  public var lastModifiedAt: Date

  public init(snapshot: FoodItemSnapshot, notes: String?, createdAt: Date, lastModifiedAt: Date) {
    self.snapshot = snapshot
    self.notes = notes
    self.createdAt = createdAt
    self.lastModifiedAt = lastModifiedAt
  }
}

public struct BackupInventoryBatch: Codable, Hashable, Sendable {
  public var snapshot: InventoryBatchSnapshot
  public var originalQuantity: Decimal
  public var purchaseID: UUID?
  public var sourceLineItemID: UUID?
  public var notes: String?

  public init(
    snapshot: InventoryBatchSnapshot,
    originalQuantity: Decimal,
    purchaseID: UUID?,
    sourceLineItemID: UUID?,
    notes: String?
  ) {
    self.snapshot = snapshot
    self.originalQuantity = originalQuantity
    self.purchaseID = purchaseID
    self.sourceLineItemID = sourceLineItemID
    self.notes = notes
  }
}

public struct BackupShoppingItem: Codable, Hashable, Sendable {
  public var id: UUID
  public var name: String
  public var foodItemID: UUID?
  public var requestedQuantity: Decimal
  public var unit: InventoryUnit
  public var category: FoodCategory
  public var isCompleted: Bool
  public var targetStoreName: String?
  public var estimatedPrice: Decimal?
  public var note: String?
  public var createdAt: Date
  public var completedAt: Date?
  public var sortOrder: Int

  public init(
    id: UUID,
    name: String,
    foodItemID: UUID?,
    requestedQuantity: Decimal,
    unit: InventoryUnit,
    category: FoodCategory,
    isCompleted: Bool,
    targetStoreName: String?,
    estimatedPrice: Decimal?,
    note: String?,
    createdAt: Date,
    completedAt: Date?,
    sortOrder: Int
  ) {
    self.id = id
    self.name = name
    self.foodItemID = foodItemID
    self.requestedQuantity = requestedQuantity
    self.unit = unit
    self.category = category
    self.isCompleted = isCompleted
    self.targetStoreName = targetStoreName
    self.estimatedPrice = estimatedPrice
    self.note = note
    self.createdAt = createdAt
    self.completedAt = completedAt
    self.sortOrder = sortOrder
  }
}

public struct BackupStore: Codable, Hashable, Sendable {
  public var id: UUID
  public var name: String
  public var address: String?
  public var notes: String?
  public var createdAt: Date
  public var lastModifiedAt: Date

  public init(
    id: UUID,
    name: String,
    address: String?,
    notes: String?,
    createdAt: Date,
    lastModifiedAt: Date
  ) {
    self.id = id
    self.name = name
    self.address = address
    self.notes = notes
    self.createdAt = createdAt
    self.lastModifiedAt = lastModifiedAt
  }
}

public struct BackupPurchaseLine: Codable, Hashable, Sendable {
  public var id: UUID
  public var rawReceiptDescription: String
  public var normalizedItemName: String
  public var foodItemID: UUID?
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var unitPrice: Decimal?
  public var totalPrice: Decimal
  public var category: FoodCategory
  public var confidence: ConfidenceLevel
  public var confidenceScore: Double
  public var wasReviewed: Bool
  public var shouldAddToInventory: Bool
  public var kind: ReceiptLineKind
  public var createdAt: Date

  public init(
    id: UUID,
    rawReceiptDescription: String,
    normalizedItemName: String,
    foodItemID: UUID?,
    quantity: Decimal,
    unit: InventoryUnit,
    unitPrice: Decimal?,
    totalPrice: Decimal,
    category: FoodCategory,
    confidence: ConfidenceLevel,
    confidenceScore: Double,
    wasReviewed: Bool,
    shouldAddToInventory: Bool,
    kind: ReceiptLineKind,
    createdAt: Date
  ) {
    self.id = id
    self.rawReceiptDescription = rawReceiptDescription
    self.normalizedItemName = normalizedItemName
    self.foodItemID = foodItemID
    self.quantity = quantity
    self.unit = unit
    self.unitPrice = unitPrice
    self.totalPrice = totalPrice
    self.category = category
    self.confidence = confidence
    self.confidenceScore = confidenceScore
    self.wasReviewed = wasReviewed
    self.shouldAddToInventory = shouldAddToInventory
    self.kind = kind
    self.createdAt = createdAt
  }
}

public struct BackupPurchase: Codable, Hashable, Sendable {
  public var id: UUID
  public var storeID: UUID?
  public var storeName: String
  public var purchaseDate: Date
  public var subtotal: Decimal
  public var tax: Decimal
  public var discounts: Decimal
  public var total: Decimal
  public var currencyCode: String
  public var recognizedReceiptText: String?
  public var importMethod: PurchaseImportMethod
  public var createdAt: Date
  public var lastModifiedAt: Date
  public var lines: [BackupPurchaseLine]

  public init(
    id: UUID,
    storeID: UUID?,
    storeName: String,
    purchaseDate: Date,
    subtotal: Decimal,
    tax: Decimal,
    discounts: Decimal,
    total: Decimal,
    currencyCode: String,
    recognizedReceiptText: String?,
    importMethod: PurchaseImportMethod,
    createdAt: Date,
    lastModifiedAt: Date,
    lines: [BackupPurchaseLine]
  ) {
    self.id = id
    self.storeID = storeID
    self.storeName = storeName
    self.purchaseDate = purchaseDate
    self.subtotal = subtotal
    self.tax = tax
    self.discounts = discounts
    self.total = total
    self.currencyCode = currencyCode
    self.recognizedReceiptText = recognizedReceiptText
    self.importMethod = importMethod
    self.createdAt = createdAt
    self.lastModifiedAt = lastModifiedAt
    self.lines = lines
  }
}

public struct BackupWasteRecord: Codable, Hashable, Sendable {
  public var id: UUID
  public var inventoryBatchID: UUID?
  public var itemName: String
  public var category: FoodCategory
  public var storageLocation: StorageLocation
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var date: Date
  public var reason: WasteReason
  public var estimatedValue: Decimal?
  public var note: String?
  public var createdAt: Date

  public init(
    id: UUID,
    inventoryBatchID: UUID?,
    itemName: String,
    category: FoodCategory,
    storageLocation: StorageLocation,
    quantity: Decimal,
    unit: InventoryUnit,
    date: Date,
    reason: WasteReason,
    estimatedValue: Decimal?,
    note: String?,
    createdAt: Date
  ) {
    self.id = id
    self.inventoryBatchID = inventoryBatchID
    self.itemName = itemName
    self.category = category
    self.storageLocation = storageLocation
    self.quantity = quantity
    self.unit = unit
    self.date = date
    self.reason = reason
    self.estimatedValue = estimatedValue
    self.note = note
    self.createdAt = createdAt
  }
}

public struct PantrioBackup: Codable, Hashable, Sendable {
  public static let currentSchemaVersion = 1

  public var schemaVersion: Int
  public var generatedAt: Date
  public var includesBinaryMedia: Bool
  public var household: BackupHousehold
  public var foodItems: [BackupFoodItem]
  public var inventoryBatches: [BackupInventoryBatch]
  public var shoppingItems: [BackupShoppingItem]
  public var stores: [BackupStore]
  public var purchases: [BackupPurchase]
  public var wasteRecords: [BackupWasteRecord]

  public init(
    schemaVersion: Int = currentSchemaVersion,
    generatedAt: Date = .now,
    includesBinaryMedia: Bool = false,
    household: BackupHousehold,
    foodItems: [BackupFoodItem],
    inventoryBatches: [BackupInventoryBatch],
    shoppingItems: [BackupShoppingItem],
    stores: [BackupStore],
    purchases: [BackupPurchase],
    wasteRecords: [BackupWasteRecord]
  ) {
    self.schemaVersion = schemaVersion
    self.generatedAt = generatedAt
    self.includesBinaryMedia = includesBinaryMedia
    self.household = household
    self.foodItems = foodItems
    self.inventoryBatches = inventoryBatches
    self.shoppingItems = shoppingItems
    self.stores = stores
    self.purchases = purchases
    self.wasteRecords = wasteRecords
  }
}

public enum BackupCodec {
  public static func encode(_ backup: PantrioBackup) throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    encoder.dateEncodingStrategy = .iso8601
    return try encoder.encode(backup)
  }

  public static func decode(_ data: Data) throws -> PantrioBackup {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return try decoder.decode(PantrioBackup.self, from: data)
  }
}
