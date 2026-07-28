import Foundation

public struct PurchaseAmounts: Equatable, Sendable {
  public var subtotal: Decimal
  public var tax: Decimal
  public var discounts: Decimal
  public var total: Decimal

  public init(subtotal: Decimal, tax: Decimal, discounts: Decimal, total: Decimal) {
    self.subtotal = subtotal
    self.tax = tax
    self.discounts = discounts
    self.total = total
  }
}

public enum PurchaseRules {
  public static func calculatedTotal(
    subtotal: Decimal,
    tax: Decimal,
    discounts: Decimal
  ) -> Decimal {
    DecimalSupport.rounded(subtotal + tax - discounts.magnitudeValue)
  }

  public static func subtotal(from lineTotals: [Decimal]) -> Decimal {
    DecimalSupport.rounded(lineTotals.reduce(.zero, +))
  }

  public static func unitPrice(total: Decimal, quantity: Decimal) -> Decimal? {
    guard let value = DecimalSupport.divided(total, by: quantity), quantity > .zero else {
      return nil
    }
    return DecimalSupport.rounded(value, scale: 4)
  }

  public static func reconcile(
    lineTotals: [Decimal],
    detectedSubtotal: Decimal?,
    tax: Decimal,
    discounts: Decimal,
    detectedTotal: Decimal?
  ) -> PurchaseAmounts {
    let lineSubtotal = subtotal(from: lineTotals)
    let subtotal = detectedSubtotal ?? lineSubtotal
    let calculated = calculatedTotal(subtotal: subtotal, tax: tax, discounts: discounts)
    let total = detectedTotal ?? calculated
    return PurchaseAmounts(
      subtotal: subtotal,
      tax: tax,
      discounts: discounts.magnitudeValue,
      total: total
    )
  }

  public static func isBalanced(
    _ amounts: PurchaseAmounts,
    tolerance: Decimal = Decimal(string: "0.02") ?? .zero
  ) -> Bool {
    let calculated = calculatedTotal(
      subtotal: amounts.subtotal,
      tax: amounts.tax,
      discounts: amounts.discounts
    )
    return (calculated - amounts.total).magnitudeValue <= tolerance
  }
}
