import Foundation

extension Decimal {
  func formattedCurrency(code: String) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = code
    formatter.currencySymbol = code
    formatter.minimumFractionDigits = 2
    formatter.maximumFractionDigits = 2

    return formatter.string(from: NSDecimalNumber(decimal: self)) ?? "\(code) \(formattedQuantity())"
  }

  var chartDouble: Double {
    NSDecimalNumber(decimal: self).doubleValue
  }

  func formattedQuantity(maximumFractionDigits: Int = 2) -> String {
    formatted(
      .number
        .grouping(.automatic)
        .precision(.fractionLength(0...maximumFractionDigits))
    )
  }
}

extension Date {
  func savedDateDescription(relativeTo now: Date = .now, calendar: Calendar = .current) -> String {
    let start = calendar.startOfDay(for: now)
    let target = calendar.startOfDay(for: self)
    let days = calendar.dateComponents([.day], from: start, to: target).day ?? 0
    switch days {
    case ..<(-1): return "\((-days).formatted()) days ago"
    case -1: return "Yesterday"
    case 0: return "Today"
    case 1: return "Tomorrow"
    case 2...7: return "In \(days.formatted()) days"
    default: return formatted(date: .abbreviated, time: .omitted)
    }
  }
}
