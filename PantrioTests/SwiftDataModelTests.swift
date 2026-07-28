import Foundation
import PantrioCore
import SwiftData
import Testing

@Suite("SwiftData relationships", .serialized)
struct SwiftDataModelTests {
  @Test("Deleting a reusable product preserves purchase and inventory history")
  @MainActor
  func deletingFoodIdentityNullifiesHistoricalReferences() throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household(name: "Test Household")
    let product = FoodItem(
      name: "Milk",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .carton,
      household: household
    )
    let purchase = Purchase(
      storeName: "Market",
      subtotal: Decimal(string: "4.99")!,
      total: Decimal(string: "4.99")!,
      household: household
    )
    let line = PurchaseLineItem(
      rawReceiptDescription: "MILK 2% 4.99",
      normalizedItemName: "Milk 2%",
      foodItem: product,
      totalPrice: Decimal(string: "4.99")!,
      category: .dairy,
      purchase: purchase
    )
    let batch = InventoryBatch(
      foodItem: product,
      itemNameSnapshot: "Milk",
      category: .dairy,
      quantity: 1,
      unit: .carton,
      storageLocation: .refrigerator,
      household: household,
      purchase: purchase,
      sourceLineItem: line
    )
    line.createdInventoryBatch = batch
    context.insert(household)
    context.insert(product)
    context.insert(purchase)
    context.insert(line)
    context.insert(batch)
    try context.save()

    context.delete(product)
    try context.save()

    let savedLines = try context.fetch(FetchDescriptor<PurchaseLineItem>())
    let savedBatches = try context.fetch(FetchDescriptor<InventoryBatch>())
    #expect(savedLines.count == 1)
    #expect(savedLines.first?.foodItem == nil)
    #expect(savedBatches.count == 1)
    #expect(savedBatches.first?.foodItem == nil)
    #expect(savedBatches.first?.itemNameSnapshot == "Milk")
  }

  @Test("Deleting a purchase removes its lines but retains an owned batch")
  @MainActor
  func deletingPurchaseRetainsInventoryBatch() throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household()
    let purchase = Purchase(storeName: "Market", total: 3, household: household)
    let line = PurchaseLineItem(
      rawReceiptDescription: "APPLES 3.00",
      normalizedItemName: "Apples",
      totalPrice: 3,
      category: .produce,
      purchase: purchase
    )
    let batch = InventoryBatch(
      itemNameSnapshot: "Apples",
      category: .produce,
      quantity: 1,
      unit: .bag,
      storageLocation: .refrigerator,
      household: household,
      purchase: purchase,
      sourceLineItem: line
    )
    line.createdInventoryBatch = batch
    context.insert(household)
    context.insert(purchase)
    context.insert(line)
    context.insert(batch)
    try context.save()

    context.delete(purchase)
    try context.save()

    #expect(try context.fetchCount(FetchDescriptor<PurchaseLineItem>()) == 0)
    let batches = try context.fetch(FetchDescriptor<InventoryBatch>())
    #expect(batches.count == 1)
    #expect(batches.first?.purchase == nil)
    #expect(batches.first?.displayName == "Apples")
  }

  @Test("Separate batches preserve separate saved dates")
  @MainActor
  func repeatedProductUsesIndependentBatches() throws {
    let container = try PantrioModelContainerFactory.makeInMemory()
    let context = ModelContext(container)
    let household = Household()
    let product = FoodItem(
      name: "Milk",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .carton,
      household: household
    )
    let firstDate = Date(timeIntervalSince1970: 1_800_000_000)
    let secondDate = firstDate.addingTimeInterval(3 * 86_400)
    context.insert(household)
    context.insert(product)
    context.insert(
      InventoryBatch(
        foodItem: product,
        itemNameSnapshot: product.name,
        category: .dairy,
        unit: .carton,
        storageLocation: .refrigerator,
        expirationDate: firstDate,
        household: household
      ))
    context.insert(
      InventoryBatch(
        foodItem: product,
        itemNameSnapshot: product.name,
        category: .dairy,
        unit: .carton,
        storageLocation: .refrigerator,
        expirationDate: secondDate,
        household: household
      ))
    try context.save()

    let batches = try context.fetch(FetchDescriptor<InventoryBatch>())
    #expect(batches.count == 2)
    #expect(Set(batches.compactMap(\.expirationDate)) == Set([firstDate, secondDate]))
    #expect(Set(batches.compactMap { $0.foodItem?.id }) == Set([product.id]))
  }
}
