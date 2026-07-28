import Foundation
import Testing

@testable import PantrioCore

@Suite("Notification planning and free-tier gates")
struct NotificationAndEntitlementTests {
  @Test("Several expiring items become one supportive daily summary")
  func bundledNotification() throws {
    let now = date(2026, 7, 27, hour: 8)
    let batches = [
      batch(name: "Milk", expirationDate: date(2026, 7, 28)),
      batch(name: "Yogurt", expirationDate: date(2026, 7, 29)),
      batch(name: "Bread", expirationDate: date(2026, 7, 30)),
      batch(name: "Berries", expirationDate: date(2026, 7, 26)),
    ]
    let summary = try #require(
      NotificationPlanner.dailySummary(
        batches: batches,
        now: now,
        reminderDays: 3,
        deliveryHour: 9,
        calendar: utcCalendar()
      ))
    #expect(summary.batchIDs.count == 4)
    #expect(summary.title == "4 items to review")
    #expect(summary.body.contains("organizational estimates"))
  }

  @Test("Free inventory limit is explicit")
  func inventoryLimit() {
    let below = UsageMeter(activeInventoryBatches: 39)
    let atLimit = UsageMeter(activeInventoryBatches: 40)
    #expect(FeatureAccess.canAddInventoryBatch(tier: .free, usage: below))
    #expect(!FeatureAccess.canAddInventoryBatch(tier: .free, usage: atLimit))
    #expect(FeatureAccess.canAddInventoryBatch(tier: .pro, usage: atLimit))
  }

  @Test("A value paywall is eligible only after a successful receipt")
  func valuePaywall() {
    #expect(!FeatureAccess.shouldPresentValuePaywallAfterReceipt(tier: .free, usage: UsageMeter()))
    #expect(
      FeatureAccess.shouldPresentValuePaywallAfterReceipt(
        tier: .free,
        usage: UsageMeter(confirmedReceiptImportsThisMonth: 1)
      ))
    #expect(
      !FeatureAccess.shouldPresentValuePaywallAfterReceipt(
        tier: .pro,
        usage: UsageMeter(confirmedReceiptImportsThisMonth: 3)
      ))
  }
}
