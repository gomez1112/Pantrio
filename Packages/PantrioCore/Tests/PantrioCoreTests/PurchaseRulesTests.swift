import Foundation
import Testing

@testable import PantrioCore

@Suite("Purchase calculations")
struct PurchaseRulesTests {
  @Test("Subtotal, tax, and discounts use Decimal")
  func totalCalculation() {
    let total = PurchaseRules.calculatedTotal(
      subtotal: decimal("20.54"),
      tax: decimal("0.18"),
      discounts: decimal("1.00")
    )
    #expect(total == decimal("19.72"))
  }

  @Test("Line item totals are reconciled when metadata is absent")
  func reconciliation() {
    let result = PurchaseRules.reconcile(
      lineTotals: [decimal("4.99"), decimal("7.00"), decimal("1.27")],
      detectedSubtotal: nil,
      tax: decimal("0.18"),
      discounts: decimal("1.00"),
      detectedTotal: nil
    )
    #expect(result.subtotal == decimal("13.26"))
    #expect(result.total == decimal("12.44"))
    #expect(PurchaseRules.isBalanced(result))
  }

  @Test("Unit price retains useful precision")
  func unitPrice() {
    #expect(
      PurchaseRules.unitPrice(total: decimal("1.27"), quantity: decimal("1.82"))
        == decimal("0.6978"))
  }
}
