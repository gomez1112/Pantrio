import Foundation
import Testing

@testable import PantrioCore

@Suite("Storage photo scanning")
struct StorageScanTests {
  @Test("A visible barcode reuses a known product")
  func barcodeMatch() throws {
    let productID = UUID()
    let photoID = UUID()
    let known = FoodItemSnapshot(
      id: productID,
      name: "Organic Whole Milk",
      brand: "Market Dairy",
      barcode: "012345678905",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .carton
    )
    let raw = RawVisualFoodCandidate(
      proposedName: "Milk carton",
      barcode: "0012345678905",
      visibleQuantity: 1,
      unitHint: "carton",
      categoryHint: "dairy",
      confidenceScore: 0.9,
      sourcePhotoIDs: [photoID],
      source: .foundationModel
    )

    let candidate = try #require(
      StorageScanCandidateNormalizer.normalize(
        [raw], location: .refrigerator, knownProducts: [known]
      ).first
    )
    #expect(candidate.matchedFoodItemID == productID)
    #expect(candidate.name == "Organic Whole Milk")
    #expect(candidate.confidence == .high)
    #expect(candidate.barcode == "0012345678905")
  }

  @Test("Overlapping photos keep the largest visible count and require review")
  func overlappingPhotos() throws {
    let firstPhoto = UUID()
    let secondPhoto = UUID()
    let raw = [
      RawVisualFoodCandidate(
        proposedName: "Greek Yogurt",
        visibleQuantity: 4,
        unitHint: "cup",
        categoryHint: "dairy",
        confidenceScore: 0.92,
        sourcePhotoIDs: [firstPhoto],
        source: .foundationModel
      ),
      RawVisualFoodCandidate(
        proposedName: "greek yogurt",
        visibleQuantity: 3,
        unitHint: "cup",
        categoryHint: "dairy",
        confidenceScore: 0.75,
        sourcePhotoIDs: [secondPhoto],
        source: .foundationModel
      ),
    ]

    let candidate = try #require(
      StorageScanCandidateNormalizer.normalize(
        raw, location: .refrigerator, knownProducts: []
      ).first
    )
    #expect(candidate.quantity == 4)
    #expect(Set(candidate.sourcePhotoIDs) == [firstPhoto, secondPhoto])
    #expect(candidate.isQuantityEstimated)
    #expect(!candidate.isReviewed)
    #expect(candidate.uncertaintyNote?.contains("more than one photo") == true)
  }

  @Test("One active batch recommends replacing its observed quantity")
  func existingBatchReconciliation() throws {
    let itemID = UUID()
    let batchID = UUID()
    let candidate = VisualFoodCandidate(
      name: "Milk",
      quantity: 2,
      unit: .carton,
      category: .dairy,
      storageLocation: .refrigerator,
      confidence: .high,
      source: .localProductMatch,
      matchedFoodItemID: itemID,
      isQuantityEstimated: false,
      isReviewed: true
    )
    let batch = InventoryBatchSnapshot(
      id: batchID,
      foodItemID: itemID,
      name: "Milk",
      category: .dairy,
      quantity: 1,
      unit: .carton,
      storageLocation: .refrigerator,
      purchaseDate: date(2026, 7, 20),
      createdAt: date(2026, 7, 20),
      lastModifiedAt: date(2026, 7, 20)
    )

    let result = try #require(
      StorageScanInventoryReconciler.attachExistingInventory(
        to: [candidate], activeInventory: [batch]
      ).first
    )
    #expect(result.existingInventoryBatchID == batchID)
    #expect(result.existingQuantity == 1)
    #expect(result.importAction == .replaceExistingQuantity)
    #expect(!result.isReviewed)
  }

  @Test("Multiple active batches do not trigger an ambiguous replacement")
  func ambiguousExistingBatches() throws {
    let itemID = UUID()
    let candidate = VisualFoodCandidate(
      name: "Milk",
      quantity: 2,
      unit: .carton,
      category: .dairy,
      storageLocation: .refrigerator,
      confidence: .high,
      source: .localProductMatch,
      matchedFoodItemID: itemID,
      existingInventoryBatchID: UUID(),
      existingQuantity: 5,
      isQuantityEstimated: false,
      isReviewed: true,
      importAction: .replaceExistingQuantity
    )
    let batches = [1, 2].map { day in
      InventoryBatchSnapshot(
        id: UUID(),
        foodItemID: itemID,
        name: "Milk",
        category: .dairy,
        quantity: 1,
        unit: .carton,
        storageLocation: .refrigerator,
        purchaseDate: date(2026, 7, day),
        createdAt: date(2026, 7, day),
        lastModifiedAt: date(2026, 7, day)
      )
    }
    let result = try #require(
      StorageScanInventoryReconciler.attachExistingInventory(
        to: [candidate], activeInventory: batches
      ).first
    )
    #expect(result.existingInventoryBatchID == nil)
    #expect(result.existingQuantity == nil)
    #expect(result.importAction == .addSeparateBatch)
    #expect(!result.isReviewed)
    #expect(result.uncertaintyNote?.contains("multiple dated batches") == true)
  }

  @Test("A missing inventory match clears stale replacement state")
  func missingExistingBatch() throws {
    let candidate = VisualFoodCandidate(
      name: "Milk",
      quantity: 2,
      unit: .carton,
      category: .dairy,
      storageLocation: .refrigerator,
      confidence: .high,
      source: .localProductMatch,
      existingInventoryBatchID: UUID(),
      existingQuantity: 1,
      isQuantityEstimated: false,
      isReviewed: true,
      importAction: .replaceExistingQuantity
    )

    let result = try #require(
      StorageScanInventoryReconciler.attachExistingInventory(
        to: [candidate],
        activeInventory: []
      ).first
    )
    #expect(result.existingInventoryBatchID == nil)
    #expect(result.existingQuantity == nil)
    #expect(result.importAction == .addSeparateBatch)
  }

  @Test("Low-confidence or estimated candidates require confirmation")
  func reviewGate() {
    var candidate = VisualFoodCandidate(
      name: "Possible greens",
      quantity: 1,
      storageLocation: .refrigerator,
      confidence: .low,
      source: .foundationModel,
      isQuantityEstimated: true,
      isSelected: true
    )
    #expect(!candidate.canImport)
    candidate.isReviewed = true
    #expect(candidate.canImport)
  }

  @Test("Observed quantity uses Decimal and never becomes zero")
  func observedQuantityRule() throws {
    let result = try InventoryRules.observedQuantity(
      current: Decimal(string: "1.5")!,
      observed: Decimal(string: "2.25")!,
      lowStockThreshold: 1
    )
    #expect(result.newQuantity == Decimal(string: "2.25"))
    #expect(result.resultingStatus == .available)
    #expect(throws: InventoryMutationError.self) {
      _ = try InventoryRules.observedQuantity(current: 1, observed: 0, lowStockThreshold: nil)
    }
  }
}
