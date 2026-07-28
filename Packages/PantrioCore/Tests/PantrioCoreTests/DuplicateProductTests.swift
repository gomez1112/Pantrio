import Foundation
import Testing

@testable import PantrioCore

@Suite("Duplicate product detection")
struct DuplicateProductTests {
  @Test("Barcode identity takes precedence")
  func barcodeMatch() {
    let existing = FoodItemSnapshot(
      id: UUID(),
      name: "Milk",
      barcode: "012345678905",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .carton
    )
    let match = DuplicateProductDetector.bestMatch(
      for: ProductIdentity(name: "Completely Different OCR Name", barcode: "0012345678905"),
      among: [existing]
    )
    #expect(match?.itemID == existing.id)
    #expect(match?.matchedByBarcode == true)
  }

  @Test("Normalized name and brand can find a likely duplicate")
  func normalizedIdentity() {
    let existing = FoodItemSnapshot(
      id: UUID(),
      name: "Greek Yogurt",
      brand: "Farm Fresh",
      category: .dairy,
      defaultStorageLocation: .refrigerator,
      defaultUnit: .item
    )
    let match = DuplicateProductDetector.bestMatch(
      for: ProductIdentity(name: "greek   yogurt", brand: "FARM-FRESH"),
      among: [existing]
    )
    #expect(match?.itemID == existing.id)
    #expect(match?.score == 100)
  }
}
