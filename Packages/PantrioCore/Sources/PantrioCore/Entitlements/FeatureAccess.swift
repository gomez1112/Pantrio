import Foundation

public enum PantrioFeature: String, Codable, CaseIterable, Sendable, Hashable {
  case unlimitedInventory
  case unlimitedReceipts
  case fullInsights
  case householdSharing
  case advancedWidgets
  case dataExport
  case smartLowStockSuggestions
  case fullPurchaseHistory
  case macPowerTools
}

public enum EntitlementTier: String, Codable, Sendable, Hashable {
  case free
  case pro
}

public struct UsageMeter: Equatable, Codable, Sendable {
  public var activeInventoryBatches: Int
  public var confirmedReceiptImportsThisMonth: Int
  public var barcodeHistoryCount: Int

  public init(
    activeInventoryBatches: Int = 0,
    confirmedReceiptImportsThisMonth: Int = 0,
    barcodeHistoryCount: Int = 0
  ) {
    self.activeInventoryBatches = activeInventoryBatches
    self.confirmedReceiptImportsThisMonth = confirmedReceiptImportsThisMonth
    self.barcodeHistoryCount = barcodeHistoryCount
  }
}

public enum FreeTierLimits {
  public static let activeInventoryBatches = 40
  public static let receiptImportsPerMonth = 3
  public static let barcodeHistoryRecords = 20
}

public enum FeatureAccess {
  public static func hasAccess(to feature: PantrioFeature, tier: EntitlementTier) -> Bool {
    tier == .pro
  }

  public static func canAddInventoryBatch(tier: EntitlementTier, usage: UsageMeter) -> Bool {
    tier == .pro || usage.activeInventoryBatches < FreeTierLimits.activeInventoryBatches
  }

  public static func canConfirmReceipt(tier: EntitlementTier, usage: UsageMeter) -> Bool {
    tier == .pro || usage.confirmedReceiptImportsThisMonth < FreeTierLimits.receiptImportsPerMonth
  }

  public static func remainingFreeInventorySlots(usage: UsageMeter) -> Int {
    max(0, FreeTierLimits.activeInventoryBatches - usage.activeInventoryBatches)
  }

  public static func shouldPresentValuePaywallAfterReceipt(
    tier: EntitlementTier,
    usage: UsageMeter
  ) -> Bool {
    tier == .free && usage.confirmedReceiptImportsThisMonth >= 1
  }
}
