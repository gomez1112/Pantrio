import Foundation

public enum ExpirationBucket: String, CaseIterable, Codable, Sendable, Hashable, Identifiable {
  case pastSavedDate
  case today
  case useSoon
  case later
  case missingDate

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .pastSavedDate: "Past saved date"
    case .today: "Today"
    case .useSoon: "Use soon"
    case .later: "Later"
    case .missingDate: "No saved date"
    }
  }
}

public struct ExpirationGrouping: Equatable, Sendable {
  public var pastSavedDate: [InventoryBatchSnapshot]
  public var today: [InventoryBatchSnapshot]
  public var useSoon: [InventoryBatchSnapshot]
  public var later: [InventoryBatchSnapshot]
  public var missingDate: [InventoryBatchSnapshot]

  public init(
    pastSavedDate: [InventoryBatchSnapshot] = [],
    today: [InventoryBatchSnapshot] = [],
    useSoon: [InventoryBatchSnapshot] = [],
    later: [InventoryBatchSnapshot] = [],
    missingDate: [InventoryBatchSnapshot] = []
  ) {
    self.pastSavedDate = pastSavedDate
    self.today = today
    self.useSoon = useSoon
    self.later = later
    self.missingDate = missingDate
  }

  public subscript(bucket: ExpirationBucket) -> [InventoryBatchSnapshot] {
    switch bucket {
    case .pastSavedDate: pastSavedDate
    case .today: today
    case .useSoon: useSoon
    case .later: later
    case .missingDate: missingDate
    }
  }
}

public enum ExpirationRules {
  public static func bucket(
    for expirationDate: Date?,
    now: Date,
    useSoonDays: Int,
    calendar: Calendar
  ) -> ExpirationBucket {
    guard let expirationDate else { return .missingDate }
    let today = calendar.startOfDay(for: now)
    let date = calendar.startOfDay(for: expirationDate)
    guard let useSoonEnd = calendar.date(byAdding: .day, value: max(0, useSoonDays), to: today)
    else {
      return date < today ? .pastSavedDate : .later
    }
    if date < today { return .pastSavedDate }
    if date == today { return .today }
    if date <= useSoonEnd { return .useSoon }
    return .later
  }

  public static func group(
    _ batches: [InventoryBatchSnapshot],
    now: Date,
    useSoonDays: Int,
    calendar: Calendar
  ) -> ExpirationGrouping {
    var result = ExpirationGrouping()
    for batch in batches where batch.status == .available || batch.status == .low {
      let bucket = bucket(
        for: batch.expirationDate,
        now: now,
        useSoonDays: useSoonDays,
        calendar: calendar
      )
      switch bucket {
      case .pastSavedDate: result.pastSavedDate.append(batch)
      case .today: result.today.append(batch)
      case .useSoon: result.useSoon.append(batch)
      case .later: result.later.append(batch)
      case .missingDate: result.missingDate.append(batch)
      }
    }
    let byDate: (InventoryBatchSnapshot, InventoryBatchSnapshot) -> Bool = {
      ($0.expirationDate ?? .distantFuture) < ($1.expirationDate ?? .distantFuture)
    }
    result.pastSavedDate.sort(by: byDate)
    result.today.sort(by: byDate)
    result.useSoon.sort(by: byDate)
    result.later.sort(by: byDate)
    result.missingDate.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    return result
  }

  public static func isExpiring(
    _ date: Date?,
    withinDays days: Int,
    now: Date,
    calendar: Calendar
  ) -> Bool {
    guard let date else { return false }
    let bucket = bucket(for: date, now: now, useSoonDays: days, calendar: calendar)
    return bucket == .today || bucket == .useSoon
  }
}
