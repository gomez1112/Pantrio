import Foundation

public enum InputValidationError: LocalizedError, Equatable, Sendable {
  case nameRequired
  case quantityMustBePositive
  case priceCannotBeNegative
  case lowStockThresholdMustBePositive
  case taxCannotBeNegative
  case discountsCannotBeNegative
  case purchaseRequiresItems
  case totalCannotBeNegative

  public var errorDescription: String? {
    switch self {
    case .nameRequired:
      "Enter an item name."
    case .quantityMustBePositive:
      "Quantity must be greater than zero."
    case .priceCannotBeNegative:
      "Price cannot be negative."
    case .lowStockThresholdMustBePositive:
      "The low-stock threshold must be greater than zero."
    case .taxCannotBeNegative:
      "Tax cannot be negative."
    case .discountsCannotBeNegative:
      "Discounts cannot be negative."
    case .purchaseRequiresItems:
      "A purchase must include at least one item."
    case .totalCannotBeNegative:
      "The purchase total cannot be negative."
    }
  }
}

public enum InputValidation {
  public static func validateInventoryEntry(
    name: String,
    quantity: Decimal,
    price: Decimal?,
    lowStockThreshold: Decimal?
  ) throws {
    guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw InputValidationError.nameRequired
    }
    guard quantity > .zero else { throw InputValidationError.quantityMustBePositive }
    if let price, price < .zero { throw InputValidationError.priceCannotBeNegative }
    if let lowStockThreshold, lowStockThreshold <= .zero {
      throw InputValidationError.lowStockThresholdMustBePositive
    }
  }

  public static func validateShoppingItem(
    name: String,
    quantity: Decimal,
    estimatedPrice: Decimal?
  ) throws {
    guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      throw InputValidationError.nameRequired
    }
    guard quantity > .zero else { throw InputValidationError.quantityMustBePositive }
    if let estimatedPrice, estimatedPrice < .zero {
      throw InputValidationError.priceCannotBeNegative
    }
  }

  public static func validatePurchase(
    itemCount: Int,
    subtotal: Decimal,
    tax: Decimal,
    discounts: Decimal
  ) throws {
    guard itemCount > 0 else { throw InputValidationError.purchaseRequiresItems }
    guard subtotal >= .zero else { throw InputValidationError.priceCannotBeNegative }
    guard tax >= .zero else { throw InputValidationError.taxCannotBeNegative }
    guard discounts >= .zero else { throw InputValidationError.discountsCannotBeNegative }
    let total = PurchaseRules.calculatedTotal(
      subtotal: subtotal,
      tax: tax,
      discounts: discounts
    )
    guard total >= .zero else { throw InputValidationError.totalCannotBeNegative }
  }
}

public enum ShoppingSuggestionRules {
  public static func shouldAutomaticallySuggest(
    quantity: Decimal,
    lowStockThreshold: Decimal?,
    isEnabled: Bool,
    hasExistingActiveItem: Bool
  ) -> Bool {
    guard isEnabled, !hasExistingActiveItem else { return false }
    guard quantity >= .zero, let lowStockThreshold, lowStockThreshold > .zero else {
      return false
    }
    return quantity <= lowStockThreshold
  }
}
