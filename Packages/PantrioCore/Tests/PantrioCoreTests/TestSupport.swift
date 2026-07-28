import Foundation
import PantrioCore

func decimal(_ value: String) -> Decimal {
  Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
}

func utcCalendar() -> Calendar {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
  return calendar
}

func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
  let calendar = utcCalendar()
  return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))
    ?? .distantPast
}

func batch(
  id: UUID = UUID(),
  name: String = "Milk",
  quantity: Decimal = 1,
  expirationDate: Date? = nil,
  status: InventoryStatus = .available,
  threshold: Decimal? = nil,
  purchaseDate: Date = date(2026, 7, 1),
  totalPrice: Decimal? = nil
) -> InventoryBatchSnapshot {
  InventoryBatchSnapshot(
    id: id,
    name: name,
    category: .dairy,
    quantity: quantity,
    unit: .item,
    storageLocation: .refrigerator,
    purchaseDate: purchaseDate,
    expirationDate: expirationDate,
    totalPrice: totalPrice,
    status: status,
    lowStockThreshold: threshold,
    createdAt: purchaseDate,
    lastModifiedAt: purchaseDate
  )
}
