
  import Foundation
  import SwiftData


  @Model
  public final class Household {
    public var id: UUID = UUID()
    public var name: String = "My Household"
    public var createdAt: Date = Date()
    public var defaultCurrencyCode: String = "USD"
    public var defaultExpirationReminderDays: Int = 3
    public var notificationsEnabled: Bool = false
    public var defaultStorageLocationRawValue: String = StorageLocation.pantry.rawValue
    public var automaticShoppingSuggestionsEnabled: Bool = false
    public var receiptRetentionRawValue: String = ReceiptRetentionPreference.structuredDataOnly
      .rawValue
    public var memberDisplayNames: [String] = []
    public var cloudKitShareRecordName: String?
    public var cloudKitShareZoneName: String?
    public var cloudKitParticipantCount: Int = 1

    @Relationship(deleteRule: .cascade, inverse: \FoodItem.household)
    public var foodItems: [FoodItem] = []

    @Relationship(deleteRule: .cascade, inverse: \InventoryBatch.household)
    public var inventoryBatches: [InventoryBatch] = []

    @Relationship(deleteRule: .cascade, inverse: \ShoppingListItem.household)
    public var shoppingListItems: [ShoppingListItem] = []

    @Relationship(deleteRule: .cascade, inverse: \Purchase.household)
    public var purchases: [Purchase] = []

    @Relationship(deleteRule: .cascade, inverse: \Store.household)
    public var stores: [Store] = []

    @Relationship(deleteRule: .cascade, inverse: \WasteRecord.household)
    public var wasteRecords: [WasteRecord] = []

    @Relationship(deleteRule: .cascade, inverse: \BarcodeScanRecord.household)
    public var barcodeScanRecords: [BarcodeScanRecord] = []

    @Relationship(deleteRule: .cascade, inverse: \UsageLedger.household)
    public var usageLedgers: [UsageLedger] = []

    public init(
      id: UUID = UUID(),
      name: String = "My Household",
      createdAt: Date = .now,
      defaultCurrencyCode: String = "USD",
      defaultExpirationReminderDays: Int = 3,
      notificationsEnabled: Bool = false,
      defaultStorageLocation: StorageLocation = .pantry,
      automaticShoppingSuggestionsEnabled: Bool = false,
      receiptRetentionPreference: ReceiptRetentionPreference = .structuredDataOnly
    ) {
      self.id = id
      self.name = name
      self.createdAt = createdAt
      self.defaultCurrencyCode = defaultCurrencyCode
      self.defaultExpirationReminderDays = defaultExpirationReminderDays
      self.notificationsEnabled = notificationsEnabled
      self.defaultStorageLocationRawValue = defaultStorageLocation.rawValue
      self.automaticShoppingSuggestionsEnabled = automaticShoppingSuggestionsEnabled
      self.receiptRetentionRawValue = receiptRetentionPreference.rawValue
    }

    public var defaultStorageLocation: StorageLocation {
      get { StorageLocation(rawValue: defaultStorageLocationRawValue) ?? .pantry }
      set { defaultStorageLocationRawValue = newValue.rawValue }
    }

    public var receiptRetentionPreference: ReceiptRetentionPreference {
      get { ReceiptRetentionPreference(rawValue: receiptRetentionRawValue) ?? .structuredDataOnly }
      set { receiptRetentionRawValue = newValue.rawValue }
    }
  }
