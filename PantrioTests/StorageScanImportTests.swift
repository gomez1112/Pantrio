import Foundation
import PantrioCore
import SwiftData
import Testing

@Suite("Storage scan persistence", .serialized)
struct StorageScanImportTests {
  @Test("Confirmed photo suggestions create a separate dated batch")
  @MainActor
  func createsSeparateBatchWithoutDuplicatingProduct() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household(name: "Test Household")
    let product = FoodItem(
      name: "Whole Milk",
      brand: "Market Dairy",
      barcode: "012345678905",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .carton,
      household: household
    )
    context.insert(household)
    context.insert(product)
    try context.save()

    let observedDate = Date(timeIntervalSince1970: 1_785_000_000)
    let savedDate = observedDate.addingTimeInterval(5 * 86_400)
    let command = VisualInventoryImportCommand(
      name: "Whole Milk",
      brand: "Market Dairy",
      barcode: "012345678905",
      quantity: Decimal(2),
      unit: .carton,
      category: .dairy,
      storageLocation: .refrigerator,
      matchedFoodItemID: product.id,
      action: .addSeparateBatch,
      inventoryDate: observedDate,
      expirationDate: savedDate,
      expirationDateKind: .bestBy
    )

    let store = PantrioDataStore(modelContainer: container)
    let result = try await store.importVisualInventory(
      [command],
      householdID: household.id,
      importedAt: observedDate
    )

    let verification = ModelContext(container)
    let products = try verification.fetch(FetchDescriptor<FoodItem>())
    let batches = try verification.fetch(FetchDescriptor<InventoryBatch>())
    #expect(products.count == 1)
    #expect(batches.count == 1)
    #expect(batches.first?.foodItem?.id == product.id)
    #expect(batches.first?.quantity == Decimal(2))
    #expect(batches.first?.expirationDate == savedDate)
    #expect(batches.first?.expirationDateKind == .bestBy)
    #expect(result.createdBatchIDs == batches.map(\.id))
    #expect(result.createdFoodItemIDs.isEmpty)
    #expect(result.reusedFoodItemIDs == [product.id])
  }

  @Test("A confirmed reconciliation replaces only one active batch quantity")
  @MainActor
  func replacesOneExistingQuantity() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household(name: "Test Household")
    let product = FoodItem(
      name: "Greek Yogurt",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .cup,
      household: household
    )
    let batch = InventoryBatch(
      foodItem: product,
      itemNameSnapshot: product.name,
      category: .dairy,
      quantity: Decimal(2),
      unit: .cup,
      storageLocation: .refrigerator,
      household: household
    )
    context.insert(household)
    context.insert(product)
    context.insert(batch)
    try context.save()

    let command = VisualInventoryImportCommand(
      name: product.name,
      quantity: Decimal(4),
      unit: .cup,
      category: .dairy,
      storageLocation: .refrigerator,
      matchedFoodItemID: product.id,
      existingInventoryBatchID: batch.id,
      action: .replaceExistingQuantity,
      inventoryDate: .now
    )

    let store = PantrioDataStore(modelContainer: container)
    let result = try await store.importVisualInventory(
      [command],
      householdID: household.id
    )

    let verification = ModelContext(container)
    let batches = try verification.fetch(FetchDescriptor<InventoryBatch>())
    #expect(batches.count == 1)
    #expect(batches.first?.id == batch.id)
    #expect(batches.first?.quantity == Decimal(4))
    #expect(result.createdBatchIDs.isEmpty)
    #expect(result.adjustedBatchIDs == [batch.id])
  }

  @Test("A missing reconciliation target fails without creating inventory")
  @MainActor
  func rejectsMissingExistingBatch() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household(name: "Test Household")
    context.insert(household)
    try context.save()

    let command = VisualInventoryImportCommand(
      name: "Milk",
      quantity: Decimal(1),
      unit: .carton,
      category: .dairy,
      storageLocation: .refrigerator,
      existingInventoryBatchID: UUID(),
      action: .replaceExistingQuantity,
      inventoryDate: .now
    )

    let store = PantrioDataStore(modelContainer: container)
    await #expect(throws: VisualInventoryImportError.existingBatchNotFound) {
      try await store.importVisualInventory([command], householdID: household.id)
    }

    let verification = ModelContext(container)
    #expect(try verification.fetchCount(FetchDescriptor<InventoryBatch>()) == 0)
  }

  @Test("Import preflight rejects duplicate replacement targets without changing data")
  @MainActor
  func rejectsDuplicateReplacementTargets() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household(name: "Test Household")
    let product = FoodItem(
      name: "Apple Juice",
      category: .beverages,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .bottle,
      household: household
    )
    let batch = InventoryBatch(
      foodItem: product,
      itemNameSnapshot: product.name,
      category: .beverages,
      quantity: 1,
      unit: .bottle,
      storageLocation: .refrigerator,
      household: household
    )
    context.insert(household)
    context.insert(product)
    context.insert(batch)
    try context.save()

    let first = VisualInventoryImportCommand(
      name: product.name,
      quantity: 2,
      unit: .bottle,
      category: .beverages,
      storageLocation: .refrigerator,
      matchedFoodItemID: product.id,
      existingInventoryBatchID: batch.id,
      action: .replaceExistingQuantity,
      inventoryDate: .now
    )
    var second = first
    second.quantity = 3

    let store = PantrioDataStore(modelContainer: container)
    await #expect(throws: VisualInventoryImportError.duplicateExistingBatchTarget) {
      try await store.importVisualInventory([first, second], householdID: household.id)
    }

    let verification = ModelContext(container)
    let batches = try verification.fetch(FetchDescriptor<InventoryBatch>())
    #expect(batches.count == 1)
    #expect(batches.first?.quantity == 1)
  }


  @Test("A downward photo reconciliation records an adjustment event")
  @MainActor
  func recordsDownwardAdjustment() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household(name: "Test Household")
    let product = FoodItem(
      name: "Greek Yogurt",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .cup,
      household: household
    )
    let batch = InventoryBatch(
      foodItem: product,
      itemNameSnapshot: product.name,
      category: .dairy,
      quantity: Decimal(4),
      unit: .cup,
      storageLocation: .refrigerator,
      totalPrice: Decimal(string: "8.00"),
      household: household
    )
    context.insert(household)
    context.insert(product)
    context.insert(batch)
    try context.save()

    let command = VisualInventoryImportCommand(
      name: product.name,
      quantity: Decimal(2),
      unit: .cup,
      category: .dairy,
      storageLocation: .refrigerator,
      matchedFoodItemID: product.id,
      existingInventoryBatchID: batch.id,
      action: .replaceExistingQuantity,
      inventoryDate: .now
    )

    let store = PantrioDataStore(modelContainer: container)
    _ = try await store.importVisualInventory([command], householdID: household.id)

    let verification = ModelContext(container)
    let records = try verification.fetch(FetchDescriptor<WasteRecord>())
    #expect(records.count == 1)
    #expect(records.first?.reason == .adjusted)
    #expect(records.first?.quantity == Decimal(2))
    #expect(records.first?.estimatedValue == Decimal(string: "4.00"))
  }


  @Test("A matched product from another household is never reused")
  @MainActor
  func doesNotReuseAnotherHouseholdsProduct() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let currentHousehold = Household(name: "Current Household")
    let otherHousehold = Household(name: "Other Household")
    let otherProduct = FoodItem(
      name: "Whole Milk",
      brand: "Market Dairy",
      barcode: "012345678905",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .carton,
      household: otherHousehold
    )
    context.insert(currentHousehold)
    context.insert(otherHousehold)
    context.insert(otherProduct)
    try context.save()

    let command = VisualInventoryImportCommand(
      name: otherProduct.name,
      brand: otherProduct.brand,
      barcode: otherProduct.barcode,
      quantity: 1,
      unit: .carton,
      category: .dairy,
      storageLocation: .refrigerator,
      matchedFoodItemID: otherProduct.id,
      action: .addSeparateBatch,
      inventoryDate: .now
    )

    let store = PantrioDataStore(modelContainer: container)
    let result = try await store.importVisualInventory(
      [command],
      householdID: currentHousehold.id
    )

    let verification = ModelContext(container)
    let products = try verification.fetch(FetchDescriptor<FoodItem>())
    let batches = try verification.fetch(FetchDescriptor<InventoryBatch>())
    let currentProduct = try #require(
      products.first(where: { $0.household?.id == currentHousehold.id })
    )
    let importedBatch = try #require(
      batches.first(where: { $0.household?.id == currentHousehold.id })
    )

    #expect(products.count == 2)
    #expect(currentProduct.id != otherProduct.id)
    #expect(importedBatch.foodItem?.id == currentProduct.id)
    #expect(result.createdFoodItemIDs == [currentProduct.id])
    #expect(!result.reusedFoodItemIDs.contains(otherProduct.id))
  }

  @Test("A replacement target from another household is rejected")
  @MainActor
  func rejectsAnotherHouseholdsReplacementTarget() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let currentHousehold = Household(name: "Current Household")
    let otherHousehold = Household(name: "Other Household")
    let product = FoodItem(
      name: "Orange Juice",
      category: .beverages,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .bottle,
      household: otherHousehold
    )
    let batch = InventoryBatch(
      foodItem: product,
      itemNameSnapshot: product.name,
      category: .beverages,
      quantity: 1,
      unit: .bottle,
      storageLocation: .refrigerator,
      household: otherHousehold
    )
    context.insert(currentHousehold)
    context.insert(otherHousehold)
    context.insert(product)
    context.insert(batch)
    try context.save()

    let command = VisualInventoryImportCommand(
      name: product.name,
      quantity: 2,
      unit: .bottle,
      category: .beverages,
      storageLocation: .refrigerator,
      matchedFoodItemID: product.id,
      existingInventoryBatchID: batch.id,
      action: .replaceExistingQuantity,
      inventoryDate: .now
    )

    let store = PantrioDataStore(modelContainer: container)
    await #expect(throws: VisualInventoryImportError.existingBatchNotFound) {
      try await store.importVisualInventory([command], householdID: currentHousehold.id)
    }

    let verification = ModelContext(container)
    let batches = try verification.fetch(FetchDescriptor<InventoryBatch>())
    #expect(batches.count == 1)
    #expect(batches.first?.id == batch.id)
    #expect(batches.first?.quantity == 1)
  }


  @Test("An explicit missing household never falls back to another household")
  @MainActor
  func rejectsMissingHousehold() async throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let existingHousehold = Household(name: "Existing Household")
    context.insert(existingHousehold)
    try context.save()

    let command = VisualInventoryImportCommand(
      name: "Apples",
      quantity: 3,
      unit: .item,
      category: .produce,
      storageLocation: .counter,
      action: .addSeparateBatch,
      inventoryDate: .now
    )

    let store = PantrioDataStore(modelContainer: container)
    await #expect(throws: VisualInventoryImportError.householdNotFound) {
      try await store.importVisualInventory([command], householdID: UUID())
    }

    let verification = ModelContext(container)
    #expect(try verification.fetchCount(FetchDescriptor<Household>()) == 1)
    #expect(try verification.fetchCount(FetchDescriptor<FoodItem>()) == 0)
    #expect(try verification.fetchCount(FetchDescriptor<InventoryBatch>()) == 0)
  }

}
