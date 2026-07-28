import Foundation

public struct ExpirationNotificationItem: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var name: String
  public var date: Date
  public var dateKind: ExpirationDateKind

  public init(id: UUID, name: String, date: Date, dateKind: ExpirationDateKind) {
    self.id = id
    self.name = name
    self.date = date
    self.dateKind = dateKind
  }
}

public struct DailyExpirationNotification: Equatable, Codable, Sendable {
  public var deliveryDate: Date
  public var title: String
  public var body: String
  public var batchIDs: [UUID]

  public init(deliveryDate: Date, title: String, body: String, batchIDs: [UUID]) {
    self.deliveryDate = deliveryDate
    self.title = title
    self.body = body
    self.batchIDs = batchIDs
  }
}

public enum NotificationPlanner {
  public static func dailySummary(
    batches: [InventoryBatchSnapshot],
    now: Date,
    reminderDays: Int,
    deliveryHour: Int,
    calendar: Calendar
  ) -> DailyExpirationNotification? {
    let active = batches.filter { $0.status == .available || $0.status == .low }
    let relevant = active.filter { batch in
      guard let date = batch.expirationDate else { return false }
      let bucket = ExpirationRules.bucket(
        for: date,
        now: now,
        useSoonDays: reminderDays,
        calendar: calendar
      )
      return bucket == .pastSavedDate || bucket == .today || bucket == .useSoon
    }
    guard !relevant.isEmpty else { return nil }

    let names = relevant.prefix(3).map(\.name)
    let body: String
    if relevant.count == 1, let name = names.first {
      body =
        "Review \(name) when convenient. Saved dates are organizational estimates, not food-safety guarantees."
    } else if relevant.count <= 3 {
      body = "Review \(names.joined(separator: ", ")). Saved dates are organizational estimates."
    } else {
      body =
        "Review \(names.joined(separator: ", ")) and \(relevant.count - 3) more items. Saved dates are organizational estimates."
    }

    let today = calendar.startOfDay(for: now)
    var components = calendar.dateComponents([.year, .month, .day], from: today)
    components.hour = min(max(deliveryHour, 0), 23)
    let proposed = calendar.date(from: components) ?? now
    let deliveryDate =
      proposed > now
      ? proposed
      : calendar.date(byAdding: .day, value: 1, to: proposed) ?? proposed

    return DailyExpirationNotification(
      deliveryDate: deliveryDate,
      title: relevant.count == 1 ? "One item to review" : "\(relevant.count) items to review",
      body: body,
      batchIDs: relevant.map(\.id)
    )
  }
}
