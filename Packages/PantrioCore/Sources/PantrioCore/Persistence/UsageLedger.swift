#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class UsageLedger {
    public var id: UUID = UUID()
    public var monthKey: String = ""
    public var confirmedReceiptImports: Int = 0
    public var createdAt: Date = Date()
    public var lastModifiedAt: Date = Date()

    public var household: Household?

    public init(
      id: UUID = UUID(),
      monthKey: String,
      confirmedReceiptImports: Int = 0,
      createdAt: Date = .now,
      lastModifiedAt: Date = .now,
      household: Household? = nil
    ) {
      self.id = id
      self.monthKey = monthKey
      self.confirmedReceiptImports = max(0, confirmedReceiptImports)
      self.createdAt = createdAt
      self.lastModifiedAt = lastModifiedAt
      self.household = household
    }

    public static func monthKey(for date: Date, calendar: Calendar = .current) -> String {
      let components = calendar.dateComponents([.year, .month], from: date)
      let year = String(components.year ?? 0)
      let month = String(components.month ?? 0)
      return "\(year)-\(String(repeating: "0", count: max(0, 2 - month.count)))\(month)"
    }
  }
#endif
