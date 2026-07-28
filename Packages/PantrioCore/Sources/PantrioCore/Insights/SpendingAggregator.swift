import Foundation

public struct SpendingPoint: Identifiable, Hashable, Codable, Sendable {
  public let id: Date
  public let date: Date
  public let amount: Decimal

  public init(date: Date, amount: Decimal) {
    self.id = date
    self.date = date
    self.amount = amount
  }
}

public struct NamedAmount: Identifiable, Hashable, Codable, Sendable {
  public let id: String
  public let name: String
  public let amount: Decimal

  public init(name: String, amount: Decimal) {
    self.id = name
    self.name = name
    self.amount = amount
  }
}

public struct ItemFrequency: Identifiable, Hashable, Codable, Sendable {
  public let id: String
  public let name: String
  public let count: Int
  public let amount: Decimal

  public init(name: String, count: Int, amount: Decimal) {
    self.id = name
    self.name = name
    self.count = count
    self.amount = amount
  }
}

public enum SpendingInterval: String, Codable, Sendable, Hashable {
  case week
  case month
}

public enum SpendingAggregator {
  public static func timeline(
    purchases: [PurchaseSnapshot],
    interval: SpendingInterval,
    calendar: Calendar
  ) -> [SpendingPoint] {
    let grouped = Dictionary(grouping: purchases) { purchase -> Date in
      switch interval {
      case .week:
        let components = calendar.dateComponents(
          [.calendar, .yearForWeekOfYear, .weekOfYear], from: purchase.purchaseDate)
        return calendar.date(from: components) ?? calendar.startOfDay(for: purchase.purchaseDate)
      case .month:
        let components = calendar.dateComponents(
          [.calendar, .year, .month], from: purchase.purchaseDate)
        return calendar.date(from: components) ?? calendar.startOfDay(for: purchase.purchaseDate)
      }
    }
    return
      grouped
      .map { date, values in
        SpendingPoint(date: date, amount: values.reduce(.zero) { $0 + $1.total })
      }
      .sorted { $0.date < $1.date }
  }

  public static func byCategory(purchases: [PurchaseSnapshot]) -> [NamedAmount] {
    let lines = purchases.flatMap(\.lineItems)
    let grouped = Dictionary(grouping: lines, by: \.category)
    return
      grouped
      .map { category, values in
        NamedAmount(name: category.displayName, amount: values.reduce(.zero) { $0 + $1.totalPrice })
      }
      .sorted { $0.amount > $1.amount }
  }

  public static func byStore(purchases: [PurchaseSnapshot]) -> [NamedAmount] {
    let grouped = Dictionary(grouping: purchases) { purchase in
      let value = purchase.storeName.trimmingCharacters(in: .whitespacesAndNewlines)
      return value.isEmpty ? "Unknown store" : value
    }
    return
      grouped
      .map { store, values in
        NamedAmount(name: store, amount: values.reduce(.zero) { $0 + $1.total })
      }
      .sorted { $0.amount > $1.amount }
  }

  public static func mostFrequentlyPurchased(
    purchases: [PurchaseSnapshot],
    limit: Int = 10
  ) -> [ItemFrequency] {
    let lines = purchases.flatMap(\.lineItems)
    let grouped = Dictionary(grouping: lines) { $0.name.normalizedProductName }
    return
      grouped
      .map { _, values in
        ItemFrequency(
          name: values.first?.name ?? "Unknown item",
          count: values.count,
          amount: values.reduce(.zero) { $0 + $1.totalPrice }
        )
      }
      .sorted {
        if $0.count == $1.count { return $0.amount > $1.amount }
        return $0.count > $1.count
      }
      .prefix(max(0, limit))
      .map { $0 }
  }

  public static func wasteValueTimeline(
    records: [WasteRecordSnapshot],
    interval: SpendingInterval,
    calendar: Calendar
  ) -> [SpendingPoint] {
    let waste = records.filter { $0.reason == .discarded || $0.reason == .spoiled }
    let grouped = Dictionary(grouping: waste) { record -> Date in
      switch interval {
      case .week:
        let components = calendar.dateComponents(
          [.calendar, .yearForWeekOfYear, .weekOfYear], from: record.date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: record.date)
      case .month:
        let components = calendar.dateComponents([.calendar, .year, .month], from: record.date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: record.date)
      }
    }
    return
      grouped
      .map { date, values in
        SpendingPoint(date: date, amount: values.compactMap(\.estimatedValue).reduce(.zero, +))
      }
      .sorted { $0.date < $1.date }
  }

  public static func totalSpent(
    purchases: [PurchaseSnapshot],
    in interval: DateInterval
  ) -> Decimal {
    purchases
      .filter { interval.contains($0.purchaseDate) }
      .reduce(.zero) { $0 + $1.total }
  }

  public static func averageDaysToConsumption(
    batches: [InventoryBatchSnapshot],
    events: [WasteRecordSnapshot],
    calendar: Calendar
  ) -> Decimal? {
    let batchByID = Dictionary(uniqueKeysWithValues: batches.map { ($0.id, $0) })
    let dayCounts: [Int] = events.compactMap { event in
      guard event.reason == .consumed,
        let batchID = event.inventoryBatchID,
        let batch = batchByID[batchID]
      else { return nil }
      return calendar.dateComponents(
        [.day], from: calendar.startOfDay(for: batch.purchaseDate),
        to: calendar.startOfDay(for: event.date)
      ).day
    }
    guard !dayCounts.isEmpty else { return nil }
    let sum = Decimal(dayCounts.reduce(0, +))
    return DecimalSupport.divided(sum, by: Decimal(dayCounts.count)).map {
      DecimalSupport.rounded($0, scale: 1)
    }
  }
}

extension String {
  public var normalizedProductName: String {
    folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
      .lowercased()
      .components(separatedBy: CharacterSet.alphanumerics.inverted)
      .filter { !$0.isEmpty }
      .joined(separator: " ")
  }
}
