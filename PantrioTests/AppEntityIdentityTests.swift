import AppIntents
import Foundation
import PantrioCore
import Testing

@testable import Pantrio

@Suite("App Entity identity")
struct AppEntityIdentityTests {
  @Test("Food entities preserve the model's stable UUID")
  func foodEntityIdentifierIsStable() {
    let id = UUID()
    let snapshot = FoodItemSnapshot(
      id: id,
      name: "Bananas",
      barcode: "012345678905",
      category: .produce,
      defaultStorageLocation: .counter,
      defaultUnit: .pound
    )
    let first = FoodItemEntity(snapshot: snapshot)
    let second = FoodItemEntity(snapshot: snapshot)
    #expect(first.id == id)
    #expect(first.id == second.id)
    #expect(first == second)
  }

  @Test("Inventory entities identify a specific batch rather than only a product")
  func batchEntityIdentifierIsStable() {
    let productID = UUID()
    let firstID = UUID()
    let secondID = UUID()
    let shared = InventoryBatchSnapshot(
      id: firstID,
      foodItemID: productID,
      name: "Milk",
      category: .dairy,
      quantity: 1,
      unit: .carton,
      storageLocation: .refrigerator,
      purchaseDate: .now,
      createdAt: .now,
      lastModifiedAt: .now
    )
    var second = shared
    second = InventoryBatchSnapshot(
      id: secondID,
      foodItemID: productID,
      name: shared.name,
      category: shared.category,
      quantity: shared.quantity,
      unit: shared.unit,
      storageLocation: shared.storageLocation,
      purchaseDate: shared.purchaseDate,
      createdAt: shared.createdAt,
      lastModifiedAt: shared.lastModifiedAt
    )
    #expect(InventoryBatchEntity(snapshot: shared).id == firstID)
    #expect(InventoryBatchEntity(snapshot: second).id == secondID)
    #expect(firstID != secondID)
  }
}
