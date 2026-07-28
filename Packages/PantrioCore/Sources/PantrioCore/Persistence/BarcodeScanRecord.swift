#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class BarcodeScanRecord {
    public var id: UUID = UUID()
    public var rawValue: String = ""
    public var normalizedValue: String = ""
    public var scannedAt: Date = Date()
    public var matchedKnownProduct: Bool = false
    public var foodItemID: UUID?

    public var household: Household?

    public init(
      id: UUID = UUID(),
      rawValue: String,
      normalizedValue: String,
      scannedAt: Date = .now,
      matchedKnownProduct: Bool,
      foodItemID: UUID? = nil,
      household: Household? = nil
    ) {
      self.id = id
      self.rawValue = rawValue
      self.normalizedValue = normalizedValue
      self.scannedAt = scannedAt
      self.matchedKnownProduct = matchedKnownProduct
      self.foodItemID = foodItemID
      self.household = household
    }
  }
#endif
