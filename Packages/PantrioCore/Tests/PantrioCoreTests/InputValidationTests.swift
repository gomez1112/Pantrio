import Foundation
import Testing

@testable import PantrioCore

@Suite("Input validation and shopping suggestions")
struct InputValidationTests {
  @Test("Valid inventory entry accepts a zero price")
  func validInventoryEntry() throws {
    try InputValidation.validateInventoryEntry(
      name: "Milk",
      quantity: 1,
      price: .zero,
      lowStockThreshold: 1
    )
  }

  @Test("Inventory entry rejects a negative price")
  func negativeInventoryPrice() {
    #expect(throws: InputValidationError.priceCannotBeNegative) {
      try InputValidation.validateInventoryEntry(
        name: "Milk",
        quantity: 1,
        price: decimal("-0.01"),
        lowStockThreshold: nil
      )
    }
  }

  @Test("Shopping item requires a positive quantity")
  func invalidShoppingQuantity() {
    #expect(throws: InputValidationError.quantityMustBePositive) {
      try InputValidation.validateShoppingItem(
        name: "Eggs",
        quantity: .zero,
        estimatedPrice: nil
      )
    }
  }

  @Test("Purchase validation rejects discounts greater than subtotal and tax")
  func negativePurchaseTotal() {
    #expect(throws: InputValidationError.totalCannotBeNegative) {
      try InputValidation.validatePurchase(
        itemCount: 1,
        subtotal: 5,
        tax: .zero,
        discounts: 6
      )
    }
  }

  @Test("Automatic suggestion includes a finished threshold-tracked batch")
  func finishedBatchSuggestion() {
    #expect(
      ShoppingSuggestionRules.shouldAutomaticallySuggest(
        quantity: .zero,
        lowStockThreshold: 1,
        isEnabled: true,
        hasExistingActiveItem: false
      ))
  }

  @Test("Automatic suggestion avoids duplicates")
  func duplicateSuggestion() {
    #expect(
      !ShoppingSuggestionRules.shouldAutomaticallySuggest(
        quantity: 1,
        lowStockThreshold: 1,
        isEnabled: true,
        hasExistingActiveItem: true
      ))
  }
}
