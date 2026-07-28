import Foundation
import Testing

@testable import PantrioCore

@Suite("Receipt parsing")
struct ReceiptParserTests {
  @Test("Realistic receipt requires review and extracts metadata")
  func realisticReceipt() throws {
    let draft = try ReceiptParser(calendar: utcCalendar()).parse(
      text: SampleReceipt.realisticText,
      now: date(2026, 7, 27)
    )
    #expect(draft.metadata.storeName == "GREEN MARKET")
    #expect(draft.metadata.purchaseDate == date(2026, 7, 18, hour: 0))
    #expect(draft.metadata.subtotal == decimal("20.54"))
    #expect(draft.metadata.tax == decimal("0.18"))
    #expect(draft.metadata.discounts == decimal("1.00"))
    #expect(draft.metadata.total == decimal("19.72"))
    #expect(draft.requiresReview)
  }

  @Test("Standard item lines preserve digits in product names")
  func standardLine() throws {
    let draft = try ReceiptParser().parse(text: "STORE\n07/18/2026\nMILK 2% 4.99\nTOTAL 4.99")
    let milk = try #require(draft.lineItems.first)
    #expect(milk.normalizedName == "Milk 2%")
    #expect(milk.totalPrice == decimal("4.99"))
  }

  @Test("Quantity-at-price uses a wrapped product name")
  func quantityAtPrice() throws {
    let draft = try ReceiptParser().parse(
      text: "STORE\n07/18/2026\nORGANIC LARGE EGGS\n2 @ 3.50 7.00\nTOTAL 7.00")
    let eggs = try #require(draft.lineItems.first)
    #expect(eggs.normalizedName == "Organic Large Eggs")
    #expect(eggs.quantity == 2)
    #expect(eggs.unitPrice == decimal("3.50"))
    #expect(eggs.totalPrice == decimal("7.00"))
  }

  @Test("Weighted products parse quantity, unit, and derived unit price")
  func weightedProduct() throws {
    let draft = try ReceiptParser().parse(
      text: "STORE\n07/18/2026\nBANANAS 1.82 lb 1.27\nTOTAL 1.27")
    let bananas = try #require(draft.lineItems.first)
    #expect(bananas.quantity == decimal("1.82"))
    #expect(bananas.unit == .pound)
    #expect(bananas.totalPrice == decimal("1.27"))
    #expect(bananas.kind == .weightedProduct)
  }

  @Test("Negative coupons are identified and not treated as positive spending")
  func coupon() throws {
    let draft = try ReceiptParser().parse(
      text: "STORE\n07/18/2026\nBREAD 5.00\nCOUPON -1.00\nSUBTOTAL 5.00\nTOTAL 4.00")
    let coupon = try #require(draft.lineItems.first(where: { $0.kind == .discount }))
    #expect(coupon.totalPrice == decimal("-1.00"))
    #expect(draft.metadata.discounts == decimal("1.00"))
  }

  @Test("Wrapped product names are merged")
  func wrappedName() throws {
    let draft = try ReceiptParser().parse(
      text: "STORE\n07/18/2026\nWHOLE GRAIN\nBREAD 5.49\nTOTAL 5.49")
    #expect(draft.lineItems.first?.normalizedName == "Whole Grain Bread")
  }

  @Test("OCR confusion in price digits is repaired but lowers confidence")
  func ocrConfusion() throws {
    let draft = try ReceiptParser().parse(
      lines: [
        OCRTextLine(text: "STORE", confidence: 0.95, sequence: 0),
        OCRTextLine(text: "07/18/2026", confidence: 0.95, sequence: 1),
        OCRTextLine(text: "MILK O.99", confidence: 0.72, sequence: 2),
        OCRTextLine(text: "TOTAL O.99", confidence: 0.72, sequence: 3),
      ]
    )
    let milk = try #require(draft.lineItems.first)
    #expect(milk.totalPrice == decimal("0.99"))
    #expect(milk.confidenceLevel != .high)
    #expect(milk.requiresReview)
  }
}
