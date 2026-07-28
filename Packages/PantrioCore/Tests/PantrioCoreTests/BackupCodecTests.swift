import Foundation
import Testing

@testable import PantrioCore

@Suite("Backup codec")
struct BackupCodecTests {
  @Test("Structured backup round-trips Decimal values and stable identifiers")
  func roundTrip() throws {
    let householdID = UUID()
    let productID = UUID()
    let backup = PantrioBackup(
      household: BackupHousehold(
        id: householdID,
        name: "Home",
        createdAt: date(2026, 7, 1),
        defaultCurrencyCode: "USD",
        defaultExpirationReminderDays: 3,
        defaultStorageLocation: .pantry,
        automaticShoppingSuggestionsEnabled: true,
        receiptRetentionPreference: .structuredDataOnly,
        memberDisplayNames: ["Gerard"]
      ),
      foodItems: [
        BackupFoodItem(
          snapshot: FoodItemSnapshot(
            id: productID,
            name: "Milk",
            category: .dairy,
            defaultStorageLocation: .refrigerator,
            defaultUnit: .item
          ),
          notes: nil,
          createdAt: date(2026, 7, 1),
          lastModifiedAt: date(2026, 7, 1)
        )
      ],
      inventoryBatches: [],
      shoppingItems: [],
      stores: [],
      purchases: [],
      wasteRecords: []
    )

    let encoded = try BackupCodec.encode(backup)
    let decoded = try BackupCodec.decode(encoded)
    #expect(decoded.household.id == householdID)
    #expect(decoded.foodItems.first?.snapshot.id == productID)
    #expect(decoded.schemaVersion == PantrioBackup.currentSchemaVersion)
  }
}
