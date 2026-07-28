import Foundation
import Testing

@testable import PantrioCore

@Suite("Spending and waste aggregation")
struct InsightsTests {
  private func purchase(
    id: UUID = UUID(), store: String, day: Int, total: Decimal, category: FoodCategory
  ) -> PurchaseSnapshot {
    let line = PurchaseLineSnapshot(
      id: UUID(),
      purchaseID: id,
      name: "Item",
      category: category,
      quantity: 1,
      unit: .item,
      totalPrice: total
    )
    return PurchaseSnapshot(
      id: id,
      storeName: store,
      purchaseDate: date(2026, 7, day),
      subtotal: total,
      tax: .zero,
      discounts: .zero,
      total: total,
      currencyCode: "USD",
      lineItems: [line]
    )
  }

  @Test("Monthly totals group purchases without floating-point loss")
  func monthlyTimeline() {
    let purchases = [
      purchase(store: "A", day: 1, total: decimal("10.10"), category: .produce),
      purchase(store: "B", day: 15, total: decimal("20.20"), category: .dairy),
    ]
    let points = SpendingAggregator.timeline(
      purchases: purchases, interval: .month, calendar: utcCalendar())
    #expect(points.count == 1)
    #expect(points.first?.amount == decimal("30.30"))
  }

  @Test("Store aggregation sorts highest spending first")
  func byStore() {
    let purchases = [
      purchase(store: "Small", day: 1, total: 5, category: .produce),
      purchase(store: "Large", day: 2, total: 20, category: .produce),
    ]
    #expect(SpendingAggregator.byStore(purchases: purchases).map(\.name) == ["Large", "Small"])
  }

  @Test("Average purchase-to-consumption time uses calendar days")
  func averageConsumptionTime() {
    let id = UUID()
    let batches = [batch(id: id, purchaseDate: date(2026, 7, 1))]
    let event = WasteRecordSnapshot(
      id: UUID(),
      inventoryBatchID: id,
      itemName: "Milk",
      category: .dairy,
      quantity: 1,
      unit: .item,
      date: date(2026, 7, 4),
      reason: .consumed
    )
    #expect(
      SpendingAggregator.averageDaysToConsumption(
        batches: batches, events: [event], calendar: utcCalendar()) == 3)
  }
}
